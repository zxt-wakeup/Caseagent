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
									
    def get_wl_data_new(self,bizdate):
        sql = """        
        select
            a.ds AS datatime
            ,a.store_code
            ,st.store_name
            ,st.manager_region_name
            ,st.city_name
            ,dc.area
            ,CAST(a.forecast_qty AS STRING) AS forecast_qty1
            ,CAST(a.real_qty AS STRING) AS real_qty1
            ,CAST(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0)/a.real_qty AS STRING) AS pdr
            ,CAST(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0)/a.real_qty AS STRING) AS ndr
            ,CAST(ABS(a.real_qty-a.forecast_qty)/a.real_qty AS STRING) AS ddr
            ,CAST(b1.forecast_qty AS STRING) AS forecast_qty2
            ,CAST(b1.real_qty AS STRING)  AS real_qty2
            ,CAST(b2.forecast_qty AS STRING) AS forecast_qty3
            ,CAST(b2.real_qty AS STRING) AS real_qty3
            ,CAST(b3.forecast_qty AS STRING) AS forecast_qty4
            ,CAST(b3.real_qty AS STRING) AS real_qty4
            ,CAST(t.forecast_qty AS STRING) AS forecast_qty5
            ,CAST(t1.forecast_qty AS STRING) AS forecast_qty6
            ,CAST(t2.forecast_qty AS STRING) AS forecast_qty7
        FROM 
            (SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
            FROM alg_prd.ads_forecast_table_evaluation_di 
            WHERE ds = REPLACE(SUBSTR(DATEADD(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'),-1,'dd'),1,10),'-','')
            AND model = 'final'
            GROUP BY store_code,ds
            ) a 
        JOIN cmdm.dim_pub_store_basic AS st
            ON a.store_code = st.store_code
            AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
            AND st.store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        LEFT JOIN udi.ods_chain_scm_white_shop_list_receive_df AS dc
            ON dc.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
            AND st.store_name = dc.shop_name
        LEFT JOIN (SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
                FROM alg_prd.ads_forecast_table_evaluation_di
                WHERE ds = REPLACE(SUBSTR(DATEADD(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'),-2,'dd'),1,10),'-','')
                AND model = 'final'
                GROUP BY store_code,ds
                ) b1 
            ON a.store_code = b1.store_code
        LEFT JOIN (SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
                FROM alg_prd.ads_forecast_table_evaluation_di
                WHERE ds = REPLACE(SUBSTR(DATEADD(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'),-3,'dd'),1,10),'-','')
                AND model = 'final'
                GROUP BY store_code,ds
                ) b2 
            ON a.store_code = b2.store_code
        LEFT JOIN (SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
                FROM alg_prd.ads_forecast_table_evaluation_di
                WHERE ds = REPLACE(SUBSTR(DATEADD(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'),-4,'dd'),1,10),'-','')
                AND model = 'final'
                GROUP BY store_code,ds
                ) b3 
            ON a.store_code = b3.store_code
        LEFT JOIN (SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
                FROM alg_prd.ads_forecast_table_evaluation_di
                WHERE ds = REPLACE(SUBSTR(GETDATE(),1,10),'-','')
                AND model = 'final'
                GROUP BY store_code,ds
                ) t
            ON a.store_code = t.store_code
        LEFT JOIN (SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
                FROM alg_prd.ads_forecast_table_evaluation_di
                WHERE ds = REPLACE(SUBSTR(DATEADD(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'),+1,'dd'),1,10),'-','')
                AND model = 'final'
                GROUP BY store_code,ds
                ) t1 
            ON a.store_code = t1.store_code
        LEFT JOIN (SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
                FROM alg_prd.ads_forecast_table_evaluation_di
                WHERE ds = REPLACE(SUBSTR(DATEADD(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'),+2,'dd'),1,10),'-','')
                AND model = 'final'
                GROUP BY store_code,ds
                ) t2 
            ON a.store_code = t2.store_code
        ORDER BY ABS(a.real_qty-a.forecast_qty)/a.real_qty DESC LIMIT 100
        """.format(bizdate = bizdate)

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
            "name": "预测门店偏差TOP100"+bizdate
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
                                "text": "预测偏差top100"
                            },
                            {
                                "tag": "a",
                                "text": "请查看",
                                "href": url
                            },
                            {
                                "tag": "at",
                                "user_id": "6g7gg24e"
                            },
                            {
                                "tag": "at",
                                "user_id": "gg3d64bf"
                            },
                            {
                                "tag": "at",
                                "user_id": "42685a1c"
                            },
                            {
                                "tag": "at",
                                "user_id": "8c39cffc"
                            }
                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": todayhs + "预测偏差TOP100",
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





def run(bizdate,todayhs):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    #每次创建一个文件夹
    sheet.create_folder(bizdate)

    folder_token = sheet.get_folder("预测偏差TOP100门店"+bizdate)

    sheet_token = sheet.create_sheet("预测偏差TOP100门店",folder_token)
																									
    sheets_id = sheet.create_sheets("预测偏差TOP100门店",sheet_token)

    data_list_wl = input.get_wl_data_new(bizdate)    

    if len(data_list_wl)>0:
        data_top = [["业务日期","门店编码","门店名称","大区经理","城市","大仓","T日预测桌数","T日实际桌数","正向偏差率","负向偏差率","综合偏差率","T-1预测桌数","T-1实际桌数","T-2预测桌数","T-2实际桌数","T-3预测桌数","T-3实际桌数","T+1预测桌数","T+2预测桌数","T+3预测桌数"]]
        data = data_top + data_list_wl

        sheet.write_sheet(sheet_token,sheets_id,data)

    time.sleep(5)

    # 发送飞书消息
    msg.send_feishu_msg(sheet_token,str(len(data_list_wl)),todayhs)


bizdate = args['bizdate']
todayhs = args['todayhs']


run(bizdate,todayhs)