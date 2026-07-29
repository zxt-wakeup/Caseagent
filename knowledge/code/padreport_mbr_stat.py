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
            
            sheet_range = sheet_id+"!A"+str(pos + begin)+":L"+str(pos + begin + page_size )
            data = data_list[begin:(begin+page_size)]
            self.update_rows(file_token,data,sheet_range)
            begin += page_size
            
           
            
            
            
            
    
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
    
   
    
    def get_row_range_by_ds(self,file_token,sheet_token,ds):
        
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
                "range": sheet_token+"!A2:A"+str(row_count),
                "match_case": True,
                "match_entire_cell": False,
                "search_by_regex": False,
                "include_formulas": False
            },
            "find": ds
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+file_token+"/sheets/"+sheet_token+"/find"
    
        r = requests.post(url=url, headers=header, json=data_json)    
        r = json.loads(r.content)
        if "code" in r and r["code"] == 0:
            cells =  [int(i[1:]) for i in r["data"]["find_result"]["matched_cells"]]
            if len(cells) == 0:
                return None
            return [min(cells),max(cells)]
        return None
    
    def del_rows_by_ds(self,file_token,sheet_token,begin,end):
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        
        data_json = {
            "dimension":{
                "sheetId":sheet_token,
                "majorDimension":"ROWS",
                "startIndex":begin,
                "endIndex":end
            }
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/dimension_range"
        r = requests.request("DELETE",url=url, headers=header, json=data_json)    
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            return r
        return None

bizdate = args['bizdate']
fbizdate = bizdate[:4]+"-"+bizdate[4:6]+"-"+bizdate[6:]
day7 = args['day7']
day30 = args['day30']

def get_data():
    sql = """
    with ipad_report AS (
    select member_id as mbr_id
    from udi.src_mbr_ipad_report_di
    where  ds={bizdate}
    ),
    day_report AS (
        select member_id as mbr_id,count(1) as day_report_cnt
        from udi.src_mbr_ipad_report_di
        where  ds={bizdate}
        group by member_id
    ),
    his_report AS (
        select member_id as mbr_id,count(1) as his_report_cnt
        from udi.src_mbr_ipad_report_di
        where  ds>=20201201 and ds<={bizdate}
        group by member_id
    ),
    mbr AS (
    select mbr_id,mbr_mobile from
    cmdm.dim_mbr_basic
    where ds={bizdate}
    ),
    pos AS (
    select mbr_id
    ,sum(if(ds>={day7},1,0)) as pos_cnt_7day
    ,count(1) as pos_cnt_30day
    ,count(distinct if(ds>={day7},store_code,"")) - 1 as pos_store_cnt_7day
    ,count(distinct store_code)  as pos_store_cnt_30day
    from edw_prd.dwd_trd_pos_bill_di
    where ds <= {bizdate} and ds>={day30}
    group by mbr_id
    ),
    mbr_belong AS (
    select mbr_id,belong_store_name
    from edw_prd.dws_mbr_belong_df
    where ds={bizdate}
    ),
    log_off AS (
    select mbr.mbr_mobile,count(1) as logoff
    from
    (
    select member_id as mbr_id
    from udi.ods_mbr_member_opt_log_df
    where ds={bizdate}
    AND subject = 'STATUS'
    AND value_before = '0' and value_after in ('2','4')
    ) a join mbr on a.mbr_id = mbr.mbr_id
    group by mbr.mbr_mobile
    )
    select
    {bizdate} as ds,
    ipad_report.mbr_id as 会员id,
    mbr.mbr_mobile as 手机号,
    day_report_cnt as 举报次数,
    his_report_cnt as 历史举报次数,
    nvl(pos_cnt_7day,0) as 7天账单数,
    nvl(pos_cnt_30day,0) as 30天账单数,
    nvl(pos_store_cnt_7day,0) as 7天消费门店数,
    nvl(pos_store_cnt_30day,0) as 30天消费门店数,
    nvl(logoff,0) as 手机号历史注销次数,
    nvl(belong_store_name,"") as 归属门店
    from ipad_report
    left outer join pos on ipad_report.mbr_id = pos.mbr_id
    left outer join mbr on ipad_report.mbr_id = mbr.mbr_id
    left outer join mbr_belong on ipad_report.mbr_id = mbr_belong.mbr_id
    left outer join log_off on mbr.mbr_mobile = log_off.mbr_mobile
    left outer join day_report on ipad_report.mbr_id = day_report.mbr_id
    left outer join his_report on ipad_report.mbr_id = his_report.mbr_id
    """.format(bizdate=bizdate,fbizdate=fbizdate,day7=day7,day30=day30)

    with o.execute_sql(sql).open_reader() as reader:
        data = reader.to_pandas()
    
    
    data_list = data.values.tolist()
    return data_list

data_list = get_data()
print(len(data_list))
if len(data_list)>0:
    f = feishuSheet()
    file_token = "shtcnXEVdem8baSdKdtygvJPxXt"
    #file_token = f.get_wiki_token("wikcn5sHlNc1InrFYIIafHbZg9g")
    sheet_token = f.get_sheet(file_token,"PAD举报")
   
    r = f.get_row_range_by_ds(file_token,sheet_token,bizdate)
    begin = 2
    if r:
        begin = r[0] 
        r = f.del_rows_by_ds(file_token,sheet_token,r[0],r[1])
    
    f.write_sheet(file_token,sheet_token,data_list,begin)
