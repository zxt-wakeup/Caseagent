'''PyODPS 3
请确保不要使用从 MaxCompute 下载数据来处理。
本脚本仅用于将查询结果推送到飞书，如平台严格禁止 open_reader，则需要改成数据同步类方案。
'''

import json
import time
import requests
from odps import options

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False


def get_access_token():
    app_id = "cli_a3cb85acb1fc900d"
    app_secret = "r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP"

    url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
    header_app = {"content-type": "application/json; charset=utf-8"}
    post_data_app = {
        "app_id": app_id,
        "app_secret": app_secret
    }

    r_app = requests.post(url_app, json=post_data_app, headers=header_app)
    r_app.raise_for_status()

    return r_app.json()["tenant_access_token"]


class inputData:
    def __init__(self):
        pass

    def get_wl_data_new(self, today):
        sql = """
            SELECT
              ds,
              store_name,
              dish_cnt
            FROM argo_2.ads_argo_store_dish_can_sales_num_df
            WHERE pt = '20260601'
            ORDER BY ds, store_name
        """
        print(sql)

        with o.execute_sql(sql).open_reader() as reader:
            data_list = [list(record.values) for record in reader]

        print(data_list[:10])
        return data_list


class feishuSheet:
    def __init__(self):
        self.tenant_access_token = get_access_token()

    def create_folder(self, today):
        header = {
            "Authorization": "Bearer " + self.tenant_access_token,
            "content-type": "application/json; charset=utf-8"
        }

        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe",
            "name": "门店在售菜品数看板" + today
        })

        requests.request("POST", url, headers=header, data=data_json)

    def create_sheet(self, sheet_title, folder_token):
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + self.tenant_access_token
        }

        payload = json.dumps({
            "title": sheet_title,
            "folder_token": folder_token
        })

        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets"
        r = requests.request("POST", url, headers=header, data=payload)
        r = json.loads(r.content)

        if "code" in r and r["code"] == 0:
            sheet_token = r["data"]["spreadsheet"]["spreadsheet_token"]
            self.set_pri(sheet_token)
            return sheet_token

        print("create_sheet failed:", r)
        return None

    def create_sheets(self, sheets_title, sheet_token):
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + self.tenant_access_token
        }

        data = json.dumps({
            "requests": [
                {
                    "addSheet": {
                        "properties": {
                            "title": sheets_title,
                            "index": 0
                        }
                    }
                }
            ]
        })

        url = (
            "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"
            + sheet_token
            + "/sheets_batch_update"
        )

        r = requests.request("POST", url, headers=header, data=data)
        r = json.loads(r.content)

        if "code" in r and r["code"] == 0:
            return r["data"]["replies"][0]["addSheet"]["properties"]["sheetId"]

        print("create_sheets failed:", r)
        return None

    def update_rows(self, sheet_token, data_list, sheet_range):
        header = {
            "content-type": "application/json",
            "Authorization": "Bearer " + self.tenant_access_token
        }

        data_json = {
            "valueRange": {
                "range": sheet_range,
                "values": data_list
            }
        }

        url = (
            "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"
            + sheet_token
            + "/values_prepend"
        )

        r = requests.post(url=url, headers=header, json=data_json)
        return r

    def write_sheet(self, sheet_token, sheet_id, data_list):
        data_len = len(data_list)
        begin = 0
        end = data_len

        while begin < end:
            page_size = 4000 if end - begin > 4000 else end - begin

            start_row = begin + 1
            end_row = begin + page_size
            sheet_range = sheet_id + "!A" + str(start_row) + ":C" + str(end_row)

            data = data_list[begin: begin + page_size]
            self.update_rows(sheet_token, data, sheet_range)

            begin += page_size

    def set_pri(self, token):
        header = {
            "Authorization": "Bearer " + self.tenant_access_token,
            "content-type": "application/json; charset=utf-8"
        }

        url = (
            "https://open.feishu.cn/open-apis/drive/v1/permissions/"
            + token
            + "/public?type=sheet"
        )

        payload = json.dumps({
            "comment_entity": "anyone_can_edit",
            "external_access": True,
            "invite_external": True,
            "link_share_entity": "tenant_editable",
            "security_entity": "anyone_can_edit",
            "share_entity": "anyone"
        })

        requests.request("PATCH", url, headers=header, data=payload)

    def get_folder(self, name):
        root_folder_token = "fldcnGmrPCur9cRUt8G3HyC7EIe"

        header = {
            "Authorization": "Bearer " + self.tenant_access_token,
            "content-type": "application/json; charset=utf-8"
        }

        url = (
            "https://open.feishu.cn/open-apis/drive/v1/files"
            "?folder_token="
            + root_folder_token
        )

        r = requests.request("GET", url, headers=header)
        r = json.loads(r.text)

        if r["code"] != 0:
            print("get_folder failed:", r)
            return None

        for file in r["data"]["files"]:
            if file["type"] == "folder" and file["name"] == name:
                return file["token"]

        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": root_folder_token,
            "name": name
        })

        r = requests.request("POST", url, headers=header, data=data_json)
        r = json.loads(r.text)

        if r["code"] != 0:
            print("create folder failed:", r)
            return None

        return r["data"]["token"]


class sendMsg:
    def __init__(self):
        pass

    def send_feishu_group(self, data, url):
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self, url, row, today):
        list_data = [
            [
                {
                    "tag": "text",
                    "text": "数量：" + row
                },
                {
                    "tag": "a",
                    "text": "请查看",
                    "href": url
                }
            ]
        ]

        data = {
            "msg_type": "post",
            "content": {
                "post": {
                    "zh_cn": {
                        "title": today + "门店可售菜品数看板",
                        "content": list_data
                    }
                }
            }
        }

        return json.dumps(data, ensure_ascii=True).encode("utf-8")

    def send_feishu_msg(self, file_token, row, today):
        sheet_url = "https://haidilao.feishu.cn/sheets/" + file_token
        json_arr = self.gen_feishu_msg(sheet_url, row, today)

        # 飞书群 webhook
        webhook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/2ece70b5-a6e8-46d0-ab3a-0406a6d4a2a9"

        self.send_feishu_group(json_arr, webhook_url)


def run(today, tomorrow):
    input_data = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    folder_name = "北京、广东门店可售菜品数看板" + today

    sheet.create_folder(today)

    folder_token = sheet.get_folder("门店可售菜品数看板"+today)

    sheet_token = sheet.create_sheet("门店可售菜品数看板", folder_token)
    if sheet_token is None:
        raise Exception("sheet_token is None")

    sheets_id = sheet.create_sheets("门店可售菜品数", sheet_token)
    if sheets_id is None:
        raise Exception("sheets_id is None")

    data_list_wl = input_data.get_wl_data_new(today)

    if len(data_list_wl) > 0:
        data_top = [["日期", "门店名称", "当日可售菜品数"]]
        data = data_top + data_list_wl
        sheet.write_sheet(sheet_token, sheets_id, data)

    time.sleep(5)

    msg.send_feishu_msg(sheet_token, str(len(data_list_wl)), today)


today = args["today"]
tomorrow = args["tomorrow"]

run(today, tomorrow)
