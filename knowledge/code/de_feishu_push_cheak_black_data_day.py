##@resource_reference{"font_msyh.zip"}
##@resource_reference{"pdf2img-1.0-SNAPSHOT.jar"}
import os
import importlib, sys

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
import pandas as pd
from odps import options
from datetime import datetime,timedelta
import subprocess


current_time_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
print(current_time_str)

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False


def get_df(sql):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='alg_prd',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    data = []
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    get_df = pd.DataFrame(data)
    return get_df



class sendMsg():
    def __init__(self, url):
        self.url = url

    def send_feishu_group(self, data):
        # webhook
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        res = requests.post(self.url, data=data, headers=header)
        print(res)

    def gen_feishu_msg(self, list_data, todayhh):
        
        data = {
            "msg_type": "post",
            "content": {
                "post": {
                    "zh_cn": {
                        "title": f"反作弊任务处置数据 {today}",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")

    def send_feishu_msg(self, list_data, todayhh):
        jsonArr = self.gen_feishu_msg(list_data, todayhh)
        
        # 飞书群webhook
        self.send_feishu_group(jsonArr)

    def push_img(self, data_list):
        img_key = get_imgkey(current_temp_path,pdf_name,data_list)
        # 发送明细数据
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        body={
            'msg_type':'image',
            'content':{
                "image_key": img_key
            }
        }
        response = requests.post(url=self.url, data=json.dumps(body,ensure_ascii=True).encode("utf-8"), headers=header)
        time.sleep(3)
        print(body)
        print(response.json())

    
def check(msg, today):
    
    feishu_msg_list = []

    title = '弹窗策略命中(天级任务)'
    data_list_wl = get_df(check_sql[title])
    res_str = ''
    for index, row in data_list_wl.iterrows():
        res_str += f"    策略码:{row['rule_code']}  处置人数:{row['cnt']} \n"

    feishu_msg_list.append({
        "tag": "text",
        "text": f"\n1. {title}: \n" + res_str}) 

    title = '弹窗策略拦截(天级任务)'
    data_list_wl = get_df(check_sql[title])
    res_str = ''
    for index, row in data_list_wl.iterrows():
        res_str += f"    策略码:{row['rule_code']}  拦截类型:{row['execute_name']}  拦截人数:{row['cnt']} \n"

    feishu_msg_list.append({
        "tag": "text",
        "text": f"\n2. {title}: \n" + res_str}) 

    title = '冻结策略命中(天级任务)'
    data_list_wl = get_df(check_sql[title])
    res_str = ''
    for index, row in data_list_wl.iterrows():
        res_str += f"    策略码:{row['rule_code']}  处置人数:{row['cnt']} \n"

    feishu_msg_list.append({
        "tag": "text",
        "text": f"\n3. {title}: \n" + res_str}) 

    title = '冻结策略拦截(天级任务)'
    data_list_wl = get_df(check_sql[title])
    res_str = ''
    for index, row in data_list_wl.iterrows():
        res_str += f"    策略码:{row['rule_code']}  拦截类型:{row['execute_name']}  拦截人数:{row['cnt']} \n"
    feishu_msg_list.append({
        "tag": "text",
        "text": f"\n4. {title}: \n" + res_str}) 
    
    feishu_msg_list.append(
        {"tag": "text",
        "text": f"\n推送完成时间:{current_time_str}"})
    print(feishu_msg_list)
    msg.send_feishu_msg([feishu_msg_list], today)
   
today = args['today']
bizdate = args['bizdate']

print(f"today: {today}")
print(f"bizdate: {bizdate}")

check_sql = {
    "弹窗策略命中(天级任务)": """
         SELECT rule_code,count(distinct key) cnt
    FROM 
    alg_prd.dws_anticheat_rule_hi
    WHERE ds='{bizdate}' AND type='mbr' and hh=24
    AND SUBSTR(rule_code,1,2) = 'ht' AND execute_code=1
    GROUP BY rule_code
    """.format(bizdate=bizdate),

    "弹窗策略拦截(天级任务)": """
         SELECT rule_code,if(execute_code=3,'上线不执行拦截','历史处置拦截') execute_name,count(distinct key) cnt
    FROM 
    alg_prd.dws_anticheat_rule_hi
    WHERE ds='{bizdate}' AND type='mbr' and hh=24
    AND SUBSTR(rule_code,1,2) = 'ht' AND execute_code in (3,4)
    GROUP BY rule_code,execute_code
    order by rule_code,execute_code
    """.format(bizdate=bizdate),

    "冻结策略命中(天级任务)": """
         SELECT rule_code,count(distinct key) cnt
    FROM 
    alg_prd.dws_anticheat_rule_hi
    WHERE ds='{bizdate}' AND type='mbr' and hh=24
    AND SUBSTR(rule_code,1,2) = 'fr' AND execute_code=1
    GROUP BY rule_code
    """.format(bizdate=bizdate),

    "冻结策略拦截(天级任务)": """
         SELECT rule_code,if(execute_code=3,'上线不执行拦截','历史处置拦截') execute_name,count(distinct key) cnt
    FROM 
    alg_prd.dws_anticheat_rule_hi
    WHERE ds='{bizdate}' AND type='mbr' and hh=24
    AND SUBSTR(rule_code,1,2) = 'fr' AND execute_code in (3,4)
    GROUP BY rule_code,execute_code
    order by rule_code,execute_code
    """.format(bizdate=bizdate)

}
    

def run(today):
    # url = "https://open.feishu.cn/open-apis/bot/v2/hook/8e755f60-1719-4b18-a887-68c3e4efe338"
    url = "https://open.feishu.cn/open-apis/bot/v2/hook/cef6b0b7-af3f-4811-86c8-4464284e0262"

    msg = sendMsg(url)
    check(msg, today)
    
run(today)
