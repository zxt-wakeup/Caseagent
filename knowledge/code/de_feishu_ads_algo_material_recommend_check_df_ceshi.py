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

    def get_wl_data_experiment_01(self, today):
        sql = """
            SELECT
            store_code,
            data_id,
            NVL(business_type,'-'),
            NVL(IF(source_code='','-',source_code),'-'),
            NVL(status,'-'),
            NVL(version,'-'),
            '未核查',
            NVL(recommendnum_1,'-'),
            IF(recommendunit = '','-',recommendunit),
            NVL(deliver_date,''),
            '' AS primary_cause,
            '' AS secondary_cause,
            '' AS is_sell_out,
            '' AS notes,
            rule_value ,
            store_name,
            NVL(shop_id,'-'),
            store_delivery_type,
            recent_order_forbid_date_cnt,
            non_daily_leading_time,
            date_of_stocking,
            order_type,
            inventory_level,
            parent_category_name,
            category_name,
            a.material_code,
            material_name,
            NVL(recommendnum,'-'),
            NVL(material_base_unit_name,'-'),

            NVL(surplus_available_stock,'0'),
            NVL(change_amount,'0'),
            NVL(max_inventory_date,'0'),

            NVL(real_calc_sell,'0'),
            NVL(receive,'0'),
            NVL(real_inventory,'0'),
            NVL(trans_inventory_today,'0'),
            NVL(trans_inventory_tomorrow,'0'),
            NVL(trans_inventory_all_real,'0'),

            NVL(trans_inventory_all,'0'),
            NVL(ROUND(sell_num_low,2),'0'),
            NVL(ROUND(sell_num_hight,2),'0'),
            NVL(max_qty,'-') AS max_30_sales,

            NVL(divides,'-'),
            NVL(safe_day,'0'),
            NVL(forecast,'-'),
            NVL(ROUND(reduce_last1, 2),'0')
            FROM 
            alg_prd_dev.ads_algo_material_recommend_check_df AS a
            WHERE 
            ds = {today}
            AND a.store_name IN ('北京三店','北京三十五店','北京十九店','北京九十三店','北京五十一店','北京一百零八店'
                                ,'西安十一店','西安二十六店','西安二店','西安十五店','西安二十九店','西安三十三店','西安三十八店','西安四十二店',
'西安四十七店','西安五十八店','西安六店','西安九店','西安十店','西安十三店','西安十七店','西安十九店',
'西安二十店','西安二十二店','西安二十三店','西安二十七店','西安三十四店','西安三十六店','西安三十七店','西安四十六店',
'西安四十八店','西安五十三店','西安五十五店','西安六十四店','西安四十九店','西安二十八店','武汉三十七店','漳州二店','任丘一店'
            )
            AND parent_category_name IN ('酒水')
            ORDER BY 
            store_name,material_replace_code,NVL(recommendnum,'-') DESC
        """.format(today = today)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        result = []
        for data_list_deal in data_list:
            version = str(data_list_deal[5])
            store_code = data_list_deal[0]
            material_code = data_list_deal[25]
            material_name = data_list_deal[26]
            url = "https://quickbi.haidilao.com/dashboard/view/pc.htm?pageId=cb0c15d5-d925-41b4-b03d-54d6f0f453d9&param=%5B%7B%22paramKey%22%3A%22version%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+version+"%22%7D%5D%7D%2C%7B%22paramKey%22%3A%22store_code%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+store_code+"%22%7D%5D%7D%2C%7B%22paramKey%22%3A%22material_code%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+material_code+"%22%7D%5D%7D%5D"
            suggest_qty_with_link = {
                "text": material_name,
                "link": url,
                "type": "url"
            }
            data_list_deal.append(suggest_qty_with_link)
            data_list_deal[26] = data_list_deal[-1]
            result.append(data_list_deal[1:-1])
        return result

    def get_wl_data_version2(self, today):
        sql = """
            SELECT
            store_code,
            data_id,
            NVL(business_type,'-'),
            NVL(IF(source_code='','-',source_code),'-'),
            NVL(status,'-'),
            NVL(version,'-'),
            '未核查',
            NVL(recommendnum_1,'-'),
            IF(recommendunit = '','-',recommendunit),
            NVL(deliver_date,''),
            '' AS primary_cause,
            '' AS secondary_cause,
            '' AS is_sell_out,
            '' AS notes,
            rule_value ,
            store_name,
            NVL(shop_id,'-'),
            store_delivery_type,
            recent_order_forbid_date_cnt,
            non_daily_leading_time,
            date_of_stocking,
            order_type,
            inventory_level,
            parent_category_name,
            category_name,
            a.material_code,
            material_name,
            NVL(recommendnum,'-'),
            NVL(material_base_unit_name,'-'),

            NVL(surplus_available_stock,'0'),
            NVL(change_amount,'0'),
            NVL(max_inventory_date,'0'),

            NVL(real_calc_sell,'0'),
            NVL(receive,'0'),
            NVL(real_inventory,'0'),
            NVL(trans_inventory_today,'0'),
            NVL(trans_inventory_tomorrow,'0'),
            NVL(trans_inventory_all_real,'0'),

            NVL(trans_inventory_all,'0'),
            NVL(ROUND(sell_num_low,2),'0'),
            NVL(ROUND(sell_num_hight,2),'0'),
            NVL(max_qty,'-') AS max_30_sales,

            NVL(divides,'-'),
            NVL(safe_day,'0'),
            NVL(forecast,'-'),
            NVL(ROUND(reduce_last1, 2),'0')
            FROM 
            alg_prd_dev.ads_algo_material_recommend_check_df AS a
            WHERE 
            ds = {today}
            AND a.store_name IN (
            '北京十一店','北京十七店','北京四十三店','北京五十店','北京五十五店','北京八十二店','北京七十五店',
            '沧州一店','黄骅一店','秦皇岛二店','唐山一店','唐山二店','唐山三店','天津三店','天津四店',
'天津五店','天津六店','天津七店','天津八店','天津九店','天津十店','天津十二店','天津十五店','天津十六店','天津十七店','天津十八店',
'天津二十店','天津二十一店','天津二十四店','天津二十五店','天津二十六店','天津二十八店','天津三十店','天津三十二店',
'天津三十三店','天津三十四店','天津三十五店'
            )
            AND parent_category_name IN ('酒水')
            ORDER BY 
            store_name,material_replace_code,NVL(recommendnum,'-') DESC
        """.format(today = today)



        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        result = []
        for data_list_deal in data_list:
            version = str(data_list_deal[5])
            store_code = data_list_deal[0]
            material_code = data_list_deal[25]
            material_name = data_list_deal[26]
            url = "https://quickbi.haidilao.com/dashboard/view/pc.htm?pageId=cb0c15d5-d925-41b4-b03d-54d6f0f453d9&param=%5B%7B%22paramKey%22%3A%22version%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+version+"%22%7D%5D%7D%2C%7B%22paramKey%22%3A%22store_code%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+store_code+"%22%7D%5D%7D%2C%7B%22paramKey%22%3A%22material_code%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+material_code+"%22%7D%5D%7D%5D"
            suggest_qty_with_link = {
                "text": material_name,
                "link": url,
                "type": "url"
            }
            data_list_deal.append(suggest_qty_with_link)
            data_list_deal[26] = data_list_deal[-1]
            result.append(data_list_deal[1:-1])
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
            sheet_range = sheet_id+"!A"+str(pos + begin)+":AZ"+str(begin + page_size )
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
                        "title": "酒水智能开货核查表",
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
        url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103" # 测试群 算法报警群
        self.send_feishu_group(jsonArr,url)


def run(today,bizdate,month,dd,calc_time,hh,todayhh):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    #每月1号创建一个文件夹
    if dd == '01':
        sheet.create_folder(month)

    folder_token = sheet.get_folder("智能开货核查"+month)

    sheet_token = sheet.create_sheet("智能开货核查表"+today,folder_token)
																									
    #店物料表V2
    sheets_id = sheet.create_sheets("店物料表V2",sheet_token)
    data_list_wl = input.get_wl_data_version2(todayhh)  
    if len(data_list_wl)>0:
        data_top = [[ "主键","是否直送","蜀海sku","状态码","版本号","核查状态","最终值","推荐单位","预计交货日期","一级原因","二级原因","是否售罄","备注","核查结果","门店名称","pos门店id","门店类型","备货天数","到货天数","合计到货天数","订货方式","安全库存水位","一级分类","二级分类","物料编码","物料名称","基本单位推荐开货数量","基本单位名称","计算时库存","今日盘差","盘点时间","今日实际出库","今日领用出库","实时库存","今日在途","今日已开","实时在途","在途库存","低峰日均销","高峰日均销","近30天最大日销","ABC分类","周转天数","预测值","昨日销量"]]        
        data = data_top + data_list_wl
        sheet.write_sheet(sheet_token,sheets_id,data)

    time.sleep(5)

    #北京试点01分组
    sheets_id = sheet.create_sheets("北京试点01分组",sheet_token)
    data_list_wl_data_experiment_01 = input.get_wl_data_experiment_01(todayhh)  
    if len(data_list_wl_data_experiment_01)>0:
        data_top = [[ "主键","是否直送","蜀海sku","状态码","版本号","核查状态","最终值","推荐单位","预计交货日期","一级原因","二级原因","是否售罄","备注","核查结果","门店名称","pos门店id","门店类型","备货天数","到货天数","合计到货天数","订货方式","安全库存水位","一级分类","二级分类","物料编码","物料名称","基本单位推荐开货数量","基本单位名称","计算时库存","今日盘差","盘点时间","今日实际出库","今日领用出库","实时库存","今日在途","今日已开","实时在途","在途库存","低峰日均销","高峰日均销","近30天最大日销","ABC分类","周转天数","预测值","昨日销量"]]        
        data = data_top + data_list_wl_data_experiment_01
        sheet.write_sheet(sheet_token,sheets_id,data)

    
    # 发送飞书消息
    msg.send_feishu_msg(sheet_token,today,str(len(data_list_wl)),hh)
    # print("https://haidilao.feishu.cn/sheets/"+sheet_token)
    #记录文件token
    clunms = []
    rslt = []
    clunms.append("智能开货核查"+month)
    clunms.append(folder_token)
    clunms.append("智能开货核查表"+today+hh)
    clunms.append(sheet_token)
    clunms.append(calc_time)
    clunms.append('酒水')
    rslt.append(clunms)
    # o.write_table('alg_prd.ads_algo_material_recommend_check_token_di', rslt, partition='ds='+today, create_partition=True)

today = args['today']
todayhh = args['todayhh']
hh = args['hh']
bizdate = args['bizdate']
month = args['month']
dd = args['dd']

calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')

run(today,bizdate,month,dd,calc_time,hh,todayhh)

