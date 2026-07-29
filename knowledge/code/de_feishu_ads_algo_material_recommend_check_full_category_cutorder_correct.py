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

    def get_sheets(self,bizdate):
        sql = """
        SELECT sheet_token
        FROM (SELECT sheet_token
                    ,row_number() OVER (PARTITION BY ds ORDER BY etl_time DESC) AS rn
                FROM alg_prd.ads_algo_material_recommend_check_token_di
                WHERE ds = {bizdate}
                AND type = '早截单'    
            )
        WHERE rn = 1
        """.format(bizdate = bizdate)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        data_list = data.values.tolist()
        return data_list

    def get_fresh_sql(self,bizdatehh,bizdate):
        sql = """
        SELECT 
            a.data_id
            ,NVL(b.sale_yesterday,0)
            ,NVL(c.calc_date_sale,0)
            ,NVL(b.sale_yesterday - c.calc_date_sale,0)
        FROM    (
                    SELECT  tmp.*
                            ,IF(HOUR(CURRENT_TIMESTAMP()) < 19,0.3,0.8) AS sell_rate
                            ,(
                                        tmp.forecast_today + tmp.forecast_tomorrow
                            ) AS sell_num2
                            ,CASE   WHEN tmp.material_base_unit_name IN ('包','袋') THEN 10 * tmp.spec_proportion
                                    WHEN tmp.material_base_unit_name IN ("件") THEN 3 * tmp.spec_proportion
                                    ELSE 0
                            END AS delta1
                    FROM    alg_prd.ads_algo_material_recommend_check_df tmp
                    WHERE   tmp.ds = {bizdatehh}
                    AND     
        EXISTS(
                                SELECT  *
                                FROM    alg_prd.src_algo_material_recommend_cutoff_df b
                                WHERE   b.ds = {bizdate}
                                AND     tmp.store_name = b.shop_name
                                AND     tmp.category_name = b.category_name
                            ) 
                ) a
        LEFT JOIN 
            (SELECT 
                shop_id,material_code,material_base_unit_code
                ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as sale_yesterday 
            FROM udi.ods_chain_scm_material_change_record_df a 
            LEFT JOIN 
                (SELECT 
                    material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
                FROM 
                    alg_prd.dwd_jxc_scm_stock_material_unit_df
                WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
                ) b 
            ON a.material_code = b.material AND a.material_unit_code = b.material_unit
            WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
            AND change_type IN ('REDUCE_SALE') 
            AND change_time                             
            BETWEEN CONCAT(TO_CHAR(TO_DATE('{bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
            AND CONCAT(TO_CHAR(TO_DATE('{today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
            GROUP BY 
                shop_id,material_code,material_base_unit_code
            ) b 
        ON  a.shop_id = b.shop_id AND a.material_code = b.material_code
        LEFT JOIN 
            (SELECT 
                shopid,material_code
                ,MIN(GET_JSON_OBJECT(calc_log,'$.fc_inv.calc_date_sale')) AS calc_date_sale
            FROM 
                alg_prd.ads_material_recommend_num_di 
            WHERE
                ds = '{bizdate}'
            AND version like CONCAT('{bizdatehh}','%')
            GROUP BY shopid,material_code
            ) c
        ON a.shop_id = c.shopid AND a.material_code = c.material_code
        ORDER BY a.store_name,a.material_replace_code,NVL(a.recommendnum,'-') DESC
        """.format(today = today,bizdate = bizdate,bizdatehh = bizdatehh)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        total_df = data
        data_list = total_df.values.tolist()
        return data_list  

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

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
        print(data_len)
        sheet_range = sheet_id+"!A1"+":AY"+str(data_len)            
        self.update_rows(sheet_token,data_list,sheet_range)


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

    #获取sheetid
    def get_sheet_token(self,tenant_access_token,sheet_token):        
        tenant_access_token = tenant_access_token
        sheet_token = sheet_token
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
                if str(item["title"]) == '早截单品智能开货核查':
                    sheetid = str(item["sheet_id"])
                    print(sheetid)
                    break
        return sheetid
    
    def get_value(self,tenant_access_token,sheet_token,sheet_id,data_list_wl):
        tenant_access_token = tenant_access_token
        sheet_token = sheet_token
        sheet_id = sheet_id

        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        #用于存仓结果
        result = list()
        #增加循环
        begin = 2
        end = 2000
        while begin < 10000:
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_batch_get?ranges="+sheet_id+"!A"+str(begin)+":AU"+str(end)
            r = requests.request("GET", url, headers=header)
            r = json.loads(r.content)
            if "code" in r and r["code"] == 0:
                prop = r["data"]["valueRanges"][0]["values"]
                sum_h = 0
                for item in prop:
                    if 'None, None, None, None, None, None, None, None, None, None, None, None' in str(item):
                        break
                    for correct in data_list_wl:
                        if item[0] == correct[0]:
                            item.append(correct[1])
                            item.append(correct[2])
                            item.append(correct[3])
                    result.append(item)
                    sum_h = sum_h + 1
            begin = end+1
            end += 2000

        return result

    def del_rows(self,sheet_token,sheet_id,begin,end):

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
                        "title": "早截单品智能开货核查",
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
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103" # 测试群 算法报警群
        self.send_feishu_group(jsonArr,url)


def run(today,bizdate,bizdatehh):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()
    tenant_access_token = get_access_token()
    get_sheets = input.get_sheets(bizdate)
    sheet_token = str(get_sheets[0][0])
    sheet_id = sheet.get_sheet_token(tenant_access_token,sheet_token)
																					
    data_list_wl = input.get_fresh_sql(bizdatehh,bizdate)
    if len(data_list_wl)>0:
        data = sheet.get_value(tenant_access_token,sheet_token,sheet_id,data_list_wl)
        # sheet.del_rows(sheet_token,sheet_id,2,len(data))
        sheets_id_1 = sheet.create_sheets("早截单品智能开货核查(修正数据)",sheet_token)
        data_top = [["主键","是否直送","蜀海sku","状态码","版本号","核查状态","最终值","推荐单位","预计交货日期","一级原因","二级原因","是否售罄","备注","核查结果","门店名称","pos门店id","二级分类","物料编码","物料名称","基本单位推荐开货数量","基本单位名称","计算时库存","今日盘差","今日实际出库","今日领用出库","实时库存","实时在途","在途库存","低峰日均销","高峰日均销","近30天最大日销","ABC分类","周转天数","预测值","昨日销量","是否短保品","保质期","短保品理论库存","期初库存(短保)","今日在途","新核查结果","今日是否开货","备货天数","在途周期消耗量","高低峰计算的期初","高低峰计算的周转天数","规格转换","昨日实际出库","算法用的昨日出库","差值"]]
        data = data_top + data 
        sheet.write_sheet(sheet_token,sheets_id_1,data)

    # 发送飞书消息
    # msg.send_feishu_msg(sheet_token,today,str(len(data_list_wl)),hh)

today = args['today']
bizdatehh = args['bizdate']+'15'
bizdate = args['bizdate']

run(today,bizdate,bizdatehh)






