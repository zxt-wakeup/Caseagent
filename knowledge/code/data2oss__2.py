# -*- coding: utf-8 -*-
"""
数据写入OSS工具
"""

import sys

from datetime import datetime
from dateutil.relativedelta import relativedelta
from pyspark.sql import SparkSession, Window, functions as F

if len(sys.argv) == 1:
    model_date = datetime.today().date()
else:
    model_date = datetime.strptime(sys.argv[1], "%Y-%m-%d").date()

spark = SparkSession.builder\
    .appName("data2oss")\
    .getOrCreate()
sc = spark.sparkContext
conf = sc._jsc.hadoopConfiguration()
conf.set("fs.oss.accessKeyId", "LTAI5tHR2kA15sReE43dyBzd")
conf.set("fs.oss.accessKeySecret", "ivet83K57dGWyulGw2bbmtXb7HdGFB")
conf.set("fs.oss.endpoint", "oss-cn-beijing-internal.aliyuncs.com")

# Config section
root_path = "oss://hdl-prod-algo.oss-cn-beijing-internal.aliyuncs.com/"
out_path = "oss://hdl-prod-algo.oss-cn-beijing-internal.aliyuncs.com/"


if __name__ == "__main__":
    print("Start to write data to OSS")
    # print(sys.version)
    df = spark.sql(f"""WITH detail AS
 (SELECT DISTINCT a.customer_key AS mbr_id,
                  a.contact_name AS mbr_name,
                  TO_DATE(a.gmt_create) AS order_date,
                  a.store_id,
                  a.store_name,
                  a.order_id,
                  a.contact_phone
    FROM udi.ods_tydc_order_maininfo_di a
   WHERE a.ds >= '20250107'
     AND TO_DATE(a.gmt_create) = a.ds
     AND a.order_type IN ('1', '3')
     AND TRIM(a.market_type) <> '0'
     AND a.store_name IS NOT NULL
     AND a.store_name <> ''
     AND a.contact_phone RLIKE '^1((6[2,5,7])|(7[0,1])|(92))\\d*'
     AND a.order_id LIKE 'S%'),
store_num AS
 (SELECT t.mbr_id, t.order_date, COUNT(DISTINCT t.store_id) AS store_num
    FROM detail t
   GROUP BY t.mbr_id, t.order_date
  HAVING COUNT(DISTINCT t.store_id) > 1),
order_num AS
 (SELECT t.mbr_id,
         t.order_date,
         t.store_id,
         COUNT(DISTINCT t.order_id) AS order_num
    FROM detail t
   GROUP BY t.mbr_id, t.order_date, t.store_id
  HAVING COUNT(DISTINCT t.order_id) > 1),
name_num AS
 (SELECT t.mbr_id, t.order_date, COUNT(DISTINCT t.mbr_name) AS name_num
    FROM detail t
   GROUP BY t.mbr_id, t.order_date
  HAVING COUNT(DISTINCT t.mbr_name) > 1)

SELECT a.*,
       b.name_num,
       c.store_num,
       d.order_num
  FROM detail a
 INNER JOIN name_num b
    ON b.mbr_id = a.mbr_id
   AND b.order_date = a.order_date
  LEFT JOIN store_num c
    ON c.mbr_id = a.mbr_id
   AND c.order_date = a.order_date
  LEFT JOIN order_num d
    ON d.mbr_id = a.mbr_id
   AND d.order_date = a.order_date
   AND d.store_id = a.store_id
 INNER JOIN cmdm.dim_mbr_basic e
    ON e.ds = '20250107'
   AND e.mbr_id = a.mbr_id
 WHERE c.store_num IS NOT NULL
    OR d.order_num IS NOT NULL
 ORDER BY a.order_date, a.mbr_id""")
    df.show()
    df.repartition(1).write.csv(f"{root_path}houmh/data_out", mode="overwrite", header=True)

spark.stop()
