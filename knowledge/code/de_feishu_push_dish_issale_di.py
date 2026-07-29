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
    header_app = {"content-type": "application/json; charset=utf-8"}
    post_data_app = {"app_id": app_id,
                     "app_secret": app_secret}
    r_app = requests.post(url_app, post_data_app, header_app)
    global tenant_access_token
    tenant_access_token = r_app.json()['tenant_access_token']
    return tenant_access_token

class inputData():
    def __init__(self):
        pass
									
    def get_wl_data_new(self,todayhh):
        sql = """
            SELECT
                pos_store_id,
                store_code,
                store_name,
                material_code,
                material_name,
                parent_category_name,
                materia_group_code,
                group_name,
                is_sale,
                dish_code,
                dish_name
            FROM alg_prd.ads_algo_notin_freq_in_yyconf_df
                WHERE ds={todayhh}
                and is_sale = 'Y'
        """.format(todayhh=todayhh)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list
    
    def get_wl_data_new1(self,todayhh):
        sql = """
            with table1 as (
            select  a.store_code,a.materia_group_code
            FROM alg_prd.ads_algo_yy_config_category_details a
            where EXISTS (
                select 1
                from alg_prd.ads_algo_freq_store_category_detail b
                where b.ds = '{todayhh}'
                and a.store_code = b.store_code
                and a.materia_group_code = b.materia_group_code
            )
            and  a.ds = '{todayhh}'
            and a.parent_category_name not in ('火锅底料','酒水','员工餐','成品菜')
            GROUP BY a.store_code,a.materia_group_code
            )
            select count(*) from table1
        """.format(todayhh=todayhh)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        return data.values.tolist()[0][0] if not data.empty else 0
    
    # def get_wl_data_new2(self,todayhh):
    #     sql = """
    #         SELECT COUNT(*) FROM (
    #             SELECT 
    #                 store_code,
    #                 COALESCE(material_replace_code, material_code) AS material_replace_code  -- 空值替换
    #             FROM alg_prd.ads_algo_material_recommend_check_df
    #             WHERE ds = '{todayhh}'
    #             AND parent_category_name NOT IN ('火锅底料', '酒水', '员工餐', '成品菜')
    #             GROUP BY 
    #                 store_code,
    #                 COALESCE(material_replace_code, material_code)  -- 确保分组逻辑一致
    #         ) sub;
    #     """.format(todayhh=todayhh)

    #     with o.execute_sql(sql).open_reader() as reader:
    #         data = reader.to_pandas()
        
        return data.values.tolist()[0][0] if not data.empty else 0
    def get_wl_data_new3(self,todayhh):
        sql = """
            SELECT count(*)
            FROM alg_prd.ads_algo_notin_freq_in_yyconf_df
            where ds={todayhh}
            and is_sale = 'Y'
        """.format(todayhh=todayhh)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        return data.values.tolist()[0][0] if not data.empty else 0

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,today):
        tenant_access_token = self.tenant_access_token
        header = {"Authorization": "Bearer " + tenant_access_token}
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe",
            "name": "预测列表"+today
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
            return sheet_token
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
        url = f"https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/{sheet_token}/sheets_batch_update"
        
        r = requests.request("POST",url, headers=header, data=data)
        r = json.loads(r.content)
        if "code" in r and r["code"] == 0:
            return r["data"]["replies"][0]["addSheet"]["properties"]["sheetId"]
        return None

    def update_rows(self,sheet_token,data_list,sheet_range):
        tenant_access_token = self.tenant_access_token
        header = {
            "content-type": "application/json",
            "Authorization": "Bearer " + tenant_access_token
        }

        data_json = {"valueRange": {"range": sheet_range, "values": data_list}}
        url = f"https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/{sheet_token}/values_prepend"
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
            sheet_range = f"{sheet_id}!A{pos + begin}:AK{begin + page_size}"
            data = data_list[begin:(begin+page_size)]
            self.update_rows(sheet_token, data, sheet_range)
            begin += page_size

    def set_pri(self,token):
        tenant_access_token = self.tenant_access_token
        header = {"Authorization": "Bearer " + tenant_access_token}
        url = f"https://open.feishu.cn/open-apis/drive/v1/permissions/{token}/public?type=sheet"
        payload = json.dumps({
            "comment_entity": "anyone_can_edit",
            "external_access": True,
            "invite_external": True,
            "link_share_entity": "tenant_editable",
            "security_entity": "anyone_can_edit",
            "share_entity": "anyone"
        })
        requests.request("PATCH", url, headers=header, data=payload)

    def get_folder(self,name):
        root_folder_token = "fldcnGmrPCur9cRUt8G3HyC7EIe"
        tenant_access_token = self.tenant_access_token
        header = {"Authorization": "Bearer " + tenant_access_token}
    
        url = f"https://open.feishu.cn/open-apis/drive/v1/files?folder_token={root_folder_token}"
        r = requests.request("GET", url, headers=header).json()
        if r["code"] != 0: return None
    
        for file in r["data"]["files"]:
            if file["type"] == "folder" and file["name"] == name:
                return file["token"]
    
        # Create new folder if not exist
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": root_folder_token,
            "name": name
        })
        r = requests.request("POST", url, headers=header, data=data_json).json()
        return r["data"]["token"] if r["code"] == 0 else None

class sendMsg():
    def __init__(self):
        pass

    def send_feishu_group(self,data,url):
        header = {"Content-type": "application/json; charset=utf-8"}
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self, url, count1, count3, todayhh):
        content = [[
            {
                "tag": "text",
                "text": f"总配置店物料种类数：{count1}\n被开货频率过滤但有菜品在售：{count3}\n"
            },
            {
                "tag": "a",
                "text": "查看明细",
                "href": url
            }
        ]]
        data = {
            "msg_type": "post",
            "content": {
                "post": {
                    "zh_cn": {
                        "title": f"{todayhh} 开货频率过滤的店物料种类对应菜品在售报警",
                        "content": content
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self, file_token, count1, count3, todayhh):
        url = f"https://haidilao.feishu.cn/sheets/{file_token}"
        json_data = self.gen_feishu_msg(url, count1, count3, todayhh)
        #webhook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/6c4a9812-ae50-43ab-b9a8-904f91331d7d"
        webhook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"
        self.send_feishu_group(json_data, webhook_url)

def run(today,todayhh):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    # 获取数据
    data_list_wl = input.get_wl_data_new(todayhh)
    count1 = input.get_wl_data_new1(todayhh)
    #count2 = input.get_wl_data_new2(todayhh)
    count3 = input.get_wl_data_new3(todayhh)
    # 创建目录和表格
    folder_token = sheet.get_folder(f"店物料种类数提前报警需求：{today}")
    sheet_token = sheet.create_sheet("店物料种类数差异明细表", folder_token)
    sheets_id = sheet.create_sheets("明细数据", sheet_token)

    # 写入数据
    if len(data_list_wl) > 0:
        data_top = [['门店id','门店编码','门店名称','物料编码','物料名称','一级父项分类','物料集编码','物料集名称','是否在售','菜品编码','菜品名称']]
        data = data_top + data_list_wl
        sheet.write_sheet(sheet_token, sheets_id, data)

    time.sleep(5)
    msg.send_feishu_msg(sheet_token, count1, count3, todayhh)

# 参数示例（实际应从外部传入）

today = args['today']
todayhh = args['todayhh']


run(today,todayhh)