# -*- coding: utf-8 -*-
import os
import sys
import traceback
from pyspark.sql import SparkSession


def elog(msg):
    print(msg, file=sys.stderr, flush=True)


elog("===== RUN_STRATEGY_SCRIPT_STARTED =====")
elog("cwd: {}".format(os.getcwd()))
elog("python executable: {}".format(sys.executable))
elog("python version: {}".format(sys.version))
elog("base files: {}".format(os.listdir(os.getcwd())))

import datetime

spark = None


def _parse_tokens(tokens):
    kv_args = {}
    positional_args = []
    for arg in tokens:
        if "=" in arg:
            key, value = arg.split("=", 1)
            kv_args[key.strip()] = value.strip()
        elif not arg.startswith("-"):
            positional_args.append(arg)
    return kv_args, positional_args


def parse_args():
    """
    读取调度参数。
    DataWorks Spark 通过 sys.argv 传参，或通过 DataWorks 全局变量 ${bizdate} 等注入。
    """
    args = sys.argv[1:]
    elog("raw argv: {}".format(sys.argv))
    elog("SKYNET_PARAVALUE: {}".format(os.environ.get("SKYNET_PARAVALUE", "")))

    kv_args, positional_args = _parse_tokens(args)

    if "ds" not in kv_args or "hh" not in kv_args:
        skynet_paravalue = os.environ.get("SKYNET_PARAVALUE", "")
        env_kv_args, env_positional_args = _parse_tokens(skynet_paravalue.split())
        kv_args.update({k: v for k, v in env_kv_args.items() if k not in kv_args})
        positional_args.extend(env_positional_args)

    ds = kv_args.get("ds")
    hh = kv_args.get("hh")

    if ds is None and positional_args:
        ds = positional_args[0]
    if hh is None and len(positional_args) >= 2:
        hh = positional_args[1]

    if ds is None:
        ds = os.environ.get("SKYNET_BIZDATE")

    if ds is None or hh is None:
        raise ValueError(
            "Missing required args ds/hh. sys.argv={}, SKYNET_PARAVALUE={}".format(
                sys.argv, os.environ.get("SKYNET_PARAVALUE", "")
            )
        )

    hh = str(hh).zfill(2)
    elog("parsed args: ds={}, hh={}".format(ds, hh))
    return ds, hh


try:
    base_dir = os.getcwd()
    strategy_zip = os.path.join(base_dir, "strategy_new.zip")
    if os.path.exists(strategy_zip):
        sys.path.insert(0, strategy_zip)
        elog("add strategy zip to sys.path: {}".format(strategy_zip))

    candidate_paths = [
        base_dir,
    ]

    for path in candidate_paths:
        elog("check path: {}, exists: {}".format(path, os.path.exists(path)))
        if os.path.exists(path):
            sys.path.insert(0, path)
            elog("files in {}: {}".format(path, os.listdir(path)))

    elog("sys.path: {}".format(sys.path))

    elog("===== BEFORE IMPORT run_spark =====")
    from strategy_new.entry.run_spark import main
    elog("===== IMPORT run_spark OK =====")

    ds, hh = parse_args()

    spark = (
        SparkSession.builder
        .appName("replenishment")
        .config("spark.sql.adaptive.enabled", "true")
        .getOrCreate()
    )
    if os.path.exists(strategy_zip):
        spark.sparkContext.addPyFile(strategy_zip)
        elog("add strategy zip to SparkContext pyFiles: {}".format(strategy_zip))

    elog("===== SPARK CREATED =====")
    elog("Spark version: {}".format(spark.version))

    main(spark,ds,hh)

    elog("===== MAIN FINISHED =====")

except BaseException:
    elog("===== RUN_STRATEGY_SCRIPT_FAILED =====")
    traceback.print_exc(file=sys.stderr)
    raise

finally:
    if spark is not None:
        spark.stop()
        elog("===== SPARK STOPPED =====")
