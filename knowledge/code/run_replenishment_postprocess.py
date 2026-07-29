#!/usr/bin/env python3
"""
DataWorks 入口脚本 — 智能补货后处理

配合资源包 smart_replenishment_postprocess.zip 使用（代码 zip，不含旧 10 个 ODPS SQL）。

DataWorks 配置（EMR Spark 节点）：
  1. 资源管理上传：
       - smart_replenishment_postprocess.zip  （scripts/package_for_dataworks.sh 生成）
       - run_dataworks.py                     （本文件，作为「主 Python 资源」）
  2. Spark 任务 → 引用上述两个资源
  3. 主命令示例：

     spark-submit \
       --master yarn \
       --deploy-mode cluster \
       --name smart_replenishment_postprocess \
       --py-files smart_replenishment_postprocess.zip \
       run_dataworks.py \
       --bizdate ${bizdate} \
       --hh 11 \
       --mode full-pyspark \
       --env prod
"""
from __future__ import annotations

import os
import sys
import zipfile
from pathlib import Path

RESOURCE_ZIP_NAME = "smart_replenishment_postprocess.zip"
TASK_NAME = "智能补货后处理"
TASK_NAME_EN = "smart_replenishment_postprocess"


def _candidate_resource_dirs() -> list[Path]:
    dirs: list[Path] = []
    for key in (
        "SMART_REPLENISH_RESOURCE_DIR",
        "DATAWORKS_RESOURCE_DIR",
        "SKYNET_RESOURCE_DIR",
        "SKYNET_PARA_RESOURCE",
    ):
        val = os.environ.get(key)
        if val:
            dirs.append(Path(val))
    here = Path(__file__).resolve().parent
    dirs.extend(
        [
            here,
            here.parent,
            Path.cwd(),
            Path("/home/admin/work"),
            Path("/home/admin/scheduler"),
        ]
    )
    seen: set[str] = set()
    out: list[Path] = []
    for d in dirs:
        key = str(d)
        if key in seen:
            continue
        seen.add(key)
        if d.exists():
            out.append(d)
    return out


def bootstrap_package() -> Path | None:
    """解压 zip 或依赖 --py-files 已注入 PYTHONPATH。"""
    for base in _candidate_resource_dirs():
        zip_path = base / RESOURCE_ZIP_NAME
        if not zip_path.is_file():
            continue
        extract_root = base / "_smart_replenishment_postprocess_pkg"
        marker = extract_root / "main.py"
        if not marker.is_file():
            extract_root.mkdir(parents=True, exist_ok=True)
            with zipfile.ZipFile(zip_path) as zf:
                zf.extractall(extract_root)
        pkg_dir = str(extract_root)
        if pkg_dir not in sys.path:
            sys.path.insert(0, pkg_dir)
        print(f"[BOOT] loaded zip={zip_path} -> {extract_root}")
        return extract_root
    return None


def main() -> None:
    bootstrap_package()
    try:
        import main as pipeline_main  # noqa: WPS433
    except ImportError as exc:
        print(
            f"[ERROR] cannot import main from {RESOURCE_ZIP_NAME}. "
            f"Use --py-files {RESOURCE_ZIP_NAME} or place zip beside run_dataworks.py. "
            f"detail={exc}",
            file=sys.stderr,
        )
        raise SystemExit(1) from exc

    print(f"[BOOT] task={TASK_NAME} ({TASK_NAME_EN}) entry=run_dataworks.py")
    pipeline_main.main()
 



if __name__ == "__main__":
    main()
