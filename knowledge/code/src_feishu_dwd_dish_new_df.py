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
    def get_sheets_wine(self,today):#换表时修改依赖
        sql = """
        SELECT sheet_token
        FROM (SELECT sheet_token
                    ,row_number() OVER (PARTITION BY ds ORDER BY etl_time DESC) AS rn
                FROM alg_prd.ads_algo_dish_new_df_check_token_di
                WHERE ds = {today}
                  AND type = '新品'
            )
        WHERE rn = 1
        """.format(today = today)
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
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

    #获取sheetid
    def get_sheet_token(self,tenant_access_token,sheet_token):        
        tenant_access_token = tenant_access_token
        sheet_token = sheet_token
        #sheet_id = '36ZTkQ'

        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+ sheet_token +"/sheets/query"
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)

        if "code" in r and r["code"] == 0:
            prop = r["data"]["sheets"]
            sum_h = 0
            for item in prop:
                if str(item["title"]) == "新品推荐":
                    sheetid = str(item["sheet_id"])
                    print(sheetid)
                    break
        return sheetid
    #获取sheetid
    def get_sheet_token2(self,tenant_access_token,sheet_token):        
        tenant_access_token = tenant_access_token
        sheet_token = sheet_token
        #sheet_id = '36ZTkQ'

        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+ sheet_token +"/sheets/query"
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)

        if "code" in r and r["code"] == 0:
            prop = r["data"]["sheets"]
            sum_h = 0
            for item in prop:
                if str(item["title"]) == "新品推荐（不关注）":
                    sheetid = str(item["sheet_id"])
                    print(sheetid)
                    break
        return sheetid

    def get_value_wine(self,tenant_access_token,sheet_token,sheet_id,today,todayhs):
        tenant_access_token = tenant_access_token
        sheet_token = sheet_token
        sheet_id = sheet_id

        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        #用于存仓结果
        result = list()
        #增加循环
        begin = 2
        end = 2000
        while begin < 50000:
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_batch_get?ranges="+sheet_id+"!A"+str(begin)+":U"+str(end)
            r = requests.request("GET", url, headers=header)
            r = json.loads(r.content)
            #print(r)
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


def ret(today,todayhs):
    input = inputData()
    tenant_access_token = input.get_public()

    get_sheets = input.get_sheets_wine(today)
    if len(get_sheets) == 0:
        return 
    sheet_token = str(get_sheets[0][0])
    sheet_id = input.get_sheet_token(tenant_access_token,sheet_token)
    sheet_id2 = input.get_sheet_token2(tenant_access_token,sheet_token)
    wine = input.get_value_wine(tenant_access_token,sheet_token,sheet_id,today,todayhs)
    wine2 = input.get_value_wine(tenant_access_token,sheet_token,sheet_id2,today,todayhs)
    wine.extend(wine2)
    #print(wine)


    result = wine
    partition = 'ds='+today
    table = o.get_table('argo_2.src_feishu_dwd_dish_new_df')
    table.delete_partition(partition, if_exists=True) 
    o.write_table(table, result, partition=partition, create_partition=True)
    
today = args['today']
todayhs = args['todayhs']
print(today)
print(todayhs)
ret(today,todayhs)