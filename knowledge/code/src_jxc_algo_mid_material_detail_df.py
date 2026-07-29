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
import pandas as pd 
config = configparser.ConfigParser()
config.read("setting_alg_prd.conf")

sys.path.append(os.path.dirname(os.path.abspath('geo.conf')))


oo = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
            project='argo_2', #odps上的项目名称                                                                                       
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
    def get_sheet_id(self,tenant_access_token,sheet_token,title):        
        tenant_access_token = tenant_access_token
        sheet_token = sheet_token
        #sheet_id = '36ZTkQ'

        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+ sheet_token +"/sheets/query"
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)
        # print("r:"+str(r))
        if "code" in r and r["code"] == 0:
            prop = r["data"]["sheets"]
            sum_h = 0
            for item in prop:
                if str(item["title"]) == title:
                    sheetid = str(item["sheet_id"])
                    print(sheetid)
                    break
        return sheetid

    def get_value_wine(self,tenant_access_token,sheet_token,sheet_id):
        tenant_access_token = tenant_access_token
        sheet_token = sheet_token
        sheet_id = sheet_id

        header = {
            "Authorization": "Bearer " + tenant_access_token ,
            "user_locale": "zh-CN"
        }
        FIELD_NAMES = ["一级分类","二级分类","物料编码","物料名称","替换物料集", "主要用途","其他用途或说明", "推荐方式","策略", "关联指标","业务类型","备注","更新日期"]
        params = {
            "field_names": FIELD_NAMES , # 关键：添加该参数，触发公式计算返回真实值
            "valueRenderOption":"FormattedValue"
        }

        read_n = 0
        # sum_h = 0
        # null_n = 0
        #用于存仓结果
        result = list()
        #增加循环
        begin = 2
        end = 50
        while begin < 10000:
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_batch_get?ranges="+sheet_id+"!A"+str(begin)+":U"+str(end)
            r = requests.request("GET", url, params=params,headers=header)
            r.raise_for_status()
            r = json.loads(r.content)
            print("code:"+str(r["code"]))
            if "code" in r and r["code"] == 0:
                prop = r["data"]["valueRanges"][0]["values"]
                print("prop_len:"+str(len(prop)))

                # print(str(prop))
                for item in prop:
                    read_n = read_n+1
                    # print("read_n:"+str(read_n)+"   "+str(item[:13]))
                    if 'None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None, None' in str(item):
                        break
                    
                    # print(str(item))
                    result.append(item[:13])
                    # sum_h = sum_h + 1
            print("result_len:"+str(len(result)))
            begin = end+1
            end += 50  
        # print("sum_h:"+str(sum_h))
        # print("null:"+str(null_n))    
        return result


def ret(todayhh):
    input = inputData()
    tenant_access_token = input.get_public()
    sheet_token = 'VkWowRtUFiy3FOkr5WkccmSjnlh'
    title = "物料明细"
    sheet_id = input.get_sheet_id(tenant_access_token,sheet_token,title)
    wine = input.get_value_wine(tenant_access_token,sheet_token,sheet_id)
    result = wine
    partition = 'ds='+todayhh
    table = oo.get_table('argo_2.src_jxc_algo_mid_material_detail_df')
    table.delete_partition(partition, if_exists=True)
    oo.write_table(table, result, partition=partition, create_partition=True)

todayhh = args['todayhh']
ret(todayhh)



























