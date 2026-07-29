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
 
    def get_wl_data(self, todayhh):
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
            '运营核查' AS primary_cause,
            '' AS secondary_cause,
            '' AS is_sell_out,
            '' AS notes,
            CASE 
                WHEN a.status = 1 THEN '异常（入参异常）'
                WHEN a.status = 2 THEN '正常（符合预期的错误）'
                WHEN a.status IN (0,3) AND real_calc_sell > sell_num_hight THEN '异常（今日出库量过大）'
                WHEN a.status IN (0,3) AND a.divides = 'A' AND recommendnum > 0 AND ((real_inventory + trans_inventory_today + trans_inventory_tomorrow) > (sell_num_hight * 6) or (real_inventory + trans_inventory_today + trans_inventory_tomorrow) <= (sell_num_hight * 6) AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow) > (max_qty * 3)) THEN '异常（库存充足不需要订货）'
                WHEN a.status IN (0,3) AND a.divides IN ('B','C') AND recommendnum > 0 AND ((real_inventory + trans_inventory_today + trans_inventory_tomorrow) > (sell_num_hight * 5) or (real_inventory + trans_inventory_today + trans_inventory_tomorrow) <= (sell_num_hight * 5) AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow) > (max_qty * 3)) THEN '异常（库存充足不需要订货）'
                WHEN a.status IN (0,3) AND a.divides = 'A' AND (real_inventory + trans_inventory_tomorrow + trans_inventory_today ) > (sell_num_hight * 4) AND recommendnum > 0 AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow + recommendnum) > (sell_num_hight * 6) THEN '异常（推荐异常高需拦截）'
                WHEN a.status IN (0,3) AND a.divides IN ('B','C') AND (real_inventory + trans_inventory_tomorrow + trans_inventory_today ) > (sell_num_hight * 3) AND recommendnum > 0 AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow + recommendnum) > (sell_num_hight * 6) THEN '异常（推荐异常高需拦截）'
                WHEN a.status IN (0,3) AND a.divides = 'A' AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow + recommendnum) < (sell_num_hight * 5) THEN '异常（库存不足）'
                WHEN a.status IN (0,3) AND a.divides IN ('B','C') AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow + recommendnum) < (sell_num_hight * 4) THEN '异常（库存不足）'
                WHEN a.status IN (0,3) AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow + recommendnum) < (max_qty * 3) THEN '正常（加量评估）'
                WHEN a.status IN (0,3) AND (real_inventory) < (sell_num_hight) THEN '异常（今日缺货预警）'
                WHEN a.status IN (0,3) AND (real_inventory + trans_inventory_today) < (sell_num_hight * 2) THEN '异常（明日缺货预警）'
                ELSE '正常'
            END ,
            store_name,
            NVL(shop_id,'-'),
            replace_material_status,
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
            NVL(ROUND(reduce_last1, 2),'0'),
            next_order_date,
            rule_value,
            is_order_day,
            sales_days,
            data_status,
            area,
            order_inspection,
            if_manual_buffer,
            foc_rate,min_quantity,final_date
            FROM 
            alg_prd_dev.ads_algo_material_recommend_check_df AS a
            WHERE 
            ds = {todayhh}
            AND a.shop_id IN (SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
                WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     config_id = 10062
                AND     dr = 'N')
            AND parent_category_name IN ('酒水')
            AND is_distribute = '是'
            ORDER BY 
            store_name,material_replace_code,NVL(recommendnum,'-') DESC
        """.format(todayhh = todayhh)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        result = []
        for data_list_deal in data_list:
            version = str(data_list_deal[5])
            store_code = data_list_deal[0]
            material_code = data_list_deal[22]
            material_name = data_list_deal[23]
            url = "https://quickbi.haidilao.com/dashboard/view/pc.htm?pageId=cb0c15d5-d925-41b4-b03d-54d6f0f453d9&param=%5B%7B%22paramKey%22%3A%22version%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+version+"%22%7D%5D%7D%2C%7B%22paramKey%22%3A%22store_code%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+store_code+"%22%7D%5D%7D%2C%7B%22paramKey%22%3A%22material_code%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+material_code+"%22%7D%5D%7D%5D"
            suggest_qty_with_link = {
                "text": material_name,
                "link": url,
                "type": "url"
            }
            data_list_deal.append(suggest_qty_with_link)
            data_list_deal[23] = data_list_deal[-1]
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
            page_size = 3000 if end - begin > 3000 else end - begin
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
        warning_num = 30000
        if int(row) > warning_num:
            warning_msg = '数据量超过'+str(warning_num)+'行，请关注并回复ok！！！'
        else :
            warning_msg = ''
        list_data=[
            [{
                "tag": "text",
                                "text": "开货日：" +t+" 待核查数："+row+" 版本："+hh+"时"+'\n'+warning_msg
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
        jsonArr = self.gen_feishu_msg(url, t,row,hh)

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/708ba323-672c-4628-9d30-c9684520a0dd"
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103" # 测试群 算法报警群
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
																									
    sheets_id = sheet.create_sheets("开货任务",sheet_token)
    data_list_wl_data = input.get_wl_data(todayhh)  
    if len(data_list_wl_data)>0:
        data_top = [[ "主键","是否直送","蜀海sku","状态码","版本号","核查状态","最终值","推荐单位","预计交货日期","一级原因","二级原因","是否售罄","备注","核查结果","门店名称","pos门店id","替换物料数据集状态","订货方式","安全库存水位","一级分类","二级分类","物料编码","物料名称","基本单位推荐开货数量","基本单位名称","计算时库存","今日盘差","盘点时间","今日实际出库","今日领用出库","实时库存","今日在途","今日已开","实时在途","在途库存","低峰日均销","高峰日均销","近30天最大日销","ABC分类","周转天数","预测值","昨日销量","下个订货日","新核查结果",'今日是否开货','备货天数','数据状态','大仓信息','数据检测结果','预测干预信息','销售日销量波动','最小起订量','实际可用日期']]        
        data = data_top + data_list_wl_data
        sheet.write_sheet(sheet_token,sheets_id,data)
        #一级原因
        sheet.set_validation(sheet_token,sheets_id,str(len(data)))
        #二级原因
        sheet.set_validation_v2(sheet_token,sheets_id,str(len(data)))
        #是否售罄
        sheet.set_validation_v3(sheet_token,sheets_id,str(len(data)))
    
    # 发送飞书消息
    msg.send_feishu_msg(sheet_token,today,str(len(data_list_wl_data)),hh)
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
    o.write_table('alg_prd_dev.ads_algo_material_recommend_check_token_di', rslt, partition='ds='+today, create_partition=True)

today = args['today']
todayhh = args['todayhh']
hh = args['hh']
bizdate = args['bizdate']
month = args['month']
dd = args['dd']

calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')

run(today,bizdate,month,dd,calc_time,hh,todayhh)

