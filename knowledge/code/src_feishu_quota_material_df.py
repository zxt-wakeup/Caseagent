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
    header_app = {"content-type": "application/json; charset=utf-8"}
    post_data_app = {"app_id": app_id,
                     "app_secret": app_secret}
    r_app = requests.post(url_app, post_data_app, header_app)
    global tenant_access_token
    tenant_access_token = r_app.json()['tenant_access_token']
    return tenant_access_token

def reload(sheet_token, sheet_id):
    header = {
        "Authorization": "Bearer " + tenant_access_token 
    }
    url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_batch_get?ranges="+sheet_id+"!C2:J30000"
    r = requests.request("GET", url, headers=header)
    r = json.loads(r.content)
    return r 

tenant_access_token = get_access_token()
sheet_token = 'VkWowRtUFiy3FOkr5WkccmSjnlh'
sheet_id = '2ac939'
today = date.today().strftime("%Y%m%d")

r = reload(sheet_token, sheet_id)

# 用于存储结果
result = list()
if "code" in r and r["code"] == 0:
    prop = r["data"]["valueRanges"][0]["values"]
    
    for item in prop:
        # 跳过完全空的行
        if len(item) == 0:
            continue
            
        # 提取需要的三列数据
        material_code = item[0] if len(item) > 0 else None
        material_name = item[1] if len(item) > 1 else None
        recommend_method = item[5] if len(item) > 5 else None
        
        # 只有当三列都不全为空时才添加
        if not (material_code is None and material_name is None):
            result.append([material_code, material_name, recommend_method])

print(f"共读取到 {len(result)} 行数据")
print(result)

table = o.get_table('argo_2.src_algo_quota_material_df')
table.delete_partition('ds='+today, if_exists=True)  # 存在的时候才删除
o.write_table('argo_2.src_algo_quota_material_df', result, partition='ds='+today, create_partition=True)