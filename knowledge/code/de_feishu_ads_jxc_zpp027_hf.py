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
        WITH 
        ------门店区域BOM
        md AS (SELECT a.store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
                FROM cmdm.dim_pub_store_basic_lite a
                LEFT JOIN udi.ods_supply_td_shop_df AS b
                    ON a.store_name = b.store_name
                AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
                WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
                AND a.store_type = '大陆')
        ,st AS (
            SELECT --门店
                md.store_code,md.store_name,bom_relate_id,dish_code
                ,3 AS rn --将门店级别设置为3
            FROM 
                udi.src_aidish_pro_bom_area_df AS a --bom区域
            JOIN md
            ON a.area_name = md.store_name
            WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
            AND a.ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
            AND a.change_status = "1" 
            --AND a.nation_code = 'CN'
            AND channel_code = 'POS'
            AND a.dr ='N')
        ,ct AS (SELECT --城市
                md.store_code,bom_relate_id,dish_code
                ,2 AS rn
            FROM 
                udi.src_aidish_pro_bom_area_df AS a
            JOIN md
            ON a.area_code = md.city_id
            WHERE a.area_type = 2
            AND a.ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
            AND a.change_status = "1" 
            --AND a.nation_code = 'CN'
            AND channel_code = 'POS'
            AND a.dr ='N')
        ,cou AS (SELECT --全国
                md.store_code,bom_relate_id,dish_code
                ,1 AS rn 
            FROM 
                udi.src_aidish_pro_bom_area_df AS a
            JOIN md
            ON IF(a.area_code = '',1,1) = md.cou
            WHERE a.area_type = 1
            AND a.ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
            AND a.change_status = "1" 
            --AND a.nation_code = 'CN'
            AND channel_code = 'POS'
            AND a.dr ='N')
        ,d_bom AS (
            SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
            UNION ALL
            SELECT store_code,bom_relate_id,dish_code,rn FROM ct
            UNION ALL
            SELECT store_code,bom_relate_id,dish_code,rn FROM cou
        )
        ------非锅底类菜品
        ,tb_fgd AS (SELECT b.material_code
                        FROM 
                            (SELECT 
                                store_code,bom_relate_id,dish_code
                                ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn 
                            FROM 
                                d_bom
                            ) a 
                        INNER JOIN 
                            (SELECT 
                                bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                                ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                                ,priority
                                -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                            FROM 
                                udi.src_aidish_pro_bom_stock_consume_df 
                            WHERE 
                                ds = MAX_PT('udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
                            ) b
                        ON  a.bom_relate_id = b.bom_relate_id
                        AND a.rn = 1
                        -- AND b.rn = 1
                        )
        ,customer_product AS 
            (SELECT sap_code 
            FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
                WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
                AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
            GROUP BY sap_code
            )
        SELECT b.parent_category_name
            ,b.category_name
            ,b.storage_mode_label
            ,CAST(CAST(matnr AS BIGINT) AS STRING) AS matnr
            ,b.material_name
        FROM udi.src_jxc_zpp027_hf AS a
        -----限制物料分类 
        JOIN alg_prd.ads_jxc_material_grading_df AS b
        ON CAST(CAST(matnr AS BIGINT) AS STRING) = b.material_code
        AND b.ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
        AND b.parent_category_id IN ('110','C25A97FCD00000008E0000000035700A','115','113','111','112')
        WHERE hs = MAX_PT('udi.src_jxc_zpp027_hf')
        AND matnr IS NOT NULL
        -----限制未配置BOM物料
        AND CAST(CAST(matnr AS BIGINT) AS STRING) NOT IN (SELECT material_code FROM tb_fgd)
        -----限制可开货物料
        AND CAST(CAST(matnr AS BIGINT) AS STRING) IN (SELECT sap_code FROM customer_product)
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
            "name": "物料新增报警"+bizdate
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

    def send_feishu_group(self,data,url):
        # webhook
        url = url
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self,url, row):

        list_data=[
            [{
                "tag": "text",
                                "text": "物料数量："+row
                            },
                            {
                                "tag": "a",
                                "text": "请查看",
                                "href": url
                            },
                            {
                                "tag": "at",
                                "user_id": "42685a1c"
                            },
                            {
                                "tag": "at",
                                "user_id": "4f8afcdc"
                            }
                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": "物料新增列表",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,file_token,row):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(url,row);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/a33ff4e0-4903-4e33-8cc6-67626ff65bb0"
        #url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103" #测试
        self.send_feishu_group(jsonArr,url)




def run(bizdate):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    #每次创建一个文件夹
    sheet.create_folder(bizdate)

    folder_token = sheet.get_folder("物料新增列表"+bizdate)

    sheet_token = sheet.create_sheet("物料新增列表",folder_token)
																									
    sheets_id = sheet.create_sheets("物料新增列表",sheet_token)

    data_list_wl = input.get_wl_data_new(bizdate)    

    if len(data_list_wl)>0:
        data_top = [["物料一级分类","物料二级分类","温层","物料编码","物料名称"]]
        data = data_top + data_list_wl

        sheet.write_sheet(sheet_token,sheets_id,data)

    time.sleep(5)

    # 发送飞书消息
    msg.send_feishu_msg(sheet_token,str(len(data_list_wl)))


bizdate = args['bizdate']


run(bizdate)