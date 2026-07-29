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
        # url='https://open.feishu.cn/open-apis/bot/v2/hook/f5046eeb-74e6-4c5b-a140-afa645ea607c' #test
        # url='https://open.feishu.cn/open-apis/bot/v2/hook/7eb83495-315f-4402-8ec7-9507f09d89cd' #test
        url='https://open.feishu.cn/open-apis/bot/v2/hook/92a36ec0-05c8-4ff5-96dd-77b1e1ae3a3f'
        self.send_feishu_group(jsonArr, url)
     
    

def notice(todayhh):
    normal_msg = f"**二次补货数据推送成功** 任务时间: {todayhh}\n\n"
    sql_1 = f"select count(distinct shop_id||material_code) cnt from argo_2.ads_jxc_secondary_replenishment_df where ds={todayhh}"
    res_df = get_df(sql_1)
    cnt_value = res_df['cnt'].iloc[0] if not res_df.empty else 0
    normal_msg += f"• 二次补货结果-门店物料表： {cnt_value}条\n"

    sql_1 = f"select count(distinct pos_store_id||material_code||dish_code) cnt from argo_2.ads_jxc_dish_sales_analysis_df where ds={todayhh}"
    res_df = get_df(sql_1)
    cnt_value = res_df['cnt'].iloc[0] if not res_df.empty else 0
    normal_msg += f"• 二次补货结果-门店菜品物料表： {cnt_value}条\n"

    sql_1 = f"select count(distinct pos_store_id) cnt from argo_2.ads_jxc_table_sales_analysis_df where ds={todayhh}"
    res_df = get_df(sql_1)
    cnt_value = res_df['cnt'].iloc[0] if not res_df.empty else 0
    normal_msg += f"• 二次补货结果-门店表： {cnt_value}条\n\n"

    msg.send_feishu_msg("二次补货数据推送成功", [{"tag": "markdown", "content": normal_msg}], todayhh)
        
def push_server(todayhh):
    #-----------测试
    # token: 00000da07d3c430e83ad98d8b799000f
    # server_check_url = 'https://ipms-uat.hdltest.com/hdl/app/seal/stock/order/goods/dimensionApprove/insert'

    #-----------生产
    server_check_url = 'https://ipms.haidilao.com/hdl/app/seal/stock/order/goods/dimensionApprove/insert'
    token='757aaa4ca24449539732ee4a286e5be2'
    
    headers = {
        "content-type": "application/json; charset=utf-8",
        "token": token
    }
    post_data = {"version": f"{todayhh[:8]}"}
    print(post_data)
    res = requests.post(server_check_url, json=post_data, headers=headers)
    print("状态码:", res.status_code)
    print("响应内容:", res.text)  

todayhh=args['todayhh']
msg=sendMsg()

notice(todayhh)
push_server(todayhh)



