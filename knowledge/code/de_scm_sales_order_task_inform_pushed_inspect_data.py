'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

"""
开发者：李杰
时间：20251103
脚本作用：数据推送后端完成后（de_ads_algo_material_recommend_check_df），调用此接口通知完成
同时携带参数:
check_id
任务下发时间：
任务结束时间（截单时间）：
"""

from odps import ODPS
from odps import options
import requests
import pandas as pd
import json, datetime
import time
from odps import ODPS
import math
import configparser
import requests
import os
from odps import ODPS
from odps import options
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
import time
from datetime import datetime

def insert_data(today,version,type1):
    # 获取当前时间戳
    timestamp = time.time()
    # 将时间戳转换为datetime对象
    dt_object = datetime.fromtimestamp(timestamp)
    # 格式化datetime对象为字符串，精确到秒
    time_str = dt_object.strftime('%Y-%m-%d %H:%M:%S')
    options.tunnel.use_instance_tunnel = True
    options.tunnel.limit_instance_tunnel = False
    # 链接odps
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='argo_2',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api')  # 官方提供的接口

    # d1 = a.values.tolist()
    a = [[version,time_str]]
    d1 = a
    table = o.get_table('argo_2.de_seal_pushed_version_record')
    # table.delete_partition(partition_spec=f'hs={today},type={type1}', if_exists=True)  # 存在的时候才删除
    o.write_table('argo_2.de_seal_pushed_version_record', d1, partition=f'hs={today},type={type1}', create_partition=True)
    print('insert success')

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
    # print(tenant_access_token)
    return tenant_access_token


def sen_end_time(AccessToken, open_id, msg, body):
    # 设置请求的URL
    # 测试
    # url = 'https://ipms-uat.hdltest.com/hdl/app/seal/stock/ieos/order/recommend/check/api/insert' 
    # 设置请求头信息

    # headers = {
    #     'Content-Type': 'application/json',
    #     'Token': '00000da07d3c430e83ad98d8b799000f'
    # }
    url = 'https://ipms.haidilao.com/hdl/app/seal/stock/ieos/order/recommend/check/api/insert'
    headers = {
        'Content-Type': 'application/json',
        'Token': '757aaa4ca24449539732ee4a286e5be2'
    }
    # NORMAL_ORDER：正常订单，EARLY_ORDER：早截单订单
    payload = body
    print(f'推送的数据为 \n {payload}')
    # convert the payload to JSON
    json_payload = json.dumps(payload)
    # 发送POST请求
    response = requests.post(url, data=json_payload, headers=headers)
    print('响应数据返回为', response)
    # 解析响应数据
    if response.status_code == 200:
        response_data = response.json()
        print('响应数据返回为', response_data)
    else:
        sendMsg(AccessToken, open_id, msg)
        print(f'Request failed. Status code: {response.status_code}')


def sendMsg(AccessToken, open_id, msg):
    url = "https://open.feishu.cn/open-apis/im/v1/messages"
    params = {"receive_id_type": "open_id"}
    msgContent = {
        "text": msg,
    }
    req = {
        "receive_id": open_id,
        "msg_type": "text",
        "content": json.dumps(msgContent)
    }
    payload = json.dumps(req)
    header = {
        "content-type": "application/json; charset=utf-8",
        "Authorization": "Bearer " + AccessToken
    }
    response = requests.request("POST", url, params=params, headers=header, data=payload)


def fetch(ds):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='argo_2',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    # 获取取数表
    data = []
    sql = f"""
select version,ds from argo_2.dwd_algo_material_recommend_check_df where ds = {ds} group by version,ds;
    """
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    get_df = pd.DataFrame(data)

    return get_df


def process_time_for(ds, s1, is_early=False):
    from datetime import datetime, timedelta
    # 将字符串ds按照年月日分割
    year, month, day = int(ds[:4]), int(ds[4:6]), int(ds[6:8])
    # 将字符串s1按照时分分割
    hour, minute = map(int, s1.split(':'))
    # 创建datetime对象
    dt = datetime(year, month, day, hour, minute)
    if is_early:
        dt += timedelta(days=1)
    # 格式化为字符串
    end = dt.strftime('%Y-%m-%d %H:%M:%S')
    return end


def push_mes(startTime, checkGroupId, endTime, version1, checkType):
    print('开始推送')
    AccessToken = get_access_token()
    open_id = "ou_f76db15f767ed56896f46701284a7572"
    msg = "测试"
    # checkgroupid先报存为starttime
    checkGroupId = startTime.replace(":", "").replace(" ", "").replace("-", "")

    body = {
        "startTime": startTime,
        "checkGroupId": checkGroupId,
        "endTime": endTime,
        "version": version1,
        "checkType": checkType,
    }


    sen_end_time(AccessToken, open_id, msg, body=body)
    print('推送完成')


def main():
    print('111111111') 
    str_calc_date = args["today"]
    hh = args["hh"]
    ds = str(str_calc_date) + str(hh)
    print('ds 为 ',ds)
    print('222222222')
    t1 = time.time()
    b = fetch(ds)
    t2 = time.time()
    print(f'get data cost {t2 - t1}')
    if b.shape[0] == 1:
        print('版本号唯一')
        print(f'版本号为{b.loc[0, "version"]} ds 为 {b.loc[0, "ds"]}')
        version1 = b.loc[0, "version"]
        ds = b.loc[0, "ds"]
        hh = int(ds[8:10])
        if hh == 14:
            startTime = process_time_for(ds, '10:30', is_early=True)
            checkGroupId = "ut dolore minim non eu"
            endTime = process_time_for(ds, '13:30', is_early=True)
            version = version1
            checkType = "EARLY_ORDER"
            print(startTime, checkGroupId, endTime, version1, checkType)
            push_mes(startTime, checkGroupId, endTime, version1, checkType)
            insert_data(str_calc_date,version,checkType)
        elif hh == 11 or hh==12:
            startTime = process_time_for(ds, '16:30')
            checkGroupId = "ut dolore minim non eu"
            endTime = process_time_for(ds, '22:00')
            version = version1
            checkType = "NORMAL_ORDER"
            print(startTime, checkGroupId, endTime, version1, checkType)
            push_mes(startTime, checkGroupId, endTime, version1, checkType)
            insert_data(str_calc_date,version,checkType)

        else:
            print(f'fail fail fail 当前小时为{hh},在该小时暂未配置正常或者早截单')
    else:
        print('fail fail fail 版本号不唯一，请检查，不向后端传数据')
        version1 = None
        ds = None
        hh = None


if __name__ == '__main__':
    main()
