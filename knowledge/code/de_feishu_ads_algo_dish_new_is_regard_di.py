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

class inputData():
    def __init__(self):
        pass
 
    def get_wl_data(self, bizdate):
        sql = """SELECT a.dish_code,
       a.dish_name,
       a.source_type,
       a.status_type,
       a.submit_time,
       a.create_time,
       a.create_user_name,
       a.dish_type,
       IF(b.is_regard IS NULL, a.is_regard, b.is_regard) AS is_regard
  FROM alg_prd.ads_algo_dish_new_is_regard_di a
  LEFT JOIN (SELECT DISTINCT a.dish_code, a.is_regard
               FROM alg_prd.ods_algo_dish_new_is_regard_di a
              WHERE a.ds >=
                    TO_CHAR(DATE_SUB(TO_DATE('{bizdate}', 'yyyymmdd'), 7),
                            'yyyymmdd')
                AND a.is_regard = '不关注') b
    ON b.dish_code = a.dish_code
 WHERE a.ds = '{bizdate}'""".format(bizdate = bizdate)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        result = data.values.tolist()
        print(211)

        return result

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,month):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe" ,
            "name": "智能开货核查"+month
        })
    
        r = requests.request("POST", url, headers=header, data=data_json)
        print(r.content)

    def create_sheet(self,sheet_title,folder_token):
        tenant_access_token = self.tenant_access_token
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + tenant_access_token 
        }
        
        payload = json.dumps({
	        "title": sheet_title,
            "folder_token": folder_token
        })
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets"
        
        r = requests.request("POST",url, headers=header, data=payload)
        print(r.text)
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            sheet_token = r["data"]["spreadsheet"]["spreadsheet_token"]
            self.set_pri(sheet_token)
            return r["data"]["spreadsheet"]["spreadsheet_token"]
          
        return None

    def create_sheets(self,sheets_title,sheet_token):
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
                  "title": sheets_title,
                  "index": 0
                }
              }
            }
          ]
        })
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/sheets_batch_update"
        
        r = requests.request("POST",url, headers=header, data=data)
        r = json.loads(r.content)
        print(r)
        if "code" in r and r["code"] == 0:
            return r["data"]["replies"][0]["addSheet"]["properties"]["sheetId"]
        return None

    def update_rows(self,sheet_token,data_list,sheet_range):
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
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_prepend"
        r = requests.post(url=url, headers=header, json=data_json) 
        print(r.content) 
        return False

    def write_sheet(self,sheet_token,sheet_id,data_list):
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        data_len = len(data_list)
        begin = 0
        end = data_len
        pos = 1
        while begin < end:
            page_size = 4000 if end - begin > 4000 else end - begin
            sheet_range = sheet_id+"!A"+str(pos + begin)+":BB"+str(begin + page_size )
            data = data_list[begin:(begin+page_size)]
            
            self.update_rows(sheet_token,data,sheet_range)

            begin += page_size

    def set_pri(self,token):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/permissions/"+token+"/public?type=sheet"
        payload = json.dumps({
        "comment_entity": "anyone_can_edit",
        "external_access": True,
        "invite_external": True,
        "link_share_entity": "tenant_editable",
        "security_entity": "anyone_can_edit",
        "share_entity": "anyone"
        })

        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("PATCH", url, headers=header, data=payload)
        print(response.text)

    
    def get_folder(self,name):
        root_folder_token = "fldcnGmrPCur9cRUt8G3HyC7EIe"
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files?folder_token=" + root_folder_token
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.text)
        if r["code"] != 0:
            return None
    
        folder = ""
        for file in r["data"]["files"]:
            if file["type"] == "folder" and file["name"] == name:
                folder = file["token"]
                break
    
        if folder == "":
            url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
            data_json = json.dumps({
                "folder_token": root_folder_token ,
                "name": name
            })
            r = requests.request("POST", url, headers=header, data=data_json)
            r = json.loads(r.text)
            if r["code"] != 0:
                return None
            return r["data"]["token"]
    
        return folder

class sendMsg():
    def __init__(self):
        pass

    def send_feishu_group(self,data,url):
        # webhook
        url = url
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self,url, t,row,hh):

        list_data=[
            [{
                "tag": "text",
                                "text": "开货日：" +t+" 待核查数："+row+" 版本："+hh+"时"
                            },
                            {
                                "tag": "a",
                                "text": "请查看",
                                "href": url
                            }
                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": "新品提报表(请在当日18点之前填写完毕)",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,file_token,t,row,hh):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(url, t,row,hh);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/18ac7bea-b751-4d94-a7ed-fee321be0971" # 测试群 算法报警群
        self.send_feishu_group(jsonArr,url)


def run(today,bizdate,month,dd,calc_time,hh,todayhh):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()
    print(1)
    #每月1号创建一个文件夹
    if dd == '01':
        sheet.create_folder(month)

    folder_token = sheet.get_folder("新品提报表"+month)

    sheet_token = sheet.create_sheet("新品提报表"+today,folder_token)
					
    print(2)
    #新品推荐表
    sheets_id = sheet.create_sheets("新品提报",sheet_token)
    print(22)
    data_list_wl_data = input.get_wl_data(bizdate)  
    print(222)
    if len(data_list_wl_data)>0:
        data_top = [[ "菜品编码","菜品名称","上架类型","审批流程","提报时间","创建时间","申请人","提报类型","是否需要预测关注"]]        
        data = data_top + data_list_wl_data
        sheet.write_sheet(sheet_token,sheets_id,data)
    	
    print(3)	
    # 发送飞书消息
    msg.send_feishu_msg(sheet_token,today,str(len(data_list_wl_data)),hh)
    # print("https://haidilao.feishu.cn/sheets/"+sheet_token)
    #记录文件token
    clunms = []
    rslt = []
    clunms.append("新品提报表"+month)
    clunms.append(sheets_id)
    clunms.append("新品提报表"+today+hh)
    clunms.append(sheet_token)
    clunms.append(calc_time)
    clunms.append('新品')
    rslt.append(clunms)
    o.write_table('alg_prd.ads_algo_dish_new_is_regard_check_token_di', rslt, partition='ds='+today, create_partition=True)

today = args['today']
todayhh = args['todayhh']
hh = args['hh']
bizdate = args['bizdate']
month = args['month']
dd = args['dd']

calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')

run(today,bizdate,month,dd,calc_time,hh,todayhh)

