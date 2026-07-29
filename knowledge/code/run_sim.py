# -*- coding: utf-8 -*-
"""DataWorks PySpark simulation entry point.

This script runs in DataWorks and invokes Sim.jobs.run_simulation_spark.main
with the date parameters (ds, hh) passed from DataWorks.

Expected parameters:
  - ds: date in YYYYMMDD format (e.g., 20260601)
  - hh: hour in HH format (e.g., 00)

Can also accept optional parameters:
  - run_id: override the run_id from config
  - config: path to simulation config YAML (default: Sim/config/simulation_config.yaml)
"""

import os
import sys
import traceback
from pyspark.sql import SparkSession


def elog(msg):
    """Log to stderr (DataWorks stderr capture)."""
    print(msg, file=sys.stderr, flush=True)


elog("===== RUN_SIM_STARTED =====")
elog("cwd: {}".format(os.getcwd()))
elog("python executable: {}".format(sys.executable))
elog("python version: {}".format(sys.version))
elog("base files: {}".format(os.listdir(os.getcwd())))


def _parse_tokens(tokens):
    """Parse tokens into key=value and positional args.

    Supports both `key=value` and `--key value` forms.
    """
    kv_args = {}
    positional_args = []
    i = 0
    while i < len(tokens):
        arg = tokens[i]
        if "=" in arg and not arg.startswith("-"):
            key, value = arg.split("=", 1)
            kv_args[key.strip()] = value.strip()
        elif arg.startswith("--"):
            key = arg.lstrip("-")
            value = None
            if i + 1 < len(tokens) and not tokens[i + 1].startswith("-"):
                value = tokens[i + 1]
                i += 1
            kv_args[key.strip()] = value
        elif arg.startswith("-"):
            # skip single-dash flags or unknown options
            pass
        else:
            positional_args.append(arg)
        i += 1
    return kv_args, positional_args


def parse_args():
    """Parse ds, hh, and end_ds from DataWorks parameters.
    
    DataWorks can pass args via:
      - sys.argv directly
      - SKYNET_PARAVALUE environment variable
      - SKYNET_BIZDATE environment variable
    """
    args = sys.argv[1:]
    elog("raw argv: {}".format(sys.argv))
    elog("SKYNET_PARAVALUE: {}".format(os.environ.get("SKYNET_PARAVALUE", "")))

    kv_args, positional_args = _parse_tokens(args)

    # Check environment variable if not in command args
    if "ds" not in kv_args or "hh" not in kv_args:
        skynet_paravalue = os.environ.get("SKYNET_PARAVALUE", "")
        env_kv_args, env_positional_args = _parse_tokens(skynet_paravalue.split())
        kv_args.update({k: v for k, v in env_kv_args.items() if k not in kv_args})
        positional_args.extend(env_positional_args)

    ds = kv_args.get("ds")
    hh = kv_args.get("hh")
    end_ds = kv_args.get("end_ds")
    run_id = kv_args.get("run_id")
    config = kv_args.get("config")

    # Fallback to positional args
    if ds is None and positional_args:
        ds = positional_args[0]
    if hh is None and len(positional_args) >= 2:
        hh = positional_args[1]
    if end_ds is None and len(positional_args) >= 3:
        end_ds = positional_args[2]

    # Fallback to SKYNET_BIZDATE env var
    if ds is None:
        ds = os.environ.get("SKYNET_BIZDATE")

    if ds is None or hh is None:
        raise ValueError(
            "Missing required args ds/hh. sys.argv={}, SKYNET_PARAVALUE={}".format(
                sys.argv, os.environ.get("SKYNET_PARAVALUE", "")
            )
        )

    hh = str(hh).zfill(2)
    elog("parsed args: ds={}, hh={}, end_ds={}, run_id={}, config={}".format(ds, hh, end_ds, run_id, config))
    return ds, hh, end_ds, run_id, config


spark = None

try:
    base_dir = os.getcwd()
    sim_zip = os.path.join(base_dir, "Sim.zip")
    
    # Add Sim.zip to sys.path for imports
    if os.path.exists(sim_zip):
        sys.path.insert(0, sim_zip)
        elog("add Sim zip to sys.path: {}".format(sim_zip))

    # Add base directory to sys.path
    sys.path.insert(0, base_dir)
    elog("files in {}: {}".format(base_dir, os.listdir(base_dir)))
    elog("sys.path: {}".format(sys.path[:3]))

    elog("===== BEFORE IMPORT =====")
    from Sim.jobs.run_simulation_spark import main
    elog("===== IMPORT OK =====")

    ds, hh, end_ds, run_id, config_path = parse_args()

    # Build Spark session
    elog("===== BUILDING SPARK SESSION =====")
    # spark = (
    #     SparkSession.builder
    #     .appName("replenishment_simulation")
    #     .config("spark.sql.adaptive.enabled", "true")
    #     .getOrCreate()
    # )
    spark = (
        SparkSession.builder
        .appName("replenishment_simulation")
        # ODPS V2 Catalog
        .config("spark.sql.defaultCatalog", "odps")
        .config("spark.sql.catalog.odps", "org.apache.spark.sql.execution.datasources.v2.odps.OdpsTableCatalog")
        .config("spark.sql.extensions", "org.apache.spark.sql.execution.datasources.v2.odps.extension.OdpsExtensions")
        # AQE
        .config("spark.sql.adaptive.enabled", "true")
        .config("spark.sql.adaptive.skewJoin.enabled", "true")
        # 分区覆盖
        .config("spark.sql.sources.partitionOverwriteMode", "dynamic")
        .config("odps.exec.dynamic.partition.mode", "nonstrict")
        # crossJoin
        .config("spark.sql.crossJoin.enabled", "true")
        # Broadcast
        .config("spark.sql.autoBroadcastJoinThreshold", str(64 * 1024 * 1024))
        # 磁盘（按需调大，上限 100GB）
        .config("spark.hadoop.odps.cupid.disk.driver.device_size", "100g")
        .getOrCreate()
    )

    # Add Sim.zip to Spark context for executors
    if os.path.exists(sim_zip):
        spark.sparkContext.addPyFile(sim_zip)
        elog("add Sim zip to SparkContext pyFiles: {}".format(sim_zip))

    elog("===== SPARK CREATED =====")
    elog("Spark version: {}".format(spark.version))

    # Run simulation
    main(
        spark,
        start_ds=ds,
        start_hh=hh,
        end_ds=end_ds,
        config_path=config_path,
        run_id=run_id,
    )

    elog("===== SIMULATION FINISHED =====")

except BaseException as e:
    elog("===== RUN_SIM_FAILED =====")
    traceback.print_exc(file=sys.stderr)
    raise

finally:
    if spark is not None:
        spark.stop()
        elog("===== SPARK STOPPED =====")
