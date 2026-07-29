
##@resource_reference{"geo.conf"}
##@resource_reference{"fs_token.conf"}
from odps import ODPS
import math
import configparser
import requests
import os
import importlib,sys
from datetime import date, timedelta
importlib.reload(sys)
import time
import hashlib
import traceback
import csv
import uuid
import logging
import json
config = configparser.ConfigParser()
config.read("setting_alg_prd.conf")




sys.path.append(os.path.dirname(os.path.abspath('geo.conf')))
bizdate = (date.today() + timedelta(days=-1)).strftime("%Y%m%d")


#初始化参数
def init_setting(setting_file):
    cf = configparser.ConfigParser()
    cf.read(setting_file)
    # ODPS配置信息
    global ACCESS_ID,ACCESS_KEY,END_POINT,AMAP_KEY
    ACCESS_ID = cf.get("odps", "access_id")
    ACCESS_KEY = cf.get("odps", "access_key")
    END_POINT = cf.get("odps", "end_point")
    AMAP_KEY = cf.get("amap", "key")

init_setting("geo.conf")

#查询表某个分区的所有数据
def get_data_from_odps(project_name,table_name,_partition):
    odps = ODPS(ACCESS_ID, ACCESS_KEY, project=project_name, end_point=END_POINT)
    #df = DataFrame(o.get_table(tablename))  # 获取整张表
    return odps.read_table(table_name, partition=_partition)

#查询表某个分区的所有数据
def delete_partition(_project_name,_table_name,_partition):
    odps = ODPS(ACCESS_ID, ACCESS_KEY, project=_project_name, end_point=END_POINT)
    t = odps.get_table(_table_name)
    t.delete_partition(_partition, if_exists=True)

#写数据覆盖分区
def insert_overwrite_table(_project_name,_table_name,_partition,_records):
    odps = ODPS(ACCESS_ID, ACCESS_KEY, project=_project_name, end_point=END_POINT)
    t = odps.get_table(_table_name)
    t.delete_partition(_partition, if_exists=True)
    t.create_partition(_partition, if_not_exists=True)
    odps.write_table(_table_name, _records, partition=_partition)



#向分区追加数据
def insert_into_table(_project_name,_table_name,_partition,_records):
    odps = ODPS(ACCESS_ID, ACCESS_KEY, project=_project_name, end_point=END_POINT)
    odps.write_table(_table_name, _records, partition=_partition, create_partition=True)

#加载飞书多维表格参数 app_id app_secret
sys.path.append(os.path.dirname(os.path.abspath('fs_token.conf')))
def init_fs_file(fs_file):
    fs = configparser.ConfigParser()
    fs.read(fs_file)
    # ODPS配置信息
    global app_id,app_secret
    app_id = fs.get("token", "app_id")
    app_secret = fs.get("token", "app_secret")

init_fs_file("fs_token.conf")





#######################################################前置操作########################################################3
#获取app_access_token请求地址
url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
# 请求Header（字典形式储存）
header_app = {"content-type":"application/json; charset=utf-8"}
# 请求Body（字典形式储存）
post_data_app = { "app_id": app_id,
              "app_secret": app_secret}
# 发送POST请求
r_app = requests.post(url_app, post_data_app, header_app)
#获取tenant_access_token
tenant_access_token = r_app.json()['tenant_access_token']
print(tenant_access_token)
########################################################3########################################################



#########################################活动套餐数据获取################################################
tenant_access_token = tenant_access_token
sheet_token = 'shtcnRI4Ibgnbm8g9Ype0AiSpve'
sheet_id = '36ZTkQ'

header = {
    "Authorization": "Bearer " + tenant_access_token 
}
url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_batch_get?ranges="+sheet_id+"!A2:F15"
r = requests.request("GET", url, headers=header)
r = json.loads(r.content)

#用于存仓结果
result = list()

if "code" in r and r["code"] == 0:
    prop = r["data"]["valueRanges"][0]["values"]
    sum_h = 0
    for item in prop:
        result.append([str(item)])
        #print(item)
        sum_h = sum_h + 1
    print(sum_h)
    insert_overwrite_table('alg_prd','src_activity_package_df','ds='+bizdate,result)


#########################################活动套餐菜品################################################
tenant_access_token = tenant_access_token
sheet_token = 'shtcnRI4Ibgnbm8g9Ype0AiSpve'
sheet_id = 'e6fd4e'

header = {
    "Authorization": "Bearer " + tenant_access_token 
}
url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_batch_get?ranges="+sheet_id+"!A84:J127"
r = requests.request("GET", url, headers=header)
r = json.loads(r.content)

#用于存仓结果
result = list()

if "code" in r and r["code"] == 0:
    prop = r["data"]["valueRanges"][0]["values"]
    sum_h = 0
    for item in prop:
        result.append([str(item)])
        #print(item)
        sum_h = sum_h + 1
    print(sum_h)
    insert_overwrite_table('alg_prd','src_activity_dish_df','ds='+bizdate,result)