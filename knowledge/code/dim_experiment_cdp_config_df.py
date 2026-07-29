'''
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://developer.aliyun.com/article/745029
'''
# coding=UTF8
####################################################
#创 建 人:陈恒
#创建日期:2023-07-11
#功   能:读取飞书文档数据，并写入手工表
#表   名:
#修 改 人:
####################################################

import os
import importlib,sys
importlib.reload(sys)
from datetime import datetime
import configparser
import json
from odps import ODPS
import requests
table_name = 'alg_prd.dim_experiment_cdp_config_df'
bizdate = args['bizdate']

def odps_table(table_name,part):
    """连接odps，获取相关表信息"""
    # 拿到表
    t = o.get_table(table_name)
    # 判断是否为分区表
    if t.schema.partitions:
        t.delete_partition(part, if_exists=True)  # 指定if_exists参数，分区存在时才删除分区。
    return t

# 获取token
def get_access_token():
    #app_id = "cli_a20f582e3a78100e"
    #app_secret = "08PbHIizhTZRvEvNQN4YlhcRECsaDVsj"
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
 

def get_wiki_token(tenant_access_token,wiki_token):

    header = {
        "Authorization": "Bearer " + tenant_access_token 
    }
    
    url = "https://open.feishu.cn/open-apis/wiki/v2/spaces/get_node?token="+wiki_token+"" 
    
    r = requests.request("GET", url, headers=header)
    print(r.json())
    r = json.loads(r.content)
    
    if "code" in r and r["code"] == 0:
        return r["data"]["node"]["obj_token"]
    return None


# 发送请求获取数据
def get_sheet_data(true_token,sheet_lenth):
    # 获取tenant_access_token
    tenant_access_token = get_access_token();
    header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
            }
    # 读取电子表格的数据
    url="https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/{}/values_batch_get?ranges=15d347!A2:F{}&valueRenderOption=ToString&dateTimeRenderOption=FormattedString".format(true_token,sheet_lenth)        
    # 发送请求，获取数据
    res=requests.get(url=url, headers=header)
    res_data=res.json()['data']['valueRanges'][0]['values']
    return res_data

# 此方法用于处理传入数据，返回不为空的数据
def value_data(data_list):
    null_data = [None, None, None, None, None, None]
    new_data=[]
    for data in data_list:
        if data == null_data:
            pass
        else:
            new_data.append(data)
    return new_data

def query_spreadsheet(sheet_token):
    # 获取tenant_access_token
    tenant_access_token = get_access_token();
    header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
            }
    #电子表格
    url="https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/{}/sheets/15d347".format(sheet_token)

    request_data=requests.get(url=url, headers=header)
    req_json=request_data.json()
    # print(req_json)
    row_count = req_json["data"]["sheet"]["grid_properties"]["row_count"]
    return  row_count


if __name__=='__main__':

    tenant_access_token = get_access_token()

    wiki_token = 'LhWPw1kRmiLAvdkeTUZcvLS4n5b'

    true_token = get_wiki_token(tenant_access_token,wiki_token)

    # 设置写入的分区
    part='ds='+bizdate

    # 初始化odps对象
    t = odps_table(table_name,part)

    # 获取表格的row
    row_lenth = query_spreadsheet(true_token)

    # 获取表格数据
    sheet_data = value_data(get_sheet_data(true_token,row_lenth))
    all_records = []

    # print(sheet_data)
    # 为数据添加一条写入时间记录
    now_time=datetime.now()
    for data in sheet_data:
        record = [data[0]
                ,data[1]
                ,data[2]
                ,data[3]
                ,data[4]
                ,data[5]]
        all_records.append(record)

    # 向库中写入
    print('处理前：',len(all_records))
    if all_records:
        with t.open_writer(partition=part, create_partition=True) as writer:
            writer.write(all_records)