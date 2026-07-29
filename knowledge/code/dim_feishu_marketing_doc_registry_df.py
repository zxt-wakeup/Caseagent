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
from urllib.parse import urlparse, urlunparse, unquote

config = configparser.ConfigParser()
config.read("setting_alg_prd.conf")

sys.path.append(os.path.dirname(os.path.abspath('geo.conf')))


o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码
            project='argo_2_dev', #odps上的项目名称
            endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')


# 加载飞书应用参数 app_id、app_secret
sys.path.append(os.path.dirname(os.path.abspath('fs_token.conf')))
def init_fs_file(fs_file):
    fs = configparser.ConfigParser()
    fs.read(fs_file)

    global app_id, app_secret
    app_id = fs.get("token", "app_id")
    app_secret = fs.get("token", "app_secret")


init_fs_file("fs_token.conf")


##### 解析营销活动汇总 Wiki 正文中的月份标题和云文档链接，生成纯文档清单台账
class inputData():
    def __init__(self):
        pass

    # 获取公共参数
    def get_public(self):
        url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
        header_app = {"content-type": "application/json; charset=utf-8"}
        post_data_app = {
            "app_id": app_id,
            "app_secret": app_secret
        }

        r_app = requests.post(
            url_app,
            headers=header_app,
            json=post_data_app,
            timeout=30
        )
        r_app.raise_for_status()

        r_json = r_app.json()
        if "code" in r_json and r_json["code"] != 0:
            raise Exception(
                "获取 tenant_access_token 失败: "
                + json.dumps(r_json, ensure_ascii=False)
            )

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
                r = requests.request(
                    "GET",
                    url,
                    params=params,
                    headers=header,
                    timeout=30
                )

                if r.status_code in (429, 500, 502, 503):
                    print(
                        "request retry, status_code:"
                        + str(r.status_code)
                        + ", retry:"
                        + str(i + 1)
                    )
                    time.sleep(2 ** i)
                    continue

                r.raise_for_status()
                r_json = json.loads(r.content)

                if "code" in r_json and r_json["code"] != 0:
                    raise Exception(
                        "飞书接口返回异常: "
                        + json.dumps(r_json, ensure_ascii=False)
                    )

                return r_json

            except Exception as e:
                if i == retry - 1:
                    raise e

                print("request_get exception retry:" + str(i + 1))
                print(traceback.format_exc())
                time.sleep(2 ** i)

    def clean_text(self, value):
        return re.sub(r"\s+", " ", str(value or "")).strip()

    def parse_wiki_token(self, wiki_url_or_token):
        """
        支持传完整 Wiki 链接，也支持直接传 Wiki token。
        """
        s = str(wiki_url_or_token).strip()

        if not s:
            raise Exception("wiki_url_or_token 为空")

        if s.upper().startswith("WIKI/"):
            return s.split("/", 1)[1].split("?")[0].strip()

        if s.lower().startswith("wiki/"):
            return s.split("/", 1)[1].split("?")[0].strip()

        if s.startswith("http://") or s.startswith("https://"):
            parsed = urlparse(s)
            path_parts = [x for x in parsed.path.split("/") if x]

            if "wiki" in path_parts:
                idx = path_parts.index("wiki")
                if idx + 1 < len(path_parts):
                    return path_parts[idx + 1].split("?")[0].strip()

            raise Exception("无法从 Wiki 链接中解析 token: " + s)

        if "/" not in s:
            return s.split("?")[0].strip()

        raise Exception("无法识别的 Wiki 地址/token: " + s)

    def get_feishu_domain(self, wiki_url_or_token):
        s = str(wiki_url_or_token).strip()

        if s.startswith("http://") or s.startswith("https://"):
            parsed = urlparse(s)
            return parsed.scheme + "://" + parsed.netloc

        return "https://haidilao.feishu.cn"

    def get_wiki_node(self, tenant_access_token, wiki_token):
        url = "https://open.feishu.cn/open-apis/wiki/v2/spaces/get_node"
        params = {"token": wiki_token}

        r_json = self.request_get(url, tenant_access_token, params=params)
        node = r_json.get("data", {}).get("node", {})

        if not node:
            raise Exception(
                "获取 wiki node 为空: "
                + json.dumps(r_json, ensure_ascii=False)
            )

        return node

    def get_doc_meta(self, tenant_access_token, document_id):
        """
        获取 docx 标题。失败时不阻断台账任务。
        """
        url = "https://open.feishu.cn/open-apis/docx/v1/documents/" + document_id

        try:
            r_json = self.request_get(url, tenant_access_token)
            doc = r_json.get("data", {}).get("document", {})
            return {
                "document_title": self.clean_text(doc.get("title", ""))
            }
        except Exception:
            print("get_doc_meta failed, document_id:" + str(document_id))
            print(traceback.format_exc())
            return {"document_title": ""}

    def get_doc_blocks(self, tenant_access_token, document_id):
        """
        获取新版云文档全部 blocks。
        """
        url = (
            "https://open.feishu.cn/open-apis/docx/v1/documents/"
            + document_id
            + "/blocks"
        )

        all_blocks = list()
        page_token = None

        while True:
            params = {"page_size": 500}
            if page_token:
                params["page_token"] = page_token

            r_json = self.request_get(
                url,
                tenant_access_token,
                params=params
            )
            data = r_json.get("data", {})
            items = data.get("items", []) or []
            all_blocks.extend(items)

            print(
                "blocks page len:"
                + str(len(items))
                + ", total:"
                + str(len(all_blocks))
            )

            if not data.get("has_more"):
                break

            page_token = data.get("page_token")
            if not page_token:
                break

        return all_blocks

    def extract_text_from_elements(self, elements):
        if not elements:
            return ""

        texts = list()

        for ele in elements:
            if not isinstance(ele, dict):
                continue

            if "text_run" in ele:
                texts.append(ele.get("text_run", {}).get("content", ""))
            elif "mention_doc" in ele:
                texts.append(ele.get("mention_doc", {}).get("title", ""))
            elif "mention_user" in ele:
                texts.append(ele.get("mention_user", {}).get("name", ""))
            elif "equation" in ele:
                texts.append(ele.get("equation", {}).get("content", ""))
            elif "reminder" in ele:
                texts.append(ele.get("reminder", {}).get("text", ""))
            elif "file" in ele:
                texts.append(ele.get("file", {}).get("name", ""))

        return "".join([str(x) for x in texts if x is not None])

    def get_block_elements(self, block):
        candidate_keys = [
            "page", "text",
            "heading1", "heading2", "heading3", "heading4", "heading5",
            "heading6", "heading7", "heading8", "heading9",
            "bullet", "ordered", "todo", "quote", "callout"
        ]

        result = list()

        for key in candidate_keys:
            obj = block.get(key)
            if not isinstance(obj, dict):
                continue

            elements = obj.get("elements", []) or []
            for element in elements:
                if isinstance(element, dict):
                    result.append(element)

        return result

    def block_to_text(self, block):
        if not block:
            return ""

        candidate_keys = [
            "page", "text",
            "heading1", "heading2", "heading3", "heading4", "heading5",
            "heading6", "heading7", "heading8", "heading9",
            "bullet", "ordered", "todo", "quote", "callout"
        ]

        texts = list()

        for key in candidate_keys:
            obj = block.get(key)
            if isinstance(obj, dict):
                text = self.extract_text_from_elements(obj.get("elements", []))
                if text:
                    texts.append(text)

        return self.clean_text("\n".join(texts))

    def parse_doc_month_from_text(self, text):
        """
        支持：
        202607
        2026-07
        2026年7月
        """
        text = self.clean_text(text)

        m = re.search(r"(?<![0-9])(20[0-9]{2})(0[1-9]|1[0-2])(?![0-9])", text)
        if m:
            return m.group(1) + m.group(2)

        m = re.search(r"(20[0-9]{2})[-_/年]\s*(0?[1-9]|1[0-2])月?", text)
        if m:
            return m.group(1) + str(int(m.group(2))).zfill(2)

        return ""

    def normalize_feishu_url(self, url):
        """
        清理飞书 URL：
        1）解码转义字符；
        2）删除 query 和 fragment；
        3）避免 disposable_login_token 等临时参数落表。
        """
        url = unquote(str(url or "")).strip()
        url = url.replace("\\u0026", "&")
        url = url.rstrip(".,，。;；)")

        if not url:
            return ""

        if not url.startswith("http://") and not url.startswith("https://"):
            return url

        parsed = urlparse(url)
        return urlunparse((
            parsed.scheme,
            parsed.netloc,
            parsed.path.rstrip("/"),
            "",
            "",
            ""
        ))

    def parse_feishu_resource_url(self, url):
        """
        解析常见飞书资源 URL。

        返回：
        source_link_type: wiki/docx/sheet/bitable
        source_token: URL 中直接携带的 token
        """
        url = self.normalize_feishu_url(url)

        if not url.startswith("http://") and not url.startswith("https://"):
            return None

        parsed = urlparse(url)
        path_parts = [x for x in parsed.path.split("/") if x]

        mappings = {
            "wiki": "wiki",
            "docx": "docx",
            "docs": "docx",
            "sheets": "sheet",
            "sheet": "sheet",
            "base": "bitable",
            "bitable": "bitable"
        }

        for idx, part in enumerate(path_parts):
            part_lower = part.lower()
            if part_lower in mappings and idx + 1 < len(path_parts):
                return {
                    "source_link_type": mappings[part_lower],
                    "source_token": path_parts[idx + 1].split("?")[0],
                    "doc_url": url
                }

        return None

    def find_urls_recursive(self, value, result):
        """
        兜底：递归搜索 block JSON 中的飞书 URL。
        """
        if isinstance(value, dict):
            for v in value.values():
                self.find_urls_recursive(v, result)
        elif isinstance(value, list):
            for v in value:
                self.find_urls_recursive(v, result)
        elif isinstance(value, str):
            matches = re.findall(r"https?://[^\s\"'<>]+", value)
            for match in matches:
                parsed = self.parse_feishu_resource_url(match)
                if parsed:
                    result.append(parsed)

    def extract_links_from_block(self, block):
        """
        从一个 block 中提取文档引用和 URL。
        优先读取 text_run.link / mention_doc，再用递归 URL 搜索兜底。
        """
        result = list()

        for element in self.get_block_elements(block):
            mention_doc = element.get("mention_doc")
            if isinstance(mention_doc, dict):
                title = self.clean_text(mention_doc.get("title", ""))
                url = (
                    mention_doc.get("url", "")
                    or mention_doc.get("link", "")
                )
                token = (
                    mention_doc.get("token", "")
                    or mention_doc.get("obj_token", "")
                )

                parsed = self.parse_feishu_resource_url(url) if url else None

                if parsed:
                    parsed["link_title"] = title
                    parsed["raw_link_json"] = mention_doc
                    result.append(parsed)
                elif token:
                    result.append({
                        "source_link_type": "docx",
                        "source_token": str(token),
                        "doc_url": "",
                        "link_title": title,
                        "raw_link_json": mention_doc
                    })

            text_run = element.get("text_run")
            if isinstance(text_run, dict):
                title = self.clean_text(text_run.get("content", ""))
                style = text_run.get("text_element_style", {}) or {}
                link_obj = style.get("link", {}) or {}
                url = link_obj.get("url", "")

                parsed = self.parse_feishu_resource_url(url) if url else None
                if parsed:
                    parsed["link_title"] = title
                    parsed["raw_link_json"] = text_run
                    result.append(parsed)

        recursive_result = list()
        self.find_urls_recursive(block, recursive_result)

        for item in recursive_result:
            item["link_title"] = self.block_to_text(block)
            item["raw_link_json"] = {}
            result.append(item)

        # 去重，同一 block 内按 URL 或 类型+token 唯一。
        dedup_result = list()
        seen = set()

        for item in result:
            key = (
                item.get("doc_url", "")
                or (
                    str(item.get("source_link_type", ""))
                    + "|"
                    + str(item.get("source_token", ""))
                )
            )

            if not key or key in seen:
                continue

            seen.add(key)
            dedup_result.append(item)

        return dedup_result

    def infer_parse_mode(self, obj_type):
        obj_type = str(obj_type or "").lower()

        if obj_type in ("docx", "doc"):
            return "doc_table"
        if obj_type == "sheet":
            return "sheet"
        if obj_type == "bitable":
            return "bitable"

        return "manual"

    def make_registry_id(self, source_type, source_token, doc_url):
        raw = (
            str(source_type)
            + "|"
            + str(source_token)
            + "|"
            + str(doc_url)
        ).encode("utf-8")
        return hashlib.sha256(raw).hexdigest()[0:32]

    def build_node_path(self, root_title, doc_month, doc_title):
        values = [root_title, doc_month, doc_title]
        return "/".join([
            self.clean_text(x)
            for x in values
            if self.clean_text(x)
        ])


    def resolve_target_link(self, tenant_access_token, link, feishu_domain):
        """
        将汇总页中的链接解析为最终文档信息。
        """
        source_link_type = str(link.get("source_link_type", "") or "")
        source_token = str(link.get("source_token", "") or "")
        doc_url = str(link.get("doc_url", "") or "")
        link_title = self.clean_text(link.get("link_title", ""))

        wiki_node_token = ""
        doc_token = source_token
        doc_title = link_title
        obj_type = source_link_type
        wiki_space_id = ""
        source_modified_time = None
        parse_msg_list = list()

        if source_link_type == "wiki":
            wiki_node_token = source_token

            try:
                node = self.get_wiki_node(
                    tenant_access_token,
                    wiki_node_token
                )

                wiki_space_id = str(node.get("space_id", "") or "")
                doc_token = str(node.get("obj_token", "") or "")
                obj_type = str(node.get("obj_type", "") or "").lower()
                doc_title = self.clean_text(node.get("title", "")) or link_title
            except Exception:
                parse_msg_list.append("Wiki链接解析失败")
                print("resolve target wiki failed:" + str(doc_url))
                print(traceback.format_exc())

        elif source_link_type == "docx":
            if doc_token:
                meta = self.get_doc_meta(tenant_access_token, doc_token)
                doc_title = meta.get("document_title", "") or link_title

        if not doc_url and source_link_type and source_token:
            path_type = source_link_type
            if source_link_type == "sheet":
                path_type = "sheets"
            elif source_link_type == "bitable":
                path_type = "base"

            doc_url = (
                str(feishu_domain).rstrip("/")
                + "/"
                + path_type
                + "/"
                + source_token
            )

        if not doc_token:
            parse_msg_list.append("未识别到目标文档token")

        if not doc_title:
            parse_msg_list.append("未识别到文档标题")

        return {
            "source_link_type": source_link_type,
            "wiki_space_id": wiki_space_id,
            "wiki_node_token": wiki_node_token,
            "doc_token": doc_token,
            "doc_title": doc_title,
            "doc_url": doc_url,
            "obj_type": obj_type,
            "source_modified_time": source_modified_time,
            "parse_msg": "；".join(parse_msg_list)
        }

    def extract_registry_by_index_wiki(
        self,
        tenant_access_token,
        root_wiki_url_or_token
    ):
        """
        汇总 Wiki -> 读取其 docx blocks -> 识别月份标题和后续文档 URL -> Registry。

        目标表字段顺序：
        registry_id
        doc_month
        wiki_space_id
        wiki_node_token
        source_index_node_token
        registry_path
        doc_url
        doc_token
        doc_title
        source_link_type
        obj_type
        parse_mode
        is_active
        source_modified_time
        create_time
        update_time
        month_source
        """
        root_wiki_token = self.parse_wiki_token(root_wiki_url_or_token)
        root_node = self.get_wiki_node(tenant_access_token, root_wiki_token)

        root_obj_type = str(root_node.get("obj_type", "") or "").lower()
        root_document_id = str(root_node.get("obj_token", "") or "")
        root_title = self.clean_text(root_node.get("title", ""))
        root_space_id = str(root_node.get("space_id", "") or "")

        if root_obj_type not in ("docx", "doc"):
            raise Exception(
                "汇总 Wiki 节点必须对应新版云文档，当前 obj_type="
                + str(root_obj_type)
            )

        blocks = self.get_doc_blocks(
            tenant_access_token,
            root_document_id
        )

        print("root_wiki_token:" + str(root_wiki_token))
        print("root_wiki_title:" + str(root_title))
        print("root_document_id:" + str(root_document_id))
        print("root_blocks_len:" + str(len(blocks)))

        feishu_domain = self.get_feishu_domain(root_wiki_url_or_token)
        extract_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

        current_doc_month = ""
        result = list()
        dedup_keys = set()

        month_heading_n = 0
        link_candidate_n = 0
        month_unknown_n = 0
        unsupported_link_n = 0

        for idx, block in enumerate(blocks):
            block_text = self.block_to_text(block)
            parsed_month = self.parse_doc_month_from_text(block_text)

            # 月份标题只用于更新当前上下文，不会作为台账文档写入。
            if parsed_month and not self.extract_links_from_block(block):
                current_doc_month = parsed_month
                month_heading_n = month_heading_n + 1
                print(
                    "month heading:"
                    + str(current_doc_month)
                    + ", block_order:"
                    + str(idx)
                    + ", block_text:"
                    + str(block_text)
                )
                continue

            links = self.extract_links_from_block(block)

            for link in links:
                link_candidate_n = link_candidate_n + 1

                source_link_type = str(link.get("source_link_type", "") or "")
                if source_link_type not in ("wiki", "docx", "sheet", "bitable"):
                    unsupported_link_n = unsupported_link_n + 1
                    continue

                target = self.resolve_target_link(
                    tenant_access_token=tenant_access_token,
                    link=link,
                    feishu_domain=feishu_domain
                )

                doc_month = current_doc_month
                month_source = "index_heading"

                if not doc_month:
                    doc_month = self.parse_doc_month_from_text(
                        target.get("doc_title", "")
                    )
                    month_source = "doc_title"

                parse_msg_list = list()
                if target.get("parse_msg"):
                    parse_msg_list.append(target.get("parse_msg"))

                if not doc_month:
                    month_source = "unknown"
                    month_unknown_n = month_unknown_n + 1
                    parse_msg_list.append("未从汇总页月份标题或文档标题识别doc_month")

                unique_key = (
                    target.get("obj_type", "")
                    + "|"
                    + target.get("doc_token", "")
                    + "|"
                    + target.get("doc_url", "")
                )

                if unique_key in dedup_keys:
                    continue
                dedup_keys.add(unique_key)

                # 普通 docx 链接没有目标 Wiki 空间，不使用汇总页 space_id 兜底。
                target_space_id = target.get("wiki_space_id", "")
                target_wiki_node_token = target.get("wiki_node_token", "")

                registry_id = self.make_registry_id(
                    target.get("source_link_type", ""),
                    target.get("doc_token", "") or target_wiki_node_token,
                    target.get("doc_url", "")
                )

                if not target.get("doc_token"):
                    print(
                        "skip missing doc_token, doc_url:"
                        + str(target.get("doc_url", ""))
                    )
                    continue

                create_time = extract_time

                result.append([
                    registry_id,
                    doc_month,
                    target_space_id,
                    target_wiki_node_token,
                    root_wiki_token,
                    self.build_node_path(
                        root_title,
                        doc_month,
                        target.get("doc_title", "")
                    ),
                    target.get("doc_url", ""),
                    target.get("doc_token", ""),
                    target.get("doc_title", ""),
                    target.get("source_link_type", ""),
                    target.get("obj_type", ""),
                    self.infer_parse_mode(target.get("obj_type", "")),
                    1,
                    target.get("source_modified_time"),
                    create_time,
                    extract_time,
                    month_source
                ])

        print("month_heading_rows:" + str(month_heading_n))
        print("link_candidates:" + str(link_candidate_n))
        print("registry_rows:" + str(len(result)))
        print("month_unknown_rows:" + str(month_unknown_n))
        print("unsupported_link_rows:" + str(unsupported_link_n))

        return result


def ret(today):
    input = inputData()
    tenant_access_token = input.get_public()

    # 汇总 Wiki 本身是一篇索引文档，正文中按月份标题维护其他部门文档 URL。
    # args['wiki_url'] = 'https://xxx.feishu.cn/wiki/xxxxxx'
    try:
        wiki_url = args['wiki_url']
    except Exception:
        wiki_url = ''

    wiki_url = str(wiki_url).strip()

    if not wiki_url:
        wiki_url = 'https://haidilao.feishu.cn/wiki/A4U9wSXc8i4yLbkwShpcCJ9dnbW'


    result = input.extract_registry_by_index_wiki(
        tenant_access_token=tenant_access_token,
        root_wiki_url_or_token=wiki_url
    )

    partition = 'ds=' + today

    print("partition:" + partition)
    print("result_len:" + str(len(result)))
    print(
        "first_row:"
        + json.dumps(result[0] if result else None, ensure_ascii=False)
    )

    table_name = 'dim_feishu_marketing_doc_registry_df'

    if not result:
        print("result为空，仅清空当日 Registry 分区")
        return

    table = o.get_table('dim_feishu_marketing_doc_registry_df')
    table.delete_partition(partition, if_exists=True)


    o.write_table(
        table,
        result,
        partition=partition,
        create_partition=True
    )
    print("write_table success")


today = args['today']
ret(today)