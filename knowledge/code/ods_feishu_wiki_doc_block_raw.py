##@resource_reference{"geo.conf"}
##@resource_reference{"fs_token.conf"}
from odps import ODPS
import math
import configparser
import requests
import os
import importlib,sys
from datetime import date, timedelta, datetime
importlib.reload(sys)
import time
import hashlib
import traceback
import csv
import uuid
import logging
import json
import pandas as pd
import re
from urllib.parse import urlparse

config = configparser.ConfigParser()
config.read("setting_alg_prd.conf")

sys.path.append(os.path.dirname(os.path.abspath('geo.conf')))


o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码
            project='argo_2_dev', #odps上的项目名称
            endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')

#加载飞书多维表格参数 app_id app_secret
sys.path.append(os.path.dirname(os.path.abspath('fs_token.conf')))
def init_fs_file(fs_file):
    fs = configparser.ConfigParser()
    fs.read(fs_file)
    # ODPS配置信息
    global app_id,app_secret
    app_id = fs.get("token", "app_id")
    app_secret = fs.get("token", "app_secret")

init_fs_file("fs_token.conf")


#####获取飞书云文档 WIKI 数据
class inputData():
    def __init__(self):
        pass

    #获取公共参数
    def get_public(self):
        #获取 app_access_token 请求地址
        url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
        # 请求Header（字典形式储存）
        header_app = {"content-type":"application/json; charset=utf-8"}
        # 请求Body（字典形式储存）
        post_data_app = { "app_id": app_id,
                    "app_secret": app_secret}
        # 发送POST请求
        r_app = requests.post(url_app, headers=header_app, json=post_data_app, timeout=30)
        r_app.raise_for_status()

        r_json = r_app.json()
        if "code" in r_json and r_json["code"] != 0:
            raise Exception("获取 tenant_access_token 失败: " + json.dumps(r_json, ensure_ascii=False))

        #获取tenant_access_token
        tenant_access_token = r_json['tenant_access_token']
        return tenant_access_token

    def request_get(self, url, tenant_access_token, params=None, retry=3):
        """
        通用 GET 请求，增加简单重试。
        """
        header = {
            "Authorization": "Bearer " + tenant_access_token,
            "Content-Type": "application/json; charset=utf-8",
            "user_locale": "zh-CN"
        }

        for i in range(retry):
            try:
                r = requests.request("GET", url, params=params, headers=header, timeout=30)

                # 简单处理限流/服务异常
                if r.status_code in (429, 500, 502, 503):
                    print("request retry, status_code:" + str(r.status_code) + ", retry:" + str(i + 1))
                    time.sleep(2 ** i)
                    continue

                r.raise_for_status()
                r_json = json.loads(r.content)

                if "code" in r_json and r_json["code"] != 0:
                    raise Exception("飞书接口返回异常: " + json.dumps(r_json, ensure_ascii=False))

                return r_json

            except Exception as e:
                if i == retry - 1:
                    raise e
                print("request_get exception retry:" + str(i + 1))
                print(traceback.format_exc())
                time.sleep(2 ** i)

    def parse_wiki_token(self, wiki_url_or_token):
        """
        支持传完整 WIKI 链接，也支持直接传 wiki token。

        常见：
        https://xxx.feishu.cn/wiki/xxxxxx
        https://xxx.feishu.cn/wiki/xxxxxx?from=from_copylink
        WIKI/xxxxxx
        wiki/xxxxxx
        xxxxxx
        """
        s = str(wiki_url_or_token).strip()

        if not s:
            raise Exception("wiki_url_or_token 为空")

        # 兼容 WIKI/xxxxxx 或 wiki/xxxxxx
        if s.upper().startswith("WIKI/"):
            return s.split("/", 1)[1].split("?")[0].strip()

        if s.lower().startswith("wiki/"):
            return s.split("/", 1)[1].split("?")[0].strip()

        # 如果是完整 URL
        if s.startswith("http://") or s.startswith("https://"):
            parsed = urlparse(s)
            path_parts = [x for x in parsed.path.split("/") if x]

            if "wiki" in path_parts:
                idx = path_parts.index("wiki")
                if idx + 1 < len(path_parts):
                    return path_parts[idx + 1].split("?")[0].strip()

            raise Exception("无法从 WIKI 链接中解析 token: " + s)

        # 如果直接传 token
        if "/" not in s:
            return s.split("?")[0].strip()

        raise Exception("无法识别的 WIKI 地址/token: " + s)

    def get_wiki_node(self, tenant_access_token, wiki_token):
        """
        WIKI token -> 知识库节点信息。
        node 中通常包含：
        obj_type: docx / sheet / bitable / doc 等
        obj_token: 真实资源 token
        title: 标题
        """
        url = "https://open.feishu.cn/open-apis/wiki/v2/spaces/get_node"
        params = {
            "token": wiki_token
        }

        r_json = self.request_get(url, tenant_access_token, params=params)
        node = r_json.get("data", {}).get("node", {})

        if not node:
            raise Exception("获取 wiki node 为空: " + json.dumps(r_json, ensure_ascii=False))

        return node

    def resolve_wiki_to_obj(self, tenant_access_token, wiki_url_or_token):
        """
        WIKI 链接/token -> obj_type + obj_token
        """
        wiki_token = self.parse_wiki_token(wiki_url_or_token)
        node = self.get_wiki_node(tenant_access_token, wiki_token)

        obj_type = node.get("obj_type")
        obj_token = node.get("obj_token")
        title = node.get("title", "")

        if not obj_type or not obj_token:
            raise Exception("wiki node 缺少 obj_type 或 obj_token: " + json.dumps(node, ensure_ascii=False))

        result = {
            "wiki_token": wiki_token,
            "obj_type": obj_type,
            "obj_token": obj_token,
            "title": title,
            "node": node
        }

        return result

    def get_doc_meta(self, tenant_access_token, document_id):
        """
        获取 docx 文档基础信息。
        获取失败不影响主流程。
        """
        url = "https://open.feishu.cn/open-apis/docx/v1/documents/" + document_id

        try:
            r_json = self.request_get(url, tenant_access_token)
            doc = r_json.get("data", {}).get("document", {})
            return {
                "document_title": doc.get("title", "")
            }
        except Exception:
            print("get_doc_meta failed, document_id:" + str(document_id))
            print(traceback.format_exc())
            return {
                "document_title": ""
            }

    def get_doc_blocks(self, tenant_access_token, document_id):
        """
        获取新版云文档所有 blocks。
        """
        url = "https://open.feishu.cn/open-apis/docx/v1/documents/" + document_id + "/blocks"

        all_blocks = list()
        page_token = None

        while True:
            params = {
                "page_size": 500
            }
            if page_token:
                params["page_token"] = page_token

            r_json = self.request_get(url, tenant_access_token, params=params)
            data = r_json.get("data", {})

            items = data.get("items", [])
            all_blocks.extend(items)

            print("blocks page len:" + str(len(items)) + ", total:" + str(len(all_blocks)))

            if not data.get("has_more"):
                break

            page_token = data.get("page_token")
            if not page_token:
                break

        return all_blocks

    def extract_text_from_elements(self, elements):
        """
        从飞书富文本 elements 中抽取纯文本。
        """
        if not elements:
            return ""

        texts = list()

        for ele in elements:
            if not isinstance(ele, dict):
                continue

            if "text_run" in ele:
                texts.append(ele.get("text_run", {}).get("content", ""))

            elif "mention_user" in ele:
                texts.append(ele.get("mention_user", {}).get("name", ""))

            elif "mention_doc" in ele:
                texts.append(ele.get("mention_doc", {}).get("title", ""))

            elif "equation" in ele:
                texts.append(ele.get("equation", {}).get("content", ""))

            elif "reminder" in ele:
                texts.append(ele.get("reminder", {}).get("text", ""))

            elif "file" in ele:
                texts.append(ele.get("file", {}).get("name", ""))

            elif "undefined_element" in ele:
                texts.append("")

        return "".join([str(x) for x in texts if x is not None])

    def block_to_text(self, block):
        """
        把一个 block 转成文本。
        不同块类型字段不一样，这里做兼容处理。
        """
        if not block:
            return ""

        if "file" in block:
            return block.get("file", {}).get("name", "")

        if "sheet" in block:
            return block.get("sheet", {}).get("token", "")

        if "image" in block:
            return block.get("image", {}).get("token", "")

        candidate_keys = [
            "page",
            "text",
            "heading1",
            "heading2",
            "heading3",
            "heading4",
            "heading5",
            "heading6",
            "heading7",
            "heading8",
            "heading9",
            "bullet",
            "ordered",
            "todo",
            "quote",
            "callout"
        ]

        texts = list()

        for key in candidate_keys:
            obj = block.get(key)
            if isinstance(obj, dict):
                t = self.extract_text_from_elements(obj.get("elements", []))
                if t:
                    texts.append(t)

        return "\n".join(texts)

    def get_block_type_name(self, block):
        """
        根据 block 中的字段识别块类型名称。
        block_type 数字保留原始值，block_type_name 用于后续分析。
        """
        if not block:
            return "unknown"

        # 文本类
        if "page" in block:
            return "page"
        if "text" in block:
            return "text"
        if "heading1" in block:
            return "heading1"
        if "heading2" in block:
            return "heading2"
        if "heading3" in block:
            return "heading3"
        if "heading4" in block:
            return "heading4"
        if "heading5" in block:
            return "heading5"
        if "heading6" in block:
            return "heading6"
        if "heading7" in block:
            return "heading7"
        if "heading8" in block:
            return "heading8"
        if "heading9" in block:
            return "heading9"

        # 列表 / 任务 / 引用
        if "bullet" in block:
            return "bullet"
        if "ordered" in block:
            return "ordered"
        if "todo" in block:
            return "todo"
        if "quote" in block:
            return "quote"
        if "callout" in block:
            return "callout"

        # 表格类
        if "table" in block:
            return "table"
        if "table_cell" in block:
            return "table_cell"

        # 其他常见块
        if "image" in block:
            return "image"
        if "file" in block:
            return "file"
        if "sheet" in block:
            return "sheet"
        if "bitable" in block:
            return "bitable"
        if "code" in block:
            return "code"
        if "divider" in block:
            return "divider"
        if "iframe" in block:
            return "iframe"

        return "unknown"

    def build_parent_map(self, blocks):
        """
        block_id -> parent_id
        用于判断一个 block 是否在表格单元格下面。
        """
        parent_map = dict()
        block_map = dict()

        for b in blocks:
            block_id = b.get("block_id")
            if block_id:
                parent_map[block_id] = b.get("parent_id", "")
                block_map[block_id] = b

        return parent_map, block_map

    def is_under_table_cell(self, block, parent_map, block_map):
        """
        判断当前 block 是否位于 table_cell 下面。
        这些 block 的文本已经在表格单元格原始表里通过 cell_text 保存了，
        文档块 raw 表里默认跳过，避免重复。
        """
        parent_id = block.get("parent_id", "")

        while parent_id:
            parent_block = block_map.get(parent_id, {})
            if not parent_block:
                return False

            if "table_cell" in parent_block:
                return True

            parent_id = parent_map.get(parent_id, "")

        return False

    def extract_doc_block_raw(self, wiki_obj, document_id, document_title, blocks):
        """
        从 docx blocks 中抽取文档块 raw。

        目标表字段顺序：
        wiki_token
        obj_type
        document_id
        document_title
        block_id
        parent_id
        block_type
        block_type_name
        block_order
        block_text
        has_children
        children_json
        block_json
        wiki_node_json
        extract_time
        """
        result = list()
        extract_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        wiki_node_json = json.dumps(wiki_obj.get("node", {}), ensure_ascii=False)

        parent_map, block_map = self.build_parent_map(blocks)

        block_n = 0
        skip_table_cell_child_n = 0

        for idx, block in enumerate(blocks):
            block_id = block.get("block_id", "")
            parent_id = block.get("parent_id", "")
            block_type = block.get("block_type", None)
            block_type_name = self.get_block_type_name(block)
            children = block.get("children", []) or []
            block_text = self.block_to_text(block)

            # 文档块表保留：
            # 1）标题、段落、列表等正文 block
            # 2）table block，用于后续根据 block_order 找表格前面的标题
            #
            # 默认跳过：
            # 1）table_cell block
            # 2）table_cell 下方的正文子 block
            #
            # 因为这些内容已经在 ods_feishu_wiki_doc_table_cell_raw.cell_text 中保存
            if block_type_name == "table_cell":
                continue

            if self.is_under_table_cell(block, parent_map, block_map):
                skip_table_cell_child_n = skip_table_cell_child_n + 1
                continue

            has_children = 1 if children else 0

            result.append([
                wiki_obj.get("wiki_token", ""),
                wiki_obj.get("obj_type", ""),
                document_id,
                document_title,

                block_id,
                parent_id,
                block_type,
                block_type_name,
                idx,

                block_text,
                has_children,
                json.dumps(children, ensure_ascii=False),
                json.dumps(block, ensure_ascii=False),
                wiki_node_json,
                extract_time
            ])

            block_n = block_n + 1

        print("doc_block_rows:" + str(block_n))
        print("skip_table_cell_child_rows:" + str(skip_table_cell_child_n))

        return result

    def get_registry_documents(self):
        """
        从 Registry 最新分区读取当前启用的 docx 文档。
        仅替换原脚本单个 wiki_url 输入方式，其他抽取逻辑保持不变。
        """
        sql = """
            SELECT
                registry_id,
                doc_month,
                wiki_space_id,
                wiki_node_token,
                source_index_node_token,
                registry_path,
                doc_url,
                doc_token,
                doc_title,
                source_link_type,
                obj_type,
                parse_mode
            FROM argo_2_dev.dim_feishu_marketing_doc_registry_df
            WHERE ds = MAX_PT('argo_2_dev.dim_feishu_marketing_doc_registry_df')
              AND is_active = 1
              AND obj_type IN ('docx', 'doc')
              AND COALESCE(TRIM(doc_token), '') <> ''
            ORDER BY doc_month, doc_token
        """

        result = list()
        instance = o.execute_sql(sql)

        with instance.open_reader() as reader:
            for record in reader:
                result.append({
                    "registry_id": record[0],
                    "doc_month": record[1],
                    "wiki_space_id": record[2],
                    "wiki_node_token": record[3],
                    "source_index_node_token": record[4],
                    "registry_path": record[5],
                    "doc_url": record[6],
                    "doc_token": record[7],
                    "doc_title": record[8],
                    "source_link_type": record[9],
                    "obj_type": record[10],
                    "parse_mode": record[11]
                })

        print("registry_documents_len:" + str(len(result)))
        return result

    def build_registry_wiki_obj(self, registry_row, document_title):
        """
        将 Registry 行转换成原 extract_doc_block_raw 所需的 wiki_obj 结构。
        """
        return {
            "wiki_token": registry_row.get("wiki_node_token", "") or "",
            "obj_type": registry_row.get("obj_type", "") or "docx",
            "obj_token": registry_row.get("doc_token", "") or "",
            "title": document_title,
            "node": {
                "registry_id": registry_row.get("registry_id", ""),
                "doc_month": registry_row.get("doc_month", ""),
                "wiki_space_id": registry_row.get("wiki_space_id", ""),
                "wiki_token": registry_row.get("wiki_node_token", ""),
                "source_index_node_token": registry_row.get("source_index_node_token", ""),
                "registry_path": registry_row.get("registry_path", ""),
                "doc_url": registry_row.get("doc_url", ""),
                "obj_type": registry_row.get("obj_type", ""),
                "obj_token": registry_row.get("doc_token", ""),
                "title": document_title,
                "source_link_type": registry_row.get("source_link_type", ""),
                "parse_mode": registry_row.get("parse_mode", "")
            }
        }

    def extract_doc_block_raw_by_registry(self, tenant_access_token, registry_row):
        """
        Registry 行 -> 直接使用 doc_token 抽取文档块 raw。
        """
        document_id = str(registry_row.get("doc_token", "") or "").strip()
        registry_title = str(registry_row.get("doc_title", "") or "").strip()

        if not document_id:
            raise Exception("Registry 文档缺少 doc_token")

        meta = self.get_doc_meta(tenant_access_token, document_id)
        document_title = meta.get("document_title", "") or registry_title
        blocks = self.get_doc_blocks(tenant_access_token, document_id)

        wiki_obj = self.build_registry_wiki_obj(
            registry_row=registry_row,
            document_title=document_title
        )

        print("document_id:" + str(document_id))
        print("document_title:" + str(document_title))
        print("blocks_len:" + str(len(blocks)))

        rows = self.extract_doc_block_raw(
            wiki_obj=wiki_obj,
            document_id=document_id,
            document_title=document_title,
            blocks=blocks
        )

        print("doc_block_raw_rows:" + str(len(rows)))
        return rows

    def extract_all_registry_doc_blocks(self, tenant_access_token):
        """
        批量读取 Registry 文档并汇总 block raw。
        单篇失败只打印日志，不中断其他文档。
        """
        registry_documents = self.get_registry_documents()
        result = list()
        success_n = 0
        failed_n = 0

        for idx, registry_row in enumerate(registry_documents):
            print(
                "start registry document:"
                + str(idx + 1)
                + "/"
                + str(len(registry_documents))
                + ", doc_month:"
                + str(registry_row.get("doc_month", ""))
                + ", doc_token:"
                + str(registry_row.get("doc_token", ""))
                + ", doc_title:"
                + str(registry_row.get("doc_title", ""))
            )

            try:
                rows = self.extract_doc_block_raw_by_registry(
                    tenant_access_token=tenant_access_token,
                    registry_row=registry_row
                )
                result.extend(rows)
                success_n = success_n + 1
            except Exception:
                failed_n = failed_n + 1
                print("registry document failed")
                print(traceback.format_exc())

        print("registry_document_total:" + str(len(registry_documents)))
        print("registry_document_success:" + str(success_n))
        print("registry_document_failed:" + str(failed_n))
        print("all_doc_block_rows:" + str(len(result)))

        return result

    def extract_doc_block_raw_by_wiki(self, tenant_access_token, wiki_url_or_token):
        """
        WIKI 链接/token -> 解析真实 docx document_id -> 抽取文档块 raw。
        """
        wiki_obj = self.resolve_wiki_to_obj(tenant_access_token, wiki_url_or_token)

        print("wiki_token:" + str(wiki_obj.get("wiki_token")))
        print("obj_type:" + str(wiki_obj.get("obj_type")))
        print("obj_token:" + str(wiki_obj.get("obj_token")))
        print("wiki_title:" + str(wiki_obj.get("title")))

        obj_type = wiki_obj.get("obj_type")
        obj_token = wiki_obj.get("obj_token")

        if obj_type != "docx":
            raise Exception(
                "当前 WIKI 节点不是新版云文档 docx，暂不走 docx blocks 抽取。obj_type="
                + str(obj_type)
                + ", obj_token="
                + str(obj_token)
            )

        document_id = obj_token

        meta = self.get_doc_meta(tenant_access_token, document_id)
        document_title = meta.get("document_title", "") or wiki_obj.get("title", "")

        blocks = self.get_doc_blocks(tenant_access_token, document_id)

        print("document_id:" + str(document_id))
        print("document_title:" + str(document_title))
        print("blocks_len:" + str(len(blocks)))

        rows = self.extract_doc_block_raw(
            wiki_obj=wiki_obj,
            document_id=document_id,
            document_title=document_title,
            blocks=blocks
        )

        print("doc_block_raw_rows:" + str(len(rows)))
        return rows


def ret(today):
    input = inputData()
    tenant_access_token = input.get_public()

    result = input.extract_all_registry_doc_blocks(
        tenant_access_token=tenant_access_token
    )

    partition = 'ds=' + today

    print("partition:" + partition)
    print("result_len:" + str(len(result)))
    print("first_row:" + json.dumps(result[0] if result else None, ensure_ascii=False))

    # 建议提前建表：
    # argo_2_dev.ods_feishu_wiki_doc_block_raw
    #
    # 字段顺序必须和 result 保持一致：
    # wiki_token, obj_type, document_id, document_title,
    # block_id, parent_id, block_type, block_type_name, block_order,
    # block_text, has_children, children_json, block_json, wiki_node_json, extract_time
    table = o.get_table('ods_feishu_wiki_doc_block_raw')
    table.delete_partition(partition, if_exists=True)

    if not result:
        print("result为空，当日分区保持为空")
        return

    o.write_table(table, result, partition=partition, create_partition=True)
    print("write_table success")


today = args['today']
ret(today)