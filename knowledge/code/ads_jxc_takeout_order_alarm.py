'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

import importlib
import json
import logging
import sys
import time

import requests

from odps import ODPS
from odps import options


importlib.reload(sys)

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

logging.basicConfig(level=logging.INFO, format='%(asctime)s %(levelname)s %(message)s')
LOGGER = logging.getLogger('ads_jxc_negative_inventory_alarm')


# 链接 odps
o = ODPS(
    access_id='LTAI5tHR2kA15sReE43dyBzd',
    secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
    project='alg_prd',
    endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api'
)


def get_access_token():
    app_id = 'cli_a3cb85acb1fc900d'
    app_secret = 'r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP'
    url_app = 'https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal'
    header_app = {'content-type': 'application/json; charset=utf-8'}
    post_data_app = {
        'app_id': app_id,
        'app_secret': app_secret,
    }
    response = requests.post(url_app, headers=header_app, json=post_data_app, timeout=30)
    response.raise_for_status()
    return response.json()['tenant_access_token']


class InputData(object):
    def __init__(self):
        pass

    def get_takeout_order_alarm_data(self, today):
        columns = [
            'store_name',
            'yx_shop_name',
            'trade_no',
            'platform',
            'product_line',
            'tenant_id',
            'order_code',
            'package_name',
            'sub_item_name',
            'expect_dish_unicode',
            'place_time',
            'first_deduct_time',
            'expect_deduct_qty',
            'actual_deduct_qty',
            'order_total_cnt',
            'exception_type',
            'alarm_time',
        ]
        sql = """
        SELECT
            store_name,
            yx_shop_name,
            trade_no,
            platform,
            product_line,
            tenant_id,
            order_code,
            package_name,
            sub_item_name,
            expect_dish_unicode,
            place_time,
            first_deduct_time,
            expect_deduct_qty,
            actual_deduct_qty,
            order_total_cnt,
            exception_type,
            alarm_time
        FROM argo_2.dwd_jxc_takeout_order_alarm_di
        WHERE ds = '{today}'
        ORDER BY trade_no
        """.format(today=today)

        # with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        #     data = reader.to_pandas()
        # data_list = data.values.tolist()
        data_list = []
        with o.execute_sql(sql).open_reader() as reader:
            for record in reader:
                row = []
                for column in columns:
                    value = record[column]
                    if value is None:
                        row.append('')
                    else:
                        row.append(str(value))
                data_list.append(row)
        return data_list


class FeishuSheet(object):
    def __init__(self):
        self.tenant_access_token = get_access_token()
        self.root_folder_token = 'fldcnGmrPCur9cRUt8G3HyC7EIe'
        self.folder_prefix = '外卖降级订单告警提醒列表'

    def create_folder(self, today):
        header = {
            'Authorization': 'Bearer ' + self.tenant_access_token,
        }
        url = 'https://open.feishu.cn/open-apis/drive/v1/files/create_folder'
        data_json = json.dumps({
            'folder_token': self.root_folder_token,
            'name': '外卖降级订单告警提醒列表' + today,
        })
        response = requests.request('POST', url, headers=header, data=data_json, timeout=30)
        if response.status_code >= 400:
            LOGGER.warning('create folder failed, status=%s, body=%s', response.status_code, response.text)

    def set_public_permission(self, token):
        header = {
            'Authorization': 'Bearer ' + self.tenant_access_token,
        }
        payload = json.dumps({
            'comment_entity': 'anyone_can_edit',
            'external_access': True,
            'invite_external': True,
            'link_share_entity': 'tenant_editable',
            'security_entity': 'anyone_can_edit',
            'share_entity': 'anyone'
        })
        url = 'https://open.feishu.cn/open-apis/drive/v1/permissions/' + token + '/public?type=sheet'
        response = requests.request('PATCH', url, headers=header, data=payload, timeout=30)
        if response.status_code >= 400:
            LOGGER.warning('set sheet permission failed, status=%s, body=%s', response.status_code, response.text)

    def create_sheet_file(self, title, folder_token):
        header = {
            'content-type': 'application/json; charset=utf-8',
            'Authorization': 'Bearer ' + self.tenant_access_token,
        }
        url = 'https://open.feishu.cn/open-apis/sheets/v3/spreadsheets'

        payload_list = [
            {'title': title, 'folder_token': folder_token},
        ]
        if folder_token != self.root_folder_token:
            payload_list.append({'title': title, 'folder_token': self.root_folder_token})
        payload_list.append({'title': title})

        for payload_obj in payload_list:
            payload = json.dumps(payload_obj)
            for i in range(3):
                response = requests.request('POST', url, headers=header, data=payload, timeout=30)
                body = json.loads(response.content)
                if response.status_code < 400 and 'code' in body and body['code'] == 0:
                    sheet_token = body['data']['spreadsheet']['spreadsheet_token']
                    self.set_public_permission(sheet_token)
                    return sheet_token
                LOGGER.warning(
                    'create sheet failed, retry=%s, status=%s, payload=%s, resp=%s',
                    i + 1,
                    response.status_code,
                    str(payload_obj),
                    str(body)
                )
                time.sleep(2)

        return None

    def add_sheet(self, sheet_title, sheet_token):
        header = {
            'content-type': 'application/json; charset=utf-8',
            'Authorization': 'Bearer ' + self.tenant_access_token,
        }
        payload = json.dumps({
            'requests': [
                {
                    'addSheet': {
                        'properties': {
                            'title': sheet_title,
                            'index': 0,
                        }
                    }
                }
            ]
        })
        url = 'https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/' + sheet_token + '/sheets_batch_update'
        response = requests.request('POST', url, headers=header, data=payload, timeout=30)
        body = json.loads(response.content)
        if response.status_code < 400 and 'code' in body and body['code'] == 0:
            return body['data']['replies'][0]['addSheet']['properties']['sheetId']
        raise RuntimeError('create sheet tab failed: ' + str(body))

    def get_folder(self, name):
        header = {
            'Authorization': 'Bearer ' + self.tenant_access_token,
        }
        url = 'https://open.feishu.cn/open-apis/drive/v1/files?folder_token=' + self.root_folder_token
        response = requests.request('GET', url, headers=header, timeout=30)
        body = json.loads(response.text)
        if response.status_code >= 400 or body.get('code') != 0:
            LOGGER.warning('list folder failed, status=%s, body=%s', response.status_code, response.text)
            return self.root_folder_token

        folder = ''
        fallback_folder = ''
        fallback_name = ''
        for file_obj in body['data']['files']:
            if file_obj['type'] == 'folder' and file_obj['name'] == name:
                folder = file_obj['token']
                break
            if file_obj['type'] == 'folder' and file_obj['name'].startswith(self.folder_prefix):
                if fallback_name == '' or file_obj['name'] > fallback_name:
                    fallback_name = file_obj['name']
                    fallback_folder = file_obj['token']

        if folder == '':
            url = 'https://open.feishu.cn/open-apis/drive/v1/files/create_folder'
            data_json = json.dumps({
                'folder_token': self.root_folder_token,
                'name': name,
            })
            response = requests.request('POST', url, headers=header, data=data_json, timeout=30)
            body = json.loads(response.text)
            if response.status_code >= 400 or body.get('code') != 0:
                if fallback_folder != '':
                    LOGGER.warning('create folder failed, fallback existing folder=%s, status=%s, body=%s', fallback_name, response.status_code, response.text)
                    return fallback_folder
                LOGGER.warning('create folder failed, fallback root, status=%s, body=%s', response.status_code, response.text)
                return self.root_folder_token
            return body['data']['token']

        return folder

    def update_rows(self, sheet_token, data_list, sheet_range):
        header = {
            'content-type': 'application/json',
            'Authorization': 'Bearer ' + self.tenant_access_token,
        }
        payload = {
            'valueRange': {
                'range': sheet_range,
                'values': data_list,
            }
        }
        url = 'https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/' + sheet_token + '/values_prepend'
        response = requests.post(url=url, headers=header, json=payload, timeout=30)
        if response.status_code >= 400:
            LOGGER.warning('write sheet rows failed, status=%s, body=%s', response.status_code, response.text)
        return False

    def write_sheet(self, sheet_token, sheet_id, data_list):
        data_len = len(data_list)
        begin = 0
        pos = 1
        while begin < data_len:
            page_size = 1000 if data_len - begin > 1000 else data_len - begin
            end_row = pos + begin + page_size - 1
            sheet_range = sheet_id + '!A' + str(pos + begin) + ':Q' + str(end_row)
            page = data_list[begin:(begin + page_size)]
            self.update_rows(sheet_token, page, sheet_range)
            begin += page_size
            time.sleep(0.2)


class SendMsg(object):
    def __init__(self):
        pass

    def send_feishu_group(self, data, url):
        header = {'Content-type': 'application/json; charset=utf-8'}
        response = requests.post(url, data=data, headers=header, timeout=30)
        response.raise_for_status()

    def gen_feishu_msg(self, url, row_count, today):
        list_data = [[
            {
                'tag': 'text',
                'text': '外卖降级订单告警记录数：' + row_count,
            },
            {
                'tag': 'a',
                'text': '请查看',
                'href': url,
            },
        ]]
        data = {
            'msg_type': 'post',
            'content': {
                'post': {
                    'zh_cn': {
                        'title': today + '外卖降级订单告警提醒',
                        'content': list_data,
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode('utf-8')

    def send_feishu_msg(self, file_token, row_count, today):
        file_url = 'https://haidilao.feishu.cn/sheets/' + file_token
        json_arr = self.gen_feishu_msg(file_url, row_count, today)
        url = 'https://open.feishu.cn/open-apis/bot/v2/hook/a33ff4e0-4903-4e33-8cc6-67626ff65bb0'
        self.send_feishu_group(json_arr, url)


def run(today):
    input_data = InputData()
    sheet = FeishuSheet()
    msg = SendMsg()

    data_list = input_data.get_takeout_order_alarm_data(today)
    if len(data_list) == 0:
        LOGGER.info('no takeout order alerts, today=%s', today)
        return

    sheet.create_folder(today)
    sheet_name = '外卖降级订单告警提醒列表' + today
    folder_token = sheet.get_folder(sheet_name)
    sheet_token = sheet.create_sheet_file(sheet_name, folder_token)
    if sheet_token is None:
        raise RuntimeError('create feishu spreadsheet failed')
    sheet_id = sheet.add_sheet(sheet_name, sheet_token)

    header_row = [[
        '对内门店名称',
        '对外门店名称',
        '云徙订单号',
        '平台',
        '业务线',
        '租户ID',
        '渠道订单号',
        '套餐名称',
        '子商品名称',
        '子商品编码',
        '订单时间',
        '扣减时间',
        '应扣减数量',
        '实际扣减数量',
        '订单总数',
        '异常类型',
        '报警时间'
    ]]
    sheet.write_sheet(sheet_token, sheet_id, header_row + data_list)
    msg.send_feishu_msg(sheet_token, str(len(data_list)), today)
    LOGGER.info('send takeout order alert success, today=%s, rows=%s', today, len(data_list))


runtime_args = globals().get('args', {})
today = runtime_args['today']
run(today)
