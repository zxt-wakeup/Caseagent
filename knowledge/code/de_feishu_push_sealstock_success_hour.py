import os
import importlib, sys

importlib.reload(sys)
from odps import ODPS
import time
import datetime
from datetime import timedelta
import hashlib
import requests
import sys
import json
import logging
import traceback
import csv
import uuid
import pandas as pd
from odps import options
from datetime import datetime

current_time_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
print(current_time_str)

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False


def fetch(sql):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='uat',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    # table = self.conf.get(section="input_table", option="history_recommend")
    # 获取取数表
    data = []
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    get_df = pd.DataFrame(data)
    return get_df


def get_access_token():
    app_id = "cli_a3cb85acb1fc900d"
    app_secret = "r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP"
    url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
    # 请求Header（字典形式储存）
    header_app = {"content-type": "application/json; charset=utf-8"}
    # 请求Body（字典形式储存）
    post_data_app = {"app_id": app_id,
                     "app_secret": app_secret}
    # 发送POST请求
    r_app = requests.post(url_app, post_data_app, header_app)
    # 获取tenant_access_token
    global tenant_access_token
    tenant_access_token = r_app.json()['tenant_access_token']
    # print(tenant_access_token)
    return tenant_access_token


class inputData():
    def __init__(self):
        pass

    def get_wl_data_new(self, todayhh):
        sql = """
         SELECT parent_category_name,count(1) as count11
 from  alg_prd.ads_algo_material_recommend_check_df 
 where ds={todayhh}_old  and is_distribute='是' 
 and parent_category_name is not null and parent_category_name !='成品菜'
 group by parent_category_name;
        """.format(todayhh=todayhh)

        return fetch(sql)

    def get_wl_data_new_early(self, todayhh):
        sql = """
            SELECT parent_category_name,count(1) as count11
    from  alg_prd.ads_algo_material_recommend_check_df 
    where ds={todayhh}_old  and is_distribute='是'  and order_type='早截单'
    and parent_category_name is not null and parent_category_name !='成品菜'
    group by parent_category_name;
           """.format(todayhh=todayhh)

        return fetch(sql)


class feishuSheet():
    def __init__(self):
        self.tenant_access_token = get_access_token()

    def create_folder(self, bizdate):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token
        }

        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe",
            "name": "智能投放推荐" + bizdate
        })

        r = requests.request("POST", url, headers=header, data=data_json)

    def create_sheet(self, sheet_title, folder_token):
        tenant_access_token = self.tenant_access_token
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + tenant_access_token
        }

        payload = json.dumps({
            "title": sheet_title,
            "folder_token": folder_token
        })
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets"

        r = requests.request("POST", url, headers=header, data=payload)
        r = json.loads(r.content)

        if "code" in r and r["code"] == 0:
            sheet_token = r["data"]["spreadsheet"]["spreadsheet_token"]
            self.set_pri(sheet_token)
            return r["data"]["spreadsheet"]["spreadsheet_token"]

        return None

    def create_sheets(self, sheets_title, sheet_token):
        tenant_access_token = self.tenant_access_token
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + tenant_access_token
        }

        data = json.dumps({
            "requests": [
                {
                    "addSheet": {
                        "properties": {
                            "title": sheets_title,
                            "index": 0
                        }
                    }
                }
            ]
        })
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/" + sheet_token + "/sheets_batch_update"

        r = requests.request("POST", url, headers=header, data=data)
        r = json.loads(r.content)
        if "code" in r and r["code"] == 0:
            return r["data"]["replies"][0]["addSheet"]["properties"]["sheetId"]
        return None

    def update_rows(self, sheet_token, data_list, sheet_range):
        # 获取tenant_access_token
        tenant_access_token = self.tenant_access_token
        # print(tenant_access_token)

        header = {
            "content-type": "application/json",
            "Authorization": "Bearer " + tenant_access_token
        }

        data_json = {
            "valueRange": {
                "range": sheet_range,
                "values": data_list
            }
        }

        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/" + sheet_token + "/values_prepend"
        r = requests.post(url=url, headers=header, json=data_json)
        return False

    def write_sheet(self, sheet_token, sheet_id, data_list):
        tenant_access_token = self.tenant_access_token

        header = {
            "content-type": "application/json",
            "Authorization": "Bearer " + tenant_access_token
        }

        data_len = len(data_list)
        begin = 0
        end = data_len
        pos = 1
        while begin < end:
            page_size = 4000 if end - begin > 4000 else end - begin
            sheet_range = sheet_id + "!A" + str(pos + begin) + ":AK" + str(begin + page_size)
            data = data_list[begin:(begin + page_size)]

            self.update_rows(sheet_token, data, sheet_range)

            begin += page_size

    def set_pri(self, token):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token
        }

        url = "https://open.feishu.cn/open-apis/drive/v1/permissions/" + token + "/public?type=sheet"
        payload = json.dumps({
            "comment_entity": "anyone_can_edit",
            "external_access": True,
            "invite_external": True,
            "link_share_entity": "tenant_editable",
            "security_entity": "anyone_can_edit",
            "share_entity": "anyone"
        })

        headers = {
            'Content-Type': 'application/json'
        }
        response = requests.request("PATCH", url, headers=header, data=payload)

    def get_folder(self, name):
        root_folder_token = "fldcnGmrPCur9cRUt8G3HyC7EIe"
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token
        }

        url = "https://open.feishu.cn/open-apis/drive/v1/files?folder_token=" + root_folder_token
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.text)
        if r["code"] != 0:
            return None

        folder = ""
        for file in r["data"]["files"]:
            if file["type"] == "folder" and file["name"] == name:
                folder = file["token"]
                break

        if folder == "":
            url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
            data_json = json.dumps({
                "folder_token": root_folder_token,
                "name": name
            })
            r = requests.request("POST", url, headers=header, data=data_json)
            r = json.loads(r.text)
            if r["code"] != 0:
                return None
            return r["data"]["token"]

        return folder


class sendMsg():
    def __init__(self):
        pass

    def send_feishu_group(self, data, url):
        # webhook
        url = url
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self, url, row):
        list_data = [
            [{
                "tag": "text",
                "text": "核查数据待下发数量： \n" + row
            },
                {
                    "tag": "text",
                    "text": f"\n推送完成时间：{current_time_str}"
                    # "href": url
                }
            ]
        ]
        data = {
            "msg_type": "post",
            "content": {
                "post": {
                    "zh_cn": {
                        "title": "核查数据推送完毕",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")

    def send_feishu_msg(self, file_token, row):
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/" + file_token
        jsonArr = self.gen_feishu_msg(url, row);

        # 飞书群webhook
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/0b0d200a-e530-408e-986a-e3b399dd0e99"
        # url = "https://open.feishu.cn/open-apis/bot/v2/hook/edf32445-99a3-428d-839d-d35210835323"  # 测试
        # url = "https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111" # 智能开货群
        url = "https://open.feishu.cn/open-apis/bot/v2/hook/33c7597c-db88-4a84-a202-e85e17e9f1ec"
        self.send_feishu_group(jsonArr, url)


def run(todayhh):
    input = inputData()
    # sheet = feishuSheet()
    msg = sendMsg()

    # #每次创建一个文件夹
    # sheet.create_folder(bizdate)

    # folder_token = sheet.get_folder("智能投放推荐"+bizdate)

    # sheet_token = sheet.create_sheet("智能投放推荐",folder_token)

    # sheets_id = sheet.create_sheets("智能投放推荐",sheet_token)
    if tag != '早截单':
        data_list_wl = input.get_wl_data_new(todayhh)
        data_list_wl = '\n'.join(
            [f"    {name}：{count}" for name, count in
             zip(data_list_wl['parent_category_name'], data_list_wl['count11'])])
    else:
        data_list_wl = input.get_wl_data_new_early(todayhh)
        data_list_wl = '\n'.join(
            [f"    {name}：{count}" for name, count in
             zip(data_list_wl['parent_category_name'], data_list_wl['count11'])])
    # if len(data_list_wl)>0:
    #     data_top = [["业务日期","门店编号","门店名称","时段","桌型","小时投放量","超过规范日期投放量","投放量差异"]]
    #     data = data_top + data_list_wl

    #     sheet.write_sheet(sheet_token,sheets_id,data)

    # time.sleep(5)

    # 发送飞书消息
    # msg.send_feishu_msg(sheet_token,str(len(data_list_wl)))
    sheet_token = '123'

    msg.send_feishu_msg(sheet_token, data_list_wl)


todayhh = args['todayhh']
hh = args['hh']
tag = '早截单'
if hh < '13':
    tag = '非早截单'
run(todayhh)
