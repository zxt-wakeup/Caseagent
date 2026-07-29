'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

# from odps import ODPS
# import math
# import configparser
# import requests
# import os
# import importlib,sys
# from datetime import date, timedelta, datetime
# importlib.reload(sys)
# import time
# import hashlib
# import traceback
# import csv
# import uuid
# import logging
# import json
# import pandas as pd
# import re
# from urllib.parse import urlparse

# config = configparser.ConfigParser()
# config.read("setting_alg_prd.conf")

# sys.path.append(os.path.dirname(os.path.abspath('geo.conf')))


# o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号
#             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码
#             project='argo_2_dev', #odps上的项目名称
#             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')

# #加载飞书多维表格参数 app_id app_secret
# sys.path.append(os.path.dirname(os.path.abspath('fs_token.conf')))
# def init_fs_file(fs_file):
#     fs = configparser.ConfigParser()
#     fs.read(fs_file)
#     # ODPS配置信息
#     global app_id,app_secret
#     app_id = fs.get("token", "app_id")
#     app_secret = fs.get("token", "app_secret")

# init_fs_file("fs_token.conf")


# #####获取飞书云文档 WIKI 数据
# class inputData():
#     def __init__(self):
#         pass

#     #获取公共参数
#     def get_public(self):
#         #获取 app_access_token 请求地址
#         url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
#         # 请求Header（字典形式储存）
#         header_app = {"content-type":"application/json; charset=utf-8"}
#         # 请求Body（字典形式储存）
#         post_data_app = { "app_id": app_id,
#                     "app_secret": app_secret}
#         # 发送POST请求
#         # 原脚本这里是 requests.post(url_app, post_data_app, header_app)
#         # 这里建议修正为 headers/json，否则 header_app 不会作为 headers 生效
#         r_app = requests.post(url_app, headers=header_app, json=post_data_app, timeout=30)
#         r_app.raise_for_status()

#         r_json = r_app.json()
#         if "code" in r_json and r_json["code"] != 0:
#             raise Exception("获取 tenant_access_token 失败: " + json.dumps(r_json, ensure_ascii=False))

#         #获取tenant_access_token
#         tenant_access_token = r_json['tenant_access_token']
#         return tenant_access_token

#     def request_get(self, url, tenant_access_token, params=None, retry=3):
#         """
#         通用 GET 请求，增加简单重试。
#         """
#         header = {
#             "Authorization": "Bearer " + tenant_access_token,
#             "Content-Type": "application/json; charset=utf-8",
#             "user_locale": "zh-CN"
#         }

#         for i in range(retry):
#             try:
#                 r = requests.request("GET", url, params=params, headers=header, timeout=30)

#                 # 简单处理限流/服务异常
#                 if r.status_code in (429, 500, 502, 503):
#                     print("request retry, status_code:" + str(r.status_code) + ", retry:" + str(i + 1))
#                     time.sleep(2 ** i)
#                     continue

#                 r.raise_for_status()
#                 r_json = json.loads(r.content)

#                 if "code" in r_json and r_json["code"] != 0:
#                     raise Exception("飞书接口返回异常: " + json.dumps(r_json, ensure_ascii=False))

#                 return r_json

#             except Exception as e:
#                 if i == retry - 1:
#                     raise e
#                 print("request_get exception retry:" + str(i + 1))
#                 print(traceback.format_exc())
#                 time.sleep(2 ** i)

#     def parse_wiki_token(self, wiki_url_or_token):
#         """
#         支持传完整 WIKI 链接，也支持直接传 wiki token。

#         常见：
#         https://xxx.feishu.cn/wiki/xxxxxx
#         https://xxx.feishu.cn/wiki/xxxxxx?from=from_copylink
#         WIKI/xxxxxx
#         wiki/xxxxxx
#         xxxxxx
#         """
#         s = str(wiki_url_or_token).strip()

#         if not s:
#             raise Exception("wiki_url_or_token 为空")

#         # 兼容 WIKI/xxxxxx 或 wiki/xxxxxx
#         if s.upper().startswith("WIKI/"):
#             return s.split("/", 1)[1].split("?")[0].strip()

#         if s.lower().startswith("wiki/"):
#             return s.split("/", 1)[1].split("?")[0].strip()

#         # 如果是完整 URL
#         if s.startswith("http://") or s.startswith("https://"):
#             parsed = urlparse(s)
#             path_parts = [x for x in parsed.path.split("/") if x]

#             if "wiki" in path_parts:
#                 idx = path_parts.index("wiki")
#                 if idx + 1 < len(path_parts):
#                     return path_parts[idx + 1].split("?")[0].strip()

#             raise Exception("无法从 WIKI 链接中解析 token: " + s)

#         # 如果直接传 token
#         if "/" not in s:
#             return s.split("?")[0].strip()

#         raise Exception("无法识别的 WIKI 地址/token: " + s)

#     def get_wiki_node(self, tenant_access_token, wiki_token):
#         """
#         WIKI token -> 知识库节点信息。
#         node 中通常包含：
#         obj_type: docx / sheet / bitable / doc 等
#         obj_token: 真实资源 token
#         title: 标题
#         """
#         url = "https://open.feishu.cn/open-apis/wiki/v2/spaces/get_node"
#         params = {
#             "token": wiki_token
#         }

#         r_json = self.request_get(url, tenant_access_token, params=params)
#         node = r_json.get("data", {}).get("node", {})

#         if not node:
#             raise Exception("获取 wiki node 为空: " + json.dumps(r_json, ensure_ascii=False))

#         return node

#     def resolve_wiki_to_obj(self, tenant_access_token, wiki_url_or_token):
#         """
#         WIKI 链接/token -> obj_type + obj_token
#         """
#         wiki_token = self.parse_wiki_token(wiki_url_or_token)
#         node = self.get_wiki_node(tenant_access_token, wiki_token)

#         obj_type = node.get("obj_type")
#         obj_token = node.get("obj_token")
#         title = node.get("title", "")

#         if not obj_type or not obj_token:
#             raise Exception("wiki node 缺少 obj_type 或 obj_token: " + json.dumps(node, ensure_ascii=False))

#         result = {
#             "wiki_token": wiki_token,
#             "obj_type": obj_type,
#             "obj_token": obj_token,
#             "title": title,
#             "node": node
#         }

#         return result

#     def get_doc_meta(self, tenant_access_token, document_id):
#         """
#         获取 docx 文档基础信息。
#         获取失败不影响主流程。
#         """
#         url = "https://open.feishu.cn/open-apis/docx/v1/documents/" + document_id

#         try:
#             r_json = self.request_get(url, tenant_access_token)
#             doc = r_json.get("data", {}).get("document", {})
#             return {
#                 "document_title": doc.get("title", "")
#             }
#         except Exception:
#             print("get_doc_meta failed, document_id:" + str(document_id))
#             print(traceback.format_exc())
#             return {
#                 "document_title": ""
#             }

#     def get_doc_blocks(self, tenant_access_token, document_id):
#         """
#         获取新版云文档所有 blocks。
#         """
#         url = "https://open.feishu.cn/open-apis/docx/v1/documents/" + document_id + "/blocks"

#         all_blocks = list()
#         page_token = None

#         while True:
#             params = {
#                 "page_size": 500
#             }
#             if page_token:
#                 params["page_token"] = page_token

#             r_json = self.request_get(url, tenant_access_token, params=params)
#             data = r_json.get("data", {})

#             items = data.get("items", [])
#             all_blocks.extend(items)

#             print("blocks page len:" + str(len(items)) + ", total:" + str(len(all_blocks)))

#             if not data.get("has_more"):
#                 break

#             page_token = data.get("page_token")
#             if not page_token:
#                 break

#         return all_blocks

#     def extract_text_from_elements(self, elements):
#         """
#         从飞书富文本 elements 中抽取纯文本。
#         """
#         if not elements:
#             return ""

#         texts = list()

#         for ele in elements:
#             if not isinstance(ele, dict):
#                 continue

#             if "text_run" in ele:
#                 texts.append(ele.get("text_run", {}).get("content", ""))

#             elif "mention_user" in ele:
#                 texts.append(ele.get("mention_user", {}).get("name", ""))

#             elif "mention_doc" in ele:
#                 texts.append(ele.get("mention_doc", {}).get("title", ""))

#             elif "equation" in ele:
#                 texts.append(ele.get("equation", {}).get("content", ""))

#             elif "reminder" in ele:
#                 texts.append(ele.get("reminder", {}).get("text", ""))

#             elif "file" in ele:
#                 texts.append(ele.get("file", {}).get("name", ""))

#             elif "undefined_element" in ele:
#                 texts.append("")

#         return "".join([str(x) for x in texts if x is not None])

#     def block_to_text(self, block):
#         """
#         把一个 block 转成文本。
#         不同块类型字段不一样，这里做兼容处理。
#         """
#         if not block:
#             return ""

#         candidate_keys = [
#             "text",
#             "heading1",
#             "heading2",
#             "heading3",
#             "heading4",
#             "heading5",
#             "heading6",
#             "heading7",
#             "heading8",
#             "heading9",
#             "bullet",
#             "ordered",
#             "todo",
#             "quote",
#             "callout"
#         ]

#         texts = list()

#         for key in candidate_keys:
#             obj = block.get(key)
#             if isinstance(obj, dict):
#                 t = self.extract_text_from_elements(obj.get("elements", []))
#                 if t:
#                     texts.append(t)

#         return "\n".join(texts)

#     def find_table_cell_children(self, cell_block, block_map):
#         """
#         获取单元格内的子 blocks 文本。
#         """
#         cell_children = cell_block.get("children", []) or []
#         cell_text_parts = list()

#         for child_id in cell_children:
#             child_block = block_map.get(child_id, {})
#             child_text = self.block_to_text(child_block)
#             if child_text:
#                 cell_text_parts.append(child_text)

#             # 如果子块还有 children，继续向下一层取文本，避免复杂单元格漏读
#             sub_children = child_block.get("children", []) or []
#             for sub_child_id in sub_children:
#                 sub_child_block = block_map.get(sub_child_id, {})
#                 sub_child_text = self.block_to_text(sub_child_block)
#                 if sub_child_text:
#                     cell_text_parts.append(sub_child_text)

#         return "\n".join(cell_text_parts).strip()

#     def get_table_col_size(self, table_obj, table_children_len):
#         """
#         尽量从 table 对象中识别列数。
#         飞书 docx 表格的列数通常在 table.property.column_size。
#         """
#         prop = table_obj.get("property", {}) or {}

#         col_size = (
#             prop.get("column_size")
#             or table_obj.get("column_size")
#             or table_obj.get("column_count")
#             or table_obj.get("columns")
#             or table_obj.get("cols")
#             or 0
#         )

#         try:
#             col_size = int(col_size)
#         except Exception:
#             col_size = 0

#         return col_size

#     def get_table_row_size(self, table_obj):
#         prop = table_obj.get("property", {}) or {}

#         row_size = (
#             prop.get("row_size")
#             or table_obj.get("row_size")
#             or table_obj.get("row_count")
#             or table_obj.get("rows")
#             or 0
#         )

#         try:
#             row_size = int(row_size)
#         except Exception:
#             row_size = 0

#         return row_size

#     def extract_table_cells(self, wiki_obj, document_id, document_title, blocks):
#         """
#         从 docx blocks 中抽取表格单元格，返回可直接写 ODPS 的二维 list。

#         目标表字段顺序：
#         wiki_token
#         obj_type
#         document_id
#         document_title
#         table_block_id
#         cell_block_id
#         row_index
#         col_index
#         cell_text
#         cell_json
#         table_json
#         wiki_node_json
#         extract_time
#         """
#         block_map = dict()
#         for b in blocks:
#             block_id = b.get("block_id")
#             if block_id:
#                 block_map[block_id] = b

#         result = list()
#         extract_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
#         wiki_node_json = json.dumps(wiki_obj.get("node", {}), ensure_ascii=False)

#         table_n = 0

#         for block in blocks:
#             if "table" not in block:
#                 continue

#             table_n = table_n + 1
#             table_block_id = block.get("block_id")
#             table_obj = block.get("table", {}) or {}
#             table_children = block.get("children", []) or []

#             col_size = self.get_table_col_size(table_obj, len(table_children))
#             row_size = self.get_table_row_size(table_obj)

#             print("table_n:" + str(table_n)
#                 + ", table_block_id:" + str(table_block_id)
#                 + ", children_len:" + str(len(table_children))
#                 + ", row_size:" + str(row_size)
#                 + ", col_size:" + str(col_size))

#             for idx, cell_block_id in enumerate(table_children):
#                 cell_block = block_map.get(cell_block_id, {})

#                 cell_text = self.find_table_cell_children(cell_block, block_map)

#                 if col_size and col_size > 0:
#                     row_index = idx // col_size
#                     col_index = idx % col_size
#                 else:
#                     # 没有列数时，先按顺序落 raw，后续可根据原始 JSON 或模板再清洗
#                     row_index = None
#                     col_index = idx

#                 result.append([
#                     wiki_obj.get("wiki_token", ""),
#                     wiki_obj.get("obj_type", ""),
#                     document_id,
#                     document_title,
#                     table_block_id,
#                     cell_block_id,
#                     row_index,
#                     col_index,
#                     cell_text,
#                     json.dumps(cell_block, ensure_ascii=False),
#                     json.dumps(block, ensure_ascii=False),
#                     wiki_node_json,
#                     extract_time
#                 ])

#         print("table_count:" + str(table_n))
#         return result

#     def extract_doc_table_raw(self, tenant_access_token, wiki_url_or_token):
#         """
#         WIKI 链接/token -> 解析真实 docx document_id -> 抽取表格 cell raw。
#         """
#         wiki_obj = self.resolve_wiki_to_obj(tenant_access_token, wiki_url_or_token)

#         print("wiki_token:" + str(wiki_obj.get("wiki_token")))
#         print("obj_type:" + str(wiki_obj.get("obj_type")))
#         print("obj_token:" + str(wiki_obj.get("obj_token")))
#         print("wiki_title:" + str(wiki_obj.get("title")))

#         obj_type = wiki_obj.get("obj_type")
#         obj_token = wiki_obj.get("obj_token")

#         if obj_type != "docx":
#             raise Exception(
#                 "当前 WIKI 节点不是新版云文档 docx，暂不走 docx blocks 抽取。obj_type="
#                 + str(obj_type)
#                 + ", obj_token="
#                 + str(obj_token)
#             )

#         document_id = obj_token

#         meta = self.get_doc_meta(tenant_access_token, document_id)
#         document_title = meta.get("document_title", "") or wiki_obj.get("title", "")

#         blocks = self.get_doc_blocks(tenant_access_token, document_id)

#         print("document_id:" + str(document_id))
#         print("document_title:" + str(document_title))
#         print("blocks_len:" + str(len(blocks)))

#         rows = self.extract_table_cells(
#             wiki_obj=wiki_obj,
#             document_id=document_id,
#             document_title=document_title,
#             blocks=blocks
#         )

#         print("table_cell_rows:" + str(len(rows)))
#         return rows


# def ret(today):
#     input = inputData()
#     tenant_access_token = input.get_public()

#     # 推荐通过调度参数传入：    
#     # 也兼容直接传 'WIKI/xxxxxx' 或 'xxxxxx'
#     # args['wiki_url'] = 'https://xxx.feishu.cn/wiki/xxxxxx'
#     try:
#         wiki_url = args['wiki_url']
#     except Exception:
#         wiki_url = ''

#     wiki_url = str(wiki_url).strip()

#     if not wiki_url:
#         wiki_url = 'https://haidilao.feishu.cn/wiki/LxC6w0iQxijAieksqbUcoJdUnTh'

#     result = input.extract_doc_table_raw(
#         tenant_access_token=tenant_access_token,
#         wiki_url_or_token=wiki_url
#     )

#     partition = 'ds=' + today

#     print("partition:" + partition)
#     print("result_len:" + str(len(result)))
#     print("first_row:" + json.dumps(result[0] if result else None, ensure_ascii=False))

#     if not result:
#         print("result为空，跳过写表")
#         return

#     # 建议提前建表：
#     # argo_2_dev.ods_feishu_wiki_doc_table_cell_raw
#     #
#     # 字段顺序必须和 result 保持一致：
#     # wiki_token, obj_type, document_id, document_title,
#     # table_block_id, cell_block_id, row_index, col_index,
#     # cell_text, cell_json, table_json, wiki_node_json, extract_time
#     table = o.get_table('argo_2_dev.ods_feishu_wiki_doc_table_cell_raw')
#     table.delete_partition(partition, if_exists=True)
#     o.write_table(table, result, partition=partition, create_partition=True)
#     print("write_table success")


# today = args['today']
# ret(today)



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
from urllib.parse import urlparse, quote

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
    print("aaaaaaaajioaljkljlkjlkjlkjlkjlkj")
    fs = configparser.ConfigParser()
    read_files = fs.read("fs_token.conf")

    print("read_files:", read_files)
    print("sections:", fs.sections())
    print("has token:", fs.has_section("token"))
    print("cwd:", os.getcwd())
    print("exists:", os.path.exists("fs_token.conf"))
    # fs.read(fs_file)
    # print(f'fs:{fs}')
    # # ODPS配置信息
    # global app_id,app_secret
    # app_id = fs.get("token", "app_id")
    # app_secret = fs.get("token", "app_secret")
    # print(f'app_id:{app_id},app_secret:{app_secret}')
init_fs_file("fs_token.conf")


# #####获取飞书云文档 WIKI 数据
# class inputData():
#     def __init__(self):
#         pass

#     #获取公共参数
#     def get_public(self):
#         #获取 app_access_token 请求地址
#         url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
#         # 请求Header（字典形式储存）
#         header_app = {"content-type":"application/json; charset=utf-8"}
#         # 请求Body（字典形式储存）
#         post_data_app = { "app_id": app_id,
#                     "app_secret": app_secret}
#         # 发送POST请求
#         # 原脚本这里是 requests.post(url_app, post_data_app, header_app)
#         # 这里建议修正为 headers/json，否则 header_app 不会作为 headers 生效
#         r_app = requests.post(url_app, headers=header_app, json=post_data_app, timeout=30)
#         r_app.raise_for_status()

#         r_json = r_app.json()
#         if "code" in r_json and r_json["code"] != 0:
#             raise Exception("获取 tenant_access_token 失败: " + json.dumps(r_json, ensure_ascii=False))

#         #获取tenant_access_token
#         tenant_access_token = r_json['tenant_access_token']
#         return tenant_access_token

#     def request_get(self, url, tenant_access_token, params=None, retry=3):
#         """
#         通用 GET 请求，增加简单重试。
#         """
#         header = {
#             "Authorization": "Bearer " + tenant_access_token,
#             "Content-Type": "application/json; charset=utf-8",
#             "user_locale": "zh-CN"
#         }

#         for i in range(retry):
#             try:
#                 r = requests.request("GET", url, params=params, headers=header, timeout=30)

#                 # 简单处理限流/服务异常
#                 if r.status_code in (429, 500, 502, 503):
#                     print("request retry, status_code:" + str(r.status_code) + ", retry:" + str(i + 1))
#                     time.sleep(2 ** i)
#                     continue

#                 r.raise_for_status()
#                 r_json = json.loads(r.content)

#                 if "code" in r_json and r_json["code"] != 0:
#                     raise Exception("飞书接口返回异常: " + json.dumps(r_json, ensure_ascii=False))

#                 return r_json

#             except Exception as e:
#                 if i == retry - 1:
#                     raise e
#                 print("request_get exception retry:" + str(i + 1))
#                 print(traceback.format_exc())
#                 time.sleep(2 ** i)

#     def parse_wiki_token(self, wiki_url_or_token):
#         """
#         支持传完整 WIKI 链接，也支持直接传 wiki token。

#         常见：
#         https://xxx.feishu.cn/wiki/xxxxxx
#         https://xxx.feishu.cn/wiki/xxxxxx?from=from_copylink
#         WIKI/xxxxxx
#         wiki/xxxxxx
#         xxxxxx
#         """
#         s = str(wiki_url_or_token).strip()

#         if not s:
#             raise Exception("wiki_url_or_token 为空")

#         # 兼容 WIKI/xxxxxx 或 wiki/xxxxxx
#         if s.upper().startswith("WIKI/"):
#             return s.split("/", 1)[1].split("?")[0].strip()

#         if s.lower().startswith("wiki/"):
#             return s.split("/", 1)[1].split("?")[0].strip()

#         # 如果是完整 URL
#         if s.startswith("http://") or s.startswith("https://"):
#             parsed = urlparse(s)
#             path_parts = [x for x in parsed.path.split("/") if x]

#             if "wiki" in path_parts:
#                 idx = path_parts.index("wiki")
#                 if idx + 1 < len(path_parts):
#                     return path_parts[idx + 1].split("?")[0].strip()

#             raise Exception("无法从 WIKI 链接中解析 token: " + s)

#         # 如果直接传 token
#         if "/" not in s:
#             return s.split("?")[0].strip()

#         raise Exception("无法识别的 WIKI 地址/token: " + s)

#     def get_wiki_node(self, tenant_access_token, wiki_token):
#         """
#         WIKI token -> 知识库节点信息。
#         node 中通常包含：
#         obj_type: docx / sheet / bitable / doc 等
#         obj_token: 真实资源 token
#         title: 标题
#         """
#         url = "https://open.feishu.cn/open-apis/wiki/v2/spaces/get_node"
#         params = {
#             "token": wiki_token
#         }

#         r_json = self.request_get(url, tenant_access_token, params=params)
#         node = r_json.get("data", {}).get("node", {})

#         if not node:
#             raise Exception("获取 wiki node 为空: " + json.dumps(r_json, ensure_ascii=False))

#         return node

#     def resolve_wiki_to_obj(self, tenant_access_token, wiki_url_or_token):
#         """
#         WIKI 链接/token -> obj_type + obj_token
#         """
#         wiki_token = self.parse_wiki_token(wiki_url_or_token)
#         node = self.get_wiki_node(tenant_access_token, wiki_token)

#         obj_type = node.get("obj_type")
#         obj_token = node.get("obj_token")
#         title = node.get("title", "")

#         if not obj_type or not obj_token:
#             raise Exception("wiki node 缺少 obj_type 或 obj_token: " + json.dumps(node, ensure_ascii=False))

#         result = {
#             "wiki_token": wiki_token,
#             "obj_type": obj_type,
#             "obj_token": obj_token,
#             "title": title,
#             "node": node
#         }

#         return result

#     def get_doc_meta(self, tenant_access_token, document_id):
#         """
#         获取 docx 文档基础信息。
#         获取失败不影响主流程。
#         """
#         url = "https://open.feishu.cn/open-apis/docx/v1/documents/" + document_id

#         try:
#             r_json = self.request_get(url, tenant_access_token)
#             doc = r_json.get("data", {}).get("document", {})
#             return {
#                 "document_title": doc.get("title", "")
#             }
#         except Exception:
#             print("get_doc_meta failed, document_id:" + str(document_id))
#             print(traceback.format_exc())
#             return {
#                 "document_title": ""
#             }

#     def get_doc_blocks(self, tenant_access_token, document_id):
#         """
#         获取新版云文档所有 blocks。
#         """
#         url = "https://open.feishu.cn/open-apis/docx/v1/documents/" + document_id + "/blocks"

#         all_blocks = list()
#         page_token = None

#         while True:
#             params = {
#                 "page_size": 500
#             }
#             if page_token:
#                 params["page_token"] = page_token

#             r_json = self.request_get(url, tenant_access_token, params=params)
#             data = r_json.get("data", {})

#             items = data.get("items", [])
#             all_blocks.extend(items)

#             print("blocks page len:" + str(len(items)) + ", total:" + str(len(all_blocks)))

#             if not data.get("has_more"):
#                 break

#             page_token = data.get("page_token")
#             if not page_token:
#                 break

#         return all_blocks


#     # 删除线过滤
#     def is_strikethrough_element(self, ele):
#         """
#         判断飞书富文本 element 是否有删除线。
#         删除线文本不进入 cell_text。
#         """
#         if not isinstance(ele, dict):
#             return False

#         check_keys = [
#             "text_run",
#             "mention_user",
#             "mention_doc",
#             "equation",
#             "reminder",
#             "file",
#             "inline_block"
#         ]

#         for key in check_keys:
#             obj = ele.get(key)
#             if isinstance(obj, dict):
#                 style = obj.get("text_element_style", {}) or {}
#                 if style.get("strikethrough") is True:
#                     return True

#         return False

#     def is_strikethrough_value(self, v):
#         """
#         兼容判断 sheet value 里可能出现的删除线结构。
#         注意：如果 Sheets values 接口只返回纯文本，则这里无法识别删除线。
#         """
#         if isinstance(v, dict):
#             style = v.get("text_element_style", {}) or v.get("style", {}) or {}
#             if isinstance(style, dict) and style.get("strikethrough") is True:
#                 return True

#             for k in v:
#                 if self.is_strikethrough_value(v.get(k)):
#                     return True

#         if isinstance(v, list):
#             for item in v:
#                 if self.is_strikethrough_value(item):
#                     return True

#         return False

#     def extract_text_from_elements(self, elements):
#         """
#         从飞书富文本 elements 中抽取纯文本。
#         """
#         if not elements:
#             return ""

#         texts = list()

#         for ele in elements:
#             if not isinstance(ele, dict):
#                 continue

#             if self.is_strikethrough_element(ele):
#                 continue

#             if "text_run" in ele:
#                 texts.append(ele.get("text_run", {}).get("content", ""))

#             elif "mention_user" in ele:
#                 texts.append(ele.get("mention_user", {}).get("name", ""))

#             elif "mention_doc" in ele:
#                 texts.append(ele.get("mention_doc", {}).get("title", ""))

#             elif "equation" in ele:
#                 texts.append(ele.get("equation", {}).get("content", ""))

#             elif "reminder" in ele:
#                 texts.append(ele.get("reminder", {}).get("text", ""))

#             elif "file" in ele:
#                 texts.append(ele.get("file", {}).get("name", ""))

#             elif "undefined_element" in ele:
#                 texts.append("")

#         return "".join([str(x) for x in texts if x is not None])

#     def block_to_text(self, block):
#         """
#         把一个 block 转成文本。
#         不同块类型字段不一样，这里做兼容处理。
#         """
#         if not block:
#             return ""

#         candidate_keys = [
#             "text",
#             "heading1",
#             "heading2",
#             "heading3",
#             "heading4",
#             "heading5",
#             "heading6",
#             "heading7",
#             "heading8",
#             "heading9",
#             "bullet",
#             "ordered",
#             "todo",
#             "quote",
#             "callout"
#         ]

#         texts = list()

#         for key in candidate_keys:
#             obj = block.get(key)
#             if isinstance(obj, dict):
#                 t = self.extract_text_from_elements(obj.get("elements", []))
#                 if t:
#                     texts.append(t)

#         return "\n".join(texts)

#     def find_table_cell_children(self, cell_block, block_map):
#         """
#         获取单元格内的子 blocks 文本。
#         """
#         cell_children = cell_block.get("children", []) or []
#         cell_text_parts = list()

#         for child_id in cell_children:
#             child_block = block_map.get(child_id, {})
#             child_text = self.block_to_text(child_block)
#             if child_text:
#                 cell_text_parts.append(child_text)

#             # 如果子块还有 children，继续向下一层取文本，避免复杂单元格漏读
#             sub_children = child_block.get("children", []) or []
#             for sub_child_id in sub_children:
#                 sub_child_block = block_map.get(sub_child_id, {})
#                 sub_child_text = self.block_to_text(sub_child_block)
#                 if sub_child_text:
#                     cell_text_parts.append(sub_child_text)

#         return "\n".join(cell_text_parts).strip()

#     def get_table_col_size(self, table_obj, table_children_len):
#         """
#         尽量从 table 对象中识别列数。
#         飞书 docx 表格的列数通常在 table.property.column_size。
#         """
#         prop = table_obj.get("property", {}) or {}

#         col_size = (
#             prop.get("column_size")
#             or table_obj.get("column_size")
#             or table_obj.get("column_count")
#             or table_obj.get("columns")
#             or table_obj.get("cols")
#             or 0
#         )

#         try:
#             col_size = int(col_size)
#         except Exception:
#             col_size = 0

#         return col_size

#     def get_table_row_size(self, table_obj):
#         prop = table_obj.get("property", {}) or {}

#         row_size = (
#             prop.get("row_size")
#             or table_obj.get("row_size")
#             or table_obj.get("row_count")
#             or table_obj.get("rows")
#             or 0
#         )

#         try:
#             row_size = int(row_size)
#         except Exception:
#             row_size = 0

#         return row_size

#     def extract_table_cells(self, wiki_obj, document_id, document_title, blocks):
#         """
#         从 docx blocks 中抽取表格单元格，返回可直接写 ODPS 的二维 list。

#         目标表字段顺序：
#         wiki_token
#         obj_type
#         document_id
#         document_title
#         table_block_id
#         cell_block_id
#         row_index
#         col_index
#         cell_text
#         cell_json
#         table_json
#         wiki_node_json
#         extract_time
#         """
#         block_map = dict()
#         for b in blocks:
#             block_id = b.get("block_id")
#             if block_id:
#                 block_map[block_id] = b

#         result = list()
#         extract_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
#         wiki_node_json = json.dumps(wiki_obj.get("node", {}), ensure_ascii=False)

#         table_n = 0

#         for block in blocks:
#             if "table" not in block:
#                 continue

#             table_n = table_n + 1
#             table_block_id = block.get("block_id")
#             table_obj = block.get("table", {}) or {}
#             table_children = block.get("children", []) or []

#             col_size = self.get_table_col_size(table_obj, len(table_children))
#             row_size = self.get_table_row_size(table_obj)

#             print("table_n:" + str(table_n)
#                 + ", table_block_id:" + str(table_block_id)
#                 + ", children_len:" + str(len(table_children))
#                 + ", row_size:" + str(row_size)
#                 + ", col_size:" + str(col_size))

#             for idx, cell_block_id in enumerate(table_children):
#                 cell_block = block_map.get(cell_block_id, {})

#                 cell_text = self.find_table_cell_children(cell_block, block_map)

#                 if col_size and col_size > 0:
#                     row_index = idx // col_size
#                     col_index = idx % col_size
#                 else:
#                     # 没有列数时，先按顺序落 raw，后续可根据原始 JSON 或模板再清洗
#                     row_index = None
#                     col_index = idx

#                 result.append([
#                     wiki_obj.get("wiki_token", ""),
#                     wiki_obj.get("obj_type", ""),
#                     document_id,
#                     document_title,
#                     table_block_id,
#                     cell_block_id,
#                     row_index,
#                     col_index,
#                     cell_text,
#                     json.dumps(cell_block, ensure_ascii=False),
#                     json.dumps(block, ensure_ascii=False),
#                     wiki_node_json,
#                     extract_time
#                 ])

#         print("table_count:" + str(table_n))
#         return result

#     # 内嵌 Sheet 抽取
#     def split_embedded_sheet_token(self, raw_sheet_token):
#         """
#         docx 内嵌 sheet block 里的 token 常见格式：
#         spreadsheet_token_sheet_id

#         例如：
#         EnSvsqhTfhtC49tzf9ucJ2Tnnr4_D2noGm

#         拆成：
#         spreadsheet_token = EnSvsqhTfhtC49tzf9ucJ2Tnnr4
#         preferred_sheet_id = D2noGm

#         如果没有下划线，则整个 token 按 spreadsheet_token 处理。
#         """
#         raw_sheet_token = str(raw_sheet_token or "").strip()

#         if not raw_sheet_token:
#             return "", ""

#         if "_" in raw_sheet_token:
#             arr = raw_sheet_token.rsplit("_", 1)
#             return arr[0], arr[1]

#         return raw_sheet_token, ""

#     def get_spreadsheet_meta(self, tenant_access_token, spreadsheet_token):
#         """
#         获取电子表格元信息。
#         """
#         url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/" + spreadsheet_token + "/metainfo"
#         r_json = self.request_get(url, tenant_access_token)

#         data = r_json.get("data", {}) or {}
#         sheets = data.get("sheets", []) or []

#         return sheets

#     def get_sheet_values(self, tenant_access_token, spreadsheet_token, sheet_id):
#         """
#         读取单个 sheet 的有效区域数据。
#         range 这里直接使用 sheet_id。
#         """
#         range_token = quote(str(sheet_id), safe="")
#         url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/" + spreadsheet_token + "/values/" + range_token

#         r_json = self.request_get(url, tenant_access_token)

#         data = r_json.get("data", {}) or {}
#         value_range = data.get("valueRange", {}) or {}
#         values = value_range.get("values", []) or []

#         return values, value_range

#     def normalize_sheet_cell_text(self, v):
#         """
#         将 Sheets API 返回的单元格值转成字符串。
#         如果返回的是富文本结构，会尽量跳过删除线片段。
#         如果 values 接口只返回纯文本，则无法识别删除线样式。
#         """
#         if v is None:
#             return ""

#         if isinstance(v, str):
#             return v.strip()

#         if isinstance(v, (int, float)):
#             return str(v)

#         if isinstance(v, list):
#             texts = list()

#             for item in v:
#                 if self.is_strikethrough_value(item):
#                     continue

#                 t = self.normalize_sheet_cell_text(item)
#                 if t:
#                     texts.append(t)

#             return "".join(texts).strip()

#         if isinstance(v, dict):
#             if self.is_strikethrough_value(v):
#                 return ""

#             # 兼容可能的富文本 elements
#             elements = v.get("elements")
#             if isinstance(elements, list):
#                 return self.extract_text_from_elements(elements).strip()

#             for k in ["text", "name", "title", "value"]:
#                 if k in v and v.get(k) is not None:
#                     return str(v.get(k)).strip()

#             return json.dumps(v, ensure_ascii=False)

#         return str(v).strip()

#     def extract_embedded_sheet_cells(
#         self,
#         tenant_access_token,
#         wiki_obj,
#         document_id,
#         document_title,
#         sheet_block
#     ):
#         """
#         抽取 docx 内嵌 sheet，仍然写入 ods_feishu_wiki_doc_table_cell_raw。

#         字段仍然是：
#         wiki_token, obj_type, document_id, document_title,
#         table_block_id, cell_block_id, row_index, col_index,
#         cell_text, cell_json, table_json, wiki_node_json, extract_time

#         约定：
#         table_block_id = docx 中的 sheet block_id
#         cell_block_id = spreadsheet_token + '_' + sheet_id + '_' + row_index + '_' + col_index
#         table_json.source_type = embedded_sheet
#         """
#         result = list()
#         extract_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
#         wiki_node_json = json.dumps(wiki_obj.get("node", {}), ensure_ascii=False)

#         sheet_block_id = sheet_block.get("block_id", "")
#         raw_sheet_token = sheet_block.get("sheet", {}).get("token", "")

#         spreadsheet_token, preferred_sheet_id = self.split_embedded_sheet_token(raw_sheet_token)

#         if not spreadsheet_token:
#             return result

#         sheets = list()

#         try:
#             sheets = self.get_spreadsheet_meta(tenant_access_token, spreadsheet_token)
#         except Exception:
#             print("get_spreadsheet_meta failed, spreadsheet_token:" + str(spreadsheet_token))
#             print(traceback.format_exc())
#             sheets = list()

#         sheet_map = dict()

#         for s in sheets:
#             sid = (
#                 s.get("sheetId")
#                 or s.get("sheet_id")
#                 or s.get("id")
#                 or ""
#             )

#             if sid:
#                 sheet_map[str(sid)] = s

#         target_sheet_ids = list()

#         # 内嵌 token 里带 sheet_id 时，只读当前嵌入的那个 sheet，避免把整个 spreadsheet 都读进来。
#         if preferred_sheet_id:
#             target_sheet_ids.append(preferred_sheet_id)
#         else:
#             for s in sheets:
#                 sid = (
#                     s.get("sheetId")
#                     or s.get("sheet_id")
#                     or s.get("id")
#                     or ""
#                 )

#                 if sid:
#                     target_sheet_ids.append(str(sid))

#         print(
#             "embedded_sheet_block_id:" + str(sheet_block_id)
#             + ", raw_sheet_token:" + str(raw_sheet_token)
#             + ", spreadsheet_token:" + str(spreadsheet_token)
#             + ", preferred_sheet_id:" + str(preferred_sheet_id)
#             + ", target_sheet_count:" + str(len(target_sheet_ids))
#         )

#         for sheet_id in target_sheet_ids:
#             sheet_meta = sheet_map.get(str(sheet_id), {}) or {}

#             sheet_title = (
#                 sheet_meta.get("title")
#                 or sheet_meta.get("sheetTitle")
#                 or sheet_meta.get("name")
#                 or ""
#             )

#             try:
#                 values, value_range = self.get_sheet_values(
#                     tenant_access_token=tenant_access_token,
#                     spreadsheet_token=spreadsheet_token,
#                     sheet_id=sheet_id
#                 )
#             except Exception:
#                 print(
#                     "get_sheet_values failed, spreadsheet_token:"
#                     + str(spreadsheet_token)
#                     + ", sheet_id:"
#                     + str(sheet_id)
#                 )
#                 print(traceback.format_exc())
#                 continue

#             print(
#                 "read embedded sheet, block_id:" + str(sheet_block_id)
#                 + ", sheet_id:" + str(sheet_id)
#                 + ", sheet_title:" + str(sheet_title)
#                 + ", rows:" + str(len(values))
#             )

#             for r_idx, row in enumerate(values):
#                 if row is None:
#                     row = list()

#                 if not isinstance(row, list):
#                     row = [row]

#                 for c_idx, v in enumerate(row):
#                     cell_text = self.normalize_sheet_cell_text(v)

#                     cell_json = {
#                         "source_type": "embedded_sheet",
#                         "raw_sheet_token": raw_sheet_token,
#                         "spreadsheet_token": spreadsheet_token,
#                         "sheet_id": sheet_id,
#                         "sheet_title": sheet_title,
#                         "row_index": r_idx,
#                         "col_index": c_idx,
#                         "value": v
#                     }

#                     table_json = {
#                         "source_type": "embedded_sheet",
#                         "sheet_block": sheet_block,
#                         "raw_sheet_token": raw_sheet_token,
#                         "spreadsheet_token": spreadsheet_token,
#                         "sheet_id": sheet_id,
#                         "sheet_title": sheet_title,
#                         "valueRange": value_range
#                     }

#                     cell_block_id = (
#                         str(spreadsheet_token)
#                         + "_"
#                         + str(sheet_id)
#                         + "_"
#                         + str(r_idx)
#                         + "_"
#                         + str(c_idx)
#                     )

#                     result.append([
#                         wiki_obj.get("wiki_token", ""),
#                         wiki_obj.get("obj_type", ""),
#                         document_id,
#                         document_title,
#                         sheet_block_id,
#                         cell_block_id,
#                         r_idx,
#                         c_idx,
#                         cell_text,
#                         json.dumps(cell_json, ensure_ascii=False),
#                         json.dumps(table_json, ensure_ascii=False),
#                         wiki_node_json,
#                         extract_time
#                     ])

#         print("embedded_sheet_cell_rows:" + str(len(result)))
#         return result

#     def extract_embedded_sheets(self, tenant_access_token, wiki_obj, document_id, document_title, blocks):
#         """
#         从 docx blocks 中抽取所有内嵌 sheet。
#         """
#         result = list()

#         sheet_block_n = 0
#         sheet_cell_n = 0

#         for block in blocks:
#             if "sheet" not in block:
#                 continue

#             sheet_block_n = sheet_block_n + 1

#             rows = self.extract_embedded_sheet_cells(
#                 tenant_access_token=tenant_access_token,
#                 wiki_obj=wiki_obj,
#                 document_id=document_id,
#                 document_title=document_title,
#                 sheet_block=block
#             )

#             sheet_cell_n = sheet_cell_n + len(rows)
#             result.extend(rows)

#         print("embedded_sheet_block_n:" + str(sheet_block_n))
#         print("embedded_sheet_cell_n:" + str(sheet_cell_n))

#         return result

#     def extract_doc_table_raw(self, tenant_access_token, wiki_url_or_token):
#         """
#         WIKI 链接/token -> 解析真实 docx document_id -> 抽取表格 cell raw。
#         """
#         wiki_obj = self.resolve_wiki_to_obj(tenant_access_token, wiki_url_or_token)

#         print("wiki_token:" + str(wiki_obj.get("wiki_token")))
#         print("obj_type:" + str(wiki_obj.get("obj_type")))
#         print("obj_token:" + str(wiki_obj.get("obj_token")))
#         print("wiki_title:" + str(wiki_obj.get("title")))

#         obj_type = wiki_obj.get("obj_type")
#         obj_token = wiki_obj.get("obj_token")

#         if obj_type != "docx":
#             raise Exception(
#                 "当前 WIKI 节点不是新版云文档 docx，暂不走 docx blocks 抽取。obj_type="
#                 + str(obj_type)
#                 + ", obj_token="
#                 + str(obj_token)
#             )

#         document_id = obj_token

#         meta = self.get_doc_meta(tenant_access_token, document_id)
#         document_title = meta.get("document_title", "") or wiki_obj.get("title", "")

#         blocks = self.get_doc_blocks(tenant_access_token, document_id)

#         print("document_id:" + str(document_id))
#         print("document_title:" + str(document_title))
#         print("blocks_len:" + str(len(blocks)))

#         # 1. 原生 docx table
#         table_rows = self.extract_table_cells(
#             wiki_obj=wiki_obj,
#             document_id=document_id,
#             document_title=document_title,
#             blocks=blocks
#         )

#         # 2. 内嵌 sheet
#         embedded_sheet_rows = self.extract_embedded_sheets(
#             tenant_access_token=tenant_access_token,
#             wiki_obj=wiki_obj,
#             document_id=document_id,
#             document_title=document_title,
#             blocks=blocks
#         )

#         rows = list()
#         rows.extend(table_rows)
#         rows.extend(embedded_sheet_rows)

#         print("docx_table_cell_rows:" + str(len(table_rows)))
#         print("embedded_sheet_rows:" + str(len(embedded_sheet_rows)))
#         print("all_table_cell_rows:" + str(len(rows)))

#         return rows


# def ret(today):
#     input = inputData()
#     tenant_access_token = input.get_public()

#     # 推荐通过调度参数传入：    
#     # 也兼容直接传 'WIKI/xxxxxx' 或 'xxxxxx'
#     # args['wiki_url'] = 'https://xxx.feishu.cn/wiki/xxxxxx'
#     try:
#         wiki_url = args['wiki_url']
#     except Exception:
#         wiki_url = ''

#     wiki_url = str(wiki_url).strip()

#     if not wiki_url:
#         wiki_url = 'https://haidilao.feishu.cn/wiki/LxC6w0iQxijAieksqbUcoJdUnTh'

#     result = input.extract_doc_table_raw(
#         tenant_access_token=tenant_access_token,
#         wiki_url_or_token=wiki_url
#     )

#     partition = 'ds=' + today

#     print("partition:" + partition)
#     print("result_len:" + str(len(result)))
#     print("first_row:" + json.dumps(result[0] if result else None, ensure_ascii=False))

#     if not result:
#         print("result为空，跳过写表")
#         return

#     # 建议提前建表：
#     # argo_2_dev.ods_feishu_wiki_doc_table_cell_raw
#     #
#     # 字段顺序必须和 result 保持一致：
#     # wiki_token, obj_type, document_id, document_title,
#     # table_block_id, cell_block_id, row_index, col_index,
#     # cell_text, cell_json, table_json, wiki_node_json, extract_time
#     table = o.get_table('argo_2_dev.ods_feishu_wiki_doc_table_cell_raw')
#     table.delete_partition(partition, if_exists=True)
#     o.write_table(table, result, partition=partition, create_partition=True)
#     print("write_table success")


# today = args['today']
# ret(today)