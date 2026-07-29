'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''##@resource_reference{"geo.conf"}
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


o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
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


    def get_value_wine(self, tenant_access_token, sheet_token, sheet_id):
        header = {
            "Authorization": "Bearer " + tenant_access_token,
            "user_locale": "zh-CN"
        }

        params = {
            "valueRenderOption": "FormattedValue"
        }

        result = []
        read_n = 0
        begin = 2
        step = 4500

        while begin < 4500:
            end = begin + step - 1
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/{}/values_batch_get?ranges={}!A{}:O{}".format(
                sheet_token, sheet_id, begin, end
            )

            r = None
            max_retry = 5
            for retry in range(max_retry):
                try:
                    resp = requests.request("GET", url, params=params, headers=header)
                    resp.raise_for_status()
                    r = resp.json()
                    print("接口返回:", json.dumps(r, ensure_ascii=False))

                    if r.get("code") == 0:
                        break

                    if r.get("code") == 90235:
                        print("飞书数据未就绪，等待后重试，第{}次".format(retry + 1))
                        time.sleep(2)
                        continue

                    print("飞书接口报错:", r)
                    return result

                except Exception as e:
                    print("请求飞书异常，第{}次: {}".format(retry + 1, str(e)))
                    time.sleep(2)
            else:
                print("飞书接口多次重试后仍失败")
                return result

            data = r.get("data") or {}
            value_ranges = data.get("valueRanges") or []

            if len(value_ranges) == 0:
                print("valueRanges 为空")
                break

            first_range = value_ranges[0] or {}
            prop = first_range.get("values") or []

            print("prop_len:" + str(len(prop)))

            if len(prop) == 0:
                break

            for item in prop:
                if not item:
                    continue

                if all((x is None or str(x).strip() == "") for x in item):
                    continue

                row = list(item[:15])

                if len(row) < 15:
                    row.extend([""] * (15 - len(row)))

                read_n += 1
                print("read_n:{}   {}".format(read_n, row))
                result.append(row)

            begin += step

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
    table = o.get_table('argo_2.src_feishu_argo_material_type_df')
    table.delete_partition(partition, if_exists=True)
    o.write_table(table, result, partition=partition, create_partition=True)

todayhh = args['todayhh']
ret(todayhh)
