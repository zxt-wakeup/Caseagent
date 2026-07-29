##@resource_reference{"geo.conf"}
##@resource_reference{"fs_token.conf"}
from odps import ODPS
import math
import configparser
import requests
import os
import importlib,sys
from datetime import date, timedelta
importlib.reload(sys)
import time
import hashlib
import traceback
import csv
import uuid
import logging
import json
config = configparser.ConfigParser()
config.read("setting_alg_prd.conf")




sys.path.append(os.path.dirname(os.path.abspath('geo.conf')))
bizdate = (date.today() + timedelta(days=-1)).strftime("%Y%m%d")


#初始化参数
def init_setting(setting_file):
    cf = configparser.ConfigParser()
    cf.read(setting_file)
    # ODPS配置信息
    global ACCESS_ID,ACCESS_KEY,END_POINT,AMAP_KEY
    ACCESS_ID = cf.get("odps", "access_id")
    ACCESS_KEY = cf.get("odps", "access_key")
    END_POINT = cf.get("odps", "end_point")
    AMAP_KEY = cf.get("amap", "key")

init_setting("geo.conf")

#查询表某个分区的所有数据
def get_data_from_odps(project_name,table_name,_partition):
    odps = ODPS(ACCESS_ID, ACCESS_KEY, project=project_name, end_point=END_POINT)
    #df = DataFrame(o.get_table(tablename))  # 获取整张表
    return odps.read_table(table_name, partition=_partition)

#查询表某个分区的所有数据
def delete_partition(_project_name,_table_name,_partition):
    odps = ODPS(ACCESS_ID, ACCESS_KEY, project=_project_name, end_point=END_POINT)
    t = odps.get_table(_table_name)
    t.delete_partition(_partition, if_exists=True)

#写数据覆盖分区
def insert_overwrite_table(_project_name,_table_name,_partition,_records):
    odps = ODPS(ACCESS_ID, ACCESS_KEY, project=_project_name, end_point=END_POINT)
    t = odps.get_table(_table_name)
    t.delete_partition(_partition, if_exists=True)
    t.create_partition(_partition, if_not_exists=True)
    odps.write_table(_table_name, _records, partition=_partition)



#向分区追加数据
def insert_into_table(_project_name,_table_name,_partition,_records):
    odps = ODPS(ACCESS_ID, ACCESS_KEY, project=_project_name, end_point=END_POINT)
    odps.write_table(_table_name, _records, partition=_partition, create_partition=True)

#加载飞书多维表格参数 app_id app_secret
sys.path.append(os.path.dirname(os.path.abspath('fs_token.conf')))
def init_fs_file(fs_file):
    fs = configparser.ConfigParser()
    fs.read(fs_file)
    # ODPS配置信息
    global app_id,app_secret
    app_id = fs.get("token", "app_id")
    app_secret = fs.get("token", "app_secret")

init_fs_file("fs_token.conf")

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
            sheet_range = sheet_id+"!A"+str(pos + begin)+":AJ"+str(begin + page_size )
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
                    "range":sheet_id+"!AI2:AI"+row,
                    "dataValidationType":"list",
                    "dataValidation":{
                        "conditionValues":["异常（入参异常）", "异常","正常（符合预期的错误）","正常（库存充足无需开货）","正常（核查数=推荐数）","正常（允差率以内）","异常（允差率以外）"],
                        "options":{
                            "multipleValues":False,
                            "highlightValidData":True,
                            "colors":["#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4","#00FF7F","#F0FFF0"]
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
                    "range":sheet_id+"!AI2:AI"+row,
                    "dataValidationType":"list",
                    "dataValidation":{
                        "conditionValues":["异常（入参异常）","正常（符合预期的错误）","异常（库存不足）","异常（库存充足不需要订货）","异常（今日出库量过大）","正常"],
                        "options":{
                            "multipleValues":False,
                            "highlightValidData":True,
                            "colors":["#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4","#00FF7F"]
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
#####获取sheets
class inputData():
    def __init__(self):
        pass
    def get_sheets(self,today):
        sql = """
        SELECT sheet_token
        FROM (SELECT sheet_token
                    ,row_number() OVER (PARTITION BY ds ORDER BY etl_time DESC) AS rn
                FROM alg_prd.ads_algo_material_recommend_check_token_di
                WHERE ds = {today}
                AND type = '酒水')
        WHERE rn = 1
        """.format(today = today)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list

    #获取公共参数
    def get_public(self):
        #获取 app_access_token 请求地址
        url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
        # 请求Header（字典形式储存）
        header_app = {"content-type":"application/json; charset=utf-8"}
        # 请求Body（字典形式储存）
        post_data_app = { "app_id": app_id,
                    "app_secret": app_secret}
        # 发送POST请求
        r_app = requests.post(url_app, post_data_app, header_app)
        #获取tenant_access_token
        tenant_access_token = r_app.json()['tenant_access_token']
        return tenant_access_token

    #获取sheetid
    def get_sheet_token(self,tenant_access_token,sheet_token):
        #sheet_id = '36ZTkQ'

        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+ sheet_token +"/sheets/query"
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)

        if "code" in r and r["code"] == 0:
            prop = r["data"]["sheets"]
            sum_h = 0
            for item in prop:
                if str(item["title"]) == '店物料表V2':
                    sheetid = str(item["sheet_id"])
                    print(sheetid)
                    break
        return sheetid

    def del_rows(self,tenant_access_token,sheet_token,sheet_id,begin,end):
        print(begin,end)
        i = math.ceil(end/4000)
        y = end%4000
        print(i)
        t = 1
        r = ''
        while t <= i:
            if t == i:
                x = y
            else:
                x = 4000
            header = {
            "content-type": "application/json",
            "Authorization": "Bearer " + tenant_access_token
            }
            
            data_json = {
                "dimension":{
                    "sheetId":sheet_id,
                    "majorDimension":"ROWS",
                    "startIndex":1,
                    "endIndex":x
                }
            }
            
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dimension_range"
            r = requests.request("DELETE",url=url, headers=header, json=data_json)    
            r = json.loads(r.content)
            print(x)
            t+=1
            print(r)
        if "code" in r and r["code"] == 0:
            return r
        return None

    def get_sheet_prop(self,tenant_access_token,sheet_token,sheet_id):
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+sheet_token+"/sheets/"+sheet_id
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            prop = r["data"]["sheet"]
            row_count = prop["grid_properties"]["row_count"]
            return row_count
        return {}

    def update_rows(self,tenant_access_token,sheet_token,data_list,sheet_range):
        # 获取tenant_access_token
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

    def write_sheet(self,tenant_access_token,sheet_token,sheet_id,data_list):
        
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
            sheet_range = sheet_id+"!A"+str(pos + begin)+":AJ"+str(begin + page_size )
            data = data_list[begin:(begin+page_size)]
            
            self.update_rows(tenant_access_token,sheet_token,data,sheet_range)

            begin += page_size

    def set_validation_v2(self,tenant_access_token,sheet_token,sheet_id,row):
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dataValidation"
        payload = json.dumps(
                {
                    "range":sheet_id+"!AI2:AI"+row,
                    "dataValidationType":"list",
                    "dataValidation":{
                        "conditionValues":["异常（入参异常）","正常（符合预期的错误）","异常（库存不足）","异常（库存充足不需要订货）","异常（今日出库量过大）","正常"],
                        "options":{
                            "multipleValues":False,
                            "highlightValidData":True,
                            "colors":["#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4","#00FF7F"]
                        }
                    }
                }
        )
        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("POST",url, headers=header, data=payload)
        print(response.text)

        
    def get_wl_data_new(self,today):
        sql = """
        SELECT shop_name,
            shop_id,
            category_name,
            material_code,
            material_name,
            IF(bussiness_type = 'nan','-',bussiness_type),
            source_code,
            status,
            a.version,
            check_result,
            check_status,
            recommend,
            recommend_unit,
            recommend_base,
            material_base_unit,
            inventory,
            count_inventory,
            real_out,
            receive_out,
            real_inventory,
            trans_inventory_today,
            trans_inventory_tomorrow,
            trans_inventory_all_real,
            truns_inventory,
            low_peaks,
            high_peaks,
            max_30_sales,
            goods_cat,
            turnover_day,
            for_qty,
            reduce_last1,
            response_msg
            FROM alg_prd.dwd_feishu_material_recommend_check_df a
            WHERE ds = {today}
            AND type = 'beverage'
            AND EXISTS(SELECT 1 FROM alg_prd.src_feishu_extract_material_recommend_check_df AS b  
                        WHERE b.hs = MAX_PT('alg_prd.src_feishu_extract_material_recommend_check_df')
                        AND b.type = 'beverage'
                        AND a.version = b.version
                        )
        """.format(today = today)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list


def ret(today):
    input = inputData()
    sheet = feishuSheet()

    get_sheets = input.get_sheets(today)
    sheet_token = str(get_sheets[0][0])
    tenant_access_token = input.get_public()
    # sheet_id = input.get_sheet_token(tenant_access_token,sheet_token)
    # #input.get_value(tenant_access_token,sheet_token,sheet_id,today)
    
    #店物料表V2
    sheets_id = sheet.create_sheets("店物料表V3(下单后)",sheet_token)
    print(sheet_token)
    print(sheets_id)
    data_list_wl = input.get_wl_data_new(today)                                                                                                                                                   						                                                        						
    if len(data_list_wl)>0:
        data_top = [["门店名称","pos门店id","二级分类","物料编码","物料名称","是否直送","蜀海sku","状态码","版本号","核查结果","核查状态","最终值","推荐单位","基本单位推荐开货数量","基本单位名称","计算时库存","今日盘差","今日实际出库","今日领用出库","实时库存","今日在途","今日已开","实时在途","在途库存","低峰日均销","高峰日均销","近30天最大日销","ABC分类","周转天数","预测值","昨日销量","下单状态"]]
        data = data_top + data_list_wl
        # row = input.get_sheet_prop(tenant_access_token,sheet_token,sheet_id)
        # begin = 1
        # if row > 0:
        #     end = int(row) - 1
        #     r = input.del_rows(tenant_access_token,sheet_token,sheet_id,begin,end)
        # print(data)
        # input.write_sheet(tenant_access_token,sheet_token,sheet_id,data)
        sheet.write_sheet(sheet_token,sheets_id,data)
        # input.set_validation_v2(tenant_access_token,sheet_token,sheet_id,str(len(data)))


today = args['today']

print(today)
ret(today)


