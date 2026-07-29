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

bizdate = args["bizdate"]
today = args["today"]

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
    
    def get_row_idx_by_ds(self,file_token,sheet_token,ds):
        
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
                "range": sheet_token+"!C2:C"+str(row_count),
                "match_case": True,
                "match_entire_cell": True,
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
            return cells
        return []


def get_unfilled_mobiles(rows):
    rslt = []
    for row in rows:
        v = row["values"][0]
        if v[4] is None or v[5] is None or v[6] is None or v[7] is None or v[8] is None or v[9] is None or v[10] is None:
            rslt.append(str(v[3]))
    return rslt

def get_unfilled_blocked_mobiles(rows):
    rslt = []
    for row in rows:
        v = row["values"][0]
        if v[12] is not None and "封禁" in str(v[12]) and v[14] == "已封禁" and (v[16] == "" or v[16] is None or v[18] == "" or v[18] is None):
            rslt.append(str(v[3]))
    return rslt

def get_mbr_data(mobile_list):
    mobile_list = ','.join(["'"+i+"'" for i in mobile_list])
    sql = """
    with
    mbr_consume AS (
    SELECT
           mbr_id,
           arrival_store_count,
           total_consumption
    FROM
    uds.ads_mbr_member_gather_df
    WHERE ds =  (select max(ds) from uds.ads_mbr_member_gather_df where ds<={bizdate})
    ),
    mbr_score   AS (
    SELECT
           mbr_id,cur_score
    FROM
    edw_prd.dws_mbr_score_growth_df
    WHERE
    ds = (select        max(ds) from edw_prd.dws_mbr_score_growth_df where ds<={bizdate})
    ),
    mbr_all     as (
    select mbr_mobile,mbr_id,mbr_status_code,create_time,modify_time,mbr_discnt_name,mbr_level_name from (
      select mbr_mobile,mbr_id,create_time,modify_time,mbr_status_code,mbr_discnt_name,mbr_level_name
      ,      row_number() over(partition by mbr_mobile,mbr_id order by modify_time) as rn
      FROM
      (
        SELECT c.*,d.mbr_level_name
        FROM
        (
          SELECT
          mobile as mbr_mobile,id as mbr_id,gmt_create AS create_time,gmt_modified as modify_time,status as mbr_status_code,if(discnt IS NULL OR discnt =0,"无",concat(cast(discnt as STRING),"折")) as mbr_discnt_name
          FROM
          udi.src_mbr_basic_hi
          WHERE
          ds = {today} and mobile in ({mobile_list})
    )c join
    (
      select
      member_id as mbr_id,
      case when level = 1 then '红海'
           when level = 2 then '银海'
           when level = 3 then '金海'
           when level = 4 then '黑海'
           else '其它' end
      as mbr_level_name
      from
      udi.src_mbr_level_hi
      WHERE
      ds = {today}
    ) d on c.mbr_id = d.mbr_id UNION ALL
    SELECT mbr_mobile, mbr_id, create_time, modify_time, mbr_status_code, mbr_discnt_name, mbr_level_name
    FROM cmdm.dim_mbr_basic
    WHERE ds = (
        select max(ds)
      from cmdm.dim_mbr_basic
      where ds <= {bizdate}
    ) and mbr_mobile in({mobile_list})
    )a
    )b where rn = 1
    ),
    mbr as
    (
    select mbr_mobile,mbr_id,mbr_status_code,create_time,modify_time,mbr_discnt_name,mbr_level_name from mbr_all where mbr_status_code = 0
    union all
    select mbr_mobile,mbr_id,mbr_status_code,create_time,modify_time,mbr_discnt_name,mbr_level_name
    from (
      select mbr_all.*,row_number() over(partition by mbr_mobile order by modify_time desc) rn
      from mbr_all where mbr_mobile not in (select distinct mbr_mobile from mbr_all where mbr_status_code = 0)
    ) a where rn = 1
      )
    SELECT mbr.mbr_mobile
    ,mbr.mbr_id
    ,case when mbr_status_code=0 then '有效'
    when mbr_status_code=1 then '删除'
    when mbr_status_code=2 then '注销'
    when mbr_status_code=3 then '禁用'
    when mbr_status_code=4 then '作废'
    when mbr_status_code=5 then '潜在'
    else '' end  mbr_status
    ,mbr.mbr_level_name
    ,      nvl(mbr.mbr_discnt_name, "")
    ,      nvl(total_consumption, 0)
    ,      nvl(cur_score, 0)
    ,      int(nvl(arrival_store_count, 0))
    FROM mbr
    LEFT JOIN mbr_score
    on mbr.mbr_id = mbr_score.mbr_id
    LEFT JOIN mbr_consume
    on mbr.mbr_id = mbr_consume.mbr_id
    """.format(bizdate = bizdate,today = today,mobile_list=mobile_list)
    print(sql)
    with o.execute_sql(sql).open_reader() as reader:
        data = reader.to_pandas()
    return data.values.tolist()
    
    
def get_blocked_mbr_data(mobile_list):
    mobile_list = ','.join(["'"+i+"'" for i in mobile_list])
    sql = """
    with coupon AS (
        select mbr_id
        ,pay_score_total
        ,pay_coupon_total
        ,pay_score_total/20 + pay_coupon_total - pay_score_coupon_total AS loss
        ,current_score
        ,current_coupon
        ,current_score/20 + current_coupon AS gain
        from
        alg_prd.dwd_anticheat_mbr_score_coupon_df 
        where ds = (select max(ds) from alg_prd.dwd_anticheat_mbr_score_coupon_df where ds<{bizdate})
    ),
    mbr_all as (
    select mbr_mobile,mbr_id,mbr_status_code,create_time,modify_time from (
        select mbr_mobile,mbr_id,create_time,modify_time,mbr_status_code,mbr_discnt_name
        ,row_number() over(partition by mbr_mobile,mbr_id order by modify_time) as rn
    FROM
    (
        SELECT
        mobile as mbr_mobile,id as mbr_id,gmt_create AS create_time,gmt_modified as modify_time,status as mbr_status_code,if(discnt IS NULL OR discnt =0,"无",concat(cast(discnt as STRING),"折")) as mbr_discnt_name
        FROM
        udi.src_mbr_basic_hi
        WHERE
        ds = {today} and mobile in ({mobile_list})
        UNION ALL
        SELECT
        mbr_mobile,mbr_id,create_time,modify_time,mbr_status_code,mbr_discnt_name
        FROM
        cmdm.dim_mbr_basic
        WHERE
        ds = (select max(ds) from cmdm.dim_mbr_basic where ds<={bizdate}) and mbr_mobile in ({mobile_list})
        ) a
    ) b where rn = 1
    ),
    mbr as (
    select mbr_mobile,mbr_id,mbr_status_code,create_time,modify_time from mbr_all where mbr_status_code = 0
    union all
    select mbr_mobile,mbr_id,mbr_status_code,create_time,modify_time
    from (
    select mbr_all.*,row_number() over(partition by mbr_mobile order by modify_time desc) rn
    from mbr_all where mbr_mobile not in (select distinct mbr_mobile from mbr_all where mbr_status_code = 0)
    ) a where rn = 1
    )
    SELECT
    mbr.mbr_mobile
    ,nvl(pay_score_total,0)
    ,nvl(pay_coupon_total,0)
    ,nvl(loss,0)
    ,nvl(current_score,0)
    ,nvl(current_coupon,0)
    ,nvl(gain,0)
    ,if(nvl(gain,0) = 0,0,loss/gain) as lg_ratio
    FROM
    mbr
    LEFT JOIN coupon on mbr.mbr_id = coupon.mbr_id
    
    """.format(bizdate = bizdate,today=today,mobile_list=mobile_list)
    print(sql)
    with o.execute_sql(sql).open_reader() as reader:
        data = reader.to_pandas()
    return data.values.tolist()

def fill_mbr_data(sheet_token,data,rows):
    dic = {}
    rslt = []
    for v in data:
        dic[v[0]] = v[1:]
    
    for row in rows:
        v = row["values"][0]
        if str(v[3]) in dic:
            idx = row["range"].split(":")[-1][1:]
            for j in range(4,11):
                if v[j] is None or v[j]=="" or v[j]=="-" or v[j]=="/":
                    v[j] = dic[str(v[3])][j-4]
            rslt.append({
                "range": sheet_token+"!E"+idx+":K"+idx,
                "values": [row["values"][0][4:11]]
            })
    return rslt

def fill_mbr_blocked_data(sheet_token,data,rows):
    dic = {}
    rslt = []
    for v in data:
        dic[v[0]] = v[1:]
    
    for row in rows:
        v = row["values"][0]
        if str(v[3]) in dic:
            idx = row["range"].split(":")[-1][1:]
            for j in range(16,23):
                if v[j] is None or v[j]=="" or v[j]=="-":
                    v[j] = dic[str(v[3])][j-16]
            rslt.append({
                "range": sheet_token+"!Q"+idx+":W"+idx,
                "values": [row["values"][0][16:23]]
            })
    return rslt

f = feishuSheet()
file_token = "shtcnXEVdem8baSdKdtygvJPxXt" 
#下面是测试文件
#file_token = f.get_wiki_token("wikcn5sHlNc1InrFYIIafHbZg9g")
if not file_token:
    print("can not find file")
    sys.exit(0)
    
sheet_token = f.get_sheet(file_token,"排查汇总表")
if not sheet_token:
    print("can not find sheet")
    sys.exit(0)

ds_pattern = today[:4]+"."+today[4:6]+"."+today[6:]

idx_list = f.get_row_idx_by_ds(file_token,sheet_token,ds_pattern)
sheet_rows = f.get_rows_by_idx(file_token,sheet_token,idx_list)

unfilled_blocked_mobiles = get_unfilled_blocked_mobiles(sheet_rows)
unfilled_mobiles  = get_unfilled_mobiles(sheet_rows)

if len(unfilled_mobiles) > 0:
    mbr_data = get_mbr_data(unfilled_mobiles)

if len(unfilled_blocked_mobiles) >0:
    blocked_mbr_data = get_blocked_mbr_data(unfilled_blocked_mobiles)

if len(unfilled_mobiles) > 0 or len(unfilled_blocked_mobiles) >0:
    idx_list = f.get_row_idx_by_ds(file_token,sheet_token,ds_pattern)
    sheet_rows = f.get_rows_by_idx(file_token,sheet_token,idx_list)

if len(unfilled_mobiles) > 0:
    fill_mbr_data = fill_mbr_data(sheet_token,mbr_data,sheet_rows)
    print(fill_mbr_data)
    f.update_rows(file_token,sheet_token,fill_mbr_data)

if len(unfilled_blocked_mobiles) >0:
    fill_mbr_blocked_data = fill_mbr_blocked_data(sheet_token,blocked_mbr_data,sheet_rows)
    print(fill_mbr_blocked_data)
    f.update_rows(file_token,sheet_token,fill_mbr_blocked_data)