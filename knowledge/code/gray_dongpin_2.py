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
        self.exp_store_list = """
        '北京二十六店','北京一百零三店','北京六十一店','北京六十店','北京八十二店','天津六店','天津八店',
        '天津二十四店','天津二十八店','天津三十店','秦皇岛二店','唐山二店','天津二十店','天津二十五店',
        '天津九店','天津三店','天津三十三店','天津三十四店','天津十店','天津十二店','北京一百零八店'
        """
        pass

    def get_frozen_sql(self,today):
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
            CASE 
                WHEN a.status = 1 THEN '异常（入参异常）'
                WHEN a.status = 2 THEN '正常（符合预期的错误）'
                WHEN a.status IN (0,3) AND reduce_last1>0 and (real_inventory+trans_inventory_today+recommendnum-sell_num2)/sell_num_avg_sellday<1 and recommendnum=0 THEN '异常（有消耗未出数)'
                WHEN a.status IN (0,3) AND reduce_last1<sell_num_avg_yesterday/3 and (surplus_available_stock+trans_inventory_today)>0  THEN '异常（昨日销量异常少）'
                WHEN a.status IN (0,3) AND (real_inventory+trans_inventory_today+recommendnum-sell_num2) > (2*sell_num_avg_sellday + delta1) and recommendnum>0 THEN '异常（推荐过多需拦截）'
                WHEN a.status IN (0,3) AND trans_inventory_all - trans_inventory_today >0 and  change_amount!=0  THEN '异常（未收货预警）'
                WHEN a.status IN (0,3) AND (surplus_available_stock+trans_inventory_all+recommendnum-sell_num2)/sell_num_avg_sellday < 1.5 THEN '异常（库存不足）'
                WHEN a.status IN (0,3) AND surplus_available_stock + trans_inventory_all < sell_num_avg_today + sell_num_avg_tomorrow  THEN '异常（明日库存不足）'
                WHEN a.status IN (0,3) AND surplus_available_stock < sell_num_avg_today THEN '异常（今日库存不足）'
                WHEN a.status IN (0,3) AND redeuce_today > sell_num_avg_today * sell_rate THEN '异常（今日出库过大）'
                WHEN a.status IN (0,3) AND (real_inventory+trans_inventory_today+recommendnum-sell_num2) > (2*sell_num_avg_sellday + detla2) and recommendnum>0 THEN '异常（库存过多）'
                WHEN a.status IN (0,3) AND reduce_last1 = 0 and source_code<>"" THEN '异常（盘点异常）'
                WHEN a.status IN (0,3) AND is_chao_ma = 1 and material_code in ('4036156') and trans_inventory_all < 15 and trans_inventory_all > 0 THEN '异常（抄码品在途过小）'
                WHEN a.status IN (0,3) AND is_chao_ma = 1 and material_code not in ('4036156') and trans_inventory_all < 20 and trans_inventory_all > 0 THEN '异常（抄码品在途过小）'
                ELSE '正常'
            END ,
            store_name,
            NVL(shop_id,'-'),
            category_name,
            a.material_code,
            material_name,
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
            NVL(reduce_last1,'0'),
            NVL(is_short_sku,'false'),
            NVL(expiration_date,'-1'),
            NVL(short_insurance_inventory,'0'),
            NVL(beginning_inventory,'0'),
            NVL(trans_inventory_today,'0')
        FROM 
        (
            SELECT tmp.*,
                if (hour(current_timestamp()) < 19, 0.3, 0.8) as sell_rate,
                if (is_thaw_time==1, if (tmp.reduce_last2>tmp.sell_num_avg_today, tmp.reduce_last1, tmp.sell_num_avg_today)+
                if (tmp.reduce_last2>tmp.sell_num_avg_tomorrow, tmp.reduce_last1, tmp.sell_num_avg_tomorrow)+
                if (tmp.reduce_last2>tmp.sell_num_avg_sellday, tmp.reduce_last1, tmp.sell_num_avg_sellday), 
                if (tmp.reduce_last2>tmp.sell_num_avg_today, tmp.reduce_last1, tmp.sell_num_avg_today)+
                if (tmp.reduce_last2>tmp.sell_num_avg_tomorrow, tmp.reduce_last1, tmp.sell_num_avg_tomorrow)) as sell_num2,
                CASE 
                    WHEN tmp.material_base_unit_name in ('包','袋') THEN 10 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("千克") THEN 20 * tmp.spec_proportion
                    ELSE 4 * tmp.spec_proportion
                END as delta1,
                CASE 
                    WHEN tmp.material_base_unit_name in ('包','袋') THEN 5 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("千克") THEN 10 * tmp.spec_proportion
                    ELSE 2 * tmp.spec_proportion
                END as detla2
            FROM 
                (
                    SELECT s.*
                    ,if(b.day_of_week==1,s.sell_num_low,s.reduce_last1) as reduce_last2
                    FROM 
                    alg_prd.ads_algo_material_recommend_check_df s
                    JOIN 
                    cmdm.dim_date_ya b
                    on SUBSTR(s.ds,1,8)=b.to_char(date_time,'yyyymmdd')
                    WHERE 
                    s.ds = '{today}'
                    AND s.parent_category_name = "冷冻"
                    AND s.store_name IN ({exp_store_list})
                ) tmp
        ) a
        ORDER BY 
        store_name,material_replace_code,NVL(recommendnum,'-') DESC
        """.format(today = today,exp_store_list = self.exp_store_list)
        return sql

    def get_fresh_sql(self,today):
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
            CASE 
        WHEN a.status = 1 THEN '异常（入参异常）'
        WHEN a.status = 2 THEN '正常（符合预期的错误）'
        WHEN a.status IN (0,3) AND (new_beginning_inventory+trans_inventory_today+recommendnum-forecast_tomorrow-forecast_today)> (2*sell_num_avg_sellday + delta) and recommendnum>0 THEN '异常（推荐过高需拦截）'
        WHEN a.status IN (0,3) AND reduce_last1>0 and (new_beginning_inventory+trans_inventory_today+recommendnum-forecast_tomorrow-forecast_today)/sell_num_avg_sellday<1 and recommendnum=0  THEN '异常（有消耗未出数）'
        WHEN a.status IN (0,3) AND reduce_last1<sell_num_avg_yesterday/3 and (real_inventory+trans_inventory_today)>0  THEN '异常（昨日销量异常少）'
        WHEN a.status IN (0,3) AND redeuce_today > sell_num_hight THEN '异常（今日出库过大）'
        WHEN a.status IN (0,3) AND new_beginning_inventory + forecast_today < sell_num_avg_today THEN '异常（今日库存不足）'
        WHEN a.status IN (0,3) AND new_beginning_inventory + trans_inventory_today - forecast_today <  forecast_tomorrow  THEN '异常（明日库存不足）'
        WHEN a.status IN (0,3) AND (new_beginning_inventory+trans_inventory_today+recommendnum-forecast_today) > (forecast_tomorrow + forecast_after_tomorrow) * 2 and recommendnum>0 THEN '异常（库存过多）'
        ELSE '正常'
        END ,
            store_name,
            NVL(shop_id,'-'),
            category_name,
            a.material_code,
            material_name,
        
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
            NVL(reduce_last1,'0'),
            NVL(is_short_sku,'false'),
            NVL(expiration_date,'-1'),
            NVL(short_insurance_inventory,'0'),
            NVL(beginning_inventory,'0'),
            NVL(trans_inventory_today,'0')
        FROM 
        (
            SELECT tmp.*,
                if(tmp.beginning_inventory>0, tmp.beginning_inventory, 0) as new_beginning_inventory,
                if (hour(current_timestamp()) < 19, 0.3, 0.8) as sell_rate,
                if (is_thaw_time==1, tmp.sell_num_avg_today+tmp.sell_num_avg_tomorrow+tmp.sell_num_avg_sellday, tmp.sell_num_avg_today+tmp.sell_num_avg_tomorrow) as sell_num2,
                CASE 
                    WHEN tmp.material_base_unit_name in ('包','袋') THEN 5 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("千克","公斤") THEN 10 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("盒") THEN 20 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("筐") THEN 2 * tmp.spec_proportion
                    ELSE 4 * tmp.spec_proportion
                END as delta
            FROM 
                alg_prd.ads_algo_material_recommend_check_df tmp
            WHERE 
                tmp.ds = '{today}'
                AND tmp.parent_category_name in ('果蔬','保鲜')
                AND tmp.store_name IN ({exp_store_list})
            ) a
            ORDER BY 
        store_name,material_replace_code,NVL(recommendnum,'-') DESC
        """.format(today = today,exp_store_list = self.exp_store_list)
        return sql

    def get_normal_sql(self,today):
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
            CASE 
        WHEN a.status = 1 THEN '异常（入参异常）'
        WHEN a.status = 2 THEN '正常（符合预期的错误）'
        WHEN a.status IN (0,3) AND (real_inventory+trans_inventory_today+recommendnum-sell_num2)> (2*sell_num_avg_sellday + delta1) and recommendnum>0 THEN '异常（推荐过高需拦截）'
        WHEN a.status IN (0,3) AND reduce_last1>0 and (real_inventory+trans_inventory_today+recommendnum-sell_num2)/sell_num_avg_sellday<1 and recommendnum=0  THEN '异常（有消耗未出数）'
        WHEN a.status IN (0,3) AND reduce_last1<sell_num_avg_yesterday/3 and (real_inventory+trans_inventory_today)>0  THEN '异常（昨日销量异常少）'
        WHEN a.status IN (0,3) AND redeuce_today > sell_num_hight THEN '异常（今日出库过大）'
        WHEN a.status IN (0,3) AND real_inventory + forecast_today < sell_num_avg_today THEN '异常（今日库存不足）'
        WHEN a.status IN (0,3) AND real_inventory + trans_inventory_today <  forecast_tomorrow  THEN '异常（明日库存不足）'
        WHEN a.status IN (0,3) AND (real_inventory+trans_inventory_today+recommendnum-forecast_today) > (forecast_tomorrow + forecast_after_tomorrow * 2) and recommendnum>0 THEN '异常（库存过多）'
        ELSE '正常'
        END ,
            store_name,
            NVL(shop_id,'-'),
            category_name,
            a.material_code,
            material_name,
        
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
            NVL(reduce_last1,'0'),
            NVL(is_short_sku,'false'),
            NVL(expiration_date,'-1'),
            NVL(short_insurance_inventory,'0'),
            NVL(beginning_inventory,'0'),
            NVL(trans_inventory_today,'0')
        FROM 
        (
            SELECT tmp.*,
                if (hour(current_timestamp()) < 19, 0.3, 0.8) as sell_rate,
                (tmp.forecast_today + tmp.forecast_tomorrow) as sell_num2,
                CASE 
                    WHEN tmp.material_base_unit_name in ('包','袋') THEN 10 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("件") THEN 3 * tmp.spec_proportion
                    ELSE 0
                END as delta1
            FROM 
                alg_prd.ads_algo_material_recommend_check_df tmp
            WHERE 
                tmp.ds = '{today}'
                AND (tmp.parent_category_name =='常温' or material_name like '%贡菜%')
                AND tmp.store_name IN ({exp_store_list})
            ) a
            ORDER BY 
        store_name,material_replace_code,NVL(recommendnum,'-') DESC
        """.format(today = today,exp_store_list = self.exp_store_list)
        return sql

    def get_short_sql(self,today):
        sql = """
        SELECT
            store_code, 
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
            NVL(reduce_last1,'0'),
            NVL(is_short_sku,'false'),
            NVL(expiration_date,'-1'),
            NVL(deliver_date,''),
            NVL(short_insurance_inventory,'0')
        FROM 
            alg_prd.ads_algo_material_recommend_check_df AS a
        WHERE 
            ds = {today}
        AND a.store_name IN ({exp_store_list})
        AND parent_category_name NOT IN ('酒水','火锅底料','冷冻')
        ORDER BY 
            store_name,material_replace_code,NVL(recommendnum,'-') DESC
        """.format(today = today, exp_store_list=self.exp_store_list)

        return sql 

    def get_wl_data_new(self,today):
        # sql = self.get_fresh_sql(today)
        # with o.execute_sql(sql).open_reader() as reader:
        #     data = reader.to_pandas()
        sql_f = self.get_frozen_sql(today)
        with o.execute_sql(sql_f).open_reader() as reader:
            data_f = reader.to_pandas()

        # sql_n = self.get_normal_sql(today)
        # with o.execute_sql(sql_n).open_reader() as reader:
        #     data_n = reader.to_pandas()
        total_df = pandas.concat([data_f])
        data_list = total_df.values.tolist()
        result = []
        for data_list_deal in data_list:
            version = str(data_list_deal[5])
            store_code = data_list_deal[0]
            material_code = data_list_deal[18]
            material_name = data_list_deal[19]
            url = "https://quickbi.haidilao.com/dashboard/view/pc.htm?pageId=cb0c15d5-d925-41b4-b03d-54d6f0f453d9&param=%5B%7B%22paramKey%22%3A%22version%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+version+"%22%7D%5D%7D%2C%7B%22paramKey%22%3A%22store_code%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+store_code+"%22%7D%5D%7D%2C%7B%22paramKey%22%3A%22material_code%22%2C%22joinType%22%3A%22and%22%2C%22conditionList%22%3A%5B%7B%22operate%22%3A%22%3D%22%2C%22value%22%3A%22"+material_code+"%22%7D%5D%7D%5D"
            suggest_qty_with_link = {
                "text": material_name,
                "link": url,
                "type": "url"
            }
            data_list_deal.append(suggest_qty_with_link)
            data_list_deal[19] = data_list_deal[-1]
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
            "name": "全品类智能开货核查"+month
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
            sheet_range = sheet_id+"!A"+str(pos + begin)+":AN"+str(begin + page_size )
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
                        "title": "全品类智能开货核查表",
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
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"
        url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103" # 测试群 算法报警群
        self.send_feishu_group(jsonArr,url)


def run(today,bizdate,month,dd,calc_time,hh,todayhh):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    #每月1号创建一个文件夹
    if dd == '01':
        sheet.create_folder(month)

    folder_token = sheet.get_folder("全品类智能开货核查"+month)

    sheet_token = sheet.create_sheet("全品类智能开货核查"+today,folder_token)
																									
    sheets_id = sheet.create_sheets("全品类智能开货核查",sheet_token)
    data_list_wl = input.get_wl_data_new(todayhh)                                                                                                                                                   						                                                        						
    if len(data_list_wl)>0:
        data_top = [["主键","是否直送","蜀海sku","状态码","版本号","核查状态","最终值","推荐单位","预计交货日期","一级原因","二级原因","是否售罄","备注","核查结果","门店名称","pos门店id","二级分类","物料编码","物料名称","基本单位推荐开货数量","基本单位名称","计算时库存","今日盘差","今日实际出库","今日领用出库","实时库存","实时在途","在途库存","低峰日均销","高峰日均销","近30天最大日销","ABC分类","周转天数","预测值","昨日销量","是否短保品","保质期","短保品理论库存","期初库存(短保)","今日在途"]]        
        data = data_top + data_list_wl

        sheet.write_sheet(sheet_token,sheets_id,data)

    time.sleep(5)

    # 发送飞书消息
    msg.send_feishu_msg(sheet_token,today,str(len(data_list_wl)),hh)
    # print("https://haidilao.feishu.cn/sheets/"+sheet_token)
    #记录文件token
    clunms = []
    rslt = []
    # clunms.append("全品类智能开货核查"+month)
    # clunms.append(folder_token)
    # clunms.append("全品类智能开货核查"+today+hh)
    # clunms.append(sheet_token)
    # clunms.append(calc_time)
    # clunms.append('全品类')
    # rslt.append(clunms)
    # o.write_table('alg_prd.ads_algo_material_recommend_check_token_di', rslt, partition='ds='+today, create_partition=True)

today = args['today']
todayhh = args['todayhh']
hh = args['hh']
bizdate = args['bizdate']
month = args['month']
dd = args['dd']
calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')

run(today,bizdate,month,dd,calc_time,hh,todayhh)






