from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from urllib.parse import urlparse


DEFAULT_CONFIG_PATH = Path("config/dataworks.yaml")
_REQUIRED_KEYS = ("project_identifier", "project_id", "endpoint", "timeout_sec")
_FORBIDDEN_CREDENTIAL_PARTS = (
    "access_key",
    "accesskey",
    "secret",
    "security_token",
    "sts_token",
    "password",
)


@dataclass(frozen=True)
class Settings:
    project_root: Path
    project_identifier: str
    project_id: str
    endpoint: str
    timeout_sec: float
    published_env: str = "PROD"
    credential_config_path: Path | None = None

    @classmethod
    def from_yaml(
        cls,
        config_path: str | Path = DEFAULT_CONFIG_PATH,
        *,
        project_root: Path | None = None,
    ) -> "Settings":
        root = (project_root or Path(__file__).resolve().parents[4]).resolve()
        path = Path(config_path)
        if not path.is_absolute():
            path = root / path
        if not path.is_file():
            raise FileNotFoundError(f"DataWorks config file not found: {path}")

        values = parse_flat_yaml(path.read_text(encoding="utf-8"), source=path)
        forbidden = [
            key
            for key in values
            if any(part in key.lower() for part in _FORBIDDEN_CREDENTIAL_PARTS)
        ]
        if forbidden:
            raise ValueError(
                "Do not store credentials in config/dataworks.yaml; use the Alibaba "
                "Cloud default credential chain instead. Forbidden keys: "
                + ", ".join(sorted(forbidden))
            )

        missing = [key for key in _REQUIRED_KEYS if not values.get(key, "").strip()]
        if missing:
            raise ValueError(
                "Missing required keys in DataWorks config: " + ", ".join(missing)
            )

        try:
            timeout_sec = float(values["timeout_sec"])
        except ValueError as exc:
            raise ValueError("DataWorks config timeout_sec must be a number.") from exc
        if timeout_sec <= 0:
            raise ValueError("DataWorks config timeout_sec must be positive.")

        published_env = values.get("published_env", "PROD").strip().upper() or "PROD"
        if published_env not in {"PROD", "DEV"}:
            raise ValueError("DataWorks config published_env must be PROD or DEV.")

        credential_config_path: Path | None = None
        credential_config = values.get("credential_config", "").strip()
        if credential_config:
            credential_config_path = Path(credential_config)
            if not credential_config_path.is_absolute():
                credential_config_path = root / credential_config_path
            credential_config_path = credential_config_path.resolve()
            try:
                credential_config_path.relative_to(root)
            except ValueError as exc:
                raise ValueError(
                    "DataWorks credential_config must stay inside the repository."
                ) from exc

        return cls(
            project_root=root,
            project_identifier=values["project_identifier"].strip(),
            project_id=values["project_id"].strip(),
            endpoint=normalize_endpoint(values["endpoint"]),
            timeout_sec=timeout_sec,
            published_env=published_env,
            credential_config_path=credential_config_path,
        )


def parse_flat_yaml(raw_text: str, *, source: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    for line_no, raw_line in enumerate(raw_text.splitlines(), start=1):
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if raw_line[:1].isspace():
            raise ValueError(
                f"Invalid flat YAML in {source} at line {line_no}: nested values are unsupported."
            )
        if ":" not in raw_line:
            raise ValueError(
                f"Invalid flat YAML in {source} at line {line_no}: expected key: value."
            )
        key, value = raw_line.split(":", 1)
        key = key.strip()
        value = value.strip()
        if not key or key in values:
            raise ValueError(
                f"Invalid flat YAML in {source} at line {line_no}: empty or duplicate key."
            )
        if len(value) >= 2 and value[0] == value[-1] and value[0] in {"'", '"'}:
            value = value[1:-1]
        values[key] = value
    return values


def normalize_endpoint(endpoint: str) -> str:
    value = endpoint.strip()
    if "://" in value:
        parsed = urlparse(value)
        value = parsed.netloc or parsed.path
    value = value.strip().strip("/").split("/", 1)[0]
    if not value or "." not in value or "maxcompute" in value.lower():
        raise ValueError(
            "endpoint must be a DataWorks OpenAPI host such as "
            "dataworks.cn-beijing.aliyuncs.com"
        )
    return value
