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
    def get_data(self,today):
        sql = """
        SELECT 
            orderdate,shopname,a.material_code,a.material_name
            ,recommendunit
            ,NVL(round((GET_JSON_OBJECT(calc_log,'$.fc_inv.inventory') * unit_denominator ) / unit_molecule,2),'-') AS inventory
            ,NVL((GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') * unit_denominator ) / unit_molecule,'-') AS trans_inventory
            ,recommendnum
        FROM 
            alg_prd.ads_material_recommend_num_di a 
        LEFT JOIN 
            (SELECT 
                DISTINCT 
                material_unit_code,material_code,unit_denominator ,unit_molecule 
            FROM 
                alg_prd.dwd_jxc_scm_stock_material_unit_df a 
            LEFT JOIN 
                (SELECT 
                    msehi AS unit_code -- 单位编码
                    ,mseht AS unit_name -- 单位名称
                FROM udi.ods_caiwu_t006a_df 
                WHERE ds = MAX_PT ('udi.ods_caiwu_t006a_df')
                AND spras = '1'
                GROUP BY msehi,mseht
                ) b 
            ON  a.material_base_unit_code = b.unit_code
            WHERE 
                ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
            ) b 
        ON a.material_code = b.material_code
        AND a.recommendunitcode = b.material_unit_code
        WHERE
            a.ds = 'result'
        AND a.shopname IN ('上海三十四店','上海四十九店')
        AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('常温','冷藏','冷冻')
        AND status in ('0','3')
        ORDER BY 
            recommendnum DESC
        """
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list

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
        print(header)
        print(data_json)
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_prepend"
        print(url)
        r = requests.post(url=url, headers=header, json=data_json) 
        print(r.content) 
        return False

    def write_sheet(self,sheet_token,sheet_id,data_list,row):
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        data_len = len(data_list)
        begin = 0
        end = data_len

        while begin < end:
            page_size = 4000 if end - begin > 4000 else end - begin           
            sheet_range = sheet_id+"!A2:"+row
            data = data_list[begin:(begin+page_size)]
            self.update_rows(sheet_token,data,sheet_range)
            begin += page_size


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

    def gen_feishu_msg(self,url, t,row):

        list_data=[
            [{
                "tag": "text",
                                "text": "@蔡豆豆 " +t+"日数据已更新！"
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
                        "title": "上海冻品试点开货推荐数",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,file_token,t,row):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(url, t,row);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"
        self.send_feishu_group(jsonArr,url)


def run(today):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    sheet_token = "shtcnevL8XzYdMAIXxfbeZSxiBb"
    sheets_id = "8bb1a1"

    data = input.get_data(today) 

    sheet.write_sheet(sheet_token,sheets_id,data,'H'+str(len(data)+1))

    # 发送飞书消息
    msg.send_feishu_msg(sheet_token,today,str(len(data)))




today = args['today']

run(today)

