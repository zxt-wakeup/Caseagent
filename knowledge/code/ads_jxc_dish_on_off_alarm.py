'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

# pyright: reportMissingImports=false, reportUndefinedVariable=false

import importlib
import json
import logging
import sys
import time

import requests
from requests.exceptions import HTTPError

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

    def get_negative_inventory_data(self, today):
        sql = """
        SELECT
            shop_id,
            shop_name,
            material_code,
            material_name,
            parent_category_name,
            category_name,
            is_open_material,
            direct_delivery_open_status,
            if_open,
            recent_ship_num,
            recent_delivery_date,
            material_unit_code,
            material_unit,
            available_stock,
            create_time,
            update_time,
            alarm_time,
            first_negative_deduction_record
        FROM argo_2.dwd_jxc_negative_inventory_di
        WHERE ds = '{today}'
        ORDER BY material_code, shop_id
        """.format(today=today)

        with o.execute_sql(sql).open_reader() as reader:
            data_list = []
            for record in reader:
                row = []
                for value in list(record):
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

    def _request(self, method, url, payload=None):
        headers = {
            'Authorization': 'Bearer ' + self.tenant_access_token,
        }
        if payload is not None:
            headers['Content-Type'] = 'application/json; charset=utf-8'

        response = requests.request(method, url, headers=headers, json=payload, timeout=30)
        try:
            response.raise_for_status()
        except HTTPError:
            LOGGER.error('feishu request failed, method=%s, url=%s, status=%s, body=%s', method, url, response.status_code, response.text)
            raise
        data = response.json()
        if data.get('code', 0) != 0:
            raise RuntimeError(str(data))
        return data

    def get_folder(self, name):
        url = 'https://open.feishu.cn/open-apis/drive/v1/files?folder_token=' + self.root_folder_token
        response = self._request('GET', url, None)
        for file_obj in response.get('data', {}).get('files', []):
            if file_obj.get('type') == 'folder' and file_obj.get('name') == name:
                return file_obj['token']

        payload = {
            'folder_token': self.root_folder_token,
            'name': name,
        }
        try:
            response = self._request('POST', 'https://open.feishu.cn/open-apis/drive/v1/files/create_folder', payload)
            return response['data']['token']
        except Exception:
            LOGGER.warning('create feishu folder failed, fallback to root folder, folder_name=%s', name)
            return self.root_folder_token

    def set_public_permission(self, token):
        payload = {
            'comment_entity': 'anyone_can_edit',
            'external_access': True,
            'invite_external': True,
            'link_share_entity': 'tenant_editable',
            'security_entity': 'anyone_can_edit',
            'share_entity': 'anyone',
        }
        self._request('PATCH', 'https://open.feishu.cn/open-apis/drive/v1/permissions/' + token + '/public?type=sheet', payload)

    def create_sheet_file(self, title, folder_token):
        payload = {
            'title': title,
            'folder_token': folder_token,
        }
        response = self._request('POST', 'https://open.feishu.cn/open-apis/sheets/v3/spreadsheets', payload)
        sheet_token = response['data']['spreadsheet']['spreadsheet_token']
        self.set_public_permission(sheet_token)
        return sheet_token

    def add_sheet(self, sheet_title, sheet_token):
        payload = {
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
        }
        response = self._request('POST', 'https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/' + sheet_token + '/sheets_batch_update', payload)
        return response['data']['replies'][0]['addSheet']['properties']['sheetId']

    def update_rows(self, sheet_token, data_list, sheet_range):
        payload = {
            'valueRange': {
                'range': sheet_range,
                'values': data_list,
            }
        }
        self._request('POST', 'https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/' + sheet_token + '/values_prepend', payload)

    def write_sheet(self, sheet_token, sheet_id, data_list):
        data_len = len(data_list)
        begin = 0
        pos = 1
        while begin < data_len:
            page_size = 1000 if data_len - begin > 1000 else data_len - begin
            end_row = pos + begin + page_size - 1
            sheet_range = sheet_id + '!A' + str(pos + begin) + ':R' + str(end_row)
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
                'text': '负库存告警记录数：' + row_count,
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
                        'title': today + '负库存告警提醒',
                        'content': list_data,
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode('utf-8')

    def send_feishu_msg(self, file_token, row_count, today):
        file_url = 'https://haidilao.feishu.cn/sheets/' + file_token
        json_arr = self.gen_feishu_msg(file_url, row_count, today)
        url = 'https://open.feishu.cn/open-apis/bot/v2/hook/f5046eeb-74e6-4c5b-a140-afa645ea607c'
        self.send_feishu_group(json_arr, url)


def run(today):
    input_data = InputData()
    sheet = FeishuSheet()
    msg = SendMsg()

    data_list = input_data.get_negative_inventory_data(today)
    if len(data_list) == 0:
        LOGGER.info('no negative inventory alerts, today=%s', today)
        return

    folder_token = sheet.get_folder('负库存告警提醒列表' + today)
    sheet_token = sheet.create_sheet_file('负库存告警提醒列表', folder_token)
    sheet_id = sheet.add_sheet('负库存告警提醒列表', sheet_token)

    header_row = [[
        '门店ID',
        '门店名称',
        '物料编码',
        '物料名称',
        '一级类目',
        '二级类目',
        '蜀海当前是否可开货',
        '直送当前是否可开货',
        '是否智能开货物料',
        '最近一次开货数量',
        '最近一次开货交货日期',
        '物料单位编码',
        '物料单位',
        '实时库存',
        '库存快照创建时间',
        '库存快照更新时间',
        '报警时间',
        '首次负向扣减记录',
    ]]
    sheet.write_sheet(sheet_token, sheet_id, header_row + data_list)
    msg.send_feishu_msg(sheet_token, str(len(data_list)), today)
    LOGGER.info('send negative inventory alert success, today=%s, rows=%s', today, len(data_list))


runtime_args = globals().get('args', {})
today = runtime_args['today']
run(today)
