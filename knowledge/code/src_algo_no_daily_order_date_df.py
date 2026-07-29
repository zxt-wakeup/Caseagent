import os
import importlib,sys
importlib.reload(sys)
from odps import ODPS
from odps import options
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
from datetime import date, timedelta
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

#链接odps                         
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
         project='uat', #odps上的项目名称                                                                                       
         endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口 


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


def reload(sheet_token,sheet_id):
    header = {
        "Authorization": "Bearer " + tenant_access_token 
    }
    url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_batch_get?ranges="+sheet_id+"!A2:D6000"
    r = requests.request("GET", url, headers=header)
    r = json.loads(r.content)
    return r 


tenant_access_token = get_access_token()
sheet_token = 'IhGxs9G2mh7bCqt9g8scrLJenGf'
sheet_id = 'a5f679'
today = date.today().strftime("%Y%m%d")

r = reload(sheet_token,sheet_id)

#用于存仓结果
result = list()
if "code" in r and r["code"] == 0:
    prop = r["data"]["valueRanges"][0]["values"]
    sum_h = 0
    for item in prop:
        if 'None, None' in str(item):
            break
        result.append(item)

print(result)

table = o.get_table('alg_prd.src_algo_no_daily_order_date_df')
table.delete_partition('ds='+today, if_exists=True)  # 存在的时候才删除
o.write_table('alg_prd.src_algo_no_daily_order_date_df', result, partition='ds='+today, create_partition=True)

#黑名单
sheet_id = 'p7vtU0'

r = reload(sheet_token,sheet_id)

#用于存仓结果
result = list()
if "code" in r and r["code"] == 0:
    prop = r["data"]["valueRanges"][0]["values"]
    sum_h = 0
    for item in prop:
        if 'None, None' in str(item):
            break
        result.append(item)

print(result)

table = o.get_table('alg_prd.src_algo_no_daily_order_date_black_df')
table.delete_partition('ds='+today, if_exists=True)  # 存在的时候才删除
o.write_table(table, result, partition='ds='+today, create_partition=True)










# def create_sheet(sheet_title,folder_token):
#     header = {
#         "content-type": "application/json; charset=utf-8",
#         "Authorization": "Bearer " + tenant_access_token 
#     }
    
#     payload = json.dumps({
#         "title": sheet_title,
#         "folder_token": folder_token
#     })
#     url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets"
    
#     r = requests.request("POST",url, headers=header, data=payload)
#     print(r.text)
#     r = json.loads(r.content)
    
#     if "code" in r and r["code"] == 0:
#         sheet_token = r["data"]["spreadsheet"]["spreadsheet_token"]
#         return r["data"]["spreadsheet"]["spreadsheet_token"]
      
#     return None

# def set_pri(token):
#     header = {
#         "Authorization": "Bearer " + tenant_access_token 
#     }


#     url = "https://open.feishu.cn/open-apis/drive/v1/permissions/"+token+"/public?type=sheet"
#     payload = json.dumps({
#     "comment_entity": "anyone_can_edit",
#     "external_access": True,
#     "invite_external": True,
#     "link_share_entity": "tenant_editable",
#     "security_entity": "anyone_can_edit",
#     "share_entity": "anyone"
#     })
#     headers = {
#       'Content-Type': 'application/json'
#     }
#     response = requests.request("PATCH", url, headers=header, data=payload)
#     print(response.text)

# def create_folder(tenant_access_token):
#     header = {
#         "Authorization": "Bearer " + tenant_access_token 
#     }


#     url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
#     data_json = json.dumps({
#         "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe" ,
#         "name": "果蔬短保策略黑名单"
#     })

#     r = requests.request("POST", url, headers=header, data=data_json)
#     print(r.content)

# def get_access_token():
#     app_id = "cli_a3cb85acb1fc900d"
#     app_secret = "r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP"
#     url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
#     # 请求Header（字典形式储存）
#     header_app = {"content-type": "application/json; charset=utf-8"}
#     # 请求Body（字典形式储存）
#     post_data_app = {"app_id": app_id,
#                      "app_secret": app_secret}
#     # 发送POST请求
#     r_app = requests.post(url_app, post_data_app, header_app)
#     # 获取tenant_access_token
#     global tenant_access_token
#     tenant_access_token = r_app.json()['tenant_access_token']
#     #print(tenant_access_token)
#     return tenant_access_token

# def get_folder(name):
#     root_folder_token = "fldcnGmrPCur9cRUt8G3HyC7EIe"
#     header = {
#         "Authorization": "Bearer " + tenant_access_token 
#     }

#     url = "https://open.feishu.cn/open-apis/drive/v1/files?folder_token=" + root_folder_token
#     r = requests.request("GET", url, headers=header)
#     r = json.loads(r.text)
#     if r["code"] != 0:
#         return None

#     folder = ""
#     for file in r["data"]["files"]:
#         if file["type"] == "folder" and file["name"] == name:
#             folder = file["token"]
#             break

#     if folder == "":
#         url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
#         data_json = json.dumps({
#             "folder_token": root_folder_token ,
#             "name": name
#         })
#         r = requests.request("POST", url, headers=header, data=data_json)
#         r = json.loads(r.text)
#         if r["code"] != 0:
#             return None
#         return r["data"]["token"]

#     return folder

# tenant_access_token=get_access_token()
# create_folder(tenant_access_token)
# folder_token = get_folder("非日配门店不可开货日配置")
# sheet_token = create_sheet("非日配门店不可开货日配置",folder_token)
# set_pri(sheet_token)
# print(sheet_token)