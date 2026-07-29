from __future__ import annotations

import hashlib
import hmac
import secrets
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any


class WebUserConflictError(ValueError):
    pass


class WebUserStore:
    ITERATIONS = 600_000
    STATUSES = {"pending", "approved", "rejected", "disabled"}

    def __init__(self, path: str | Path) -> None:
        self.path = Path(path)
        self.path.parent.mkdir(parents=True, exist_ok=True, mode=0o700)
        with self._connect() as connection:
            connection.execute("PRAGMA journal_mode = WAL")
            connection.executescript(
                """
                CREATE TABLE IF NOT EXISTS web_users (
                    username TEXT PRIMARY KEY,
                    display_name TEXT NOT NULL,
                    salt TEXT NOT NULL,
                    iterations INTEGER NOT NULL,
                    password_hash TEXT NOT NULL,
                    status TEXT NOT NULL,
                    applied_at TEXT NOT NULL,
                    reviewed_at TEXT,
                    reviewed_by TEXT,
                    review_note TEXT,
                    last_login_at TEXT
                );
                CREATE INDEX IF NOT EXISTS idx_web_users_status_applied
                    ON web_users(status, applied_at DESC);
                CREATE UNIQUE INDEX IF NOT EXISTS idx_web_users_display_name
                    ON web_users(display_name);
                """
            )
            columns = {
                row["name"]
                for row in connection.execute("PRAGMA table_info(web_users)").fetchall()
            }
            if "feishu_open_id" not in columns:
                connection.execute("ALTER TABLE web_users ADD COLUMN feishu_open_id TEXT")
            if "feishu_name" not in columns:
                connection.execute("ALTER TABLE web_users ADD COLUMN feishu_name TEXT")
            if "feishu_binding_source" not in columns:
                connection.execute(
                    "ALTER TABLE web_users ADD COLUMN feishu_binding_source TEXT"
                )
            if "feishu_bound_at" not in columns:
                connection.execute("ALTER TABLE web_users ADD COLUMN feishu_bound_at TEXT")
            connection.execute(
                """
                CREATE UNIQUE INDEX IF NOT EXISTS idx_web_users_feishu_open_id
                    ON web_users(feishu_open_id)
                    WHERE feishu_open_id IS NOT NULL
                """
            )
        try:
            self.path.chmod(0o600)
        except OSError:
            pass

    def register(
        self, display_name: str, password: str, *, username: str | None = None
    ) -> dict[str, Any]:
        username = username.strip() if username else f"user-{secrets.token_hex(6)}"
        display_name = display_name.strip()
        if not username or len(username) > 80 or not all(
            character.isalnum() or character in "._-" for character in username
        ):
            raise ValueError("内部用户 ID 格式无效")
        if not display_name or len(display_name) > 80:
            raise ValueError("姓名长度无效")
        if len(password) < 8 or len(password) > 512:
            raise ValueError("密码至少 8 位")
        salt = secrets.token_bytes(16)
        now = self._now()
        try:
            with self._connect() as connection:
                connection.execute(
                    """
                    INSERT INTO web_users (
                        username, display_name, salt, iterations, password_hash,
                        status, applied_at
                    ) VALUES (?, ?, ?, ?, ?, 'pending', ?)
                    """,
                    (
                        username, display_name, salt.hex(), self.ITERATIONS,
                        self._hash(password, salt, self.ITERATIONS), now,
                    ),
                )
        except sqlite3.IntegrityError:
            raise WebUserConflictError("该姓名已提交过注册申请") from None
        return self.get(username)

    def import_approved(
        self,
        *,
        username: str,
        display_name: str,
        salt: str,
        iterations: int,
        password_hash: str,
    ) -> None:
        with self._connect() as connection:
            connection.execute(
                """
                INSERT OR IGNORE INTO web_users (
                    username, display_name, salt, iterations, password_hash,
                    status, applied_at, reviewed_at, reviewed_by, review_note
                ) VALUES (?, ?, ?, ?, ?, 'approved', ?, ?, 'system', '原工作台账号自动迁移')
                """,
                (
                    username, display_name, salt, iterations, password_hash,
                    self._now(), self._now(),
                ),
            )

    def authenticate(self, username: str, password: str) -> dict[str, Any] | None:
        try:
            with self._connect(read_only=True) as connection:
                row = connection.execute(
                    "SELECT * FROM web_users WHERE username = ? OR display_name = ? LIMIT 1",
                    (username, username),
                ).fetchone()
            if not row:
                raise LookupError
            user = dict(row)
        except LookupError:
            # Keep invalid-user timing close to a real password check.
            self._hash(password, bytes(16), self.ITERATIONS)
            return None
        candidate = self._hash(
            password, bytes.fromhex(user["salt"]), int(user["iterations"])
        )
        if not hmac.compare_digest(candidate, user["password_hash"]):
            return None
        if user["status"] == "approved":
            with self._connect() as connection:
                connection.execute(
                    "UPDATE web_users SET last_login_at = ? WHERE username = ?",
                    (self._now(), user["username"]),
                )
        return self._public(user)

    def list(self, *, status: str | None = None) -> list[dict[str, Any]]:
        clauses = " WHERE status = ?" if status and status != "all" else ""
        parameters = (status,) if clauses else ()
        with self._connect(read_only=True) as connection:
            rows = connection.execute(
                f"SELECT * FROM web_users{clauses} ORDER BY applied_at DESC", parameters
            ).fetchall()
        return [self._public(dict(row)) for row in rows]

    def get(self, username: str) -> dict[str, Any]:
        with self._connect(read_only=True) as connection:
            row = connection.execute(
                "SELECT * FROM web_users WHERE username = ?", (username,)
            ).fetchone()
        if not row:
            raise LookupError("工作台用户不存在")
        return dict(row)

    def review(
        self, username: str, *, status: str, reviewed_by: str, note: str = ""
    ) -> dict[str, Any]:
        if status not in {"approved", "rejected", "disabled"}:
            raise ValueError("不支持的审批状态")
        with self._connect() as connection:
            cursor = connection.execute(
                """
                UPDATE web_users SET status = ?, reviewed_at = ?, reviewed_by = ?,
                    review_note = ? WHERE username = ?
                """,
                (status, self._now(), reviewed_by, note.strip()[:500], username),
            )
            if not cursor.rowcount:
                raise LookupError("工作台用户不存在")
        return self._public(self.get(username))

    def link_feishu(
        self,
        username: str,
        *,
        open_id: str,
        feishu_name: str,
        source: str,
    ) -> dict[str, Any]:
        open_id = str(open_id or "").strip()
        feishu_name = str(feishu_name or "").strip()
        if not open_id.startswith("ou_") or len(open_id) > 256:
            raise ValueError("飞书 Open ID 格式无效")
        if not feishu_name or len(feishu_name) > 200:
            raise ValueError("飞书用户姓名无效")
        if source not in {"oauth", "admin"}:
            raise ValueError("飞书身份绑定来源无效")
        try:
            with self._connect() as connection:
                cursor = connection.execute(
                    """
                    UPDATE web_users
                    SET feishu_open_id = ?, feishu_name = ?,
                        feishu_binding_source = ?, feishu_bound_at = ?
                    WHERE username = ?
                    """,
                    (open_id, feishu_name, source, self._now(), username),
                )
                if not cursor.rowcount:
                    raise LookupError("工作台用户不存在")
        except sqlite3.IntegrityError:
            raise WebUserConflictError("该飞书用户已关联其他工作台账号") from None
        return self._public(self.get(username))

    @staticmethod
    def _public(user: dict[str, Any]) -> dict[str, Any]:
        return {
            key: value for key, value in user.items()
            if key not in {"salt", "iterations", "password_hash"}
        }

    def _connect(self, *, read_only: bool = False) -> sqlite3.Connection:
        if read_only:
            connection = sqlite3.connect(f"file:{self.path}?mode=ro", uri=True, timeout=10)
        else:
            connection = sqlite3.connect(self.path, timeout=10)
            connection.execute("PRAGMA synchronous = NORMAL")
        connection.execute("PRAGMA busy_timeout = 10000")
        connection.row_factory = sqlite3.Row
        return connection

    @staticmethod
    def _hash(password: str, salt: bytes, iterations: int) -> str:
        return hashlib.pbkdf2_hmac(
            "sha256", str(password).encode("utf-8"), salt, iterations
        ).hex()

    @staticmethod
    def _now() -> str:
        return datetime.now(timezone.utc).isoformat()
