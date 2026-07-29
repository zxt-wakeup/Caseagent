####监控核查数据推送到后端后的任务生成情况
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
import pymysql
import pandas as pd 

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

class feiShuMsg():
    def __init__(self):
        pass
    #计算监控指标数据
    def get_monitor_checknum(self,today16,today17,today13):
        sql = """
        SELECT 
            a.hc_num,b.xr_num,SUM(c.task_material_num) AS task_material_num,SUM(c.task_num) AS task_num,SUBSTR(c.version,1,14) AS version
        FROM 
            (SELECT COUNT(*) AS hc_num,'X' AS flag FROM alg_prd.src_feishu_material_check_cutorder_di_monitor 
            WHERE hs IN ({today16},{today17}) AND type IN ('normal','vegetabe') 
            ) a 
        LEFT JOIN 
            (SELECT
                COUNT(1) AS xr_num,'X' AS flag 
            FROM 
                alg_prd.ads_algo_material_recommend_check_df 
            WHERE 
                ds = {today13}
            AND is_distribute = '是'
            AND ((shop_id IN (SELECT  shop_id
                            FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
                            WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                            AND     config_id = 10062
                            AND     dr = 'N')
                        AND parent_category_name IN ('酒水','火锅底料','冷冻','常温'))
                OR (store_name NOT IN (
                '重庆二店','重庆四店','重庆五店','重庆六店','重庆九店',
                '重庆十一店','重庆三十二店','万州一店')
                AND parent_category_name in ('果蔬','保鲜')
                AND shop_id IN (SELECT  shop_id
                            FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
                            WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                            AND     config_id = 10062
                            AND     dr = 'N')
                )
                )
            ) b  
        ON  a.flag = b.flag
        LEFT JOIN 
            (SELECT 
                version,COUNT(1) AS task_num,SUM(num) AS task_material_num ,'X' AS flag
            FROM
            (SELECT version,shop_id,parent_category_name,bussiness_type,COUNT(*) AS num 
            FROM alg_prd.dwd_scm_sales_order_task_forecast_hf 
            WHERE ds IN ({today16},{today17})
            GROUP BY 
                shop_id,parent_category_name,bussiness_type,version
            )
            GROUP BY version
            ) c  
        ON  a.flag = c.flag
        GROUP BY a.hc_num,b.xr_num,SUBSTR(c.version,1,14)
        """.format(today16 = today16,today17 = today17,today13 = today13)
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        data = data.values.tolist()
        return data
    #计算海豹任务生成情况
    def get_monitor_task_num(self,version):
        #连接数据库
        con = pymysql.connect(read_timeout=240,
                                host='t4qjhmptg3m9s-ac.oceanbase.aliyuncs.com',
                                port=3306,
                                user='bi_ro',
                                password='8gullGhweiIF',
                                db='seal_stock',
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        sql = "select COUNT(*) from scm_sales_order_task WHERE SUBSTR(version,1,14) = SUBSTR({version},1,14)".format(version = version)
        cur.execute(sql)  # 执行sql语句
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        data = get_df.values.tolist()
        return data[0][0]

    def send_feishu_group(self,data,url):
        # webhook
        url = url
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)
    def gen_feishu_msg(self,monitor_checknum_list,task_num,today):
        text_monitor = ''
        for monitor_checknum in monitor_checknum_list:
            text_monitor_tmp = '今日写入核查文档数据量: '+ str(monitor_checknum[1])
            text_monitor += text_monitor_tmp
            text_monitor+= '\n'
            text_monitor_tmp = '今日抽取到数据量: '+ str(monitor_checknum[0])
            text_monitor += text_monitor_tmp
            text_monitor+= '\n'
            text_monitor_tmp = '今日下发核查任务数据量: '+ str(monitor_checknum[2])
            text_monitor += text_monitor_tmp
            text_monitor+= '\n'
            text_monitor_tmp = '今日下发开货任务数量: '+ str(monitor_checknum[3])
            text_monitor += text_monitor_tmp
            text_monitor+= '\n'
            text_monitor_tmp = '今日kpad生成开货任务数量: '+ str(task_num)
            text_monitor += text_monitor_tmp
            text_monitor+= '\n'
            text_monitor+= '任务详情请登陆海豹后台查看！'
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
                        "title": today+"日kpad成功生成"+str(task_num)+"个开货任务!!!",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,monitor_checknum_list,task_num,today):
        
        # 发送飞书电子表格的地址
        # url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(monitor_checknum_list,task_num,today);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103" # 测试群 算法报警群
        self.send_feishu_group(jsonArr,url)

def run(today16,today17,today13,today):
    #计算监控指标
    fsmsg = feiShuMsg()
    monitor_checknum_list = fsmsg.get_monitor_checknum(today16,today17,today13)
    task_num = fsmsg.get_monitor_task_num(monitor_checknum_list[0][4])
    fsmsg.send_feishu_msg(monitor_checknum_list,task_num,today)
#数仓链接信息
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
            project='uat', #odps上的项目名称                                                                                       
            endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')
today = args['today']
today13 = today+'11'
today16 = today+'16'
today17 = today+'17'

#等待5分钟执行
time.sleep(600)
run(today16,today17,today13,today)




