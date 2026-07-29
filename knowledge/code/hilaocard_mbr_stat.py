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
    def update_sheet(self,file_token,sheet_name,data):
        pass

    
    def write_feishu_spreadsheet(self,urlx,data_list,sheet_range,method):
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
        if method == 'post':
            requests.post(url=urlx, headers=header, json=data_json)
        elif method == 'put':
            requests.put(url=urlx, headers=header, json=data_json)
    
    def gen_feishu_spreadsheet(self,file_token,sheet_token,data_list):
        tenant_access_token = self.tenant_access_token
        sheet_id = sheet_token

        # 写入数据(追加数据)
        col_begin = 'A'
        col_end = 'C'
        sheet_range = sheet_id+"!"+col_begin+":"+col_end

        # 单次写入5000条数据，将数据进行切分
        page_num = int(len(data_list)/4000+1)
        max_num = len(data_list)
        print(max_num)
        print(page_num)
        for j in range(1,page_num+1):
            if j==1 :
                urlx = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values"
                method = 'put'
            else :
                urlx = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values_append"
                method = 'post' 
            data = data_list[4000*(j-1):4000*j]
            print(len(data),j,type(data))
            self.write_feishu_spreadsheet(urlx,data,sheet_range,method)
            

bizdate = args['bizdate']
fbizdate = bizdate[:4]+"-"+bizdate[4:6]+"-"+bizdate[6:]
day7 = args['day7']
day30 = args['day30']

def get_data():
    sql = """
    with coupon AS(
        select mbr_id, substr(send_time, 1, 10) as dt from edw_prd.dwd_mbr_coupon_record_df 
        where template_id in ("h388056451718307840", "h388056451751862272", "h388056451785416704") 
        and ds = {bizdate}
        and cast(send_time as string) like '{fbizdate}%'
        group by mbr_id, substr(send_time, 1, 10)

    ),
    mbr AS(
        select mbr_id, mbr_mobile from cmdm.dim_mbr_basic where ds = {bizdate}
    ),
    pos AS(
        select mbr_id, sum(
            if (ds >= {day7}, 1, 0)) as pos_cnt_7day, count(1) as pos_cnt_30day, count(distinct
            if (ds >= {day7}, store_code, "")) - 1 as pos_store_cnt_7day, count(distinct store_code) as pos_store_cnt_30day 
        from edw_prd.dwd_trd_pos_bill_di where ds <= {bizdate}
        and ds >= {day30}
        group by mbr_id
    ),
    mbr_belong AS(
        select mbr_id, belong_store_name from edw_prd.dws_mbr_belong_df 
        where ds = {bizdate}
    ),
    log_off AS(
        select mbr.mbr_mobile, count(1) as logoff from(
            select member_id as mbr_id from udi.ods_mbr_member_opt_log_df 
            where ds = {bizdate}
            AND subject = 'STATUS'
            AND value_before = '0'
            and value_after in ('2', '4')
        ) a join mbr on a.mbr_id = mbr.mbr_id group by mbr.mbr_mobile
    )
    select
    coupon.mbr_id as 会员id,
    mbr.mbr_mobile as 手机号,
    nvl(pos_cnt_7day, 0) as 7天账单数,
    nvl(pos_cnt_30day, 0) as 30天账单数,
    nvl(pos_store_cnt_7day, 0) as 7天消费门店数,
    nvl(pos_store_cnt_30day, 0) as 30天消费门店数,
    nvl(logoff, 0) as 手机号历史注销次数,
    nvl(belong_store_name, "") as 归属门店,
    '' as 是否异常
    from coupon
    left outer join pos on coupon.mbr_id = pos.mbr_id
    left outer join mbr on coupon.mbr_id = mbr.mbr_id
    left outer join mbr_belong on coupon.mbr_id = mbr_belong.mbr_id
    left outer join log_off on mbr.mbr_mobile = log_off.mbr_mobile 
    """.format(bizdate=bizdate,fbizdate=fbizdate,day7=day7,day30=day30)

    with o.execute_sql(sql).open_reader() as reader:
        data = reader.to_pandas()
    
    
    data_list = [list(data.columns)] + data.values.tolist()
    return data_list

data = get_data()
if len(data)>1:
    f = feishuSheet()
    file_token = f.get_wiki_token("wikcnO1rZFxTqgzX6J95UhzMFyg")
    sheet_token = f.get_sheet(file_token,bizdate)
    f.gen_feishu_spreadsheet(file_token,sheet_token,data)
