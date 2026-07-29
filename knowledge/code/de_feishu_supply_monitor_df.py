'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
"""门店智能补货监控汇总脚本。

支持两种运行方式：
1. DataWorks / MaxCompute 调度环境注入全局变量 `args` 和 `o`
2. 本地调试时通过环境变量提供参数和 ODPS 连接信息
"""

import json
import os
import time

import requests

try:
    from odps import ODPS, options
except ImportError:
    ODPS = None
    options = None
else:
    options.tunnel.use_instance_tunnel = True
    options.tunnel.limit_instance_tunnel = False


ROOT_FOLDER_TOKEN = "fldcnGmrPCur9cRUt8G3HyC7EIe"
REPORT_FOLDER_NAME = "异常数汇总"
REPORT_PARENT_FOLDER_KEYWORDS = ("供应链", "智能开货", "智能补货")
REPORT_PARENT_FOLDER_EXCLUDE_KEYWORDS = ("KPAD", "热线")
FEISHU_APP_ID = "cli_a3cb85acb1fc900d"
FEISHU_APP_SECRET = "r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP"
DEFAULT_WEBHOOK_URL = (
    "https://open.feishu.cn/open-apis/bot/v2/hook/"
    "b266e932-52ba-400f-97e4-0c391570f518"
)
# https://open.feishu.cn/open-apis/bot/v2/hook/
# DEFAULT_WEBHOOK_URL = ("https://open.feishu.cn/open-apis/bot/v2/hook/6345d993-88d2-488c-8db4-a745569e61d8")


def get_runtime_arg(name, default=None):
    runtime_args = globals().get("args", {})
    if isinstance(runtime_args, dict) and name in runtime_args:
        return runtime_args[name]
    return os.getenv(name.upper(), default)


# def get_odps_client():
#     runtime_client = globals().get("o")
#     if runtime_client is not None:
#         return runtime_client

#     if ODPS is None:
#         raise RuntimeError(
#             "当前环境未安装 `pyodps`。请先执行 `pip install pyodps`，"
#             "或在调度环境中直接注入全局变量 `o`。"
#         )

#     access_id = os.getenv("ODPS_ACCESS_ID")
#     access_key = os.getenv("ODPS_SECRET_ACCESS_KEY")
#     project = os.getenv("ODPS_PROJECT")
#     endpoint = os.getenv("ODPS_ENDPOINT")
#     if all([access_id, access_key, project, endpoint]):
#         return ODPS(access_id, access_key, project=project, endpoint=endpoint)

#     raise RuntimeError(
#         "未找到可用的 ODPS 连接。请在调度环境注入全局变量 `o`，"
#         "或设置环境变量 `ODPS_ACCESS_ID`、`ODPS_SECRET_ACCESS_KEY`、"
#         "`ODPS_PROJECT`、`ODPS_ENDPOINT`。"
#     )


def get_access_token():
    url = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
    headers = {"content-type": "application/json; charset=utf-8"}
    payload = {"app_id": FEISHU_APP_ID, "app_secret": FEISHU_APP_SECRET}
    response = requests.post(url, json=payload, headers=headers, timeout=30)
    response.raise_for_status()
    response_json = response.json()
    if "tenant_access_token" not in response_json:
        raise RuntimeError(f"获取飞书 token 失败: {response_json}")
    return response_json["tenant_access_token"]


class InputData:
    def __init__(self):
        pass 

    def query_to_df(self, sql):
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            return reader.to_pandas()

    @staticmethod
    def _to_rows(data):
        if data.empty:
            return []
        rows = data.astype(object).where(data.notna(), None).values.tolist()
        return [
            [InputData._normalize_cell(value) for value in row]
            for row in rows
        ]

    @staticmethod
    def _normalize_cell(value):
            if value is None:
                return None
            if isinstance(value, (list, tuple, set)):
                items = [
                    str(item)
                    for item in value
                    if item is not None and str(item).strip() not in ("", "None", "NULL")
                ]
                return "{" + ", ".join(items) + "}" if items else ""
            if hasattr(value, "tolist"):
                value = value.tolist()
                if isinstance(value, (list, tuple, set)):
                    items = [
                        str(item)
                        for item in value
                        if item is not None and str(item).strip() not in ("", "None", "NULL")
                    ]
                    return "{" + ", ".join(items) + "}" if items else ""
            return value

    @staticmethod
    def _count_unique_stores(data):
        if data.empty:
            return 0

        for column in ("store_code", "store_name"):
            if column not in data.columns:
                continue
            values = data[column].dropna().astype(str)
            values = values[values != ""]
            if not values.empty:
                return int(values.nunique())

        return int(len(data))

    def get_summary_rows(self, bizdate, bizdate_1):
        sql = f"""
        WITH store_summary AS (
            SELECT
                dt,
                '门店' AS dimension,
                SUM(warning) AS bad_rows,
                SUM(rows) AS total_rows
            FROM (
                SELECT
                    dt,
                    store_code,
                    store_name,
                    MAX(warning) AS warning,
                    1 AS rows
                FROM (
                    SELECT calc_date AS dt, store_code, store_name, warning
                    FROM argo_2.ads_forecast_table_monitor_df
                    WHERE ds = '{bizdate_1}'
                    UNION ALL
                    SELECT start_date AS dt, store_code, store_name, warning
                    FROM argo_2.ads_gq_rate_monitor_df
                    WHERE ds = '{bizdate}'
                      AND dimension = '门店维度'
                    UNION ALL
                    SELECT stat_date AS dt, store_code, store_name, warning
                    FROM argo_2.ads_turnover_monitor_df
                    WHERE ds = '{bizdate}'
                      AND dimension = '门店维度'
                ) base
                WHERE dt IS NOT NULL
                GROUP BY dt, store_code, store_name
            ) grouped_store
            GROUP BY dt
        ),
        dish_summary AS (
            SELECT
                dt,
                '门店+菜品' AS dimension,
                SUM(bad_rows) AS bad_rows,
                SUM(rows) AS total_rows
            FROM (
                SELECT
                    dt,
                    store_code,
                    store_name,
                    dish_code,
                    dish_name,
                    MAX(warning) AS bad_rows,
                    1 AS rows
                FROM (
                    SELECT etl_time AS dt, store_code, store_name, dish_code, dish_name, warning
                    FROM argo_2.ads_forecast_dish_sale_monitor_df
                    WHERE ds = '{bizdate}'
                      AND band IN ('A', 'B', 'C', 'D')
                    UNION ALL
                    SELECT start_date AS dt, store_code, store_name, dish_code, dish_name, warning
                    FROM argo_2.ads_gq_rate_monitor_df
                    WHERE ds = '{bizdate}'
                      AND dimension = '门店+菜品维度'
                      AND band IN ('A', 'B', 'C', 'D')
                ) base
                GROUP BY dt, store_code, store_name, dish_code, dish_name
            ) grouped_dish
            GROUP BY dt
        ),
        material_summary AS (
            SELECT
                dt,
                '门店+物料' AS dimension,
                SUM(bad_rows) AS bad_rows,
                SUM(rows) AS total_rows
            FROM (
                SELECT
                    dt,
                    store_code,
                    store_name,
                    material_code,
                    material_name,
                    MAX(warning) AS bad_rows,
                    1 AS rows
                FROM (
                    SELECT stat_date AS dt, store_code, store_name, material_code, material_name, warning
                    FROM argo_2.ads_acceptance_rate_warning_df
                    WHERE ds = '{bizdate}'
                      AND band IN ('A', 'B', 'C', 'D')
                    UNION ALL
                    SELECT busi_date AS dt, shop_id AS store_code, shop_name AS store_name,
                           material_code, material_name, warning
                    FROM argo_2.ads_material_configuration_monitor_df
                    WHERE ds = '{bizdate}'
                    and busi_date = '{bizdate}'
                      AND band IN ('A', 'B', 'C', 'D')
                    UNION ALL
                    SELECT calc_date AS dt, store_code, store_name, material_code, material_name, warning
                    FROM argo_2.ads_short_shelf_badcase_monitor_df
                    WHERE ds = '{bizdate}'
                      AND band IN ('A', 'B', 'C', 'D')
                    UNION ALL
                    SELECT stat_date AS dt, store_code, store_name, material_code, material_name, warning
                    FROM argo_2.ads_turnover_monitor_df
                    WHERE ds = '{bizdate}'
                      AND dimension = '门店+分类+物料维度'
                      AND band IN ('A', 'B', 'C', 'D')
                ) base
                GROUP BY dt, store_code, store_name, material_code, material_name
            ) grouped_material
            GROUP BY dt
        )
        SELECT
            dt,
            dimension,
            bad_rows,
            CASE
                WHEN total_rows = 0 THEN 0
                ELSE bad_rows * 1.0 / total_rows
            END AS bad_ratio
        FROM (
            SELECT * FROM store_summary
            UNION ALL
            SELECT * FROM dish_summary
            UNION ALL
            SELECT * FROM material_summary
        ) summary_all
        ORDER BY dt DESC, dimension ASC
        """

        data = self.query_to_df(sql)
        if not data.empty and "dt" in data.columns:
            data["dt"] = data["dt"].astype(str)
        return self._to_rows(data)

    def get_abnormal_store_count(self, bizdate, bizdate_1, with_detail=False):
        sql = f"""
        WITH all_rows AS (
            SELECT  '门店' AS dimension
                    ,dt
                    ,store_code
                    ,store_name
                    ,CAST(NULL AS STRING) AS dish_code
                    ,CAST(NULL AS STRING) AS dish_name
                    ,CAST(NULL AS STRING) AS material_code
                    ,CAST(NULL AS STRING) AS material_name
                    ,SUM(warning) AS bad_rows
                    ,collect_list(
                        if(
                            warning = 1,
                            concat(index, ':', coalesce(index_value, '')),
                            NULL
                        )
                    ) AS indexs
            FROM    (
                        SELECT  calc_date AS dt
                                ,store_code
                                ,store_name
                                ,warning
                                ,0 as recent_gq_qty
                                ,0 as recent_ql_qty
                                ,'桌数预测异常' as index
                                ,concat("绝对预测偏差",CAST(ddr AS STRING)) AS index_value
                        FROM    argo_2.ads_forecast_table_monitor_df
                        WHERE   ds = '{bizdate_1}'
                        UNION ALL
                        SELECT  start_date AS dt
                                ,store_code
                                ,store_name
                                ,warning
                                ,recent_gq_qty
                                ,recent_ql_qty
                                ,'沽清率异常' as index
                                ,concat("近7天沽清率",CAST(recent_gq_rate AS STRING)) AS index_value
                        FROM    argo_2.ads_gq_rate_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     dimension = '门店维度'
                        UNION ALL
                        SELECT  stat_date AS dt
                                ,store_code
                                ,store_name
                                ,warning
                                ,0 as recent_gq_qty
                                ,0 as recent_ql_qty
                                ,'周转异常' as index 
                                ,concat("周转天数",CAST(recent_turnover_days AS STRING)) AS index_value
                        FROM    argo_2.ads_turnover_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     dimension = '门店维度'
                    ) tt
            WHERE   dt IS NOT NULL
            GROUP BY dt
                    ,store_code
                    ,store_name
            UNION ALL
            SELECT  '门店+菜品' AS dimension
                    ,dt
                    ,store_code
                    ,store_name
                    ,max(dish_code) as dish_code
                    ,dish_name
                    ,CAST(NULL AS STRING) AS material_code
                    ,CAST(NULL AS STRING) AS material_name
                    ,SUM(warning) AS bad_rows
                    ,collect_list(
                        if(
                            warning = 1,
                            concat(index, ':', coalesce(index_value, '')),
                            NULL
                        )
                    ) AS indexs
            FROM    (
                        SELECT  etl_time AS dt
                                ,store_code
                                ,store_name
                                ,dish_code
                                ,dish_name
                                ,warning
                                ,'菜品预测异常' as index
                                ,concat("绝对预测偏差",CAST(abs_deviation AS STRING)) AS index_value
                        FROM    argo_2.ads_forecast_dish_sale_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     band IN ('A','B','C','D')
                        UNION ALL
                        SELECT  start_date AS dt
                                ,store_code
                                ,store_name
                                ,dish_code
                                ,dish_name
                                ,warning
                                ,'沽清率异常' as index
                                ,concat("最近7天沽清率",CAST(recent_gq_rate AS STRING)) AS index_value
                        FROM    argo_2.ads_gq_rate_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     dimension = '门店+菜品维度'
                        AND     band IN ('A','B','C','D')
                    ) tt
            GROUP BY dt
                    ,store_code
                    ,store_name
                    ,dish_name
            UNION ALL
            SELECT  '门店+物料' AS dimension
                    ,dt
                    ,store_code
                    ,store_name
                    ,CAST(NULL AS STRING) AS dish_code
                    ,CAST(NULL AS STRING) AS dish_name
                    ,material_code
                    ,material_name
                    ,SUM(warning) AS bad_rows
                    ,collect_list(
                        if(
                            warning = 1,
                            concat(index, ':', coalesce(index_value, '')),
                            NULL
                        )
                    ) AS indexs
            FROM    (
                        SELECT  stat_date AS dt
                                ,store_code
                                ,store_name
                                ,material_code
                                ,material_name
                                ,warning
                                ,'采纳率异常' as index 
                                ,concat("最近7天采纳率",CAST(current_acceptance_rate AS STRING)) AS index_value
                        FROM    argo_2.ads_acceptance_rate_warning_df
                        WHERE   ds = '{bizdate}'
                        AND     band IN ('A','B','C','D')
                        UNION ALL
                        SELECT  busi_date AS dt
                                ,shop_id AS store_code
                                ,shop_name AS store_name
                                ,material_code
                                ,material_name
                                ,warning
                                ,'库存可信度异常' as index
                                ,concat("盘点准确率",CAST(change_accu_ratio AS STRING)) AS index_value
                        FROM    argo_2.ads_material_configuration_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     band IN ('A','B','C','D')
                        UNION ALL
                        SELECT  calc_date AS dt
                                ,store_code
                                ,store_name
                                ,material_code
                                ,material_name
                                ,warning
                                ,'短保品端到端预测异常' as index 
                                ,concat("绝对预测偏差",CAST(deviation_rate AS STRING)) AS index_value
                        FROM    argo_2.ads_short_shelf_badcase_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     band IN ('A','B','C','D')
                        UNION ALL
                        SELECT  stat_date AS dt
                                ,store_code
                                ,store_name
                                ,material_code
                                ,material_name
                                ,warning
                                ,'周转异常' as index
                                ,concat("周转天数",CAST(recent_turnover_days AS STRING)) AS index_value
                        FROM    argo_2.ads_turnover_monitor_df
                        WHERE   ds = '{bizdate}'
                        AND     dimension = '门店+分类+物料维度'
                        AND     band IN ('A','B','C','D')
                    ) t1
            GROUP BY dt
                    ,store_code
                    ,store_name
                    ,material_code
                    ,material_name
        ),
        ranked AS (
            SELECT  dimension
                    ,dt
                    ,store_code
                    ,store_name
                    ,dish_code
                    ,dish_name
                    ,material_code
                    ,material_name
                    ,bad_rows
                    ,indexs
                    ,ROW_NUMBER() OVER (
                        PARTITION BY dimension
                        ORDER BY bad_rows DESC
                    ) AS rn
            FROM    all_rows
        )
        SELECT  dimension
                ,dt
                ,store_code
                ,store_name
                ,dish_code
                ,dish_name
                ,material_code
                ,material_name
                ,indexs
                ,bad_rows
        FROM    ranked
        WHERE   rn <= 10
        ORDER BY dimension
                ,rn
        """
        data = self.query_to_df(sql)
        if not data.empty and "dt" in data.columns:
            data["dt"] = data["dt"].astype(str)
        result = {
            "headers": data.columns.tolist(),
            "rows": self._to_rows(data),
            "count": self._count_unique_stores(data),
        }
        if with_detail:
            return result
        return result["count"]


class FeishuSheet:
    def __init__(self):
        self.tenant_access_token = get_access_token()

    def _headers(self):
        return {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + self.tenant_access_token,
        }

    @staticmethod
    def _parse_response(response):
        try:
            return response.json()
        except ValueError:
            return {"raw_text": response.text}

    def get_report_folder(self):
        configured_folder_token = get_runtime_arg("feishu_report_folder_token")
        if configured_folder_token:
            return configured_folder_token
        configured_parent_token = get_runtime_arg("feishu_report_parent_folder_token")
        if configured_parent_token:
            return self.get_or_create_child_folder(
                configured_parent_token,
                REPORT_FOLDER_NAME,
                allow_parent_fallback=True,
            )
        return self.get_folder(REPORT_FOLDER_NAME)

    def create_sheet(self, sheet_title, folder_token):
        payload = {"title": sheet_title, "folder_token": folder_token}
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets"
        response = requests.request("POST", url, headers=self._headers(), json=payload, timeout=30)
        response_json = self._parse_response(response)
        if response.status_code >= 400:
            raise RuntimeError(
                f"创建飞书表格 HTTP 失败: status={response.status_code}, "
                f"response={response_json}"
            )
        if response_json.get("code") == 0:
            sheet_token = response_json["data"]["spreadsheet"]["spreadsheet_token"]
            self.set_pri(sheet_token)
            return sheet_token
        raise RuntimeError(f"创建表格失败: {response_json}")

    def create_sheets(self, sheet_title, sheet_token):
        payload = json.dumps(
            {
                "requests": [
                    {
                        "addSheet": {
                            "properties": {
                                "title": sheet_title,
                                "index": 0,
                            }
                        }
                    }
                ]
            }
        )
        url = f"https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/{sheet_token}/sheets_batch_update"
        response = requests.request("POST", url, headers=self._headers(), data=payload, timeout=30)
        response.raise_for_status()
        response_json = response.json()
        if response_json.get("code") == 0:
            return response_json["data"]["replies"][0]["addSheet"]["properties"]["sheetId"]
        raise RuntimeError(f"创建工作表失败: {response_json}")

    def update_rows(self, sheet_token, data_list, sheet_range):
        url = f"https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/{sheet_token}/values_prepend"
        payload = {"valueRange": {"range": sheet_range, "values": data_list}}
        response = requests.post(url=url, headers=self._headers(), json=payload, timeout=30)
        response_json = self._parse_response(response)
        if response.status_code >= 400:
            raise RuntimeError(
                f"写入飞书表格 HTTP 失败: status={response.status_code}, "
                f"range={sheet_range}, response={response_json}"
            )
        if response_json.get("code") != 0:
            raise RuntimeError(f"写入飞书表格失败: range={sheet_range}, response={response_json}")
        return response_json

    def write_sheet(self, sheet_token, sheet_id, data_list):
        data_len = len(data_list)
        begin = 0
        while begin < data_len:
            page_size = min(4000, data_len - begin)
            batch = data_list[begin : begin + page_size]
            end_column = self._column_label(len(batch[0]))
            sheet_range = f"{sheet_id}!A{begin + 1}:{end_column}{begin + page_size}"
            self.update_rows(sheet_token, batch, sheet_range)
            begin += page_size

    def set_pri(self, token):
        url = f"https://open.feishu.cn/open-apis/drive/v1/permissions/{token}/public?type=sheet"
        payload = json.dumps(
            {
                "comment_entity": "anyone_can_edit",
                "external_access": True,
                "invite_external": True,
                "link_share_entity": "tenant_editable",
                "security_entity": "anyone_can_edit",
                "share_entity": "anyone",
            }
        )
        response = requests.request(
            "PATCH",
            url,
            headers=self._headers(),
            data=payload,
            timeout=30,
        )
        response.raise_for_status()

    def list_files(self, folder_token):
        url = "https://open.feishu.cn/open-apis/drive/v1/files"
        files = []
        page_token = None
        while True:
            params = {"folder_token": folder_token, "page_size": 200}
            if page_token:
                params["page_token"] = page_token

            response = requests.request(
                "GET",
                url,
                headers={"Authorization": "Bearer " + self.tenant_access_token},
                params=params,
                timeout=30,
            )
            response_json = self._parse_response(response)
            if response.status_code >= 400:
                raise RuntimeError(
                    f"查询飞书文件夹 HTTP 失败: status={response.status_code}, "
                    f"response={response_json}"
                )
            if response_json.get("code") != 0:
                raise RuntimeError(f"查询飞书文件夹失败: {response_json}")

            data = response_json.get("data", {})
            files.extend(data.get("files", []))
            if not data.get("has_more"):
                break
            page_token = data.get("next_page_token") or data.get("page_token")
            if not page_token:
                break
        return files

    @staticmethod
    def _is_folder(file_info):
        return file_info.get("type") == "folder"

    @staticmethod
    def _find_folder_by_name(files, name):
        for file_info in files:
            if FeishuSheet._is_folder(file_info) and file_info.get("name") == name:
                return file_info

        for file_info in files:
            file_name = file_info.get("name", "")
            if FeishuSheet._is_folder(file_info) and file_name.startswith(name):
                return file_info

        return None

    @staticmethod
    def _find_related_parent_folder(files):
        for keyword in REPORT_PARENT_FOLDER_KEYWORDS:
            for file_info in files:
                file_name = file_info.get("name", "")
                if not FeishuSheet._is_folder(file_info):
                    continue
                if any(excluded in file_name for excluded in REPORT_PARENT_FOLDER_EXCLUDE_KEYWORDS):
                    continue
                if keyword in file_name:
                    return file_info
        return None

    def create_folder(self, parent_folder_token, name):
        create_url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        payload = {"folder_token": parent_folder_token, "name": name}
        create_response = requests.request(
            "POST",
            create_url,
            headers=self._headers(),
            json=payload,
            timeout=30,
        )
        create_json = self._parse_response(create_response)
        if create_response.status_code >= 400:
            raise RuntimeError(
                f"创建飞书文件夹 HTTP 失败: status={create_response.status_code}, "
                f"response={create_json}"
            )
        if create_json.get("code") != 0:
            raise RuntimeError(f"创建飞书文件夹失败: {create_json}")
        return create_json["data"]["token"]

    def get_or_create_child_folder(self, parent_folder_token, name, allow_parent_fallback=False):
        files = self.list_files(parent_folder_token)
        folder_info = self._find_folder_by_name(files, name)
        if folder_info:
            return folder_info["token"]

        try:
            return self.create_folder(parent_folder_token, name)
        except RuntimeError as error:
            if allow_parent_fallback and "1062507" in str(error):
                print(
                    "目标父文件夹子节点数量已达上限，将直接使用该父文件夹承载报表: "
                    f"{parent_folder_token}"
                )
                return parent_folder_token
            raise

    def get_folder(self, name):
        files = self.list_files(ROOT_FOLDER_TOKEN)
        parent_folder = self._find_related_parent_folder(files)
        if not parent_folder:
            folder_names = [
                file_info.get("name", "")
                for file_info in files
                if self._is_folder(file_info)
            ]
            raise RuntimeError(
                "未在 ROOT_FOLDER_TOKEN 下找到供应链/智能开货相关文件夹，"
                "为避免误写入 KPAD热线 等无关目录，已停止自动兜底。"
                "请传入 DataWorks 参数 feishu_report_parent_folder_token "
                "或 feishu_report_folder_token；不要使用通用 folder_token。"
                f"当前根目录文件夹: {folder_names[:20]}"
            )

        print(
            "使用供应链/智能开货相关文件夹承载报表: "
            f"{parent_folder.get('name')} ({parent_folder.get('token')})"
        )
        return self.get_or_create_child_folder(
            parent_folder["token"],
            name,
            allow_parent_fallback=True,
        )

    @staticmethod
    def _column_label(column_count):
        label = ""
        current = column_count
        while current > 0:
            current, remainder = divmod(current - 1, 26)
            label = chr(65 + remainder) + label
        return label


class SendMsg:
    def send_feishu_group(self, data, webhook_url):
        headers = {"Content-type": "application/json; charset=utf-8"}
        response = requests.post(webhook_url, data=data, headers=headers, timeout=30)
        response.raise_for_status()

    @staticmethod
    def _format_cell(value):
        if value is None:
            return ""
        if isinstance(value, float):
            return str(round(value, 6))
        return str(value)

    def _build_table_element(self, element_id, table_rows):
        if not table_rows:
            table_rows = [["提示"], ["暂无数据"]]

        headers = [self._format_cell(value) for value in table_rows[0]]
        rows = table_rows[1:]
        columns = []
        for index, header in enumerate(headers):
            columns.append(
                {
                    "name": f"col_{index}",
                    "display_name": header,
                    "data_type": "text",
                    "width": "auto",
                    "vertical_align": "top",
                    "horizontal_align": "left",
                }
            )

        table_data = []
        for row in rows:
            row_data = {}
            for index in range(len(headers)):
                value = row[index] if index < len(row) else ""
                row_data[f"col_{index}"] = self._format_cell(value)
            table_data.append(row_data)

        return {
            "tag": "table",
            "element_id": element_id,
            "page_size": min(max(len(table_data), 1), 10),
            "row_height": "auto",
            "row_max_height": "120px",
            "freeze_first_column": True,
            "header_style": {
                "background_style": "grey",
                "bold": True,
                "text_align": "left",
                "text_size": "normal",
                "text_color": "default",
                "lines": 2,
            },
            "columns": columns,
            "rows": table_data,
        }

    def gen_feishu_msg(self, summary_table, top10_file_token, top10_sheet_id, store_count, bizdate, bizdate_1):
        top10_url = f"https://haidilao.feishu.cn/sheets/{top10_file_token}?sheet={top10_sheet_id}"
        card = {
            "schema": "2.0",
            "config": {
                "wide_screen_mode": True,
                "summary": {
                    "content": f"{bizdate} 门店智能补货指标监控",
                },
            },
            "header": {
                "template": "blue",
                "title": {
                    "tag": "plain_text",
                    "content": f"{bizdate} 门店智能补货指标监控",
                }
            },
            "body": {
                "elements": [
                    {
                        "tag": "markdown",
                        "content": "**汇总数据**",
                    },
                    self._build_table_element("summary_table", summary_table),
                    {
                        "tag": "markdown",
                        "content": f"**Top10 明细：** [查看Top10]({top10_url})",
                    },
                ]
            },
        }
        data = {
            "msg_type": "interactive",
            "card": card,
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")

    def send_feishu_msg(self, summary_table, top10_file_token, top10_sheet_id, store_count, bizdate, bizdate_1,hook_url):
        json_data = self.gen_feishu_msg(
            summary_table,
            top10_file_token,
            top10_sheet_id,
            store_count,
            bizdate,
            bizdate_1,
        )
        self.send_feishu_group(json_data, hook_url)


def run(bizdate, bizdate_1):
    input_data = InputData()
    sheet = FeishuSheet()
    msg = SendMsg()

    data_list = input_data.get_summary_rows(bizdate, bizdate_1)
    abnormal_store_data = input_data.get_abnormal_store_count(
        bizdate,
        bizdate_1,
        with_detail=True,
    )
    abnormal_store_count = abnormal_store_data["count"]

    folder_token = sheet.get_report_folder()
    summary_sheet_token = sheet.create_sheet(f"{bizdate} 门店智能补货监控汇总数据", folder_token)
    top10_sheet_token = sheet.create_sheet(f"{bizdate} 门店智能补货监控Top10", folder_token)
    summary_sheet_id = sheet.create_sheets("汇总数据", summary_sheet_token)
    top10_sheet_id = sheet.create_sheets("Top10", top10_sheet_token)
    top10_summary_sheet_id = sheet.create_sheets("汇总数据", top10_sheet_token)

    summary_table = [["日期", "统计维度", "异常行数", "异常比例"]] + data_list
    if summary_table:
        sheet.write_sheet(summary_sheet_token, summary_sheet_id, summary_table)
        sheet.write_sheet(top10_sheet_token, top10_summary_sheet_id, summary_table)

    top10_table = []
    if abnormal_store_data["headers"]:
        detail_header_map = {
            "dimension": "统计维度",
            "dt": "日期",
            "store_code": "门店编码",
            "store_name": "门店名称",
            "dish_code": "菜品编码",
            "dish_name": "菜品名称",
            "material_code": "物料编码",
            "material_name": "物料名称",
            "bad_rows": "异常指标数",
            "indexs": "异常指标"
        }
        detail_header = [
            [detail_header_map.get(column, column) for column in abnormal_store_data["headers"]]
        ]
        top10_table = detail_header + abnormal_store_data["rows"]
        if top10_table:
            sheet.write_sheet(
                top10_sheet_token,
                top10_sheet_id,
                top10_table,
            )

    

    time.sleep(5)
    hook_url = DEFAULT_WEBHOOK_URL
    msg.send_feishu_msg(
        summary_table,
        top10_sheet_token,
        top10_sheet_id,
        abnormal_store_count,
        bizdate,
        bizdate_1,
        hook_url
    )
    #测试hook daily_report_hook_url = 'https://open.feishu.cn/open-apis/bot/v2/hook/152472a8-1a32-435c-9d98-bf116b66638a'
    daily_report_hook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/6345d993-88d2-488c-8db4-a745569e61d8"
    time.sleep(5)
    msg.send_feishu_msg(
        summary_table,
        top10_sheet_token,
        top10_sheet_id,
        abnormal_store_count,
        bizdate,
        bizdate_1,
        daily_report_hook_url
    )

    # 运营群-产运重要通知群 hook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/6b224035-fb0f-4aa1-8e33-dd7c6f12fc8f"
    product_managerment_hook_url = "https://open.feishu.cn/open-apis/bot/v2/hook/6b224035-fb0f-4aa1-8e33-dd7c6f12fc8f"
    time.sleep(5)
    msg.send_feishu_msg(
        summary_table,
        top10_sheet_token,
        top10_sheet_id,
        abnormal_store_count,
        bizdate,
        bizdate_1,
        product_managerment_hook_url
    )

if __name__ == "__main__":
    bizdate = args['bizdate']
    bizdate_1 = args['bizdate_1']
    if not bizdate or not bizdate_1:
        raise RuntimeError(
            "缺少运行参数。请提供 bizdate 和 bizdate_1，"
            "可通过 DataWorks args 或环境变量 BIZDATE / BIZDATE_1 传入。"
        )
    run(bizdate, bizdate_1)
