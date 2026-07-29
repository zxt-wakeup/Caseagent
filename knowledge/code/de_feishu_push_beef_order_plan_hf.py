import os
import importlib,sys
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
import pandas
import math
import numpy as np
from odps import options
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False


def get_access_token():
    app_id = "cli_a3cb85acb1fc900d"
    app_secret = "r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP"
    url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
    header_app = {"content-type": "application/json; charset=utf-8"}
    post_data_app = {"app_id": app_id,
                     "app_secret": app_secret}
    r_app = requests.post(url_app, json=post_data_app, headers=header_app)
    global tenant_access_token
    tenant_access_token = r_app.json()['tenant_access_token']
    return tenant_access_token

class inputData():
    def __init__(self):
        pass
                                    
    def get_wl_data_new(self, today, tomorrow, yesterday):
        sql = """
            WITH peak_check AS (
                SELECT
                    pos_store_id,
                    COALESCE(CAST(NULLIF(high_avg_order, '\\\\N') AS DOUBLE), 0) AS high_avg_order,
                    COALESCE(CAST(NULLIF(low_avg_order, '\\\\N') AS DOUBLE), 0) AS low_avg_order,
                    COALESCE(CAST(NULLIF(high_avg_sales, '\\\\N') AS DOUBLE), 0) AS high_avg_sales,
                    COALESCE(CAST(NULLIF(low_avg_sales, '\\\\N') AS DOUBLE), 0) AS low_avg_sales,
                    COALESCE(CAST(NULLIF(high_avg_dis_quantity, '\\\\N') AS DOUBLE), 0) AS high_avg_dis_quantity,
                    COALESCE(CAST(NULLIF(low_avg_dis_quantity, '\\\\N') AS DOUBLE), 0) AS low_avg_dis_quantity,
                    COALESCE(CAST(NULLIF(high_avg_dis_money, '\\\\N') AS DOUBLE), 0) AS high_avg_dis_money,
                    COALESCE(CAST(NULLIF(low_avg_dis_money, '\\\\N') AS DOUBLE), 0) AS low_avg_dis_money,
                    COALESCE(CAST(NULLIF(yesterday_order, '\\\\N') AS DOUBLE), 0) AS yesterday_order,
                    COALESCE(CAST(NULLIF(yesterday_sales, '\\\\N') AS DOUBLE), 0) AS yesterday_sales,
                    COALESCE(CAST(NULLIF(yesterday_dis_quantity, '\\\\N') AS DOUBLE), 0) AS yesterday_dis_quantity,
                    COALESCE(CAST(NULLIF(yesterday_real_table, '\\\\N') AS DOUBLE), 0) AS yesterday_real_table,
                    COALESCE(CAST(NULLIF(forecast_qty, '\\\\N') AS DOUBLE), 0) AS forecast_qty
                FROM argo_2.ads_argo_cut_beef_check_field_df
                WHERE ds = '{today}'
            )

            SELECT
                a.store_name,
                a.biz_date,
                a.scheme_name,
                a.peak_day_type,
                a.total_corr_cap_kg,
                a.qty_1_kg,
                a.qty_2_kg,
                a.part_corr_constrained_kg,
                a.part_corr_constrained_kg_1,
                a.part_corr_constrained_kg_2,
                a.etl_time,
                a.material_base_unit_code,
                a.pos_store_id,

                COALESCE(b.high_avg_order, 0) AS high_avg_order,
                COALESCE(b.low_avg_order, 0) AS low_avg_order,
                COALESCE(b.high_avg_sales, 0) AS high_avg_sales,
                COALESCE(b.low_avg_sales, 0) AS low_avg_sales,
                COALESCE(b.high_avg_dis_quantity, 0) AS high_avg_dis_quantity,
                COALESCE(b.low_avg_dis_quantity, 0) AS low_avg_dis_quantity,
                COALESCE(b.high_avg_dis_money, 0) AS high_avg_dis_money,
                COALESCE(b.low_avg_dis_money, 0) AS low_avg_dis_money,
                COALESCE(b.yesterday_order, 0) AS yesterday_order,
                COALESCE(b.yesterday_sales, 0) AS yesterday_sales,
                COALESCE(b.yesterday_dis_quantity, 0) AS yesterday_dis_quantity,
                COALESCE(b.yesterday_real_table, 0) AS yesterday_real_table,
                COALESCE(b.forecast_qty, 0) AS forecast_qty

            FROM argo_2.ads_beef_order_plan_di a
            LEFT JOIN peak_check b
                ON a.pos_store_id = b.pos_store_id
            WHERE a.biz_date = '{tomorrow}'
            AND a.ds = '{yesterday}'
            ORDER BY a.store_name, a.scheme_name
        """.format(today=today, tomorrow=tomorrow, yesterday=yesterday)

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()

        if not data.empty:
            data["biz_date"] = data["biz_date"].astype(str)
            data["etl_time"] = data["etl_time"].astype(str)

        data_list = data.values.tolist()
        return data_list

    def get_wl_data_new1(self, today, tomorrow, yesterday):
        sql = """
            SELECT
            store_name,
            biz_date,
            scheme_name,
            peak_day_type,
            total_corr_cap_kg,
            qty_1_kg,
            qty_2_kg,
            part_corr_constrained_kg,
            part_corr_constrained_kg_1,
            part_corr_constrained_kg_2,
            etl_time,
            material_base_unit_code,
            pos_store_id
            FROM argo_2.ads_beef_order_plan_di
            WHERE biz_date = '{tomorrow}'
            AND ds = '{yesterday}'
            ORDER BY store_name, scheme_name
        """.format(today=today, tomorrow=tomorrow, yesterday=yesterday)

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        
        return data["store_name"].nunique() if not data.empty else 0

    def get_wl_data_new2(self, today, tomorrow, yesterday):
        sql = """
            SELECT
            store_name,
            biz_date,
            scheme_name,
            peak_day_type,
            total_corr_cap_kg,
            qty_1_kg,
            qty_2_kg,
            part_corr_constrained_kg,
            part_corr_constrained_kg_1,
            part_corr_constrained_kg_2,
            etl_time,
            material_base_unit_code,
            pos_store_id
            FROM argo_2.ads_beef_order_plan_di
            WHERE biz_date = '{tomorrow}'
            AND ds = '{yesterday}'
            ORDER BY store_name, scheme_name
        """.format(today=today, tomorrow=tomorrow, yesterday=yesterday)

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        
        return str(data["etl_time"].iloc[0]) if not data.empty else "-"
    

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,today):
        tenant_access_token = self.tenant_access_token
        header = {"Authorization": "Bearer " + tenant_access_token}
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe",
            "name": "鲜切肉智能订货预测明细："+today
        })
    
        r = requests.request("POST", url, headers=header, data=data_json)

    def create_sheet(self,sheet_title,folder_token):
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
        
        r = requests.request("POST",url, headers=header, data=payload)
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            sheet_token = r["data"]["spreadsheet"]["spreadsheet_token"]
            self.set_pri(sheet_token)
            return sheet_token
        return None

    def create_sheets(self,sheets_title,sheet_token):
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
        url = f"https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/{sheet_token}/sheets_batch_update"
        
        r = requests.request("POST",url, headers=header, data=data)
        r = json.loads(r.content)
        if "code" in r and r["code"] == 0:
            return r["data"]["replies"][0]["addSheet"]["properties"]["sheetId"]
        return None

    def update_rows(self,sheet_token,data_list,sheet_range):
        tenant_access_token = self.tenant_access_token
        header = {
            "content-type": "application/json",
            "Authorization": "Bearer " + tenant_access_token
        }

        data_json = {"valueRange": {"range": sheet_range, "values": data_list}}
        url = f"https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/{sheet_token}/values_prepend"
        r = requests.post(url=url, headers=header, json=data_json) 
        return False

    def num_to_col(self, n):
        result = ""
        while n > 0:
            n, remainder = divmod(n - 1, 26)
            result = chr(65 + remainder) + result
        return result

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

        col_len = len(data_list[0]) if data_list else 0
        end_col = self.num_to_col(col_len)

        while begin < end:
            page_size = 4000 if end - begin > 4000 else end - begin
            sheet_range = f"{sheet_id}!A{pos + begin}:{end_col}{pos + begin + page_size - 1}"
            data = data_list[begin:(begin + page_size)]
            self.update_rows(sheet_token, data, sheet_range)
            begin += page_size

    def set_pri(self,token):
        tenant_access_token = self.tenant_access_token
        header = {"Authorization": "Bearer " + tenant_access_token}
        url = f"https://open.feishu.cn/open-apis/drive/v1/permissions/{token}/public?type=sheet"
        payload = json.dumps({
            "comment_entity": "anyone_can_edit",
            "external_access": True,
            "invite_external": True,
            "link_share_entity": "tenant_editable",
            "security_entity": "anyone_can_edit",
            "share_entity": "anyone"
        })
        requests.request("PATCH", url, headers=header, data=payload)

    def get_folder(self,name):
        root_folder_token = "fldcnGmrPCur9cRUt8G3HyC7EIe"
        tenant_access_token = self.tenant_access_token
        header = {"Authorization": "Bearer " + tenant_access_token}
    
        url = f"https://open.feishu.cn/open-apis/drive/v1/files?folder_token={root_folder_token}"
        r = requests.request("GET", url, headers=header).json()
        if r["code"] != 0: return None
    
        for file in r["data"]["files"]:
            if file["type"] == "folder" and file["name"] == name:
                return file["token"]
    
        # Create new folder if not exist
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": root_folder_token,
            "name": name
        })
        r = requests.request("POST", url, headers=header, data=data_json).json()
        return r["data"]["token"] if r["code"] == 0 else None

class sendMsg():
    def __init__(self):
        pass

    def send_feishu_group(self,data,url):
        header = {"Content-type": "application/json; charset=utf-8"}
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self, url, store_count, etl_time, today, tomorrow):
        content = [[
            {
                "tag": "text",
                "text": (
                    f"预测日期：{tomorrow}\n"
                    f"数据时间：{etl_time}\n"
                    f"推送日期：{today}\n"
                    f"门店数：{store_count}\n"
                )
            },
            {
                "tag": "a",
                "text": "查看明细",
                "href": url
            },
            {
                "tag": "at",
                "user_id": "b4f13c2g"
            }

        ]]
        data = {
            "msg_type": "post",
            "content": {
                "post": {
                    "zh_cn": {
                        "title": f"{tomorrow} 鲜切肉智能订货预测明细",
                        "content": content
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self, file_token, store_count, etl_time, today, tomorrow):
        url = f"https://haidilao.feishu.cn/sheets/{file_token}"
        json_data = self.gen_feishu_msg(url, store_count, etl_time, today, tomorrow)

        # webhook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/bed6e2b6-2b5e-4bc3-9afb-eeec46c76f04"
        webhook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/9615cf97-ac0c-4269-8cbd-39eea0b4b022"
        self.send_feishu_group(json_data, webhook_url)

def clean_nan_inf(obj):
    """递归清理 NaN 和 Infinity，将其转换为 0"""
    if isinstance(obj, (float, np.floating)):
        if math.isnan(float(obj)) or math.isinf(float(obj)):
            return 0
        return obj.item() if isinstance(obj, np.floating) else obj
    elif isinstance(obj, list):
        return [clean_nan_inf(item) for item in obj]
    elif isinstance(obj, dict):
        return {k: clean_nan_inf(v) for k, v in obj.items()}
    else:
        return obj

def run(today, tomorrow, yesterday):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    # 获取数据
    data_list_wl = input.get_wl_data_new(today, tomorrow, yesterday)
    data_list_wl = clean_nan_inf(data_list_wl)
    store_count = input.get_wl_data_new1(today, tomorrow, yesterday)
    etl_time = input.get_wl_data_new2(today, tomorrow, yesterday)

    # 创建目录和表格
    folder_token = sheet.get_folder(f"鲜切肉智能订货预测明细：{today}")
    sheet_token = sheet.create_sheet(f"{tomorrow} 鲜切肉智能订货预测明细表", folder_token)
    sheets_id = sheet.create_sheets("明细数据", sheet_token)

    # 写入数据
    if len(data_list_wl) > 0:
        data_top = [[
            '门店名称',
            '预测日期',
            '方案名称',
            '峰谷类型',
            '鲜切肉总量kg',
            '一配量kg',
            '二配量kg',
            '全天部位分布kg',
            '一配部位分布kg',
            '二配部位分布kg',
            '数据时间',
            '物料基本单位',
            '门店id',
            '高峰日均实际订货量',
            '低峰日均实际订货量',
            '高峰日均实际销量',
            '低峰日均实际销量',
            '高峰日均促销数量',
            '低峰日均促销数量',
            '高峰日均动促优惠金额',
            '低峰日均动促优惠金额',
            '昨日实际订货量',
            '昨日实际销量',
            '昨日动促数量',
            '昨日营业桌数',
            '明日预测桌数'
        ]]
        data = data_top + data_list_wl
        sheet.write_sheet(sheet_token, sheets_id, data)

    time.sleep(5)
    msg.send_feishu_msg(sheet_token, store_count, etl_time, today, tomorrow)

# 参数示例（实际应从外部传入）

today = args['today']
tomorrow = args['tomorrow']
yesterday = args['yesterday']

run(today, tomorrow, yesterday)