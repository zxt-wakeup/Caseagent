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
    r_app = requests.post(url_app, post_data_app, header_app)
    global tenant_access_token
    tenant_access_token = r_app.json()['tenant_access_token']
    return tenant_access_token

class inputData():
    def __init__(self):
        pass
									
    def get_wl_data_new(self,nextmonth):
        sql = """

                select 
                    shop_id,
                    shop_name,
                    material_code,
                    material_name,
                    quota_use,
                    material_use,
                    quota_total
                from argo_2.ads_argo_material_quota_mi
                where ms = {nextmonth}
        """.format(nextmonth=nextmonth)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list
    
    def get_wl_data_new1(self,today):
        sql = """
            select 
                shop_id,
                shop_name,
                total_fee,
                used_fee,
                remaining_fee,
                fee_usage_rate
            from argo_2.ads_argo_store_quota_df
            where ds = {today}
        """.format(today=today)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        # 返回所有数据行，而不是第一条
        return data.values.tolist() if not data.empty else []

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,today):
        tenant_access_token = self.tenant_access_token
        header = {"Authorization": "Bearer " + tenant_access_token}
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe",
            "name": "预测列表"+today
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

    def create_sheets(self,sheets_title,sheet_token, index=0):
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
                  "index": index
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

    def write_sheet(self,sheet_token,sheet_id,data_list):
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
            sheet_range = f"{sheet_id}!A{pos + begin}:AK{begin + page_size}"
            data = data_list[begin:(begin+page_size)]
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

    def gen_feishu_msg(self, url, data_count, store_count, nextmonth,month):
        content = [[
            {
                "tag": "text",
                "text": f"物料配额明细数据: {data_count}条\n"
            },
            {
                "tag": "text",
                "text": f"门店费用使用情况: {store_count}条\n\n"
            },
            {
                "tag": "a",
                "text": "查看完整数据",
                "href": url
            },
            {
                "tag": "at",
                "user_id": "f5g7147d"
            },
            {
                "tag": "at",
                "user_id": "f62c2ba3"
            },
            {
                "tag": "at",
                "user_id": "fd8c2d3f"
            },
            {
                "tag": "at",
                "user_id": "a9965gdg"
            }
        ]]
        
        data = {
            "msg_type": "post",
            "content": {
                "post": {
                    "zh_cn": {
                        "title": f"{month} 门店物料配额月度费用",
                        "content": content
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self, file_token, data_count, store_count, nextmonth,month):
        url = f"https://haidilao.feishu.cn/sheets/{file_token}"
        json_data = self.gen_feishu_msg(url, data_count, store_count, nextmonth,month)
        webhook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/2bd0c0a4-586b-4d88-9ce3-043416d746cf"
        #webhook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/c2403d9e-fe89-412a-8c59-63fc00ef1e40"
        self.send_feishu_group(json_data, webhook_url)

def run(today,nextmonth,month):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    # 获取数据
    data_list_wl = input.get_wl_data_new(nextmonth)
    store_quota_data = input.get_wl_data_new1(today)  # 获取门店配额数据
    
    # 创建目录和表格
    folder_token = sheet.get_folder(f"门店物料配额月度费用和日度使用明细：{nextmonth}")
    sheet_token = sheet.create_sheet("门店物料配额月度费用明细表", folder_token)
    
    # 创建第一个工作表：物料配额明细
    sheets_id1 = sheet.create_sheets("物料月度配额明细", sheet_token, 0)
    # 创建第二个工作表：门店总配额
    sheets_id2 = sheet.create_sheets("门店费用使用情况", sheet_token, 1)

    # 写入物料配额明细数据
    if len(data_list_wl) > 0:
        data_top = [['门店id','门店名称','物料编码','物料名称','门店配额金额','物料配额金额','物料配额总量']]
        data = data_top + data_list_wl
        sheet.write_sheet(sheet_token, sheets_id1, data)

    # 写入门店总配额数据
    if len(store_quota_data) > 0:
        store_top = [['门店id','门店名称','月度总费用','已使用费用','剩余费用','费用使用率']]
        store_data = store_top + store_quota_data
        sheet.write_sheet(sheet_token, sheets_id2, store_data)

    time.sleep(5)
    # 发送消息，只提供查看链接
    msg.send_feishu_msg(sheet_token, len(data_list_wl), len(store_quota_data), nextmonth, month)

# 参数示例（实际应从外部传入）
today = args['today']
todayhh = args['todayhh']
nextmonth = args['nextmonth']
month = args['month']

run(today,nextmonth,month)