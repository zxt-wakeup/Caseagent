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
    #print(tenant_access_token)
    return tenant_access_token

class inputData():
    def __init__(self):
        pass
									
    def get_wl_data_new(self,today):
        sql = """
        WITH tb AS ( --整份名称和销量切换成半份
                SELECT store_code
                    ,store_name
                    ,dish_type_parent_name
                    ,dish_type_children_name              
                    ,dish_code
                    ,dish_unicode
                    ,dish_name
                    ,IF(standard_name = '整份','半份',standard_name) AS standard_name
                    ,data_time
                    ,IF(standard_name = '整份',qty*2,qty) AS qty
                    FROM alg_prd.ads_dish_night_plan_di
                    WHERE ds = REPLACE(SUBSTR(GETDATE(),1,10),'-','')
                        AND store_code = '100704'
                        AND standard_name = '整份'
        )
        SELECT a.store_code
            ,a.store_name
            ,a.dish_type_parent_name
            ,a.dish_type_children_name              
            ,a.dish_code
            ,a.dish_unicode
            ,a.dish_name
            ,a.standard_name
            ,a.data_time
            ,IF(NVL(a.qty,0) + NVL(tb.qty,0) > 0 AND NVL(a.qty,0) + NVL(tb.qty,0) < 1,1,ROUND(NVL(a.qty,0) + NVL(tb.qty,0),0)) AS qty
            FROM alg_prd.ads_dish_night_plan_di AS a
            LEFT JOIN tb
                    ON a.store_code = tb.store_code
                    AND a.dish_code = tb.dish_code
                    AND a.standard_name = tb.standard_name
            WHERE a.ds = {today}
                AND a.standard_name <> '整份'
                AND a.store_code = '100704'
                AND a.dish_code IN ('10010337','10020031'
                                ,'10030155','90000100','90000578'
                                ,'70000277','70002338','90003698','10020051','10020053'
                                ,'10020560','10030312','70000950','90003966','90003728'
                                ,'90003543','09010311','09020448','09060089','09040069','09060100')
                ORDER BY 
            a.dish_type_parent_name
            ,a.dish_type_children_name              
            ,a.dish_code
            ,a.dish_unicode
        """.format(today = today)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list


class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,today):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe" ,
            "name": "夜班备菜计划"+today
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
            return r["data"]["spreadsheet"]["spreadsheet_token"]
          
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
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/sheets_batch_update"
        
        r = requests.request("POST",url, headers=header, data=data)
        r = json.loads(r.content)
        if "code" in r and r["code"] == 0:
            return r["data"]["replies"][0]["addSheet"]["properties"]["sheetId"]
        return None

    def update_rows(self,sheet_token,data_list,sheet_range):
        # 获取tenant_access_token
        tenant_access_token = self.tenant_access_token
        #print(tenant_access_token)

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
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_prepend"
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
            sheet_range = sheet_id+"!A"+str(pos + begin)+":AK"+str(begin + page_size )
            data = data_list[begin:(begin+page_size)]
            
            self.update_rows(sheet_token,data,sheet_range)

            begin += page_size

    def set_pri(self,token):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/permissions/"+token+"/public?type=sheet"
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

    def get_folder(self,name):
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
                "folder_token": root_folder_token ,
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

    def send_feishu_group(self,data,url,todayhs):
        # webhook
        url = url
        todayhs = todayhs
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self,url, row,todayhs):

        list_data=[
            [{
                "tag": "text",
                                "text": "菜品规格数量："+row
                            },
                            {
                                "tag": "a",
                                "text": "请查看",
                                "href": url
                            },
                            {
                                "tag": "at",
                                "user_id": "963d6454"
                            },
                            {
                                "tag": "at",
                                "user_id": "7fd4aa9b"
                            }
                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": todayhs + "夜班备菜计划",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,file_token,row,todayhs):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(url,row,todayhs);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/c5ec746d-69de-4970-83df-8ca157964163"
        #url="https://open.feishu.cn/open-apis/bot/v2/hook/9e9a8dee-6e25-44b1-89b7-d34e3c5bbdd9" #测试
        self.send_feishu_group(jsonArr,url,todayhs)





def run(today,todayhs):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    #每次创建一个文件夹
    sheet.create_folder(today)

    folder_token = sheet.get_folder("夜班备菜计划"+today)

    sheet_token = sheet.create_sheet("夜班备菜计划",folder_token)
																									
    sheets_id = sheet.create_sheets("夜班备菜计划",sheet_token)

    data_list_wl = input.get_wl_data_new(today)    

    if len(data_list_wl)>0:
        data_top = [["门店编码","门店名称","菜品一级名称","菜品二级名称","菜品编码","菜品短编码","菜品名称","规格名称","推荐日期","备菜推荐"]]
        data = data_top + data_list_wl

        sheet.write_sheet(sheet_token,sheets_id,data)

    time.sleep(5)

    # 发送飞书消息
    msg.send_feishu_msg(sheet_token,str(len(data_list_wl)),todayhs)


today = args['today']
todayhs = args['todayhs']


run(today,todayhs)