'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''####每天9点半回抽早截单数据，计算相应的指标，飞书发送监控指标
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
import datetime
from datetime import timedelta
import hashlib
import traceback
import csv
import uuid
import logging
import json
import numpy as np
config = configparser.ConfigParser()
config.read("setting_alg_prd.conf")
sys.path.append(os.path.dirname(os.path.abspath('fs_token.conf')))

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

#获取公共参数,链接身份token
class publicVariables():
    def __init__(self):
        pass
    #加载飞书多维表格参数 app_id app_secret
    def init_fs_file(self,fs_file):
        fs = configparser.ConfigParser()
        fs.read(fs_file)
        # ODPS配置信息
        global app_id,app_secret
        app_id = fs.get("token", "app_id")
        app_secret = fs.get("token", "app_secret")
    def get_tenant_access_token(self):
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

class feiShuDocument():
    def __init__(self):
        pass
    #获取飞书sheet_token
    def get_sheet_token(self,today,type):
        #sql = """
        #SELECT sheet_token
        #FROM (SELECT sheet_token
        #            ,row_number() OVER (PARTITION BY ds ORDER BY etl_time DESC) AS rn
        #        FROM alg_prd.ads_algo_material_recommend_check_token_di
        #        WHERE ds = {today}
        #        AND type = '{type}'
        #    )
        #WHERE rn = 1
        sql = """
        SELECT sheet_token
        FROM (SELECT sheet_token
                    ,row_number() OVER (PARTITION BY ds ORDER BY etl_time DESC) AS rn
                FROM alg_prd.ads_algo_material_recommend_check_token_di
                WHERE ds = {today}
                AND type = '{type}'
            )
        WHERE rn = 1
        """.format(today = today,type = type)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        data_sheet_token = data.values.tolist()
        return data_sheet_token
    #获取sheet_id
    def get_sheet_id(self,tenant_access_token,sheet_token,title):        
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
                if str(item["title"]) == title:
                    sheet_id = str(item["sheet_id"])
                    break
        return sheet_id
    def get_value(self,tenant_access_token,sheet_token,sheet_id,today,todayhh,delete_flag):
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        #用于存仓结果
        result = list()
        #增加循环
        begin = 2
        end = 2000
        while begin < 40000:
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_batch_get?ranges="+sheet_id+"!A"+str(begin)+":N"+str(end)
            r = requests.request("GET", url, headers=header)
            r = json.loads(r.content)
            if "code" in r and r["code"] == 0:
                prop = r["data"]["valueRanges"][0]["values"]
                sum_h = 0
                for item in prop:
                    if 'None, None, None, None, None, None, None, None, None, None, None, None' in str(item):
                        break
                    item.append(sheet_token)
                    item.append(sheet_id)
                    result.append(item)
                    sum_h = sum_h + 1
            begin = end+1
            end += 2000
        # 这里跟全品类有差异
        partition = 'hs='+todayhh+",type='vegetable'" 
        #table = o.get_table('alg_prd.src_feishu_material_check_cutorder_di_monitor')
        table = o.get_table('alg_prd.src_feishu_material_check_cutorder_di_monitor')
        if delete_flag == 'Y':
            table.delete_partition(partition, if_exists=True) 
        o.write_table(table, result, partition=partition, create_partition=True)

class feiShuMsg():
    def __init__(self):
        pass
    #历史监控指标文档
    def get_history_feis_token(self):
        sql = """
        SELECT  SUBSTR(hi,1,8) AS calc_date,"https://haidilao.feishu.cn/sheets/"||sheet_token,etl_time
        FROM    alg_prd.ads_algo_feis_token_hi_early1h
        WHERE   hi <= MAX_PT("alg_prd.ads_algo_feis_token_hi_early1h")
        ORDER BY 
            hi DESC,etl_time DESC
        """
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        data_sheet_token = data.values.tolist()
        title = ['日期','链接','文档时间']
        data_sheet_token.insert(0,title)
        return data_sheet_token
    #计算监控指标数据
    def get_monitor_checknum(self,todayhh,today13):
    # normal 在1023后 不包含 果蔬，保鲜，在 下述sql中的B将去掉。
    # 看下回抽总数 跟 下发总数是否一致。
        # sql = """
        # SELECT 
        #     a.hc_num,b.xr_num
        # FROM 
        #     (SELECT COUNT(*) AS hc_num,'X' AS flag FROM alg_prd.src_feishu_material_check_cutorder_di_monitor 
        #     WHERE hs = '{todayhh}' AND type IN ('normal') 
        #     ) a 
        # LEFT JOIN 
        #     (SELECT
        #         COUNT(1) AS xr_num,'X' AS flag 
        #     FROM 
        #         alg_prd.ads_algo_material_recommend_check_df a
        #     WHERE 
        #         ds = {today13}
        #     AND is_distribute = '是'
        #     AND (shop_id IN (SELECT  shop_id
        #                     FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
        #                     WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
        #                     AND     config_id = 10062
        #                     AND     dr = 'N')
        #                 AND parent_category_name IN ('酒水','火锅底料','冷冻','常温','果蔬','保鲜')
        #     AND NOT EXISTS 
        #     (SELECT * FROM alg_prd.src_algo_material_recommend_cutoff_df b WHERE b.ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df')
        #     AND a.store_name = b.shop_name AND a.category_name = b.category_name
        #     )
        #         )
        #     ) b  
        # ON  a.flag = b.flag
        # """.format(todayhh = todayhh,today13 = today13)
        sql = """
        SELECT 
            a.hc_num,b.xr_num
        FROM 
            (SELECT COUNT(*) AS hc_num,'X' AS flag FROM alg_prd.src_feishu_material_check_cutorder_di_monitor 
            WHERE hs = '{todayhh}' AND type IN ('vegetable') 
            ) a 
        LEFT JOIN 
            (SELECT
                COUNT(1) AS xr_num,'X' AS flag 
            FROM 
                alg_prd.ads_algo_material_recommend_check_df a
            WHERE 
                ds = {today13}
            AND area LIKE '%厦门%'
            AND is_distribute = '是'
            AND (shop_id IN (SELECT  shop_id
                            FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
                            WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                            AND     config_id = 10062
                            AND     dr = 'N')
                        AND parent_category_name IN ('果蔬','保鲜')
            AND NOT EXISTS 
            (SELECT * FROM alg_prd.src_algo_material_recommend_cutoff_df b WHERE b.ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df')
            AND a.store_name = b.shop_name AND a.category_name = b.category_name
            )
                )
            ) b  
        ON  a.flag = b.flag
        """.format(todayhh = todayhh,today13 = today13)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        data_sheet_token = data.values.tolist()
        return data_sheet_token
    #计算监控指标数据
    def get_monitor_indicators(self,today,todayhh,bizdate,bizhh):
    # 对比多个指标，包含与昨天的监控对比
        sql = """
        WITH today_check AS 
            (SELECT 
                b.parent_category_name,b.store_name,b.is_order_day,a.check_status,a.recommend,b.spec_proportion,b.recommendnum_1,b.category_name
                ,b.sell_num_low,b.sell_num_hight,a.status,a.data_id,b.material_code,a.deliver_date,a.bussiness_type,sell_num_avg_today
            FROM    
                (SELECT * FROM alg_prd.src_feishu_material_check_cutorder_di_monitor WHERE hs = '{todayhh}' AND type IN ('vegetable') ) a 
            LEFT JOIN 
                (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = '{today}') b   
            ON  a.data_id = b.data_id
            )
        ,yesterday_check AS 
            (SELECT 
                b.parent_category_name,b.store_name,b.is_order_day,a.check_status,a.recommend,b.spec_proportion,b.recommendnum_1 
                ,b.sell_num_low,b.sell_num_hight,b.category_name,a.status,a.data_id,b.material_code,a.bussiness_type
            FROM    
                (SELECT * FROM alg_prd.src_feishu_material_check_cutorder_di_monitor WHERE hs = '{bizhh}' AND type IN ('vegetable') ) a 
            LEFT JOIN 
                (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = '{bizdate}') b   
            ON  a.data_id = b.data_id
            )
        ,no_daily AS 
            (SELECT store_name,category_name,'X' AS flag FROM alg_prd.src_algo_no_daily_order_date_df WHERE ds = MAX_PT ('alg_prd.src_algo_no_daily_order_date_df')
            GROUP BY store_name,category_name
            )
        ,main_date AS 
            (SELECT
                a.parent_category_name
                ,COUNT(DISTINCT a.store_name) AS store_nums
                ,COUNT(DISTINCT IF(a.bussiness_type = 'FZS' AND a.is_order_day = '是',a.store_name,NULL)) AS order_store_nums
                ,COUNT(DISTINCT IF(a.bussiness_type = 'FZS' AND a.check_status = '已核查',a.store_name,NULL)) AS check_store_nums
                ,COUNT(DISTINCT IF((a.is_order_day = '是' AND a.check_status = '未核查') 
                                    or (a.is_order_day = '否' AND a.check_status = '已核查')
                                ,a.store_name,NULL)) 
                    AS check_abnormal_store_nums
                ,COUNT(IF(DOUBLE(NVL(a.recommend,0)) > 0 AND a.status NOT IN ('0','3'),a.data_id,NULL)) AS status_abnormal_nums
                ,ROUND(COUNT(IF(a.recommend <> a.recommendnum_1 AND a.status <> '2' AND a.is_order_day = '是',a.data_id,NULL)) / COUNT(a.data_id),2)
                    AS modif_rate
                ,ROUND(SUM(IF(a.check_status = '已核查',NVL(a.recommend,0) * a.spec_proportion,0)),2) sum_order_base_nums
                ,ROUND(SUM(IF(c.check_status = '已核查',NVL(c.recommend,0) * c.spec_proportion,0)),2) yesterday_sum_order_base_nums
                ,ROUND(SUM(IF(a.check_status = '已核查',NVL(a.sell_num_low,0),0)),2) sum_low_nums
                ,ROUND(SUM(IF(a.check_status = '已核查',NVL(a.sell_num_hight,0),0)),2) sum_high_nums
                ,ROUND(SUM(IF(a.check_status = '已核查',NVL(a.sell_num_avg_today,0),0)),2) sell_num_avg_today
                ,ROUND(COUNT(DISTINCT IF(c.material_code IS NULL,a.material_code,NULL)),2) new_data_nums
                ,collect_set(IF((a.is_order_day = '是' AND a.check_status = '未核查') 
                                or (a.is_order_day = '否' AND a.check_status = '已核查')
                            ,a.store_name,NULL)) AS check_abnormal_store_list
                ,collect_set(IF(c.material_code IS NULL,a.material_code,NULL)) AS new_data_list
            FROM    
                today_check a
            LEFT JOIN 
                no_daily b
            ON  a.store_name = b.store_name AND a.parent_category_name = b.category_name
            LEFT JOIN 
                yesterday_check c  
            ON  a.store_name = c.store_name AND a.material_code = c.material_code
            GROUP BY 
                a.parent_category_name
            )

        SELECT 
            a.parent_category_name
            ,store_nums
            ,order_store_nums
            ,check_store_nums
            ,CASE WHEN a.order_store_nums = check_store_nums THEN '正常'
                WHEN check_store_nums = 0 THEN '未完成核查'
                WHEN a.order_store_nums - a.order_store_nums <= 5 THEN '少量门店异常'
                WHEN a.order_store_nums - a.order_store_nums > 5 THEN '大量门店异常'
            ELSE '' END AS check_status
            ,a.check_abnormal_store_nums
            ,check_abnormal_store_list
            ,b.deliver_date_nums
            ,NVL(d.repeat_nums,0) AS repeat_nums
            ,status_abnormal_nums
            ,modif_rate
            ,sum_order_base_nums
            ,NVL(ROUND(sum_order_base_nums/sell_num_avg_today,2),0) AS turn_day
            ,ROUND(sum_order_base_nums/yesterday_sum_order_base_nums,2) AS order_yes_rate
            ,yesterday_sum_order_base_nums
            ,sum_low_nums
            ,sum_high_nums
            ,a.new_data_nums
            ,a.new_data_list
        FROM 
            main_date a 
        LEFT JOIN 
            (SELECT parent_category_name,to_json(map_agg(deliver_date,deliver_date_nums)) AS deliver_date_nums
            FROM (SELECT parent_category_name,deliver_date,COUNT(DISTINCT store_name) deliver_date_nums
            FROM today_check WHERE NVL(deliver_date,'X') <> 'X'
            GROUP BY parent_category_name,deliver_date)
            GROUP BY parent_category_name
            ) b  
        ON  a.parent_category_name = b.parent_category_name
        LEFT JOIN 
            (SELECT 
                parent_category_name,COUNT(1) AS repeat_nums
            FROM 
                (SELECT 
                    parent_category_name,store_name,material_code
                FROM 
                    today_check
                WHERE check_status = '已核查' AND status IN ('0','3')
                GROUP BY 
                    parent_category_name,store_name,material_code
                HAVING COUNT(1) > 1
                )
            GROUP BY 
                parent_category_name
            ) d 
        ON  a.parent_category_name = d.parent_category_name
        """.format(today = today,todayhh = todayhh,bizdate = bizdate,bizhh = bizhh)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        data_sheet_token = data.values.tolist()
        parent_category_name,store_nums,order_store_nums,check_store_nums,check_status,check_abnormal_store_nums,check_abnormal_store_list,deliver_date_nums,repeat_nums,status_abnormal_nums,modif_rate,sum_order_base_nums,turn_day,order_yes_rate,yesterday_sum_order_base_nums,sum_low_nums,sum_high_nums,new_data_nums,new_data_list = [],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[],[] 
        title = ['物料分类','门店数','开货门店数','今日已核查门店数','核查状态判断','核查状态异常门店数','核查项状态异常门店明细','交货日期','重复店品数','状态码异常数','运营修改率','总开货基本单位数量','今日开货/参考均销','今日开货/昨日开货','昨日开货基本单位数量','低峰均销合计','高峰均销合计','新增物料数','新增物料明细']
        data_sheet_token.insert(0,title)
        data_sheet_token = np.transpose(data_sheet_token)
        data_sheet_token = data_sheet_token.tolist()
        return data_sheet_token
    def send_feishu_group(self,data,url):
        # webhook
        url = url
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)
    def gen_feishu_msg(self,monitor_indicators_list,monitor_checknum_list,tomorrow,sheet_token,today):
        text_monitor = ''
        if float(monitor_checknum_list[0][0]) == float(monitor_checknum_list[0][1]) :
            text_monitor = '今日数据量校验：'+str(monitor_checknum_list[0][0])+',正常'+'\n'
        else :
            text_monitor = '今日数据量校验：异常'+'\n'
            text_monitor += '今日写入核查文档数据量: '+ str(monitor_checknum_list[0][1])+'\n'
            text_monitor += '今日抽取到数据量: '+ str(monitor_checknum_list[0][0])+'\n'
        text_monitor_tmp = '核查状态判断异常品类：'
        text1,text2,text3,text4,text5,text6 = '','','','','',''
        for i in range(1,3):
            if monitor_indicators_list[4][i] != '正常':
                text1 += monitor_indicators_list[0][i]+'|'
            if float(monitor_indicators_list[5][i]) > 0:
                text2 += monitor_indicators_list[0][i]+','+str(monitor_indicators_list[5][i])+'|'
            if float(monitor_indicators_list[8][i]) > 0:
                text3 += monitor_indicators_list[0][i]+','+str(monitor_indicators_list[8][i])+'|'
            deliver_date_json = json.loads(monitor_indicators_list[7][i])
            if deliver_date_json[tomorrow] != float(monitor_indicators_list[1][i]):
                text4 += monitor_indicators_list[0][i]+',异常|'
            if float(monitor_indicators_list[12][i]) > 1.5 or float(monitor_indicators_list[12][i]) < 0.7:
                text5 += monitor_indicators_list[0][i]+':'+str(monitor_indicators_list[12][i])+'|'
            if (float(monitor_indicators_list[10][i]) > 0.5 and monitor_indicators_list[0][i] in ('果蔬','保鲜')) or (float(monitor_indicators_list[10][i]) > 0.1 and monitor_indicators_list[0][i] not in ('果蔬','保鲜')):
                text6 += monitor_indicators_list[0][i]+':'+str(monitor_indicators_list[10][i])+'|'
        fix_result = '无' if text1 == '' else text1
        text_monitor += '核查状态判断异常品类：'+ fix_result + '\n'
        fix_result = '无' if text2 == '' else text2
        text_monitor += '核查状态异常门店数：'+ fix_result + '\n'
        fix_result = '无' if text3 == '' else text3
        text_monitor += '重复店品数：'+ fix_result + '\n'
        fix_result = '正常' if text4 == '' else text4
        text_monitor += '交货日期判断：'+ fix_result + '\n'
        fix_result = '正常' if text6 == '' else text6
        text_monitor += '运营修改率：'+ fix_result + '\n'
        fix_result = '正常' if text5 == '' else text5
        text_monitor += '今日开货参考比：'+ fix_result + '\n'
        text_monitor += '其他详见表格：'
        url = "https://haidilao.feishu.cn/sheets/"+sheet_token
        print(text_monitor)
        list_data=[
            [{
                "tag": "text",
                    "text": text_monitor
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
                        "title": "厦门果蔬保鲜核查监控指标"+today,
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,monitor_indicators,monitor_checknum_list,tomorrow,sheet_token,today):
        
        # 发送飞书电子表格的地址
        # url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(monitor_indicators,monitor_checknum_list,tomorrow,sheet_token,today);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"
        #url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103" # 测试群 算法报警群
        self.send_feishu_group(jsonArr,url)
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
            "name": "保鲜果蔬智能开货核查监控"+month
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

def ex_data(today,todayhh,title,type,delete_flag):
    public = publicVariables()
    public.init_fs_file("fs_token.conf")
    tenant_access_token = public.get_tenant_access_token()
    fsfile = feiShuDocument()
    data_sheet_token = fsfile.get_sheet_token(today,type)
    sheet_token = str(data_sheet_token[0][0])
    sheet_id = fsfile.get_sheet_id(tenant_access_token,sheet_token,title)
    #获取今日核查数据，写入数仓表
    fsfile.get_value(tenant_access_token,sheet_token,sheet_id,today,todayhh,delete_flag)

def run(today,todayhh,bizdate,bizhh,today13,month,tomorrow):
    fsmsg = feiShuMsg()
    sheet = feishuSheet()
    # 抽取核查数据，存入中台表
    ex_data(today,todayhh,'开货任务','保鲜果蔬','Y')


    # #计算监控指标
    monitor_indicators = fsmsg.get_monitor_indicators(today,todayhh,bizdate,bizhh)
    print('111')
    print(monitor_indicators)
    monitor_checknum_list = fsmsg.get_monitor_checknum(todayhh,today13)
    history_feis_token = fsmsg.get_history_feis_token()
    #每月1号创建一个文件夹
    if dd == '01':
        sheet.create_folder(month)
    folder_token = sheet.get_folder("保鲜果蔬智能开货核查监控"+month)
    sheet_token = sheet.create_sheet("保鲜果蔬智能开货核查监控表"+today,folder_token)
    sheets_id2 = sheet.create_sheets("历史监控指标文档链接",sheet_token)
    sheets_id = sheet.create_sheets("监控指标",sheet_token)
    sheet.write_sheet(sheet_token,sheets_id2,history_feis_token)
    sheet.write_sheet(sheet_token,sheets_id,monitor_indicators)
    print("https://haidilao.feishu.cn/sheets/"+sheet_token)
    fsmsg.send_feishu_msg(monitor_indicators,monitor_checknum_list,tomorrow,sheet_token,today)
    # print(monitor_indicators)
    #记录文件token
    clunms = []
    rslt = []
    calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    clunms.append("保鲜果蔬智能开货核查监控"+month)
    clunms.append(folder_token)
    clunms.append("保鲜果蔬智能开货核查监控表"+todayhh)
    clunms.append(sheet_token)
    clunms.append(calc_time)
    clunms.append('保鲜果蔬智能开货核查监控')
    rslt.append(clunms)
    o.write_table('alg_prd.ads_algo_feis_token_hi_early1h', rslt, partition='hi='+todayhh, create_partition=True)
#数仓链接信息
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
            project='uat', #odps上的项目名称                                                                                       
            endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')
today = args['today']
todayhh = args['todayhh']
bizdate = args['bizdate']
bizhh = args['bizhh']
today13 = today+'11'
dd = args['dd']
month = args['month']
tomorrow = args['tomorrow']
run(today,todayhh,bizdate,bizhh,today13,month,tomorrow)




