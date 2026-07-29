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
            ranges = ','.join([( sheet_token+"!A"+str(i)+":W"+str(i) ) for i in idx_list[idx:idx+page_cnt]])  
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values_batch_get?ranges="+ranges
            r = requests.get(url=url, headers=header)    
            r = json.loads(r.content)
            if "code" in r and r["code"] == 0:
                print(r["data"]["valueRanges"])
                rslt += r["data"]["valueRanges"]
        
        return rslt
    
    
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
            ranges = sheet_token+"!A"+str(idx_begin)+":E"+str(idx_end) 
            print(ranges)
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
        print(row_count)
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

file_token = "shtcnXEVdem8baSdKdtygvJPxXt" #f.get_wiki_token("wikcn5sHlNc1InrFYIIafHbZg9g")
sheet_token = f.get_sheet(file_token,"黑灰白名单数据库")


def parse_data(data):
    df = pd.DataFrame(data)
    df.columns = ["type","month","ds","mbr_mobile","mbr_id"]
    def parse(x):
        x["type"] = 'white' if x["type"] == "白名单" else ("black" if x["type"] == "黑名单" else "灰名单")
        x["create_time"] = x["ds"].replace(".","")
        x["expire_time"] = "20991231"
        x["rule_codes"] = x["create_time"]+":mb000102"
        return x
    df = df.apply(parse,axis=1)
    return df[["mbr_mobile","mbr_id","create_time","expire_time","rule_codes","type"]]

sheet_data = f.get_all_rows(file_token,sheet_token)

df = parse_data(sheet_data)
ds = args["today"]

for t in ["gray","black","white"]:
    output_data = df[df["type"] == t][["mbr_mobile","mbr_id","create_time","expire_time","rule_codes"]].values.tolist()
    if len(output_data) > 0:
        table = o.get_table('alg_prd.dws_anticheat_blackwhite_list_hi')
        pt='type="'+t+'",ds='+ds+",hh=22"
        table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
        #预测结果写到目标表
        o.write_table('alg_prd.dws_anticheat_blackwhite_list_hi', output_data, partition=pt, create_partition=True)
    
       



