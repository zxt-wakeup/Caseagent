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
        url='https://open.feishu.cn/open-apis/bot/v2/hook/33c7597c-db88-4a84-a202-e85e17e9f1ec' #test
        self.send_feishu_group(jsonArr, url)
     
    
def check(df, msg, todayhh, table, group_lst):
    """
    检查数据在shop_id和material_code粒度上的重复或无数据情况并报警
    
    Args:
        df: DataFrame数据
        msg: 消息发送对象
        todayhh: 当前日期
    """
    
    # 1. 检查数据是否为空
    print(df.empty)
    if df.empty:
        alarm_msg = f"**{table} 数据为空报警**\n\n任务时间: {todayhh}\n\n⚠️ 数据表为空，没有任何数据记录！"
        msg.send_feishu_msg("数据表为空报警", [{"tag": "markdown", "content": alarm_msg}], todayhh)
        return
    
    # 2. 从df中直接计算重复记录
    # 计算每个shop_id和material_code组合的数量
    duplicate_counts = df.groupby(group_lst).size().reset_index(name='record_count')
    
    # 找出重复的记录（记录数大于1）
    duplicate_records = duplicate_counts[duplicate_counts['record_count'] > 1]
    
    # 如果有重复记录
    if not duplicate_records.empty:
        # 构建报警消息
        alarm_msg = f"**{table} 数据重复报警**\n\n"
        alarm_msg += f"**任务时间**: {todayhh}\n"
        alarm_msg += f"**检查维度**: {', '.join(group_lst)}\n\n"
        alarm_msg += "⚠️ **发现重复记录**:\n\n"
        
        # 添加表格形式的重复记录
        alarm_msg += "| " + " | ".join(group_lst) + " | 重复次数 |\n"
        alarm_msg += "| " + " | ".join(["---"] * (len(group_lst) + 1)) + " |\n"
        
        # 显示重复记录（最多10条）
        for index, row in duplicate_records.head(10).iterrows():
            group_values = []
            for field in group_lst:
                group_values.append(str(row[field]))
            alarm_msg += f"| {' | '.join(group_values)} | {row['record_count']} |\n"
        
        # 显示重复记录总数
        total_duplicates = duplicate_records.shape[0]
        alarm_msg += f"\n**重复记录组数**: {total_duplicates} 组\n"
        
        # 添加重复记录示例统计
        total_records = len(df)
        duplicate_record_count = duplicate_records['record_count'].sum() - total_duplicates
        alarm_msg += f"**重复数据条数**: {duplicate_record_count} 条\n"
        alarm_msg += f"**总数据条数**: {total_records} 条\n"
        alarm_msg += f"**重复率**: {(duplicate_record_count/total_records*100):.2f}%\n\n"
        
        msg.send_feishu_msg("数据重复报警", [{"tag": "markdown", "content": alarm_msg}], todayhh)
    else:
        # 如果没有重复，则不报警
        # normal_msg = f"**{table} 数据质量检查通过**\n\n任务时间: {todayhh}\n\n✅ 检查结果：无重复记录"
        # msg.send_feishu_msg("数据质量检查通过", [{"tag": "markdown", "content": normal_msg}], todayhh)
        pass 

        
todayhh=args['todayhh']
msg=sendMsg()

tables = {'argo_2.ads_jxc_secondary_replenishment_df': ['shop_id', 'material_code'],
    'argo_2.ads_jxc_dish_sales_analysis_df': ['pos_store_id', 'material_code','dish_code'],
    'argo_2.ads_jxc_table_sales_analysis_df': ['pos_store_id']
}

for table, group_lst in tables.items():
    print(table)
    sql=f"""
    select * from {table}
    where ds={todayhh}
    """
    df = get_df(sql)
    check(df, msg, todayhh, table, group_lst)
    


