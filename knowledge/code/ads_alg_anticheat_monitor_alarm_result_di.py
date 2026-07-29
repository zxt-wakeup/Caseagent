'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
import requests
import json
import sys,os
import pandas as pd
from odps import ODPS
from odps import options
import datetime
import time
import lark_oapi as lark
from lark_oapi.api.im.v1 import *
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

#算法应用
def get_access_token():
    app_id = "cli_a7fcbec7562f100e"
    app_secret = "F3hVqoYd74cahVLAi8tHgfIhZbDY7ye0"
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

userids = {
    'fengyi': '11812253',
    'zhouxiang': 'e733eg7c'
}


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

    def gen_feishu_msg(self,title , list_data, todayhh):
        data = {
        "msg_type": "interactive",
        "card": {
                "schema": "2.0",
                "config": {
                    "update_multi": True,
                    "locales": [
                        "en_us"
                    ],
                    "style": {
                        "text_size": {
                            "normal_v2": {
                                "default": "normal",
                                "pc": "normal",
                                "mobile": "heading"
                            }
                        }
                    }
                },
                "body": {
                    "direction": "vertical",
                    "padding": "12px 12px 12px 12px",
                    "elements": list_data
                },
                "header": {
                    "title": {
                        "tag": "plain_text",
                        "content": title
                    },
                    "subtitle": {
                        "tag": "plain_text",
                        "content": ""
                    },
                    "template": "blue",
                    "padding": "12px 12px 12px 12px"
                }
            }
        }
        print(data)
        return json.dumps(data, ensure_ascii=True).encode("utf-8")

    def send_feishu_msg(self, title, list_data, todayhh):
        jsonArr = self.gen_feishu_msg(title ,list_data, todayhh)
        
        # 飞书群webhook
        url='https://open.feishu.cn/open-apis/bot/v2/hook/ee048361-0388-4a6e-a39c-661df7a43a77'
        # url='https://open.feishu.cn/open-apis/bot/v2/hook/f5046eeb-74e6-4c5b-a140-afa645ea607c' #test
        self.send_feishu_group(jsonArr, url)
     
    
def check(df, msg, todayhh):
    
    for type_name in df['type_name'].unique():
        type_df = df[df['type_name']==type_name]
        print(f'--------{type_name}--------')
        feishu_msg_list = []
        feishu_msg_list.append(
            {
                "tag": "markdown",
                "content": f"\n 数据查询时间范围 今日 00点 - {todayhh[8:]}点 \n",
                "text_align": "left",
                "text_size": "normal_v2",
                "margin": "0px 0px 0px 0px"
            }
        )
        if type_name in ('订餐-预定今日到店订单预留手机号段占比异常告警','订餐-今日创建订单预留手机号段占比异常告警'):
            feishu_msg_list.append(
                {
                    "tag": "markdown",
                    "content": f"""--- 
号段    今日订单数  今日占比    历史占比    超标
                    """,
                    "text_align": "left",
                    "text_size": "normal_v2",
                    "margin": "0px 0px 0px 0px"
                }
            ) 
        else :
            feishu_msg_list.append(
                {
                    "tag": "markdown",
                    "content": f"""--- 
                    """,
                    "text_align": "left",
                    "text_size": "normal_v2",
                    "margin": "0px 0px 0px 0px"
                }
            ) 
        alarm_msg = ''
        for index, row in type_df.iterrows():
            content = row['content']
            alarm_msg += f'{content} \n'  
        feishu_msg_list.append(
            {
                "tag": "markdown",
                "content": f"""
{alarm_msg}
                """,
                "text_align": "left",
                "text_size": "normal_v2",
                "margin": "0px 0px 0px 0px"
            }
        ) 

        print(feishu_msg_list)
        msg.send_feishu_msg(type_name, feishu_msg_list, todayhh)

        
todayhh=args['todayhh']
msg=sendMsg()

sql="""
select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
where ds={today}
""".format(today=todayhh[:8])
df = get_df(sql)
check_df = df[df['execute_msg']==0]

if check_df.shape[0] != 0:
    check(check_df, msg, todayhh)

    df['execute_msg']=1
    data = df.values.tolist()
    table = o.get_table('alg_prd.dws_alg_anticheat_monitor_alarm_di')
    pt = 'ds=' + todayhh[:8]
    table.delete_partition(pt, if_exists=True)
    # 预测结果写到目标表
    o.write_table('alg_prd.dws_alg_anticheat_monitor_alarm_di', data, partition=pt, create_partition=True)

    check_df['execute_msg']=1
    check_data = check_df.values.tolist()
    table_res = o.get_table('alg_prd.ads_alg_anticheat_monitor_alarm_result_di')
    pt = 'ds=' + todayhh[:8]
    o.write_table('alg_prd.ads_alg_anticheat_monitor_alarm_result_di', check_data, partition=pt, create_partition=True)


