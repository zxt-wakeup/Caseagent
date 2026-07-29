'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

import time
import math
import json
import re
import requests
from odps import ODPS

# 传入日期参数
bizdate = args['bizdate']


class Setting():
    '''设置初始参数'''
    timestamp = str(int(time.time()))
    bizdate = bizdate


# 飞书链接：
# https://haidilao.feishu.cn/wiki/GKcWw7iPAiJUn0klkHfc94VBnkh?sheet=8adcff
WIKI_TOKEN = 'GKcWw7iPAiJUn0klkHfc94VBnkh'
SHEET_NAME = '8adcff'

# 目标表
# 注意：飞书字段是 ds，但 ODPS 表如果用 ds 做分区，普通字段不能也叫 ds。
# 这里默认目标表字段为：calendar_ds, holiday_name, is_holiday, is_working_day, benchmark_day
TARGET_TABLE = 'argo_2.dim_marketing_calendar_df'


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
            index_1 = 1
            index_2 = batch_size
        elif batch_no == batch_list[-1]:
            index_1 = 1 + batch_no * batch_size
            index_2 = row_count
        else:
            index_1 = 1 + batch_no * batch_size
            index_2 = batch_size + batch_no * batch_size

        print("index:", index_1, index_2)

        # 飞书表字段：ds, holiday_name, is_holiday, is_working_day, benchmark_day
        url = (
            "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"
            + obj_token
            + "/values_batch_get?ranges="
            + sheet_name
            + "!A{index_A}:E{index_B}&valueRenderOption=ToString&dateTimeRenderOption=FormattedString"
        ).format(index_A=index_1, index_B=index_2)

        res = requests.get(url=url, headers=header)
        res_json = res.json()
        print(json.dumps(res_json, ensure_ascii=False))

        values = res_json['data']['valueRanges'][0].get('values', [])

        for row in values:
            new_row = []
            for i in range(row_column_number):
                if i < len(row):
                    new_row.append(row[i])
                else:
                    new_row.append(None)
            res_data.append(new_row)

    return res_data


def normalize_cell(value):
    if value is None:
        return ''
    return str(value).strip()


def is_header_row(row):
    joined = ''.join([normalize_cell(x).lower() for x in row])
    return (
        'holiday_name' in joined
        or 'is_holiday' in joined
        or 'is_working_day' in joined
        or 'benchmark_day' in joined
        or '节假日' in joined
        or '对标' in joined
    )


def parse_date_yyyymmdd(value, required):
    value = normalize_cell(value)

    if value == '':
        if required:
            raise ValueError("日期不能为空")
        return ''

    digits = re.sub(r'[^0-9]', '', value)
    if len(digits) >= 8:
        return digits[:8]

    raise ValueError("日期格式错误: {}".format(value))


def parse_int_flag(value, field_name):
    value = normalize_cell(value)

    if value in ('1', '1.0', '是', 'Y', 'y', 'true', 'True', 'TRUE'):
        return 1

    if value in ('0', '0.0', '否', 'N', 'n', 'false', 'False', 'FALSE'):
        return 0

    raise ValueError("{} 字段不是合法 0/1: {}".format(field_name, value))


def parse_rows(raw_rows):
    if raw_rows is None or len(raw_rows) == 0:
        return []

    # 表字段固定：
    # ds, holiday_name, is_holiday, is_working_day, benchmark_day
    if is_header_row(raw_rows[0]):
        data_rows = raw_rows[1:]
    else:
        data_rows = raw_rows

    records = []

    for row_no, row in enumerate(data_rows, start=2):
        if row is None or len(row) == 0:
            continue

        is_empty = True
        for x in row:
            if normalize_cell(x) != '':
                is_empty = False
                break
        if is_empty:
            continue

        calendar_ds = parse_date_yyyymmdd(row[0], required=True)
        holiday_name = normalize_cell(row[1])
        is_holiday = parse_int_flag(row[2], 'is_holiday')
        is_working_day = parse_int_flag(row[3], 'is_working_day')
        benchmark_day = parse_date_yyyymmdd(row[4], required=False)

        if holiday_name == '':
            raise ValueError("第 {} 行 holiday_name 为空".format(row_no))

        records.append([
            calendar_ds,
            holiday_name,
            is_holiday,
            is_working_day,
            benchmark_day
        ])

    return records


def write_to_odps(records):
    table = o.get_table(TARGET_TABLE)
    pt = 'ds="{}"'.format(bizdate)

    table.delete_partition(pt, if_exists=True)

    o.write_table(
        TARGET_TABLE,
        records,
        partition=pt,
        create_partition=True
    )


def process():
    tenant_access_token = get_access_token()

    res = get_node(tenant_access_token, WIKI_TOKEN)
    obj_token = res['data']['node']['obj_token']

    row_count = query_spreadsheet(tenant_access_token, obj_token, SHEET_NAME)
    print("飞书表行数:", row_count)

    batch_size = 500
    row_column_number = 5

    data_list = get_sheet_data_in_batches(
        tenant_access_token,
        row_count,
        batch_size,
        obj_token,
        SHEET_NAME,
        row_column_number
    )

    records = parse_rows(data_list)
    print("有效数据量:", len(records))

    if len(records) == 0:
        raise ValueError("飞书表没有有效数据，终止写表")

    write_to_odps(records)
    print("写入完成：table={}, partition=ds={}".format(TARGET_TABLE, bizdate))


if __name__ == '__main__':
    process()