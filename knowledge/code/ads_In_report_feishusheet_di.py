from odps import ODPS
import time
import datetime
import requests
import sys
import json
import pandas as pd
from odps import options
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

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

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

    def get_rows_by_idx(self,file_token,sheet_token,idx_list):
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        try:
            
            row_cnt = len(idx_list)
            page_cnt = 500
            rslt = []
            for idx in range(0, row_cnt, page_cnt):
                ranges = ','.join([( sheet_token+"!A"+str(i)+":C"+str(i) ) for i in idx_list[idx:idx+page_cnt]])  
                url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values_batch_get?ranges="+ranges
                r = requests.get(url=url, headers=header)    
                r = json.loads(r.content)
                if "code" in r and r["code"] == 0:
                    #print(r["data"]["valueRanges"])
                    rslt += r["data"]["valueRanges"]       
        except:
            pass
        
        return rslt


f = feishuSheet()
today = args["bizdate"]
file_token = "TdtTs8KoBhWrUPtNq2wcccLZnOh"
sheet_token = f.get_sheet(file_token,"内部举报")

#找到日期索引
idx_list = f.get_row_idx_by_ds(file_token,sheet_token,today,"A")
#找到索引的数据
sheet_data = f.get_rows_by_idx(file_token,sheet_token,idx_list)
print (sheet_data)

#3.转化为列表,返回一个字典{range：{},data：{,,,}},合并成为[]
list = []
for i in range(len(sheet_data)):
    dic = sheet_data[i]
    row1 = [dic['range']]
    row2 = dic['values'][0]
    row = row1 + row2
    list.append(row)
    

df = pd.DataFrame(list,columns=["idx","ds","channel","mbr_mobile"])
print (df)

if df.shape[0] > 0:
    data=df.values.tolist()
    print(data)
    table = o.get_table('alg_prd.ads_in_report_di')
    pt='ds='+today
    table.delete_partition(pt, if_exists=True)  # 存在的时候删除
    #预测结果写到目标表
    o.write_table('alg_prd.ads_in_report_di', data, partition=pt, create_partition=True)
