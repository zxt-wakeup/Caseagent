####每天9点半回抽早截单数据，计算相应的指标，飞书发送监控指标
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
sys.path.append(os.path.dirname(os.path.abspath('fs_token.conf')))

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
    def get_sheet_token(self,bizdate,type):
        sql = """
        SELECT sheet_token
        FROM (SELECT sheet_token
                    ,row_number() OVER (PARTITION BY ds ORDER BY etl_time DESC) AS rn
                FROM alg_prd.ads_algo_material_recommend_check_token_di
                WHERE ds = {bizdate}
                AND type = '{type}'
            )
        WHERE rn = 1
        """.format(bizdate = bizdate,type = type)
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
        while begin < 10000:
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
        partition = 'hs='+todayhh+",type='cutorder'"
        table = o.get_table('alg_prd.src_feishu_material_check_cutorder_di_monitor')
        if delete_flag == 'Y':
            table.delete_partition(partition, if_exists=True) 
        o.write_table(table, result, partition=partition, create_partition=True)

class feiShuMsg():
    def __init__(self):
        pass
    #计算监控指标数据
    def get_monitor_indicators(self,today,todayhh,bizdate,bizhh,bizdate_1):
        sql = """
        WITH today_check AS 
            (SELECT 
                b.parent_category_name,b.store_name,b.is_order_day,a.check_status,a.recommend,b.spec_proportion,b.recommendnum_1,b.category_name
                ,b.sell_num_low,b.sell_num_hight,a.status,a.data_id,b.material_code,a.deliver_date,a.bussiness_type
            FROM    
                (SELECT * FROM alg_prd.src_feishu_material_check_cutorder_di_monitor WHERE hs = '{todayhh}' AND type IN ('cutorder') ) a 
            LEFT JOIN 
                (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = '{bizdate}') b   
            ON  a.data_id = b.data_id
            )
        ,yesterday_check AS 
            (SELECT 
                b.parent_category_name,b.store_name,b.is_order_day,a.check_status,a.recommend,b.spec_proportion,b.recommendnum_1 
                ,b.sell_num_low,b.sell_num_hight,b.category_name,a.status,a.data_id,b.material_code,a.bussiness_type
            FROM    
                (SELECT * FROM alg_prd.src_feishu_material_check_cutorder_di_monitor WHERE hs = '{bizhh}' AND type IN ('cutorder') ) a 
            LEFT JOIN 
                (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = '{bizdate_1}') b   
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
                ,COUNT(DISTINCT IF((b.flag = 'X' AND a.is_order_day = '是' AND a.check_status = '未核查') 
                                    or (b.flag = 'X' AND a.is_order_day = '否' AND a.check_status = '已核查')
                                    or (NVL(b.flag,'Y') = 'Y' AND a.check_status = '未核查')
                                ,a.store_name,NULL)) 
                    AS check_abnormal_store_nums
                ,COUNT(IF(DOUBLE(NVL(a.recommend,0)) > 0 AND a.status NOT IN ('0','3'),a.data_id,NULL)) AS status_abnormal_nums
                ,ROUND(COUNT(IF(a.recommend <> a.recommendnum_1 AND a.status <> '2' AND a.is_order_day = '是',a.data_id,NULL)) / COUNT(a.data_id) * 100,0)||'%'
                    AS modif_rate
                ,ROUND(SUM(IF(a.check_status = '已核查',NVL(a.recommend,0) * a.spec_proportion,0)),2) sum_order_base_nums
                ,ROUND(SUM(IF(c.check_status = '已核查',NVL(c.recommend,0) * c.spec_proportion,0)),2) yesterday_sum_order_base_nums
                ,ROUND(SUM(IF(a.check_status = '已核查',NVL(a.sell_num_low,0),0)),2) sum_low_nums
                ,ROUND(SUM(IF(a.check_status = '已核查',NVL(a.sell_num_hight,0),0)),2) sum_high_nums
                ,ROUND(COUNT(DISTINCT IF(c.material_code IS NULL,a.material_code,NULL)),2) new_data_num
                ,collect_set(IF((b.flag = 'X' AND a.is_order_day = '是' AND a.check_status = '未核查') 
                                or (b.flag = 'X' AND a.is_order_day = '否' AND a.check_status = '已核查')
                                or (NVL(b.flag,'Y') = 'Y' AND a.check_status = '未核查')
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
            ,c.check_abnormal_store_nums
            ,b.deliver_date_nums
            ,NVL(d.repeat_nums,0) AS repeat_nums
            ,status_abnormal_nums
            ,modif_rate
            ,sum_order_base_nums
            ,yesterday_sum_order_base_nums
            ,sum_low_nums
            ,sum_high_nums
            ,c.new_data_nums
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
                parent_category_name
                ,to_json(map_agg(check_abnormal_store_nums,check_abnormal_store_list)) AS check_abnormal_store_nums
                ,to_json(map_agg(new_data_num,new_data_list)) AS new_data_nums
            FROM  
                main_date
            GROUP BY parent_category_name
            ) c
        ON  a.parent_category_name = c.parent_category_name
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
        """.format(today = today,todayhh = todayhh,bizdate = bizdate,bizhh = bizhh,bizdate_1 = bizdate_1)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        data_sheet_token = data.values.tolist()
        return data_sheet_token
    def send_feishu_group(self,data,url):
        # webhook
        url = url
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)
    def gen_feishu_msg(self,monitor_indicators_list):
        category_list = ["酒水","火锅底料","冷冻","保鲜","常温","果蔬"]
        text_monitor = ''
        for monitor_indicators in monitor_indicators_list:
            tmp = '\n     '
            text_monitor_tmp = ('【'+monitor_indicators[0]+'】'+tmp+'门店数: '+str(monitor_indicators[1])+tmp+'今日开货门店数: '+str(monitor_indicators[2])+tmp+'今日已核查门店数: '+str(monitor_indicators[3])
                    +tmp+'核查状态异常门店数: '+str(monitor_indicators[4])+tmp+'交货日期门店数量: '+str(monitor_indicators[5])
                    +tmp+'重复店品数: '+str(monitor_indicators[6])+tmp+'状态码异常数: '+str(monitor_indicators[7])+tmp+'运营修改率: '+str(monitor_indicators[8])+tmp+'总开货基本单位数量: '+str(monitor_indicators[9])
                    +tmp+'昨日开货基本单位数量: '+str(monitor_indicators[10])+tmp+'低峰均销合计: '+str(monitor_indicators[11])+tmp+'高峰均销合计: '+str(monitor_indicators[12])
                    +tmp+'新增物料数:'+str(monitor_indicators[13])
                    )
            text_monitor+=text_monitor_tmp
            text_monitor+= '\n'
        print(text_monitor)
        list_data=[
            [{
                "tag": "text",
                    "text": text_monitor
                            },
                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": "早截单品核查监控指标",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,monitor_indicators):
        
        # 发送飞书电子表格的地址
        # url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(monitor_indicators);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103" # 测试群 算法报警群
        self.send_feishu_group(jsonArr,url)

def ex_data(today,bizdate,todayhh,title,type,delete_flag):
    public = publicVariables()
    public.init_fs_file("fs_token.conf")
    tenant_access_token = public.get_tenant_access_token()
    fsfile = feiShuDocument()
    data_sheet_token = fsfile.get_sheet_token(bizdate,type)
    sheet_token = str(data_sheet_token[0][0])
    sheet_id = fsfile.get_sheet_id(tenant_access_token,sheet_token,title)
    #获取今日核查数据，写入数仓表
    fsfile.get_value(tenant_access_token,sheet_token,sheet_id,today,todayhh,delete_flag)

def run(today,todayhh,bizdate,bizhh,bizdate_1):
    fsmsg = feiShuMsg()
    # 抽取核查数据，存入中台表
    ex_data(today,bizdate,todayhh,'早截单品智能开货核查','早截单','Y')
    # #计算监控指标
    monitor_indicators = fsmsg.get_monitor_indicators(today,todayhh,bizdate,bizhh,bizdate_1)
    fsmsg.send_feishu_msg(monitor_indicators)
    # print(monitor_indicators)
#数仓链接信息
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
            project='uat', #odps上的项目名称                                                                                       
            endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')
today = args['today']
todayhh = args['todayhh']
bizdate = args['bizdate']
bizhh = args['bizhh']
bizdate_1 = args['bizdate_1']
run(today,todayhh,bizdate,bizhh,bizdate_1)




