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

ds = args["today"]
hour = args["hh"]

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

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()
        self.root_folder_token = "fldcnGmrPCur9cRUt8G3HyC7EIe"
    def create_excel(self):
        tenant_access_token = self.tenant_access_token
        #print(tenant_access_token)
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + tenant_access_token
        }
        data = json.dumps({
           "title":"测试表格2",
           "folder_token":"fldcnFTkd48CIMJHJH5HKTktRqe"
        })

        urlx = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets"
        r = requests.request("POST",urlx, headers=header, data=data)
        print(r.text)

    def get_folder(self,name):
        root_folder_token = self.root_folder_token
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


    
    def create_folder(self):
        root_folder_token = self.root_folder_token
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnFTkd48CIMJHJH5HKTktRqe" ,
            "name": "data"
        })
    
        r = requests.request("POST", url, headers=header, data=data_json)
        print(r.content)
    
    def get_file_info(self):
        root_folder_token = self.root_folder_token
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/metas/batch_query"
        data_json = json.dumps({
            "request_docs": [
            {
            "doc_token": "shtcnA1aaHf9Utb0B6WxS5VA09g",
            "doc_type": "sheet"
            }
        ],
        "with_url": True
        })
    
        r = requests.request("POST", url, headers=header, data=data_json)
        print(r.content)
    

    def set_pri(self,token):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/permissions/"+token+"/public?type=sheet"
        payload = json.dumps({
        "comment_entity": "anyone_can_view",
        "external_access": True,
        "invite_external": True,
        "link_share_entity": "tenant_readable",
        "security_entity": "anyone_can_view",
        "share_entity": "anyone"
        })

        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("PATCH", url, headers=header, data=payload)
        print(response.text)
    
    def get_file(self,folder,file_name):
        tenant_access_token = self.tenant_access_token
        #print(tenant_access_token)
        header = {
        "content-type": "application/json; charset=utf-8",
        "Authorization": "Bearer " + tenant_access_token
        }
        data = json.dumps({
       "title":file_name,
       "folder_token": folder
        })

        urlx = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets"
        r = requests.request("POST",urlx, headers=header, data=data)
        r = json.loads(r.text)
        if r["code"] != 0:
            return None
    
        return r["data"]["spreadsheet"]["spreadsheet_token"]
    

    def write_feishu_spreadsheet(self,urlx,data_list,sheet_range,method):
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
        if method == 'post':
            requests.post(url=urlx, headers=header, json=data_json)
        elif method == 'put':
            requests.put(url=urlx, headers=header, json=data_json)
    
    def get_sheet_id(self,sheet_token):
        tenant_access_token = self.tenant_access_token
        header = {
        "Authorization": "Bearer " + tenant_access_token
        }
        urlx = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+sheet_token+"/sheets/query" 
        r = requests.get(url=urlx, headers=header)
        r = json.loads(r.text)
        if r["code"] != 0:
            return None
        
        if len(r["data"]["sheets"]) > 0:
            return r["data"]["sheets"][0]["sheet_id"]
        
    def copy_spreadsheet(self,sheet_token,dst,file_name):
        tenant_access_token = self.tenant_access_token
        #print(tenant_access_token)
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        
    
        data_json = {
            "name": file_name,
            "type": "sheet",
            "folder_token": dst
        }
        url = "https://open.feishu.cn/open-apis/drive/v1/files/"+sheet_token+"/copy"
        r = requests.post(url=url, headers=header, json=data_json)
        r = json.loads(r.content)
        if "code" in r and r["code"] == 0:
            return r["data"]["file"]["token"]
        return None
        
        
    def gen_feishu_spreadsheet(self,sheet_token,data_list):
        tenant_access_token = self.tenant_access_token
        sheet_id = self.get_sheet_id(sheet_token)

        # 写入数据(追加数据)
        col_begin = 'A'
        col_end = 'C'
        sheet_range = sheet_id+"!"+col_begin+":"+col_end

        # 单次写入5000条数据，将数据进行切分
        page_num = int(len(data_list)/4000+1)
        max_num = len(data_list)
        print(max_num)
        print(page_num)
        for j in range(1,page_num+1):
            if j==1 :
                urlx = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values"
                method = 'put'
            else :
                urlx = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_append"
                method = 'post' 
            data = data_list[4000*(j-1):4000*j]
            print(len(data),j,type(data))
            self.write_feishu_spreadsheet(urlx,data,sheet_range,method)



    
    
def run(ds,hour):
    #获取监控数据
    month = ds[:6]
    import datetime
    #获取当月文件夹
    sheet = feishuSheet()
    src_file_token = "shtcnXEVdem8baSdKdtygvJPxXt"
    cur_time =  datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%s")
    
    folder = sheet.get_folder(month)
    if folder is None:
        return
    print(folder)
    new_sheet = sheet.copy_spreadsheet(src_file_token,folder,"黑产业务汇总表."+ds+"."+hour)
    if folder is None:
        return
    sheet.set_pri(new_sheet)
    print(new_sheet)
    
    rslt = [[new_sheet,folder,cur_time,src_file_token,"海底捞算法飞书应用",hour]]
    table = o.get_table('alg_prd.dwd_anticheat_feishusheet_backup')
    pt='ds='+ds+',file="operator_feishusheet"'
    
    #预测结果写到目标表
    o.write_table('alg_prd.dwd_anticheat_feishusheet_backup', rslt, partition=pt, create_partition=True)
    


run(ds,hour)
    
    