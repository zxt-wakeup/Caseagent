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
            store_name,
            NVL(shop_id,'-'),
            category_name,
            a.material_code,
            material_name,
            NVL(business_type,'-'),
            NVL(IF(source_code='','-',source_code),'-'),
            NVL(status,'-'),
            NVL(version,'-'),
            CASE 
                WHEN a.status = 1 THEN '异常（入参异常）'
                WHEN a.status = 2 THEN '正常（符合预期的错误）'
                WHEN a.status IN (0,3) AND (surplus_available_stock + trans_inventory_all + recommendnum) < (sell_num_hight * 3) THEN '异常（库存不足）'
                WHEN a.status IN (0,3) AND (surplus_available_stock + trans_inventory_all ) > (sell_num_hight * 4) AND recommendnum > 0 THEN '异常（库存充足不需要订货）'
                WHEN a.status IN (0,3) AND real_calc_sell > sell_num_hight THEN '异常（今日出库量过大）'
                ELSE '正常'
            END ,
            '未核查',
            NVL(recommendnum_1,'-'),
            IF(recommendunit = '','-',recommendunit),
            NVL(recommendnum,'-'),
            NVL(material_base_unit_name,'-'),

            NVL(surplus_available_stock,'0'),
            NVL(change_amount,'0'),
            
            NVL(real_calc_sell,'0'),
            NVL(receive,'0'),
            NVL(real_inventory,'0'),
            NVL(trans_inventory_all_real,'0'),

            NVL(trans_inventory_all,'0'),
            NVL(ROUND(sell_num_low,2),'0'),
            NVL(ROUND(sell_num_hight,2),'0'),
            NVL(max_qty,'-') AS max_30_sales,

            NVL(divides,'-'),
            NVL(safe_day,'0'),
            NVL(forecast,'-'),
            NVL(reduce_last1,'0')
        FROM 
            alg_prd.ads_algo_material_recommend_check_df AS a
        WHERE 
            ds = {today}
        AND a.store_name IN ('西安十一店','西安四十七店','西安三十八店')
        AND parent_category_name IN ('火锅底料')
        ORDER BY 
            NVL(recommendnum,'-') DESC
        """.format(today = today)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,title,month):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe" ,
            "name": "智能开货核查"+title+month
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
                                "text": "@李阳 " +t+"日数据已更新！"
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
                        "title": "西安锅底试点开货推荐数",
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

    sheet_token = "GF9BsoSHAhraFOtehawcZvcjnrh"
    sheets_id = "033bee"

    data = input.get_data(today) 

    sheet.write_sheet(sheet_token,sheets_id,data,'AC'+str(len(data)+1))

    # 发送飞书消息
    # msg.send_feishu_msg(sheet_token,today,str(len(data)))




today = args['today']

run(today)

