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


o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
            project='uat', #odps上的项目名称                                                                                       
            endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')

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



#####获取sheets
class inputData():
    def __init__(self):
        pass
    def get_sheets(self,last_7,today):
        sql = """
        SELECT 
            hs,type,sheet_token,sheet_id
        FROM 
            alg_prd.src_feishu_extract_material_recommend_check_df
        WHERE 
            hs >= TO_CHAR(TO_DATE({last_7},'yyyymmdd'),'yyyymmddhh')
        AND hs < TO_CHAR(TO_DATE({today},'yyyymmdd'),'yyyymmddhh')
        AND hs >= '2023112900'
        AND SUBSTR(hs,9,2) >= '17'
        GROUP BY 
            hs,type,sheet_token,sheet_id
        """.format(last_7 = last_7,today = today)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list

    #获取公共参数
    def get_public(self):
        #获取 app_access_token 请求地址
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
        return tenant_access_token

    def get_value(self,tenant_access_token,sheet_token,sheet_id):

        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        #用于存仓结果
        result = list()
        #增加循环
        begin = 2
        end = 2000
        while begin < 40000:
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_batch_get?ranges="+sheet_id+"!A"+str(begin)+":N"+str(end)
            r = requests.request("GET", url, headers=header)
            r = json.loads(r.content)
            if "code" in r and r["code"] == 0:
                prop = r["data"]["valueRanges"][0]["values"]
                sum_h = 0
                for item in prop:
                    if 'None, None, None, None, None, None, None, None, None, None, None, None' in str(item):
                        break
                    item.append(sheet_token)
                    item.append(sheet_id)
                    result.append(item)
                    sum_h = sum_h + 1
            begin = end+1
            end += 2000
        return result

def ret(last_7,today):
    input = inputData()
    sheets_list = input.get_sheets(last_7,today)
    tenant_access_token = input.get_public()
    partitions = [sheet_list[:2] for sheet_list in sheets_list]
    partitions = [list(t) for t in {tuple(item) for item in partitions}]
    for partition in partitions:
        print(partition)
        result = []
        for sheet_list in sheets_list:
            sheet_token = str(sheet_list[2])
            sheet_id = str(sheet_list[3])
            hs = str(sheet_list[0])
            type = str(sheet_list[1])
            if hs == str(partition[0]) and type == partition[1]:
                result_sheetId = input.get_value(tenant_access_token,sheet_token,sheet_id)
                result += result_sheetId
                time.sleep(10)
        print(result)
        partition = 'hs='+str(partition[0])+",type="+partition[1]
        table = o.get_table('alg_prd.src_feishu_extract_material_recommend_check_df')
        table.delete_partition(partition, if_exists=True) 
        o.write_table(table, result, partition=partition, create_partition=True)

last_7 = args['last_7']
today = args['today']
ret(last_7,today)
