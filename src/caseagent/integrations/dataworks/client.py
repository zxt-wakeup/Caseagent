from __future__ import annotations

import time
from dataclasses import dataclass
from pathlib import Path
from types import SimpleNamespace
from typing import Protocol

from caseagent.integrations.dataworks.settings import Settings, parse_flat_yaml


class DataWorksError(RuntimeError):
    """Raised when a read-only DataWorks OpenAPI call fails."""


class CodeClient(Protocol):
    def list_files(self, keyword: str = "") -> list[dict[str, str]]: ...

    def fetch_code(self, task: dict[str, str], *, project_env: str) -> str: ...


@dataclass
class RealDataWorksClient:
    settings: Settings
    sdk_client: object | None = None
    page_size: int = 100
    max_retries: int = 2
    retry_backoff_sec: float = 0.5

    def __post_init__(self) -> None:
        self.page_size = min(max(1, self.page_size), 100)
        if self.sdk_client is None:
            self.sdk_client = _build_sdk_client(self.settings)
        self.runtime_options = _build_runtime_options(self.settings.timeout_sec)

    def list_files(self, keyword: str = "") -> list[dict[str, str]]:
        page_number = 1
        files: list[dict[str, str]] = []
        while page_number <= 200:
            request = _request("ListFilesRequest")
            request.project_identifier = self.settings.project_identifier
            request.project_id = _project_id_value(self.settings.project_id)
            request.page_number = page_number
            request.page_size = self.page_size
            if keyword:
                request.keyword = keyword

            payload = self._invoke(
                "ListFiles",
                ["list_files_with_options", "list_files"],
                request,
            )
            page = _extract_files(payload)
            if not page:
                break
            files.extend(page)
            total = _extract_total(payload)
            if (total and len(files) >= total) or len(page) < self.page_size:
                break
            page_number += 1
        return files

    def fetch_code(self, task: dict[str, str], *, project_env: str) -> str:
        task_name = task.get("task_name", "")
        node_id = task.get("node_id", "")
        if not node_id:
            raise DataWorksError(f"Published task has no NodeId: {task_name}")

        try:
            return self._fetch_node_code(
                task_name=task_name,
                node_id=node_id,
                project_env=project_env,
            )
        except DataWorksError:
            file_id = task.get("file_id", "")
            if not file_id or not _is_text_resource(task_name):
                raise
            return self._fetch_file_content(task_name=task_name, file_id=file_id)

    def _fetch_node_code(
        self,
        *,
        task_name: str,
        node_id: str,
        project_env: str,
    ) -> str:

        request = _request("GetNodeCodeRequest")
        request.node_id = node_id
        request.project_env = project_env.strip().upper()
        payload = self._invoke(
            "GetNodeCode",
            ["get_node_code_with_options", "get_node_code"],
            request,
        )
        code = _extract_code(payload)
        if not code:
            raise DataWorksError(
                f"GetNodeCode returned empty code for task={task_name}, node_id={node_id}"
            )
        return code

    def _fetch_file_content(self, *, task_name: str, file_id: str) -> str:
        request = _request("GetFileRequest")
        request.file_id = file_id
        request.project_identifier = self.settings.project_identifier
        request.project_id = _project_id_value(self.settings.project_id)
        payload = self._invoke(
            "GetFile",
            ["get_file_with_options", "get_file"],
            request,
        )
        content = _extract_file_content(payload)
        if not content:
            raise DataWorksError(
                f"GetFile returned empty content for task={task_name}, file_id={file_id}"
            )
        return content

    def _invoke(
        self,
        action: str,
        method_names: list[str],
        request: object,
    ) -> dict[str, object]:
        call = next(
            (
                getattr(self.sdk_client, name)
                for name in method_names
                if callable(getattr(self.sdk_client, name, None))
            ),
            None,
        )
        if call is None:
            raise DataWorksError(
                f"DataWorks SDK method missing for {action}: {', '.join(method_names)}"
            )

        last_error: Exception | None = None
        for attempt in range(self.max_retries + 1):
            try:
                try:
                    response = call(request, self.runtime_options)
                except TypeError:
                    response = call(request)
                payload = _response_payload(response)
                _raise_payload_error(action, payload)
                return payload
            except Exception as exc:  # SDK exceptions are not under a stable common base.
                last_error = exc
                if attempt >= self.max_retries or not _retryable(exc):
                    raise DataWorksError(_safe_error(action, exc)) from exc
                time.sleep(self.retry_backoff_sec * (2**attempt))
        raise DataWorksError(f"DataWorks {action} failed: {last_error}")


def _build_sdk_client(settings: Settings) -> object:
    try:
        from alibabacloud_dataworks_public20200518.client import (
            Client as DataWorksClient,
        )
        from alibabacloud_tea_openapi import models as open_api_models
    except ImportError as exc:
        raise DataWorksError(
            "Missing DataWorks SDK dependencies; run `uv sync --group dev`."
        ) from exc

    config = open_api_models.Config(
        credential=_build_credential_client(settings),
        endpoint=settings.endpoint,
    )
    if hasattr(config, "protocol"):
        config.protocol = "HTTPS"
    timeout_ms = int(settings.timeout_sec * 1000)
    if hasattr(config, "connect_timeout"):
        config.connect_timeout = timeout_ms
    if hasattr(config, "read_timeout"):
        config.read_timeout = timeout_ms
    return DataWorksClient(config)


def _build_credential_client(settings: Settings) -> object:
    try:
        from alibabacloud_credentials import models as credential_models
        from alibabacloud_credentials.client import Client as CredentialClient
    except ImportError as exc:
        raise DataWorksError(
            "Missing credentials dependency; run `uv sync --group dev`."
        ) from exc

    path = settings.credential_config_path
    if path is None:
        return CredentialClient()
    if not path.is_file():
        raise DataWorksError(f"Local credential config not found: {path}.")

    values = parse_flat_yaml(path.read_text(encoding="utf-8"), source=path)
    access_key_id = (
        values.get("ALIBABA_CLOUD_ACCESS_KEY_ID")
        or values.get("ODPS_ACCESS_ID")
        or values.get("access_id")
        or ""
    ).strip()
    access_key_secret = (
        values.get("ALIBABA_CLOUD_ACCESS_KEY_SECRET")
        or values.get("ODPS_SECRET_ACCESS_KEY")
        or values.get("secret_access_key")
        or ""
    ).strip()
    security_token = (
        values.get("ALIBABA_CLOUD_SECURITY_TOKEN")
        or values.get("security_token")
        or ""
    ).strip()
    if not access_key_id or not access_key_secret:
        raise DataWorksError(
            f"Credential config {path} does not contain a usable access key identity."
        )
    if access_key_id.upper().startswith("YOUR_") or access_key_secret.upper().startswith(
        "YOUR_"
    ):
        raise DataWorksError(f"Credential config {path} still contains placeholders.")

    credential_type = "sts" if security_token else "access_key"
    credential_config = credential_models.Config(
        type=credential_type,
        access_key_id=access_key_id,
        access_key_secret=access_key_secret,
        security_token=security_token or None,
    )
    return CredentialClient(credential_config)


def _project_id_value(project_id: str) -> int | str:
    value = project_id.strip()
    return int(value) if value.isdigit() else value


def _build_runtime_options(timeout_sec: float) -> object | None:
    try:
        from alibabacloud_tea_util import models as util_models
    except ImportError:
        return None
    options = util_models.RuntimeOptions()
    timeout_ms = int(timeout_sec * 1000)
    if hasattr(options, "connect_timeout"):
        options.connect_timeout = timeout_ms
    if hasattr(options, "read_timeout"):
        options.read_timeout = timeout_ms
    if hasattr(options, "autoretry"):
        options.autoretry = False
    return options


def _request(class_name: str) -> object:
    try:
        from alibabacloud_dataworks_public20200518 import models
    except ImportError:
        return SimpleNamespace()
    request_class = getattr(models, class_name, None)
    return request_class() if request_class else SimpleNamespace()


def _response_payload(response: object) -> dict[str, object]:
    if isinstance(response, dict):
        body = response.get("body")
        return body if isinstance(body, dict) else response
    if hasattr(response, "to_map"):
        mapped = response.to_map()
        if isinstance(mapped, dict):
            body = mapped.get("body")
            return body if isinstance(body, dict) else mapped
    body = getattr(response, "body", None)
    if hasattr(body, "to_map"):
        mapped = body.to_map()
        return mapped if isinstance(mapped, dict) else {}
    return body if isinstance(body, dict) else {}


def _pick(mapping: object, *keys: str) -> object:
    if not isinstance(mapping, dict):
        return None
    for key in keys:
        if key in mapping:
            return mapping[key]
    return None


def _extract_files(payload: dict[str, object]) -> list[dict[str, str]]:
    data = _pick(payload, "Data", "data")
    raw_files = _pick(payload, "Files", "files")
    if not isinstance(raw_files, list):
        raw_files = _pick(data, "Files", "files")
    if not isinstance(raw_files, list):
        return []

    files: list[dict[str, str]] = []
    for item in raw_files:
        if not isinstance(item, dict):
            continue
        task_name = str(_pick(item, "FileName", "Name", "fileName") or "").strip()
        if not task_name:
            continue
        files.append(
            {
                "task_name": task_name,
                "file_id": str(_pick(item, "FileId", "Id", "fileId") or "").strip(),
                "node_id": str(_pick(item, "NodeId", "nodeId") or "").strip(),
                "last_edit_time": str(
                    _pick(
                        item,
                        "LastEditTime",
                        "LastModifiedTime",
                        "ModifyTime",
                        "lastEditTime",
                    )
                    or ""
                ).strip(),
            }
        )
    return files


def _extract_total(payload: dict[str, object]) -> int:
    data = _pick(payload, "Data", "data")
    for value in (
        _pick(payload, "TotalCount", "totalCount"),
        _pick(data, "TotalCount", "totalCount"),
    ):
        try:
            if value is not None:
                return int(str(value))
        except ValueError:
            pass
    return 0


def _extract_code(payload: dict[str, object]) -> str:
    data = _pick(payload, "Data", "data")
    if isinstance(data, str):
        return data
    value = _pick(data, "NodeCode", "Code", "Content", "nodeCode")
    if isinstance(value, str):
        return value
    value = _pick(payload, "NodeCode", "Code", "nodeCode")
    return value if isinstance(value, str) else ""


def _extract_file_content(payload: dict[str, object]) -> str:
    data = _pick(payload, "Data", "data")
    file_object = _pick(data, "File", "file")
    value = _pick(file_object, "Content", "content")
    if isinstance(value, str):
        return value
    value = _pick(data, "Content", "content")
    return value if isinstance(value, str) else ""


def _is_text_resource(task_name: str) -> bool:
    return Path(task_name).suffix.lower() in {
        ".conf",
        ".ini",
        ".json",
        ".properties",
        ".py",
        ".sh",
        ".txt",
        ".yaml",
        ".yml",
    }


def _raise_payload_error(action: str, payload: dict[str, object]) -> None:
    code = _pick(payload, "Code", "ErrorCode")
    if not code:
        return
    message = str(_pick(payload, "Message", "ErrorMessage") or "")
    request_id = str(_pick(payload, "RequestId") or "")
    detail = f"DataWorks {action} failed: ErrorCode={code}"
    if message:
        detail += f", Message={message}"
    if request_id:
        detail += f", RequestId={request_id}"
    raise DataWorksError(detail)


def _retryable(exc: Exception) -> bool:
    code = str(getattr(exc, "code", "") or "")
    status = getattr(exc, "status_code", 0) or getattr(exc, "statusCode", 0)
    message = str(exc).lower()
    return (
        str(status) in {"429", "500", "502", "503", "504"}
        or code
        in {
            "Throttling",
            "ServiceUnavailable",
            "InternalError",
            "SystemBusy",
            "ServerBusy",
        }
        or "throttl" in message
        or "system busy" in message
    )


def _safe_error(action: str, exc: Exception) -> str:
    code = str(getattr(exc, "code", "") or "")
    request_id = str(getattr(exc, "request_id", "") or "")
    parts = [f"DataWorks {action} failed"]
    if code:
        parts.append(f"ErrorCode={code}")
    if request_id:
        parts.append(f"RequestId={request_id}")
    parts.append(f"Message={exc}")
    return ", ".join(parts)
