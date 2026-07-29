'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
import os
import importlib,sys
import time
import datetime
import math
import configparser
import json
from odps import ODPS
import requests
from datetime import datetime, timedelta, date

# 传入日期参数
bizdate = args['bizdate']


class Setting():
    '''设置初始参数'''
    timestamp = str(int(time.time()))
    bizdate = bizdate


# 获取token
def get_access_token():
    app_id = "cli_a20f582e3a78100e"
    app_secret = "08PbHIizhTZRvEvNQN4YlhcRECsaDVsj"
    url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
    # 请求Header（字典形式储存）
    header_app = {"content-type": "application/json; charset=utf-8"}
    # 请求Body（字典形式储存）
    post_data_app = {"app_id": app_id,
                     "app_secret": app_secret}
    # 发送POST请求
    r_app = requests.post(url_app, post_data_app, header_app)
    # 获取tenant_access_token
    tenant_access_token = r_app.json()['tenant_access_token']
    print(tenant_access_token)
    return tenant_access_token


def get_node(tenant_access_token, token):
    # 获取知识库节点信息
    url = "https://open.feishu.cn/open-apis/wiki/v2/spaces/get_node?token=" + token
    # 请求Header（字典形式储存）
    header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
    }
    # 发送请求
    res = requests.get(url, headers=header)
    return res.json()


# 发送请求获取数据 数量较小
def get_sheet_data(tenant_access_token, row_count, obj_token, sheet_name):
    header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
    }
    url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/" + obj_token + "/values_batch_get?ranges=" + sheet_name + "!A2:J{}&valueRenderOption=ToString&dateTimeRenderOption=FormattedString".format(
        row_count)
    # 发送请求，获取数据
    res = requests.get(url=url, headers=header)
    print(json.dumps(res.json()))
    res_data = res.json()['data']['valueRanges'][0]['values']
    spreadsheetToken = res.json()['data']['spreadsheetToken']

    return spreadsheetToken, res_data


# 发送请求获取数据 数量较大
def get_sheet_data_in_batches(tenant_access_token, row_count, batch_size, obj_token, sheet_name, row_column_number):
    header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
    }

    res_data = []
    batch_count = row_count / batch_size
    batch_list = list(range(0, math.ceil(batch_count)))

    for batch_no in batch_list:
        if batch_no == 0:
            index_1 = 2
            index_2 = batch_size
        elif batch_no == batch_list[-1]:
            index_1 = 1 + batch_no * batch_size
            index_2 = row_count
        else:
            index_1 = 1 + batch_no * batch_size
            index_2 = batch_size + batch_no * batch_size
        print("index:", index_1, index_2)
        # 读取电子表格的数据（本次）：
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/" + obj_token + "/values_batch_get?ranges=" + sheet_name + "!A{index_A}:J{index_B}&valueRenderOption=ToString&dateTimeRenderOption=FormattedString".format(
            index_A=index_1, index_B=index_2)
        # 发送请求，获取数据
        res = requests.get(url=url, headers=header)
        # print(res.json())
        values = res.json()['data']['valueRanges'][0]['values']
        # 使用列表推导式获取每行的前N列
        values = [[row[i] for i in range(row_column_number)] for row in values]
        res_data = res_data + values
    return res_data


# 获取excel的行数
def query_spreadsheet(tenant_access_token, obj_token, sheet_name):
    header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
    }
    # 电子表格
    url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/" + obj_token + "/sheets/" + sheet_name

    request_data = requests.get(url=url, headers=header)
    req_json = request_data.json()
    print(json.dumps(req_json))
    row_count = req_json["data"]["sheet"]["grid_properties"]["row_count"]
    return row_count


def data_to_odps_data_before(tab_name, partitions):
    o = ODPS(odps_id, odps_key, odps_project, endpoint=odps_end_point)
    t = o.get_table(tab_name)
    t.delete_partition(partitions, if_exists=True)  # 存在的时候才删除
    t.create_partition(partitions)


def data_to_odps(tab_name, data_list, partitions):
    o = ODPS(odps_id, odps_key, odps_project, endpoint=odps_end_point)
    t = o.get_table(tab_name)
    # 此处拿到的数据就是一个list不需要再处理
    # values = []
    # for x in data_list:
    #     value = []
    #     value.append(json.dumps(x))
    #     values.append(value)

    data_to_odps_data_before(tab_name, partitions)
    with t.open_writer(partition=partitions, create_partition=False) as writer:
        writer.write(data_list)

if __name__ == '__main__':
    tenant_access_token = get_access_token()
    # 飞书链接对应的token与sheetname 
    # https://haidilao.feishu.cn/wiki/JApow0jI9iNxsSkpNPmcTkr3n8b?sheet=S29WZd
    token = 'JjqhwmAOziZMVMkPLeUcGQxAn8T'
    sheet_name = '90d626'
    res = get_node(tenant_access_token, token)
    obj_token = res['data']['node']['obj_token']

    row_count = query_spreadsheet(tenant_access_token, obj_token, sheet_name)

    batch_size = 100
    # 控制每行保留得列数，有些空列不存，例如只取每行得前5列
    row_column_number = 2
    # 设置写入的分区
    partitions='ds='+bizdate
    print(partitions)

    data_list = get_sheet_data_in_batches(tenant_access_token, row_count, batch_size, obj_token, sheet_name, row_column_number)
    items = []
    for x in data_list:
        # 如果门店编码为空，不录入
        if x[0] != None and x[1] != None:
            print(x)
            x.append('日清菜品')
            items.append(x)
    print("数据量：", len(items))
    # print(items)
    table = o.get_table('alg_prd.src_feishu_sellout_sealstock_attribution_config_df')
    pt = f'ds="{bizdate}"'
    o.write_table('alg_prd.src_feishu_sellout_sealstock_attribution_config_df', items, partition=pt, create_partition=True)
    

    token = 'JjqhwmAOziZMVMkPLeUcGQxAn8T'
    sheet_name = '67ooDU'
    res = get_node(tenant_access_token, token)
    obj_token = res['data']['node']['obj_token']

    row_count = query_spreadsheet(tenant_access_token, obj_token, sheet_name)

    batch_size = 100
    # 控制每行保留得列数，有些空列不存，例如只取每行得前5列
    row_column_number = 2
    # 设置写入的分区
    partitions='ds='+bizdate
    print(partitions)

    data_list = get_sheet_data_in_batches(tenant_access_token, row_count, batch_size, obj_token, sheet_name, row_column_number)
    items = []
    for x in data_list:
        # 如果门店编码为空，不录入
        if x[0] != None and x[1] != None:
            print(x)
            x.append('门店菜品替换')
            items.append(x)
    print("数据量：", len(items))
    # print(items)
    table = o.get_table('alg_prd.src_feishu_sellout_sealstock_attribution_config_df')
    pt = f'ds="{bizdate}"'
    o.write_table('alg_prd.src_feishu_sellout_sealstock_attribution_config_df', items, partition=pt, create_partition=True)