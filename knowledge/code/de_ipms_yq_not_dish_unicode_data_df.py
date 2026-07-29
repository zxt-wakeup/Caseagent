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
import pandas as pd
from odps import options
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False



def fetch(sql):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='argo_2',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    # table = self.conf.get(section="input_table", option="history_recommend")
    # 获取取数表
    data = []
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    # get_df = data.values.tolist()
    return data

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

    def get_not_dish_unicode_data(self, bizdate):
        sql = """
            select order_id,dish_name,order_time
            from argo_2.dwd_ipms_dish_sales_df
            where ds=max_pt('argo_2.dwd_ipms_dish_sales_df')
            and to_date(order_time,'yyyy-mm-dd hh:mi:ss')>TO_DATE('{bizdate}','yyyymmdd')
            and (dish_unicode is null or dish_unicode='')
            and dish_name not in ('餐盒费','退单差额','配送费');
        """.format(bizdate=bizdate)
        print("sql:"+sql)
        return fetch(sql).values.tolist()

    def get_not_dish_unicode_num(self, bizdate):
        sql = """
            select count(1)
            from (
                select order_id,dish_name,order_time
                from argo_2.dwd_ipms_dish_sales_df
                where ds=max_pt('argo_2.dwd_ipms_dish_sales_df')
                and to_date(order_time,'yyyy-mm-dd hh:mi:ss')>TO_DATE('{bizdate}','yyyymmdd')
                and (dish_unicode is null or dish_unicode='')
                and dish_name not in ('餐盒费','退单差额','配送费')
            );
        """.format(bizdate=bizdate)
        print("sql:"+sql)
        return pd.DataFrame(fetch(sql))


class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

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

    def gen_feishu_msg(self, url,data_num,bizdate):
        list_data = [
            [{
                "tag": "text",
                "text": f"焰请无短编码菜品总数：{data_num}\n"
            },
            {
                "tag": "a",
                "text": "查看明细",
                "href": url
            }
            ]
        ]
        data = {
            "msg_type": "post",
            "content": {
                "post": {
                    "zh_cn": {
                        "title": f"{bizdate}焰请无短编码菜品",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")

    def send_feishu_msg(self,file_token,data_num,bizdate):
        url = f"https://haidilao.feishu.cn/sheets/{file_token}"
        # 发送飞书电子表格的地址
        jsonArr = self.gen_feishu_msg(url,data_num,bizdate);

        # 飞书群webhook
        # webhook_url="https://open.feishu.cn/open-apis/bot/v2/hook/0b0d200a-e530-408e-986a-e3b399dd0e99"
        # webhook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/f5046eeb-74e6-4c5b-a140-afa645ea607c"  # 测试
        webhook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/fe6985ef-4a58-458c-8cd8-91583d4a1f04"    #焰请无短编码菜品报警
        self.send_feishu_group(jsonArr, webhook_url)

def run(bizdate):
    input = inputData()
    msg = sendMsg()
    sheet = feishuSheet()
    
    data_list = input.get_not_dish_unicode_data(bizdate)
    count = input.get_not_dish_unicode_num(bizdate)
    data_num = count.values.tolist()[0][0]
    print("无短编码菜品个数："+str(data_num))
    if(data_num > 0):

        folder_token = sheet.get_folder(f"焰请无短编码菜品：{bizdate}")
        sheet_token = sheet.create_sheet("焰请无短编码菜品细表", folder_token)
        sheets_id = sheet.create_sheets("焰请无短编码菜品明细数据", sheet_token)

        data_top = [['订单id','菜品名称','订单时间']]
        data = data_top + data_list
        sheet.write_sheet(sheet_token, sheets_id, data)

        time.sleep(5)
        msg.send_feishu_msg(sheet_token, data_num,bizdate)
        # data_list = '\n'.join(
        #         [f"    order_id:{order_id}  dish_name:{dish_name}   order_time:{order_time}" for order_id, dish_name ,order_time in
        #         zip(data_list['order_id'], data_list['dish_name'], data_list['order_time'])])    
        # print("datalist:"+data_list)
        # msg.send_feishu_msg(data_list)

bizdate = args['bizdate']
run(bizdate)