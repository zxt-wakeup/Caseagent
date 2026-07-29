#!/usr/bin/env python
# coding: utf-8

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
import pandas as pd
from odps import options
import configparser #引入模块
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

#o = ODPS(access_id='LTAI5tSqfbv1qUyWkgFoTkkt',
#         secret_access_key='nY3XgkThPEjVdsWQLMy8y42a8p9XQA',
#         project='uat',
#         endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')

def get_access_token():
    #app_id = "cli_a20f582e3a78100e"
    #app_secret = "08PbHIizhTZRvEvNQN4YlhcRECsaDVsj"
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


#飞书接口
class freezeFeishuOperator:
    def __init__(self):
        self.tenant_access_token=get_access_token()
        self.file_token = "shtcnXEVdem8baSdKdtygvJPxXt"
        self.sheet_token = "HiD0LY"
        
    
    def create_sheet(self,file_token,sheet_title):
        tenant_access_token = self.tenant_access_token
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + tenant_access_token 
        }
        
        r = requests.request("POST",url, headers=header, data=data)
        
        data = json.dumps({
          "requests": [
            {
              "addSheet": {
                "properties": {
                  "title": sheet_title,
                  "index": 0
                }
              }
            }
          ]
        })
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/sheets_batch_update"
        
        r = requests.request("POST",url, headers=header, data=data)
        #print(r)
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            return r["data"]["replies"][0]["addSheet"]["properties"]["sheetId"]
        return None
                    
    def get_sheets(self,file_token):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+file_token+"/sheets/query"
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            return r["data"]["sheets"]
        return None
    
    def get_sheet(self,file_token,sheet_title):
        sheet_list = self.get_sheets(file_token)
        sheet_id = ""
        if sheet_list:
            for sheet in sheet_list:
                if sheet["title"] == sheet_title:
                    sheet_id = sheet["sheet_id"] 
                    break
        if sheet_id == "":
            sheet_id = self.create_sheet(file_token,sheet_title)
            
        return sheet_id

  
    def update_rows(self,file_token,data_list,sheet_range):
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
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values_prepend"
        r = requests.post(url=url, headers=header, json=data_json)   
        
        if "code" in r and r["code"] == 0:
            return True
        
        return False
            
    
    def write_sheet(self,file_token,sheet_token,data_list):
        tenant_access_token = self.tenant_access_token
        sheet_id = sheet_token

        # 写入数据(追加数据)
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }


        data_len = len(data_list)
        begin = 0
        end = data_len

        while begin < end:
            page_size = 4000 if end - begin > 4000 else end - begin
 
            
            sheet_range = sheet_id+"!A"+str(begin)+":L"+str(begin + page_size )
            data = data_list[begin:(begin+page_size)]
            self.update_rows(file_token,data,sheet_range)
            begin += page_size

    
    def get_all_rows(self,file_token,sheet_token):
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        
        page_cnt = 1000
        idx_begin = 2
        idx_end = page_cnt
        rslt = []
        while True:
            ranges = sheet_token+"!A"+str(idx_begin)+":L"+str(idx_end) 
            #print(ranges)
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values/"+ranges
            
            
            r = requests.get(url=url, headers=header)    
            r = json.loads(r.content)
            valid_row_cnt = 0
            if "code" in r and r["code"] == 0:
                flag = False
                for row in r["data"]["valueRange"]["values"]:
                    if row[0] is not None and row[1] is not None and row[2] is not None and row[3] is not None and row[4] is not None:
                        rslt.append(row)
                    if row[0] is not None or row[1] is not None or row[2] is not None or row[3] is not None or row[4] is not None:
                        valid_row_cnt += 1
                if valid_row_cnt == 0:
                    break
                
            idx_begin += page_cnt
            idx_end += page_cnt
            
        return rslt
  
    def del_rows(self,sheet_id,begin,end):
        
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        
        data_json = {
            "dimension":{
                "sheetId":sheet_id,
                "majorDimension":"ROWS",
                "startIndex":begin,
                "endIndex":end
            }
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dimension_range"
        r = requests.request("DELETE",url=url, headers=header, json=data_json)    
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            return r
        return None


    #找到表格信息
    def get_sheet_prop(self,file_token,sheet_token):
        
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+file_token+"/sheets/"+sheet_token
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            return r["data"]["sheet"]
        return {}


    #找到索引列
    def get_row_idx_by_ds(self,find,column):
        
        file_token = self.file_token
        sheet_token = self.sheet_token
        #file_token = "shtcnXEVdem8baSdKdtygvJPxXt"
        #sheet_token = "HiD0LY"     
        
        prop = self.get_sheet_prop(file_token,sheet_token)
        if not prop:
            return None
        
        row_count = prop["grid_properties"]["row_count"]
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        #print(row_count)
        data_json = {
            "find_condition": {
                "range": sheet_token+"!"+column+"2:"+column+str(row_count),
                "match_case": True,
                "match_entire_cell": True,
                "search_by_regex": True,
                "include_formulas": False
            },
            "find": find
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+file_token+"/sheets/"+sheet_token+"/find"
    
        r = requests.post(url=url, headers=header, json=data_json)    
        r = json.loads(r.content)
        if "code" in r and r["code"] == 0:
            cells =  [int(i[1:]) for i in r["data"]["find_result"]["matched_cells"]]
            return cells
        return []

    
    #得到条件的索引值所对应的行
    def get_rows_by_idx(self,idx_list):
        
        file_token = self.file_token
        sheet_token = self.sheet_token
        #file_token = "shtcnXEVdem8baSdKdtygvJPxXt"
        #sheet_token = "HiD0LY"   
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        try :
            row_cnt = len(idx_list)
            page_cnt = 500
            rslt = []
            for idx in range(0, row_cnt, page_cnt):
                ranges = ','.join([( sheet_token+"!A"+str(i)+":L"+str(i) ) for i in idx_list[idx:idx+page_cnt]])  
                url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values_batch_get?ranges="+ranges
                r = requests.get(url=url, headers=header)    
                r = json.loads(r.content)
                if "code" in r and r["code"] == 0:
                    #print(r["data"]["valueRanges"])
                    rslt += r["data"]["valueRanges"]
        except :
            rslt = []

        return rslt

    
    def extract(self): 
        
        #1.找到为 未操作 的索引
        find_str = "未操作"
        column = "J"
        idx_list = self.get_row_idx_by_ds(find_str,column)
        #print(idx_list)
        
        #2.抽过来指定的行
        data = self.get_rows_by_idx(idx_list)
        #print(data)    
        
        #3.转化为列表
        list = []
        for i in range(len(data)):
            dic = data[i]
            
            row1 = [dic['range']]
            row2 = dic['values'][0]
            row = row1 + row2
            list.append(row)
            
        df = pd.DataFrame(list,columns=["idx","month","ds","applicant","mobile","mbr_id","Warning","execute","param","reason","if_success","operate","operator"])

        return df
    

    def change_state(self,x):
        
        df = None
        if x == "True":
            df = self.extract()

            df.loc[df['if_success'] == '未操作', 'if_success'] = '成功'
            #df.loc[df['if_success'] == '成功', 'operate'] = datetime.datetime.now()
            df['operate'] = datetime.datetime.strftime(datetime.datetime.now(),"%Y-%m-%d %H:%M:%S")

        return df    
    
    
    def loading(self,df):
        
        file_token = self.file_token
        sheet_token = self.sheet_token
        #file_token = #"shtcnXEVdem8baSdKdtygvJPxXt"
        #sheet_token = #"HiD0LY"   
        tenant_access_token = self.tenant_access_token
        
        data_list = df.values.tolist()
        valueranges = []
        for i in range(len(data_list)):
            dic = {}
            dic["range"] = data_list[i][0]
            dic["values"] = [[str(i) for i in data_list[i][1:]]]
            
            valueranges.append(dic)
        print(valueranges)

        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values_batch_update"
        
        header = {
        "Authorization": "Bearer " + tenant_access_token,
        "content-type": "application/json",
        }
        
        data_json = json.dumps({
                        "valueRanges": valueranges
                    })
        
        #json.dumps
        r = requests.request("POST",url,headers=header, data=data_json)
        
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            return r["data"]
        
        return None       
        