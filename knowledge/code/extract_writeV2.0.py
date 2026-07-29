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



class Extract:
    def __init__(self):
        self.tenant_access_token=get_access_token()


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
        
        file_token = "GiE2sZYnPhNPwHtSeLLcKXMTnVd"
        sheet_token = "d1cfca"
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
        
        file_token = "GiE2sZYnPhNPwHtSeLLcKXMTnVd"
        sheet_token = "d1cfca"
        #file_token = "shtcnXEVdem8baSdKdtygvJPxXt"
        #sheet_token = "HiD0LY"   
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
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
        
        return rslt

    
    def extract(self): 
        
        find_str = "未操作"
        column = "J"
        idx_list = self.get_row_idx_by_ds(find_str,column)
        
        data = self.get_rows_by_idx(idx_list)
        
        list = []
        for i in range(len(data)):
            dic = data[i]
            
            row1 = [dic['range']]
            row2 = dic['values'][0]
            row = row1 + row2
            list.append(row)
            
        df = pd.DataFrame(list,columns=["idx","month","ds","applicant","mobile","mbr_id","Warning","execute","param","reason","if_success","operate","operator"])

        return df
    
    
    
    def loading(self,df):
        
        file_token = "GiE2sZYnPhNPwHtSeLLcKXMTnVd"
        sheet_token = "d1cfca"
        #file_token = #"shtcnXEVdem8baSdKdtygvJPxXt"
        #sheet_token = #"HiD0LY"   
        tenant_access_token = self.tenant_access_token

        data = df.values.tolist()
        
        #############################一次最多能插入5000条
        data_len = len(data)
        begin = 0
        end = data_len
        list = []
        
        while begin < end:
            page_size = 5000 if end - begin > 5000 else end - begin
            data_list = data[begin:(begin+page_size)]
            
            valueranges = []
            for i in range(len(data_list)):
                dic = {}
                dic["range"] = data_list[i][0]
                dic["values"] = [[str(i) for i in data_list[i][1:]]]
                valueranges.append(dic)
                
                #导出来
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values_batch_update"
            header = {
                    "Authorization": "Bearer " + tenant_access_token,
                    "content-type": "application/json",
                    }
            data_json = json.dumps({
                                 "valueRanges": valueranges
                             })
                
            r = requests.request("POST",url,headers=header, data=data_json)
            r = json.loads(r.content)
            if "code" in r and r["code"] == 0:
                    list.append(r["data"]) 
                    #print(list)
                
            begin += page_size
            
        #code = len(list)
        #print(code)
        #json.dumps(r, ensure_ascii=False)
            
        return None
    
    

