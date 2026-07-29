# -*- coding: utf-8 -*-
'''PyODPS 3
请确保不要使用从 MaxCompute 下载数据来处理。
下载数据操作常包括 Table/Instance 的 open_reader 以及 DataFrame 的 to_pandas 方法。
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和 MaxCompute SQL 来处理数据。
'''

##@resource_reference{"geo.conf"}
##@resource_reference{"fs_token.conf"}

from odps import ODPS
import configparser
import requests
import os
import sys
import json
from datetime import datetime

config = configparser.ConfigParser()
config.read("setting_alg_prd.conf")

sys.path.append(os.path.dirname(os.path.abspath('geo.conf')))
sys.path.append(os.path.dirname(os.path.abspath('fs_token.conf')))

o = ODPS(
    access_id='LTAI5tHR2kA15sReE43dyBzd',
    secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
    project='argo_2',
    endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api'
)

def init_fs_file(fs_file):
    fs = configparser.ConfigParser()
    fs.read(fs_file)
    global app_id, app_secret
    app_id = fs.get("token", "app_id")
    app_secret = fs.get("token", "app_secret")

init_fs_file("fs_token.conf")


class FeishuBitableReader(object):
    def __init__(self):
        pass

    def get_tenant_access_token(self):
        url = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
        headers = {"Content-Type": "application/json; charset=utf-8"}
        body = {
            "app_id": app_id,
            "app_secret": app_secret
        }
        r = requests.post(url, json=body, headers=headers)
        r.raise_for_status()
        data = r.json()
        if data.get("code") != 0:
            raise Exception("获取 tenant_access_token 失败: {}".format(data))
        return data["tenant_access_token"]

    def get_obj_token_from_wiki(self, tenant_access_token, wiki_token):
        headers = {
            "Authorization": "Bearer " + tenant_access_token
        }
        url = "https://open.feishu.cn/open-apis/wiki/v2/spaces/get_node?token={}".format(wiki_token)

        r = requests.get(url, headers=headers)
        r.raise_for_status()
        data = r.json()

        if data.get("code") != 0:
            raise Exception("获取 wiki 节点信息失败: {}".format(data))

        node = data.get("data", {}).get("node", {})
        obj_token = node.get("obj_token")
        obj_type = node.get("obj_type")

        print("obj_type={}".format(obj_type))
        print("obj_token={}".format(obj_token))

        if not obj_token:
            raise Exception("未获取到 obj_token: {}".format(data))

        return obj_token, obj_type

        
    def format_feishu_datetime(self, value):
        if value is None:
            return ""

        value = self.normalize_field_value(value)

        if value is None:
            return ""

        # 已经是正常日期字符串，直接返回
        if isinstance(value, str):
            s = value.strip()
            if s == "":
                return ""
            if "-" in s and ":" in s:
                return s

            # 纯数字字符串，按毫秒时间戳处理
            if s.isdigit():
                try:
                    ts = int(s)
                    # 飞书一般返回毫秒时间戳
                    if ts > 9999999999:
                        dt = datetime.fromtimestamp(ts / 1000.0)
                    else:
                        dt = datetime.fromtimestamp(ts)
                    return dt.strftime("%Y-%m-%d %H:%M")
                except Exception:
                    return s

            return s

        # 数字类型，按时间戳处理
        if isinstance(value, (int, float)):
            try:
                ts = int(value)
                if ts > 9999999999:
                    dt = datetime.fromtimestamp(ts / 1000.0)
                else:
                    dt = datetime.fromtimestamp(ts)
                return dt.strftime("%Y-%m-%d %H:%M")
            except Exception:
                return str(value)

        return str(value)



    def format_feishu_date(self, value):
        if value is None:
            return ""

        value = self.normalize_field_value(value)

        if value is None:
            return ""

        if isinstance(value, str):
            s = value.strip()
            if s == "":
                return ""

            if s.isdigit():
                try:
                    ts = int(s)
                    if ts > 9999999999:
                        dt = datetime.fromtimestamp(ts / 1000.0)
                    else:
                        dt = datetime.fromtimestamp(ts)
                    return dt.strftime("%Y/%m/%d")
                except Exception:
                    return s

            if len(s) >= 10:
                return s[:10].replace("-", "/")

            return s.replace("-", "/")

        if isinstance(value, (int, float)):
            try:
                ts = int(value)
                if ts > 9999999999:
                    dt = datetime.fromtimestamp(ts / 1000.0)
                else:
                    dt = datetime.fromtimestamp(ts)
                return dt.strftime("%Y/%m/%d")
            except Exception:
                return str(value)

        return str(value)

    def list_records(self, tenant_access_token, app_token, table_id, view_id=None):
        headers = {
            "Authorization": "Bearer " + tenant_access_token,
            "Content-Type": "application/json; charset=utf-8"
        }

        all_records = []
        page_token = None

        while True:
            url = "https://open.feishu.cn/open-apis/bitable/v1/apps/{}/tables/{}/records".format(app_token, table_id)

            params = {
                "page_size": 500
            }
            if view_id:
                params["view_id"] = view_id
            if page_token:
                params["page_token"] = page_token

            r = requests.get(url, headers=headers, params=params)
            r.raise_for_status()
            data = r.json()

            if data.get("code") != 0:
                raise Exception("读取 bitable records 失败: {}".format(data))

            items = data.get("data", {}).get("items", [])
            page_token = data.get("data", {}).get("page_token")
            has_more = data.get("data", {}).get("has_more", False)

            print("本次读取记录数={}".format(len(items)))
            all_records.extend(items)

            if not has_more:
                break

        print("总记录数={}".format(len(all_records)))
        return all_records

    def normalize_field_value(self, value):
        if value is None:
            return ""

        if isinstance(value, (str, int, float)):
            return value

        if isinstance(value, list):
            arr = []
            for x in value:
                if isinstance(x, dict):
                    if "text" in x:
                        arr.append(str(x.get("text", "")))
                    elif "name" in x:
                        arr.append(str(x.get("name", "")))
                    elif "title" in x:
                        arr.append(str(x.get("title", "")))
                    else:
                        arr.append(json.dumps(x, ensure_ascii=False))
                else:
                    arr.append(str(x))
            return ",".join(arr)

        if isinstance(value, dict):
            if "text" in value:
                return value.get("text", "")
            if "name" in value:
                return value.get("name", "")
            return json.dumps(value, ensure_ascii=False)

        return str(value)

    def safe_str(self, value):
        if value is None:
            return ""
        return str(value).strip()

    def safe_float(self, value):
        if value is None:
            return 0.0

        value = self.normalize_field_value(value)

        if isinstance(value, (int, float)):
            return float(value)

        s = str(value).strip()
        s = s.replace("¥", "").replace("￥", "").replace(",", "").replace("元", "").strip()

        if s == "":
            return 0.0

        try:
            return float(s)
        except Exception:
            print("金额字段异常，按0处理: {}".format(value))
            return 0.0

    def build_rows(self, records):
        result = []

        for item in records:
            fields = item.get("fields", {})
            problem_type = self.safe_str(self.normalize_field_value(fields.get("对以上问题的处理方式", "")))

            if "借货" not in [x.strip() for x in problem_type.split(",")]:
                continue

            row = [
                self.safe_str(self.normalize_field_value(fields.get("门店名称", ""))),
                self.format_feishu_datetime(fields.get("创建时间", "")),
                "借货",
                self.safe_str(self.normalize_field_value(fields.get("物料编码", ""))),
                self.safe_str(self.normalize_field_value(fields.get("物料系统名称", ""))),
                self.safe_float(fields.get("借货费用", 0.0)),
                self.safe_float(fields.get("缺货量（SAP单位）", 0.0)),
                self.format_feishu_date(fields.get("发生日期", ""))
            ]

            if all(str(x).strip() == "" for x in row[:5]) and row[5] == 0.0:
                continue

            result.append(row)

        return result


def ret(todayhh):
    reader = FeishuBitableReader()
    tenant_access_token = reader.get_tenant_access_token()

    # 来自你截图里的链接
    wiki_token = "Pc6Jwz1EJic8C3kXieocWOtanVg"
    table_id = "tblwDD5yy6teN6ZZ"
    view_id = "vewejuW3YG"

    app_token, obj_type = reader.get_obj_token_from_wiki(tenant_access_token, wiki_token)

    # 可选校验
    print("obj_type check: {}".format(obj_type))

    records = reader.list_records(
    tenant_access_token=tenant_access_token,
    app_token=app_token,
    table_id=table_id,
    view_id=view_id
    )

    result = reader.build_rows(records)


    if not result:
        raise Exception("借货回抽结果为空，请检查多维表权限、字段名、视图过滤条件或字段「对以上问题的处理方式」是否存在借货")

    print("最终写入行数={}".format(len(result)))
    print("样例首行={}".format(result[0]))
    print(result)
    table_name = "argo_2_dev.src_feishu_store_material_borrow_df"
    partition = "ds=" + todayhh

    table = o.get_table(table_name)
    table.delete_partition(partition, if_exists=True)
    o.write_table(table, result, partition=partition, create_partition=True)

    print("写入完成: table={}, partition={}".format(table_name, partition))


todayhh = args["todayhh"]
ret(todayhh)
