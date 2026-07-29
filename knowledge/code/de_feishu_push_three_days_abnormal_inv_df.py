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
									
    def get_wl_data_new(self,today,today_3):
        sql = """
            SELECT 
            pos_store_id,
            shop_name,
            material_code,
            material_name
            FROM argo_2.ads_scm_recent_change_tag_df
            WHERE ds >={today_3}
            and change_tag = '最近一次盘点异常'
            GROUP BY pos_store_id, shop_name, material_code, material_name
            HAVING COUNT(DISTINCT ds) = 3; 
        """.format(today_3=today_3)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list

    def get_wl_data_new1(self,today,today_3):
        sql = """
        select count(1) from (
            SELECT 
            pos_store_id,
            shop_name,
            material_code,
            material_name
            FROM argo_2.ads_scm_recent_change_tag_df
            WHERE ds >={today_3}
            and change_tag = '最近一次盘点异常'
            GROUP BY pos_store_id, shop_name, material_code, material_name
            HAVING COUNT(DISTINCT ds) = 3
            ); 
        """.format(today_3=today_3)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        return data.values.tolist()[0][0] if not data.empty else 0
    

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

    def gen_feishu_msg(self, url, count1,today):
        content = [[
            {
                "tag": "text",
                "text": f"连续三天盘点异常店物料：{count1}\n"
            },
            {
                "tag": "a",
                "text": "查看明细",
                "href": url
            },
            {
                "tag": "at",
                "user_id": "11969269"
            },
            {
                "tag": "at",
                "user_id": "42685a1c"
            }
        ]]
        data = {
            "msg_type": "post",
            "content": {
                "post": {
                    "zh_cn": {
                        "title": f"{today} 最近三日盘点连续异常数据",
                        "content": content
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self, file_token,count1,today):
        url = f"https://haidilao.feishu.cn/sheets/{file_token}"
        json_data = self.gen_feishu_msg(url,count1,today)
        webhook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/2281be84-9e18-4a67-a878-c75f65699772"
        #webhook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/33c7597c-db88-4a84-a202-e85e17e9f1ec"
        self.send_feishu_group(json_data, webhook_url)

def run(today,today_3):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    # 获取数据
    data_list_wl = input.get_wl_data_new(today,today_3)
    count1 = input.get_wl_data_new1(today,today_3)
    # 创建目录和表格
    folder_token = sheet.get_folder(f"智能开货店物料连续三天盘点异常报警：{today}")
    sheet_token = sheet.create_sheet("连续三天盘点异常明细表", folder_token)
    sheets_id = sheet.create_sheets("明细数据", sheet_token)

    # 写入数据
    if len(data_list_wl) > 0:
        data_top = [['门店id','门店名称','物料编码','物料名称']]
        data = data_top + data_list_wl
        sheet.write_sheet(sheet_token, sheets_id, data)

    time.sleep(5)
    msg.send_feishu_msg(sheet_token,count1,today)

# 参数示例（实际应从外部传入）

today = args['today']
today_3 = args['today_3']


run(today,today_3)