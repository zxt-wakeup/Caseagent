#!/usr/bin/env python3
"""读取飞书文档正文（支持用户 token 与应用凭据两种认证方式）。"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any


def resolve_repo_root() -> Path:
    script_path = Path(__file__).resolve()
    raw_roots: list[Path] = [
        script_path,
        *script_path.parents,
        Path.cwd(),
        *Path.cwd().parents,
    ]
    search_roots: list[Path] = []
    seen: set[Path] = set()

    for candidate in raw_roots:
        normalized = candidate if candidate.is_absolute() else candidate.resolve()
        if normalized in seen:
            continue
        seen.add(normalized)
        search_roots.append(normalized)

        caseagent_candidate = normalized / "caseagent"
        if caseagent_candidate.is_dir() and caseagent_candidate not in seen:
            seen.add(caseagent_candidate)
            search_roots.append(caseagent_candidate)

    for candidate in search_roots:
        if (
            (candidate / "config" / "feishu_reader.yaml").exists()
            or (candidate / "config" / "feishu_reader.local.yaml").exists()
        ):
            return candidate
        if (candidate / "caseagent" / "config" / "feishu_reader.yaml").exists():
            return candidate / "caseagent"
        if (candidate / "caseagent" / "config" / "feishu_reader.local.yaml").exists():
            return candidate / "caseagent"
    fallback_root = Path(__file__).resolve().parents[3]
    if fallback_root != script_path:
        return fallback_root
    return Path.cwd()


REPO_ROOT = resolve_repo_root()
DEFAULT_CONFIG = REPO_ROOT / "config" / "feishu_reader.yaml"
FALLBACK_CONFIG = REPO_ROOT / "config" / "feishu_reader.local.yaml"
BASE_URL = "https://open.feishu.cn/open-apis"
USER_TOKEN_ENV_KEYS = ("FEISHU_ACCESS_TOKEN", "FEISHU_USER_ACCESS_TOKEN", "FEISHU_PERSONAL_ACCESS_TOKEN")
USER_TOKEN_ALT_ENV_KEYS = ("FEISHU_DOC_READER_TOKEN", "LARK_ACCESS_TOKEN")
APP_ID_ENV_KEYS = ("FEISHU_APP_ID", "LARK_APP_ID")
APP_SECRET_ENV_KEYS = ("FEISHU_APP_SECRET", "LARK_APP_SECRET")
CONFIG_USER_TOKEN_KEYS = ("access_token", "user_access_token", "personal_access_token", "token", "feishu_access_token")
CONFIG_APP_ID_KEYS = ("app_id", "appId", "appid", "feishu_app_id")
CONFIG_APP_SECRET_KEYS = ("app_secret", "appSecret", "appsecret", "feishu_app_secret")
SHORT_QUESTION_KEYWORDS = (
    "能读吗",
    "可读吗",
    "能打开吗",
    "能读取吗",
    "可否读取吗",
    "能不能读",
    "可不可以读取吗",
    "读取一下",
    "读取下",
    "能读下",
    "能帮我读",
    "帮我读",
    "帮我读取",
    "可不可以读",
    "读不读",
    "不用token",
)
TOKEN_PREVIEW_LEN = 6


class FeishuError(RuntimeError):
    pass


def parse_simple_yaml(path: Path) -> dict[str, str]:
    if not path.exists():
        return {}

    def parse_yaml_value(raw_value: str) -> str:
        value = raw_value.strip()
        if value.startswith(("'", '"')):
            quote = value[0]
            value = value[1:]
            end = value.find(quote)
            if end >= 0:
                value = value[:end]
        else:
            hash_pos = value.find(" #")
            if hash_pos >= 0:
                value = value[:hash_pos]
            value = value.strip()
        return value.strip()

    data: dict[str, str] = {}
    for raw_line in path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or ":" not in line:
            continue
        key, value = line.split(":", 1)
        key = key.strip().lower()
        parsed_value = parse_yaml_value(value)
        if parsed_value:
            data[key] = parsed_value
    return data


def is_placeholder(value: str | None) -> bool:
    if not value:
        return True
    normalized = value.strip().lower()
    if normalized in {"cli_xxx", "xxx", "todo", ""}:
        return True
    return "your" in normalized and "token" in normalized


def looks_like_short_read_query(text: str) -> bool:
    if not text:
        return False
    return any(keyword in text for keyword in SHORT_QUESTION_KEYWORDS)


def normalize_token(value: str | None) -> str | None:
    if is_placeholder(value):
        return None
    normalized = value.strip()
    if normalized.lower().startswith("bearer "):
        normalized = normalized[7:].strip()
    return normalized


def debug_enabled() -> bool:
    value = os.environ.get("FEISHU_DOC_READER_DEBUG", "").strip().lower()
    return value in {"1", "true", "yes", "on"}


def debug_print(message: str) -> None:
    if debug_enabled():
        print(f"DEBUG: {message}", file=sys.stderr)


def mask_token(token: str | None) -> str:
    if not token:
        return "<empty>"
    if len(token) <= TOKEN_PREVIEW_LEN * 2:
        return "*" * len(token)
    return f"{token[:TOKEN_PREVIEW_LEN]}...{token[-TOKEN_PREVIEW_LEN:]}"


def load_credentials(config_path: Path) -> tuple[str, str]:
    def candidate_values(keys: tuple[str, ...]) -> list[str]:
        values: list[str] = []
        for key in keys:
            value = normalize_token(os.environ.get(key))
            if value:
                values.append(value)
        return values

    env_app_ids = candidate_values(APP_ID_ENV_KEYS)
    env_app_secrets = candidate_values(APP_SECRET_ENV_KEYS)
    app_id = env_app_ids[0] if env_app_ids else None
    app_secret = env_app_secrets[0] if env_app_secrets else None
    if app_id and app_secret:
        debug_print(
            "命中应用凭据环境变量 FEISHU_APP_ID/FEISHU_APP_SECRET "
            f"(app_id={mask_token(app_id)}，app_secret={mask_token(app_secret)})"
        )
        return app_id, app_secret
    debug_print("应用凭据环境变量 FEISHU_APP_ID/FEISHU_APP_SECRET 未命中")

    for path in (config_path, FALLBACK_CONFIG):
        if not path.exists():
            debug_print(f"配置文件不存在：{path}")
            continue
        config = parse_simple_yaml(path)
        debug_print(f"读取配置文件 {path.name}，查找 app_id/app_secret")
        app_id = None
        app_secret = None
        for key in CONFIG_APP_ID_KEYS:
            app_id = normalize_token(config.get(key.lower()))
            if app_id:
                break
        for key in CONFIG_APP_SECRET_KEYS:
            app_secret = normalize_token(config.get(key.lower()))
            if app_secret:
                break
        if not is_placeholder(app_id) and not is_placeholder(app_secret):
            debug_print(
                f"命中应用凭据配置项 {path.name}:app_id/app_secret "
                f"(app_id={mask_token(app_id)})"
            )
            return app_id, app_secret
        debug_print(f"{path.name} 未配置有效 app_id/app_secret")

    relative_local = DEFAULT_CONFIG.relative_to(REPO_ROOT)
    fallback = FALLBACK_CONFIG.relative_to(REPO_ROOT)
    if os.environ.get("FEISHU_APP_ID") or os.environ.get("FEISHU_APP_SECRET"):
        raise FeishuError(
            "环境变量中 FEISHU_APP_ID/FEISHU_APP_SECRET 不完整，请补齐。或从以下文件补充完整应用凭据："
            f"{relative_local} / {fallback}"
        )
    raise FeishuError(
        "未找到可用凭据。可用方式（按优先级）：1) config/feishu_reader.yaml（应用凭据）；"
        "2) config/feishu_reader.local.yaml；3) FEISHU_ACCESS_TOKEN；4) FEISHU_APP_ID + FEISHU_APP_SECRET。"
    )


def resolve_user_access_token(config_path: Path) -> str | None:
    def check_env(key: str) -> str | None:
        token = normalize_token(os.environ.get(key))
        if token:
            debug_print(f"命中用户 token 环境变量 {key}（{mask_token(token)}）")
            return token
        debug_print(f"环境变量 {key} 未设置或占位值")
        return None

    for key in USER_TOKEN_ENV_KEYS:
        token = check_env(key)
        if token:
            return token
    for key in USER_TOKEN_ALT_ENV_KEYS:
        token = check_env(key)
        if token:
            return token

    for path in (config_path, FALLBACK_CONFIG):
        if not path.exists():
            debug_print(f"配置文件不存在：{path}")
            continue
        config = parse_simple_yaml(path)
        debug_print(f"读取配置文件 {path.name}，查找用户 token")
        for key in CONFIG_USER_TOKEN_KEYS:
            token = normalize_token(config.get(key.lower()))
            if token:
                debug_print(f"命中用户 token 配置项 {path.name}:{key}（{mask_token(token)}）")
                return token
            debug_print(f"{path.name}:{key} 未设置或占位值")
    return None


def iter_user_access_token_candidates(config_path: Path) -> list[tuple[str, str]]:
    candidates: list[tuple[str, str]] = []
    seen: set[str] = set()

    for key in USER_TOKEN_ENV_KEYS:
        token = normalize_token(os.environ.get(key))
        if token:
            debug_print(f"命中用户 token 环境变量 {key}（{mask_token(token)}）")
            if token not in seen:
                candidates.append((f"env:{key}", token))
                seen.add(token)
        else:
            debug_print(f"环境变量 {key} 未设置或占位值")

    for key in USER_TOKEN_ALT_ENV_KEYS:
        token = normalize_token(os.environ.get(key))
        if token:
            debug_print(f"命中用户 token 环境变量 {key}（{mask_token(token)}）")
            if token not in seen:
                candidates.append((f"env:{key}", token))
                seen.add(token)
        else:
            debug_print(f"环境变量 {key} 未设置或占位值")

    for path in (config_path, FALLBACK_CONFIG):
        if not path.exists():
            debug_print(f"配置文件不存在：{path}")
            continue
        config = parse_simple_yaml(path)
        for key in CONFIG_USER_TOKEN_KEYS:
            token = normalize_token(config.get(key.lower()))
            if token:
                debug_print(f"命中用户 token 配置项 {path.name}:{key}（{mask_token(token)}）")
                if token not in seen:
                    candidates.append((f"{path.name}:{key}", token))
                    seen.add(token)
            else:
                debug_print(f"{path.name}:{key} 未设置或占位值")
    return candidates


def iter_app_token_candidates(config_path: Path) -> list[tuple[str, str, str]]:
    candidates: list[tuple[str, str, str]] = []
    seen: set[str] = set()

    for path in (config_path, FALLBACK_CONFIG):
        if not path.exists():
            debug_print(f"配置文件不存在：{path}")
            continue
        config = parse_simple_yaml(path)
        app_id = None
        app_secret = None
        for key in CONFIG_APP_ID_KEYS:
            app_id = normalize_token(config.get(key.lower()))
            if app_id:
                break
        for key in CONFIG_APP_SECRET_KEYS:
            app_secret = normalize_token(config.get(key.lower()))
            if app_secret:
                break
        if app_id and app_secret:
            pair = (app_id, app_secret)
            if pair not in seen:
                candidates.append((f"config:{path.name}", app_id, app_secret))
                seen.add(pair)

    env_app_id = next((normalize_token(os.environ.get(key)) for key in APP_ID_ENV_KEYS), None)
    env_app_secret = next((normalize_token(os.environ.get(key)) for key in APP_SECRET_ENV_KEYS), None)
    if env_app_id and env_app_secret:
        pair = (env_app_id, env_app_secret)
        if pair not in seen:
            candidates.append(("env:FEISHU_APP_ID/FEISHU_APP_SECRET", env_app_id, env_app_secret))
            seen.add(pair)

    return candidates


def load_access_token(config_path: Path) -> str:
    candidates = iter_user_access_token_candidates(config_path)
    if candidates:
        source, token = candidates[0]
        debug_print(f"INFO: 使用凭据来源 = 用户访问令牌（{source}）")
        return token

    app_credentials = iter_app_token_candidates(config_path)
    if app_credentials:
        app_id, app_secret = app_credentials[0][1], app_credentials[0][2]
        source = app_credentials[0][0]
        token = tenant_access_token(app_id, app_secret)
        debug_print(f"INFO: 使用凭据来源 = 应用凭据（{source}）")
        return token

    relative_local = DEFAULT_CONFIG.relative_to(REPO_ROOT)
    fallback = FALLBACK_CONFIG.relative_to(REPO_ROOT)
    raise FeishuError(
        "未找到可用凭据。可用方式（按优先级）：1) config/feishu_reader.yaml（应用凭据）；"
        "2) config/feishu_reader.local.yaml；3) FEISHU_ACCESS_TOKEN；4) FEISHU_APP_ID + FEISHU_APP_SECRET。"
    )


def request_json(
    method: str,
    url: str,
    *,
    token: str | None = None,
    body: dict[str, Any] | None = None,
) -> dict[str, Any]:
    headers = {"Content-Type": "application/json; charset=utf-8"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    payload = None if body is None else json.dumps(body).encode("utf-8")
    req = urllib.request.Request(url, data=payload, method=method, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            raw_bytes = resp.read()
            content_type = resp.headers.get("Content-Type", "")
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", errors="replace")
        raise FeishuError(f"HTTP {exc.code} for {url}: {detail}") from exc
    except urllib.error.URLError as exc:
        raise FeishuError(f"Request failed for {url}: {exc}") from exc

    if "text/html" in (content_type or "").lower():
        text_raw = raw_bytes.decode("utf-8", errors="replace")
        if "accounts.feishu.cn/login" in text_raw or "<html" in text_raw.lower():
            raise FeishuError(
            "响应被重定向为飞书登录页。当前凭据可能未生效、已过期，或文档未授权。请确认飞书应用账号有该文档权限（或公开分享链接）后重试。"
            )

    raw = raw_bytes.decode("utf-8")
    try:
        parsed = json.loads(raw)
    except json.JSONDecodeError as exc:
        raise FeishuError(f"Non-JSON response from {url}: {raw[:300]}") from exc

    code = parsed.get("code", 0)
    if code not in (0, None):
        msg = parsed.get("msg") or parsed.get("message") or "unknown error"
        raise FeishuError(f"Feishu API error {code}: {msg}; response={parsed}")
    return parsed


def tenant_access_token(app_id: str, app_secret: str) -> str:
    resp = request_json(
        "POST",
        f"{BASE_URL}/auth/v3/tenant_access_token/internal",
        body={"app_id": app_id, "app_secret": app_secret},
    )
    token = resp.get("tenant_access_token")
    if not token:
        raise FeishuError(f"tenant_access_token missing in response: {resp}")
    return token


def extract_wiki_token(url_or_token: str) -> str:
    text = url_or_token.strip()
    match = re.search(r"/wiki/([A-Za-z0-9]+)", text)
    if match:
        return match.group(1)
    token_only = re.search(r"[A-Za-z0-9]{16,}", text)
    if token_only:
        return token_only.group(0)
    if re.fullmatch(r"[A-Za-z0-9]+", text):
        return text
    raise FeishuError("Could not parse wiki token. Expected a Feishu wiki URL or node token.")


def get_wiki_node(token: str, access_token: str) -> dict[str, Any]:
    query = urllib.parse.urlencode({"token": token})
    resp = request_json("GET", f"{BASE_URL}/wiki/v2/spaces/get_node?{query}", token=access_token)
    data = resp.get("data") or {}
    node = data.get("node") or data
    if not node:
        raise FeishuError(f"Wiki node missing in response: {resp}")
    return node


def get_docx_raw_content(document_id: str, access_token: str) -> str:
    resp = request_json(
        "GET",
        f"{BASE_URL}/docx/v1/documents/{urllib.parse.quote(document_id)}/raw_content",
        token=access_token,
    )
    data = resp.get("data") or {}
    content = data.get("content")
    if content is None:
        raise FeishuError(f"docx raw content missing in response: {resp}")
    return content


def get_doc_raw_content(document_id: str, access_token: str) -> str:
    resp = request_json(
        "GET",
        f"{BASE_URL}/doc/v2/{urllib.parse.quote(document_id)}/raw_content",
        token=access_token,
    )
    data = resp.get("data") or {}
    content = data.get("content")
    if content is None:
        raise FeishuError(f"doc raw content missing in response: {resp}")
    return content


def read_wiki(url_or_token: str, access_token: str) -> tuple[dict[str, Any], str]:
    wiki_token = extract_wiki_token(url_or_token)
    node = get_wiki_node(wiki_token, access_token)
    obj_token = node.get("obj_token") or node.get("objToken")
    obj_type = (node.get("obj_type") or node.get("objType") or "").lower()
    if not obj_token:
        raise FeishuError(f"Could not find obj_token in wiki node: {node}")
    if obj_type == "docx":
        return node, get_docx_raw_content(obj_token, access_token)
    if obj_type == "doc":
        return node, get_doc_raw_content(obj_token, access_token)
    raise FeishuError(f"Unsupported wiki object type {obj_type!r}.")


def iter_access_candidates(config_path: Path, *, prefer_app: bool = False) -> list[tuple[str, str]]:
    candidates: list[tuple[str, str]] = []
    user_candidates: list[tuple[str, str]] = []
    for source, token in iter_user_access_token_candidates(config_path):
        debug_print(f"候选用户凭据：{source}（{mask_token(token)}）")
        user_candidates.append((f"用户凭据[{source}]", token))
    app_candidates: list[tuple[str, str]] = []
    for source, app_id, app_secret in iter_app_token_candidates(config_path):
        try:
            token = tenant_access_token(app_id, app_secret)
        except FeishuError as exc:
            debug_print(f"应用凭据源 {source} 获取 token 失败：{exc}")
            continue
        debug_print(f"候选应用凭据：{source} -> tenant token {mask_token(token)}")
        app_candidates.append((f"应用凭据[{source}]", token))

    if prefer_app:
        candidates.extend(app_candidates)
        candidates.extend(user_candidates)
    else:
        candidates.extend(user_candidates)
        candidates.extend(app_candidates)
    return candidates


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="读取飞书 Wiki/文档正文。")
    parser.add_argument(
        "wiki",
        nargs="+",
        help="Feishu wiki URL or wiki node token（支持附带短语，如“能读吗”）",
    )
    parser.add_argument("--config", type=Path, default=DEFAULT_CONFIG)
    parser.add_argument(
        "--prefer-app",
        dest="prefer_app",
        action="store_true",
        help="先尝试应用凭据，再回退用户 token（默认开启）",
    )
    parser.add_argument(
        "--no-prefer-app",
        dest="prefer_app",
        action="store_false",
        help="关闭应用优先，先尝试用户 token",
    )
    parser.set_defaults(prefer_app=True)
    parser.add_argument("--output", type=Path, help="Write text content to this file")
    parser.add_argument("--metadata", action="store_true", help="Print resolved wiki node metadata")
    parser.add_argument(
        "--short",
        action="store_true",
        help="只返回 `可读` / `不可读`，适配“能读吗/可读吗”这类短查询",
    )
    args = parser.parse_args(argv)

    wiki_input = " ".join(args.wiki).strip()

    # 安全回退：对“能读吗/可读吗”等短问题自动走短路由，
    # 避免上层路由层未显式设置 --short 时仍误返回长内容。
    if (
        not args.short
        and not args.metadata
        and args.output is None
        and looks_like_short_read_query(wiki_input)
    ):
        args.short = True

    token_candidates = iter_access_candidates(args.config, prefer_app=args.prefer_app)
    token_candidates = [(source, token) for source, token in token_candidates if token]
    if not token_candidates:
        token_candidates = [("", "")]

    last_error: FeishuError | None = None
    node: dict[str, Any] | None = None
    content: str = ""
    for idx, (source, token) in enumerate(token_candidates):
        try:
            debug_print(f"尝试凭据来源：{source}，token={mask_token(token)}")
            node, content = read_wiki(wiki_input, token)
            last_error = None
            break
        except FeishuError as exc:
            last_error = exc
            debug_print(f"{source} 调用失败：{exc}")
            if idx + 1 < len(token_candidates):
                debug_print(f"{source} 调用失败，尝试下一个凭据源")
                continue
            break
    else:
        last_error = FeishuError("未尝试到任何可用凭据")

    if not token_candidates or token_candidates[0][1] == "":
        last_error = FeishuError(
            "未找到可用凭据。可用方式（按优先级）：1) config/feishu_reader.yaml（应用凭据）；"
            "2) config/feishu_reader.local.yaml；3) FEISHU_ACCESS_TOKEN；4) FEISHU_APP_ID + FEISHU_APP_SECRET。"
        )
    if last_error:
        print(f"ERROR: {last_error}", file=sys.stderr)
        if args.short:
            print("不可读")
        return 1

    if args.metadata:
        if node is None:
            print("ERROR: 读到内容但没有元数据，异常中断。", file=sys.stderr)
            return 1
        print(json.dumps(node, ensure_ascii=False, indent=2), file=sys.stderr)
    if args.short:
        print("可读")
        return 0
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(content, encoding="utf-8")
        print(f"Wrote {args.output}")
    else:
        print(content)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
