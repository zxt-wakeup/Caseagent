'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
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
         project='alg_prd', #odps上的项目名称                                                                                       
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
    url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_batch_get?ranges="+sheet_id+"!A2:C200"
    r = requests.request("GET", url, headers=header)
    r = json.loads(r.content)
    return r 


tenant_access_token = get_access_token()
sheet_token = 'LhYRsxf0ZhYrivtAK2GcliWLnfc'
sheet_id = 'b2a233'
today = date.today().strftime("%Y%m%d")

r = reload(sheet_token,sheet_id)

#用于存仓结果
result = list()
if "code" in r and r["code"] == 0:
    prop = r["data"]["valueRanges"][0]["values"]
    sum_h = 0
    for item in prop:
        if 'None, None, None' in str(item):
            break
        result.append(item)

print(result)
print(today)
table = o.get_table('argo_2.src_algo_material_forecast_std_cv_data_df')
table.delete_partition('ds='+today, if_exists=True)  # 存在的时候才删除
o.write_table('argo_2.src_algo_material_forecast_std_cv_data_df', result, partition='ds='+today, create_partition=True)