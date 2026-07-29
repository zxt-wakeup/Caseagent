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
        sql = """
        SELECT
            store_code,
            area_city_id,
            pro_id,
            store_name,
            dish_type_children_code,
            dish_type_children_name,
            dish_code,
            dish_name,
            standard_name,
            dish_price,
            sx_effect_time,
            dish_dd,
            sale_quantity,
            neighbor_dish_code,
            neighbor_dish_name,
            re_standard_name,
            re_dish_price,
            cosine_score,
            yy_dish_code,
            yy_dish_name
        FROM alg_prd.ads_dish_new_df
        WHERE ds = {bizdate}
        """.format(bizdate = bizdate)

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

    def set_validation(self,sheet_token,sheet_id,row):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dataValidation"
        payload = json.dumps(
                {
                    "range":sheet_id+"!J2:J"+row,
                    "dataValidationType":"list",
                    "dataValidation":{
                        "conditionValues":["运营核查", "门店反馈"],
                        "options":{
                            "multipleValues":False,
                            "highlightValidData":True,
                            "colors":["#FB16C3","#FFB6C1"]
                        }
                    }
                }
        )
        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("POST",url, headers=header, data=payload)
        print(response.text)
    
    def set_validation_v2(self,sheet_token,sheet_id,row):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dataValidation"
        payload = json.dumps(
                {
                    "range":sheet_id+"!K2:K"+row,
                    "dataValidationType":"list",
                    "dataValidation":{
                        "conditionValues":["运营-库存不准", "运营-推荐偏低","运营-推荐偏高", "运营-bom缺失", "运营-损耗不准","运营-替换物料", "运营-新品干预", "运营-算法策略","运营-入参异常", "运营-门店执行问题", "运营-故障或BUG导致","运营-销售波动", "运营-活动干预", "运营-库存召回", "运营-配置问题", "运营-盘点差异", "门店-库存不准", "门店-存储空间不足", "门店-销售波动", "门店-员工餐", "门店-员工或者顾客购买", "门店-门店做活动", "门店-维护顾客", "门店-菜品下架", "门店-临时停业、装修、闭店"],
                        "options":{
                            "multipleValues":False,
                            "highlightValidData":True,
                            "colors":["#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4","#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4","#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4","#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4","#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4"]
                        }
                    }
                }
        )
        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("POST",url, headers=header, data=payload)
        print(response.text)

    def set_validation_v3(self,sheet_token,sheet_id,row):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dataValidation"
        payload = json.dumps(
                {
                    "range":sheet_id+"!L2:L"+row,
                    "dataValidationType":"list",
                    "dataValidation":{
                        "conditionValues":["是", "否"],
                        "options":{
                            "multipleValues":False,
                            "highlightValidData":True,
                            "colors":["#FB16C3","#FFB6C1"]
                        }
                    }
                }
        )
        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("POST",url, headers=header, data=payload)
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
                        "title": "新品对标品映射表",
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
        #url="https://open.feishu.cn/open-apis/bot/v2/hook/61cf1e6b-cf08-4d29-ac78-45b2ea965d97" # 测试群 算法报警群
        self.send_feishu_group(jsonArr,url)


def run(today,bizdate,month,dd,calc_time,hh,todayhh):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()
    print(1)
    #每月1号创建一个文件夹
    if dd == '01':
        sheet.create_folder(month)

    folder_token = sheet.get_folder("新品对标品映射表"+month)

    sheet_token = sheet.create_sheet("新品对标品映射表"+today,folder_token)


    #新品推荐表2
    sheets_id = sheet.create_sheets("新品对标品映射表",sheet_token)
    print(22)
    data_list_wl_data = input.get_wl_data(bizdate)  
    print(222)
    if len(data_list_wl_data)>0:
        data_top = [[ "门店编码","城市","省份","门店名称","分类编码","分类名称","菜品编码","菜品名称","规格信息","新品价格","上新时间","菜品已售天数","昨日销量","对标菜品编码","对标菜品名称","对标菜品规格","对标品价格","对标品相似度","运营干预对标品编码","运营干预对标品菜品名称"]]        
        data = data_top + data_list_wl_data
        sheet.write_sheet(sheet_token,sheets_id,data)
    	
    print(3)	
    # 发送飞书消息
    msg.send_feishu_msg(sheet_token,today,str(len(data_list_wl_data)),hh)
    # print("https://haidilao.feishu.cn/sheets/"+sheet_token)
    #记录文件token
    clunms = []
    rslt = []
    clunms.append("新品对标品映射表"+month)
    clunms.append(sheets_id)
    clunms.append("新品对标品映射表"+today+hh)
    clunms.append(sheet_token)
    clunms.append(calc_time)
    clunms.append('新品对标品信息')
    rslt.append(clunms)
    o.write_table('alg_prd.ads_algo_dish_new_db_df_check_token_di', rslt, partition='ds='+today, create_partition=True)

today = args['today']
todayhh = args['todayhh']
hh = args['hh']
bizdate = args['bizdate']
month = args['month']
dd = args['dd']

calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')

run(today,bizdate,month,dd,calc_time,hh,todayhh)

