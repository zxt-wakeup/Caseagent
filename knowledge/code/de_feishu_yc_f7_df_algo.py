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
									
    def get_wl_data_new(self,bizdate,today):
        sql = """
        WITH tb AS (
        SELECT ds
            ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS wekday
            ,store_code
            ,row_number() OVER (PARTITION BY store_code,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY ds DESC) AS rn
            ,SUM(real_qty) AS real_qty
        FROM alg_prd.ods_forecast_sale_table_basedata_di AS a
        JOIN cmdm.dim_date_ya AS c
        ON a.ds = REPLACE(SUBSTR(c.date_time,1,10),'-','')
        AND c.holiday_type NOT IN ('3','4','5','6','7','8','9','10')  
        WHERE ds >= TO_CHAR(DATEADD(TO_DATE({},'yyyymmdd'),-14,'dd'),'yyyymmdd')
        AND ds <{}
        GROUP BY ds,store_code
    )
    ,tb_re AS (
        SELECT ds
            ,wekday
            ,store_code
            ,real_qty
        FROM tb
        WHERE rn = 1
    )
    ,tb_fe AS (
        SELECT ds,store_code
            ,IF(c.holiday_type IN ('3','4','5','6','7','8','9','10'),5,WEEKDAY(TO_DATE(ds,'yyyymmdd'))) AS wekday
            ,SUM(IF(ds <= {},a.real_qty,a.forecast_qty)) AS qty  --实际销量.预测销量
            ,SUM(a.forecast_qty) AS forecast_qty  --预测销量
        FROM alg_prd.ads_forecast_table_evaluation_all_di AS a
        JOIN cmdm.dim_date_ya AS c
        ON a.ds = REPLACE(SUBSTR(c.date_time,1,10),'-','')
        WHERE ds >= TO_CHAR(DATEADD(TO_DATE({},'yyyymmdd'),-14,'dd'),'yyyymmdd')
        AND model = 'final'
        AND calc_date_t = 0
        GROUP BY ds,store_code,c.holiday_type)

    SELECT CAST({} AS INT) || '日' AS calc_date
        ,CAST(a.ds AS INT) || '日' AS ds
        ,'周' || CAST(WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) + 1 AS INT) AS wekday
        ,ROUND(SUM(a.qty)/COUNT(1),2) AS qty
        ,ROUND(SUM(a.qty)/SUM(b.real_qty),2) AS zhb
        ,ROUND(SUM(IF(a.forecast_qty>a.qty,a.forecast_qty-a.qty,0))/SUM(a.qty),4) AS pdr
        ,ROUND(SUM(IF(a.forecast_qty<a.qty,a.qty-a.forecast_qty,0))/SUM(a.qty),4) AS ndr
        ,ROUND(SUM(ABS(a.qty-a.forecast_qty))/SUM(a.qty),4) AS ddr
    FROM tb_fe AS a
    JOIN tb_re AS b
        ON a.store_code = b.store_code
        AND a.wekday = b.wekday
    GROUP BY a.ds
        ,a.wekday
    ORDER BY a.ds DESC
        """.format(bizdate,bizdate,bizdate,bizdate,today)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list


class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,bizdate):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe" ,
            "name": "预测列表"+bizdate
        })
    
        r = requests.request("POST", url, headers=header, data=data_json)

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
            sheet_range = sheet_id+"!A"+str(pos + begin)+":AK"+str(begin + page_size )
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

    def send_feishu_group(self,data,url,todayhs):
        # webhook
        url = url
        todayhs = todayhs
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self,url, row,todayhs):

        list_data=[
            [{
                "tag": "text",
                                "text": "预测天数："+row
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
                        "title": todayhs + "预测列表",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,file_token,row,todayhs):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(url,row,todayhs);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/d0d8ac45-b98b-4ffd-8728-32b76fea01a5"
        #url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103" #测试
        self.send_feishu_group(jsonArr,url,todayhs)





def run(bizdate,today,todayhs):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    #每次创建一个文件夹
    sheet.create_folder(bizdate)

    folder_token = sheet.get_folder("预测列表"+bizdate)

    sheet_token = sheet.create_sheet("预测列表",folder_token)
																									
    sheets_id = sheet.create_sheets("预测列表",sheet_token)

    data_list_wl = input.get_wl_data_new(bizdate,today)    

    if len(data_list_wl)>0:
        data_top = [['统计日','销售日','周几','销量','周同比','正向偏差率','负向偏差率','综合偏差率']]
        data = data_top + data_list_wl

        sheet.write_sheet(sheet_token,sheets_id,data)

    time.sleep(5)

    # 发送飞书消息
    msg.send_feishu_msg(sheet_token,str(len(data_list_wl)),todayhs)


bizdate = args['bizdate']
today = args['today']
todayhs = args['todayhs']


run(bizdate,today,todayhs)