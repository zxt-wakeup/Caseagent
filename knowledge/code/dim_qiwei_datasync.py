'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://developer.aliyun.com/article/745029
'''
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
import pandas
from odps import options
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False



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



class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()
        
    def get_wiki_token(self,wiki_token):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        
        url = "https://open.feishu.cn/open-apis/wiki/v2/spaces/get_node?token="+wiki_token+"" 
        
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            return r["data"]["node"]["obj_token"]
        return None
        
    def backup_excel(self,file_token,folder,new_name):
        pass
    
    def create_sheet(self,file_token,sheet_title):
        tenant_access_token = self.tenant_access_token
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + tenant_access_token 
        }
        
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
        print(r)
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
            
    def insert_empty_rows(self,file_token,sheet_token,data_list,begin,end):
        tenant_access_token = self.tenant_access_token
        data_json = {
            "dimension":{
                "sheetId":sheet_token,
                "majorDimension":"ROWS",
                "startIndex":begin,
                "endIndex":end
            }
        }
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/insert_dimension_range"
        r = requests.request("POST",url=url, headers=header, json=data_json)    
        r = json.loads(r.content)
        print(r)
        if "code" in r and r["code"] == 0:
            return True
        
        return False
    
    def write_sheet(self,file_token,sheet_token,data_list,pos):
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
            #if not self.insert_empty_rows(file_token,sheet_token,data_list,pos + begin, pos +begin + page_size):
            #    return None
            
            sheet_range = sheet_id+"!A"+str(pos + begin)+":J"+str(pos + begin + page_size )
            data = data_list[begin:(begin+page_size)]
            self.update_rows(file_token,data,sheet_range)
            begin += page_size
            
           
            
            
            
    def update_rows(self,file_token,sheet_token,rows):
        tenant_access_token = self.tenant_access_token
        sheet_id = sheet_token

        # 写入数据(追加数据)
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        
        data_json = {}
        data_json["valueRanges"] = rows
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values_batch_update"
        r = requests.post(url=url, headers=header, json=data_json)    
        r = json.loads(r.content)
        print(r)
        if "code" in r and r["code"] == 0:
            return True
        return False
    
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
    
   
    def get_sheet_row_count(self,sheet_token,sheet_id):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+sheet_token+"/sheets/"+sheet_id
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)
        print(r)
        if "code" in r and r["code"] == 0:
            prop = r["data"]["sheet"]
            row_count = prop["grid_properties"]["row_count"]
            return row_count
        return {}
    
    def get_all_rows(self,file_token,sheet_token,row_count,last_column):
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        
        page_cnt = 500
        rslt = []
        for idx in range(0, row_count, page_cnt):
            ranges = sheet_token+"!A"+str(idx+1)+":"+last_column+str(idx+page_cnt) 
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values/"+ranges
            r = requests.request("GET",url=url, headers=header)    
            r = json.loads(r.content)
            
            if "code" in r and r["code"] == 0:
                
                rslt += r["data"]["valueRange"]["values"]
        
        return rslt

    def get_rows_by_idx(self,file_token,sheet_token,idx_list):
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        row_cnt = len(idx_list)
        page_cnt = 500
        rslt = []
        for idx in range(0, row_cnt, page_cnt):
            ranges = ','.join([( sheet_token+"!A"+str(i)+":U"+str(i) ) for i in idx_list[idx:idx+page_cnt]])  
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values_batch_get?ranges="+ranges
            r = requests.get(url=url, headers=header)    
            r = json.loads(r.content)
            if "code" in r and r["code"] == 0:
                rslt += r["data"]["valueRanges"]
        
        return rslt
        
        
    
    def get_row_idx_by_ds(self,file_token,sheet_token,ds,column):
        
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
            "find": ds
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+file_token+"/sheets/"+sheet_token+"/find"
    
        r = requests.post(url=url, headers=header, json=data_json)    
        r = json.loads(r.content)
        if "code" in r and r["code"] == 0:
            cells =  [int(i[1:]) for i in r["data"]["find_result"]["matched_cells"]]
            return cells
        return []
    
import copy,datetime

def get_ds_pattern(ds,day_cnt):
    dt = datetime.datetime.strptime(ds,"%Y%m%d")
    ds_list = [dt.strftime("%Y.%m.%d")]
    ds_pattern = dt.strftime("%Y\.%m\.%d")
    for i in range(day_cnt):
        offset = datetime.timedelta(days=-(i+1))
        # 获取想要的日期的时间
        ds_list.append((dt + offset).strftime('%Y.%m.%d'))
        ds_pattern += "|"+(dt + offset).strftime('%Y\.%m\.%d')
    return ds_list,ds_pattern

def get_sheet_data_by_ds(sheet_data,ds_list):
    rslt = {}
    for ds in ds_list:
        rslt[ds] = []
    
    for row in sheet_data:
        
        v = row["values"][0]
        ds = str(v[2])
        ds_tmp = ds.replace(".","")
        ds_tmp1 = datetime.datetime.strptime(ds_tmp,"%Y%m%d")
        if ds in rslt:
            for i in range(len(v)):
                if v[i] is not None:
                    v[i] = str(v[i])
            data_id = str(uuid.uuid4())
            v = [data_id] + v + [row["range"],ds_tmp,ds_tmp1,datetime.datetime.now()]
            
            rslt[ds].append(v)
    return rslt

f = feishuSheet()
ds=args['bizdate']
file_token = f.get_wiki_token("NVO2wYERLiwtpukLDrkcGiDmndd")
sheet_token = f.get_sheet(file_token,"社群")
row_cnt = f.get_sheet_row_count(file_token,sheet_token)
print(row_cnt)
sheet_data = f.get_all_rows(file_token,sheet_token,row_cnt,"F")
if len(sheet_data)>1:
    sheet_data = sheet_data[1:]
    table = o.get_table('alg_prd.dim_qiwei_group_df')
    pt='ds='+ds
    table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
    #预测结果写到目标表
    o.write_table('alg_prd.dim_qiwei_group_df', sheet_data, partition=pt, create_partition=True)

    
    
sheet_token = f.get_sheet(file_token,"企微")
row_cnt = f.get_sheet_row_count(file_token,sheet_token)
print(row_cnt)
sheet_data = f.get_all_rows(file_token,sheet_token,row_cnt,"D")
if len(sheet_data)>1:
    sheet_data = sheet_data[1:]
    table = o.get_table('alg_prd.dim_qiwei_account_df')
    pt='ds='+ds
    table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
    #预测结果写到目标表
    o.write_table('alg_prd.dim_qiwei_account_df', sheet_data, partition=pt, create_partition=True)
#for ds in sheet_data_by_ds:
#    ds_tmp = ds.replace(".","")
#    data = sheet_data_by_ds[ds]

    #print(data)
   

