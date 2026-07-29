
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
from datetime import datetime

current_time_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
print(current_time_str)

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False


def fetch(sql):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='alg_prd',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    # table = self.conf.get(section="input_table", option="history_recommend")
    # 获取取数表
    data = []
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    get_df = pd.DataFrame(data)
    return get_df


class checkData():
    def __init__(self):
        pass

    def check_data_cnt(self, todayhh, table_name, sql_where):
        sql = """
         SELECT count(1) as cnt
         from {table}
         where ds={todayhh} and {sql_where}
        """.format(todayhh=todayhh, table=table_name, sql_where=sql_where)
        print(sql)
        res = fetch(sql)
        print(f'table_name:{table_name} res:{str(res)}')
        if res.get('cnt')[0] == 0:
            msg.send_feishu_msg(f'todayhh: {todayhh} table_name:{table_name} cnt:0')
        return 'ok'

    def check_data_duplicate(self, todayhh, table_name, group_by_cols, sql_where):

        sql = """
            SELECT
            *
            FROM  
            (
                SELECT 
                  {group_by_cols},COUNT(1) cnt
                FROM {table}
                WHERE ds={todayhh} and {sql_where}
                GROUP BY {group_by_cols}
            )
            WHERE cnt > 1;
        """.format(todayhh=todayhh, table=table_name, group_by_cols=group_by_cols, sql_where=sql_where)
        print(sql)
        res = fetch(sql)
        print(f'table_name:{table_name} duplicate:{res.count()}')
        if not res.empty:
            msg.send_feishu_msg(f'todayhh: {todayhh}  table_name:{table_name} duplicate:{res.count()}')
        return res

class inputData():
    def __init__(self):
        pass

    def get_check_config(self):
        sql="""
        SELECT * FROM alg_prd.ads_alg_check_data_config;
        """
        res = fetch(sql)
        return res

class sendMsg():
    def __init__(self):
        pass

    def send_feishu_group(self, data, url):
        # webhook
        url = url
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        res = requests.post(url, data=data, headers=header)
        print(res)

    def gen_feishu_msg(self, msg):
        data = {
            "msg_type": "text",
            "content": {
                "text": msg
            }
        }
        data=json.dumps(data, ensure_ascii=True).encode("utf-8")
        print(data)
        return data

    def send_feishu_msg(self, msg):
        jsonArr = self.gen_feishu_msg(msg)

        # 飞书群webhook
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/0b0d200a-e530-408e-986a-e3b399dd0e99"
        # url = "https://open.feishu.cn/open-apis/bot/v2/hook/f5046eeb-74e6-4c5b-a140-afa645ea607c"  # 测试
        url = "https://open.feishu.cn/open-apis/bot/v2/hook/33c7597c-db88-4a84-a202-e85e17e9f1ec" # 智能开货群
        self.send_feishu_group(jsonArr, url)

msg=sendMsg()

def run(todayhh, hh):
    input = inputData()
    check = checkData()

    check_config = input.get_check_config()
    tables = check_config['table_name'].tolist()

    for index, row in check_config.iterrows():
        table_name = row['table_name']
        check_rule = row['check_rule'].split(',')
        check_task_hour = row['check_task_hour'].split(',')
        check_task_realtime = row['check_task_realtime']
        group_by_cols = row['group_by_cols']
        task_type = row['task_type']
        sql_where = row['sql_where']

        print(f'==============================={table_name}==================================')
        print(f"""
        table_name: {table_name};
        check_rule: {str(check_rule)};
        check_task_hour: {str(check_task_hour)};
        check_task_realtime: {str(check_task_realtime)};
        group_by_cols: {group_by_cols};
        task_type:{task_type};
        sql_where:{sql_where};
        """)

        for rule in check_rule:
            if hh in check_task_hour:
                print(f'table_name check hour: {hh}')
                if task_type == 'hour':
                    if rule == 'check_data_cnt':
                        if check_task_realtime==1:
                            check.check_data_cnt(todayhh_realtime, table_name, sql_where)
                        else:
                            check.check_data_cnt(todayhh, table_name, sql_where)

                    if rule == 'check_data_duplicate':
                        if check_task_realtime==1:
                            check.check_data_duplicate(todayhh_realtime, table_name, group_by_cols, sql_where)
                        else:
                            check.check_data_duplicate(todayhh, table_name, group_by_cols, sql_where)
                elif task_type == 'bizdate_hour':
                    if rule == 'check_data_cnt':
                        if check_task_realtime==1:
                            check.check_data_cnt(bizdatehh_realtime, table_name, sql_where)
                        else:
                            check.check_data_cnt(bizdatehh, table_name, sql_where)

                    if rule == 'check_data_duplicate':
                        if check_task_realtime==1:
                            check.check_data_duplicate(bizdatehh_realtime, table_name, group_by_cols, sql_where)
                        else:
                            check.check_data_duplicate(bizdatehh, table_name, group_by_cols, sql_where)
                elif task_type == 'day':
                    if rule == 'check_data_cnt':
                        if check_task_realtime == 1:
                            check.check_data_cnt(today, table_name, sql_where)
                        else:
                            check.check_data_cnt(bizdate, table_name, sql_where)

                    if rule == 'check_data_duplicate':
                        if check_task_realtime == 1:
                            check.check_data_duplicate(today, table_name, group_by_cols, sql_where)
                        else:
                            check.check_data_duplicate(bizdate, table_name, group_by_cols, sql_where)

todayhh = args['todayhh']
todayhh_realtime = args['todayhh_realtime']
hh = args['hh']
last_hh = args['hh']
bizdate = args['bizdate']
today = args['today']
bizdatehh_realtime = bizdate+hh
bizdatehh = last_hh

print(f"""
    todayhh:{todayhh} 
    todayhh_realtime:{todayhh_realtime} 
    hh:{hh}
    bizdate:{bizdate}
    today:{today}
    bizdatehh_realtime: {bizdatehh_realtime}
    bizdatehh: {bizdatehh}
""")
run(todayhh, hh)
