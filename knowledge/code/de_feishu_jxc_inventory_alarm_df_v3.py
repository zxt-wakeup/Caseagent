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
									
    def get_wl_data_new(self,bizdate,manager_region_name,today):
        sql = """
        SELECT store_name
        ,material_name
        ,yy
        ,warehouse
    FROM (SELECT store_name
                ,concat_ws(',', collect_list(material_name)) AS material_name
                ,yy
                ,warehouse
            FROM (SELECT store_name
                            ,material_type AS material_name
                            ,'未盘点' AS yy
                            ,warehouse
                        FROM alg_prd.ads_jxc_inventory_alarm_df_v2 AS a
                        WHERE ds = {}
                        AND material_type = '酒水'
                        AND NOT EXISTS(SELECT 1
                                        FROM alg_prd.ads_jxc_inventory_alarm_df_v2 AS b
                                        WHERE b.inventory_date_last IS NOT NULL
                                          AND b.ds = {}
                                          AND b.material_type = '酒水'
                                          AND a.store_code = b.store_code
                                          AND a.material_type = b.material_type                        
                        )
                        GROUP BY store_name
                                ,material_type
                                ,warehouse)
            GROUP BY store_name
                ,yy
                ,warehouse
            UNION ALL
            SELECT store_name
                ,material_name
                ,'盘点早于收货' AS yy
                ,warehouse
            FROM alg_prd.ads_jxc_inventory_alarm_df_v2
            WHERE ds = {}
            AND if_case = 1
            AND material_type = '酒水'
            ORDER BY store_name
        )
        WHERE warehouse = '{}'
        """.format(bizdate,bizdate,bizdate,manager_region_name)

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
                                "text": "酒水盘点报警数量:"+row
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
                        "title": todayhs + "酒水盘点报警列表",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,file_token,row,todayhs,urlhh):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(url,row,todayhs);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/d0d8ac45-b98b-4ffd-8728-32b76fea01a5"
        #url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103" #测试
        self.send_feishu_group(jsonArr,urlhh,todayhs)





def run(bizdate,today,todayhs,tohs,bzds,region_list):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    
    for region in region_list:
        manager_region_name = region[0]
        print(manager_region_name)
        url = region[1]
        if tohs == '13':
            print(tohs)
            #每次创建一个文件夹
            sheet.create_folder(bizdate)

            folder_token = sheet.get_folder("酒水盘点报警信息列表"+bizdate)

            sheet_token = sheet.create_sheet("酒水盘点报警信息",folder_token)
                                                                                                            
            sheets_id = sheet.create_sheets("酒水盘点报警信息",sheet_token)

            data_list_wl = input.get_wl_data_new(bizdate,manager_region_name,today)    

            print(len(data_list_wl))
            if len(data_list_wl)>0:
                data_top = [['门店名称','物料名称/分类','报警原因','地区']]
                data = data_top + data_list_wl

                sheet.write_sheet(sheet_token,sheets_id,data)
                # 发送飞书消息
                msg.send_feishu_msg(sheet_token,str(len(data_list_wl)),todayhs,url)
            time.sleep(5)

            


bizdate = args['bizdate']
today = args['today']
todayhs = args['todayhs']
tohs = args['tohs']
bzds = args['bzds']

region_list = [['测试','https://open.feishu.cn/open-apis/bot/v2/hook/b12cab30-3789-4751-a7ef-06e2d5d6f5ad']
              ,['北京区','https://open.feishu.cn/open-apis/bot/v2/hook/87bfa89d-6fb4-470b-ae32-e20a409a44e4']
              ,['天津区','https://open.feishu.cn/open-apis/bot/v2/hook/775c3bea-7942-44e8-8fe9-69b02b9d4504']
              ,['重庆区','https://open.feishu.cn/open-apis/bot/v2/hook/5428de98-b632-4254-8ceb-26ccc24693cb']
              ,['杭州区','https://open.feishu.cn/open-apis/bot/v2/hook/761cb521-5a18-430f-9caf-f8a0888e6d3e']
              ,['海南区','https://open.feishu.cn/open-apis/bot/v2/hook/80bc80e6-f003-4ee5-8d7c-e98d137f56e2']
              ,['宝山区','https://open.feishu.cn/open-apis/bot/v2/hook/6b450969-b159-45b6-96d7-17405fb4b917']
              ,['长沙区','https://open.feishu.cn/open-apis/bot/v2/hook/556cd22a-a49c-42b0-9c76-31debad381e1']
              ,['苗哥区','https://open.feishu.cn/open-apis/bot/v2/hook/d75a458b-0372-4134-88ee-5094beb3c768']
              ,['朱姐区','https://open.feishu.cn/open-apis/bot/v2/hook/e9c5c8c3-37b8-4022-8c6b-bea8d5395f83']
              ,['昆明区','https://open.feishu.cn/open-apis/bot/v2/hook/7e230c90-fa5b-4ee5-9a6b-1c9be19c14de']
              ,['王姐区','https://open.feishu.cn/open-apis/bot/v2/hook/e09a95fa-873d-414b-80ff-24c20848a1b6']
              ,['徐姐区','https://open.feishu.cn/open-apis/bot/v2/hook/d94829f8-d315-41f9-a79a-94936340552e']
            ,['邵老师区','https://open.feishu.cn/open-apis/bot/v2/hook/3c2f6353-ddc6-41c0-9cf2-57aa0a2c923e']
            ]

run(bizdate,today,todayhs,tohs,bzds,region_list)