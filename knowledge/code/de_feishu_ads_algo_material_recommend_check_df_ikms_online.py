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
									
    def get_wl_data(self,today,shopname):
        sql = """
        SELECT 
            a.shopname,a.material_code,a.material_name
            ,round(NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.inventory') ,0) * unitdenominator / unitmolecule) AS inventory
            ,round(NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') ,0) * unitdenominator / unitmolecule) AS trans_inventory
            ,recommendnum
            ,''
        FROM 
            alg_prd.ads_material_recommend_num_di a 
        WHERE
            a.ds = 'result'
        AND a.shopname = '{shopname}'
        AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('成品菜')
        AND status IN ('0','3')
        ORDER BY 
            a.material_code DESC
        """.format(today = today,shopname = shopname)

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
            "name": "成品菜开货核查"+month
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
            sheet_range = sheet_id+"!A"+str(pos + begin)+":H"+str(begin + page_size )
            data = data_list[begin:(begin+page_size)]
            
            self.update_rows(sheet_token,data,sheet_range)

            begin += page_size

    def add_range_columns(self,sheet_token,sheets_id):
        # 获取tenant_access_token
        tenant_access_token = self.tenant_access_token
        #print(tenant_access_token)

        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        data_json = {
        "dimension": {
            "sheetId": sheets_id,
            "majorDimension": "COLUMNS",
            "length":17
        }
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dimension_range"
        r = requests.post(url=url, headers=header, json=data_json) 
        print(r.content)          
        return False
    
    
    def del_rows(self,sheet_token,sheet_id,begin,end):
        print(begin,end)
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        
        data_json = {
            "dimension":{
                "sheetId":sheet_id,
                "majorDimension":"ROWS",
                "startIndex":begin,
                "endIndex":end
            }
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dimension_range"
        r = requests.request("DELETE",url=url, headers=header, json=data_json)    
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            return r
        return None

    def get_sheet_prop(self,sheet_token,sheet_id):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+sheet_token+"/sheets/"+sheet_id
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)
        print(r)
        if "code" in r and r["code"] == 0:
            prop = r["data"]["sheet"]
            row_count = prop["grid_properties"]["row_count"]
            return row_count
        return {}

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

    def gen_feishu_msg(self,url, t,row,hh,shopname):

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
                        "title": shopname+"成品菜开货核查",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,file_token,t,row,hh,shopname,sendurl):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(url, t,row,hh,shopname);

        #测试飞书群webhook
        # sendurl="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103"
        self.send_feishu_group(jsonArr,sendurl)


def run(today,month,dd,calc_time,hh):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    #每月1号创建一个文件夹
    if dd == '01':
        sheet.create_folder(month)

    folder_token = sheet.get_folder("成品菜开货核查"+month)

    #北京二十七店
    sheet_token = sheet.create_sheet("北京二十七店成品菜开货核查"+today,folder_token)																								
    sheets_id = sheet.create_sheets(today,sheet_token)
    data_list_wl = input.get_wl_data(today,'北京二十七店')                                                                                                                                                   						                                                        						
    if len(data_list_wl)>0:
        data_top = [["门店编码","物料编码","物料名称","库存-20点","在途库存","系统推荐开货数","门店实际开货","备注"]]
        data = data_top + data_list_wl

        sheet.write_sheet(sheet_token,sheets_id,data)
    # 发送飞书消息
    #飞书群webhook
    sendurl="https://open.feishu.cn/open-apis/bot/v2/hook/c6f3da8f-23d1-47b0-9288-7959b2031bdd"
    msg.send_feishu_msg(sheet_token,today,str(len(data_list_wl)),hh,'北京二十七店',sendurl)


    #天津十五店
    sheet_token = sheet.create_sheet("天津十五店成品菜开货核查"+today,folder_token)																								
    sheets_id = sheet.create_sheets(today,sheet_token)
    data_list_wl = input.get_wl_data(today,'天津十五店')                                                                                                                                                   						                                                        						
    if len(data_list_wl)>0:
        data_top = [["门店编码","物料编码","物料名称","库存-20点","在途库存","系统推荐开货数","门店实际开货","备注"]]
        data = data_top + data_list_wl

        sheet.write_sheet(sheet_token,sheets_id,data)
    # 发送飞书消息
    #飞书群webhook
    sendurl="https://open.feishu.cn/open-apis/bot/v2/hook/0654be3e-df74-4d42-843e-4169fe5f9c17"
    msg.send_feishu_msg(sheet_token,today,str(len(data_list_wl)),hh,'天津十五店',sendurl)


    #天津十六店
    sheet_token = sheet.create_sheet("天津十六店成品菜开货核查"+today,folder_token)																								
    sheets_id = sheet.create_sheets(today,sheet_token)
    data_list_wl = input.get_wl_data(today,'天津十六店')                                                                                                                                                   						                                                        						
    if len(data_list_wl)>0:
        data_top = [["门店编码","物料编码","物料名称","库存-20点","在途库存","系统推荐开货数","门店实际开货","备注"]]
        data = data_top + data_list_wl

        sheet.write_sheet(sheet_token,sheets_id,data)
    # 发送飞书消息
    #飞书群webhook
    sendurl="https://open.feishu.cn/open-apis/bot/v2/hook/06a5748e-e2ea-4d71-9a92-0603c88b8449"
    msg.send_feishu_msg(sheet_token,today,str(len(data_list_wl)),hh,'天津十六店',sendurl)


    #北京十七店
    # sheet_token = sheet.create_sheet("北京十七店成品菜开货核查"+today,folder_token)																								
    # sheets_id = sheet.create_sheets(today,sheet_token)
    # data_list_wl = input.get_wl_data(today,'北京十七店')                                                                                                                                                   						                                                        						
    # if len(data_list_wl)>0:
    #     data_top = [["门店编码","物料编码","物料名称","库存-20点","在途库存","系统推荐开货数","门店实际开货","备注"]]
    #     data = data_top + data_list_wl

    #     sheet.write_sheet(sheet_token,sheets_id,data)
    # # 发送飞书消息
    # #飞书群webhook
    # sendurl="https://open.feishu.cn/open-apis/bot/v2/hook/2ba46d8d-452b-4a31-91a3-32899e69f027"
    # msg.send_feishu_msg(sheet_token,today,str(len(data_list_wl)),hh,'北京十七店',sendurl)


    #北京五十三店
    sheet_token = sheet.create_sheet("北京五十三店成品菜开货核查"+today,folder_token)																								
    sheets_id = sheet.create_sheets(today,sheet_token)
    data_list_wl = input.get_wl_data(today,'北京五十三店')                                                                                                                                                   						                                                        						
    if len(data_list_wl)>0:
        data_top = [["门店编码","物料编码","物料名称","库存-20点","在途库存","系统推荐开货数","门店实际开货","备注"]]
        data = data_top + data_list_wl

        sheet.write_sheet(sheet_token,sheets_id,data)
    # 发送飞书消息
    #飞书群webhook
    sendurl="https://open.feishu.cn/open-apis/bot/v2/hook/5198ef74-51c1-49b4-bb0d-e08cd1f5f05e"
    msg.send_feishu_msg(sheet_token,today,str(len(data_list_wl)),hh,'北京五十三店',sendurl)

    #记录文件token
    # clunms = []
    # rslt = []
    # clunms.append("成品菜开货核查"+month)
    # clunms.append(folder_token)
    # clunms.append("成品菜开货核查"+today+hh)
    # clunms.append(sheet_token)
    # clunms.append(calc_time)
    # clunms.append('成品菜')
    # rslt.append(clunms)
    # o.write_table('alg_prd.ads_algo_material_recommend_check_token_di', rslt, partition='ds='+today, create_partition=True)

today = args['today']
hh = args['hh']
month = args['month']
dd = args['dd']
calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')

run(today,month,dd,calc_time,hh)

