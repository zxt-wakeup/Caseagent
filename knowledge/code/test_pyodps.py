import time

from datetime import datetime
from dateutil.relativedelta import relativedelta
from odps import options
from oss2 import ObjectIterator, Auth, Bucket, Session

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

auth = Auth(access_key_id="LTAI5tHR2kA15sReE43dyBzd",
            access_key_secret="ivet83K57dGWyulGw2bbmtXb7HdGFB")
session = Session()
bucket = Bucket(auth,
                "https://oss-cn-beijing-internal.aliyuncs.com",
                "hdl-prod-algo",
                session=session)


# 设置时间区间
start_date_str = args["start_date"]
end_date_str = args["end_date"]

data_start_date = datetime.strptime(start_date_str, "%Y%m%d") + relativedelta(days=-2)
data_end_date = datetime.strptime(end_date_str, "%Y%m%d") + relativedelta(days=2)


def write2oss(df, file_path, file_name="out.csv"):
    exist = bucket.object_exists(file_path)

    if exist:
        print(f"{file_path}已存在，应删除！")

        for obj in ObjectIterator(bucket, prefix=file_path):
            print(obj.key)
            bucket.delete_object(obj.key)
        
        print("删除完成！")
    else:
        print(f"{file_path}不存在")
    
    bucket.put_object(f"{file_path}/{file_name}", df.to_csv(index=False).encode())


if __name__ == "__main__":
    sql = f"""WITH details AS
 (SELECT a.store_code,
         a.ds,
         b.weekday,
         b.day_type,
         b.is_weekend,
         b.is_holiday,
         b.is_working_day,
         b.holiday_tag,
         d.city_id,
         a.real_qty AS table_num,
         DATEDIFF(TO_DATE(a.ds, 'yyyymmdd'),
                  TO_DATE('20240209', 'yyyymmdd'),
                  'dd') AS day_flag
    FROM (SELECT a.store_code,
                 a.ds,
                 SUM(a.forecast_qty) AS forecast_qty,
                 SUM(a.real_qty) AS real_qty
            FROM alg_prd.ads_forecast_table_evaluation_di a
           WHERE a.ds >= '20240115'
             AND a.ds <= '20240224'
             AND a.model = 'final'
           GROUP BY a.store_code, a.ds) a
    LEFT JOIN (SELECT a.date_key AS ds,
                     a.month_of_year AS month,
                     a.day_of_week AS weekday,
                     CASE
                       WHEN a.is_holiday = 1 THEN
                        8
                       WHEN a.holiday_tag = '节前一天' OR
                            a.other_holiday_tag = '节前一天' THEN
                        5
                       WHEN a.is_weekend = 1 AND a.is_working_day = 1 THEN
                        0
                       WHEN a.is_weekend = 1 AND a.is_working_day = 0 THEN
                        a.day_of_week
                       WHEN a.is_weekend = 0 AND a.day_of_week = 5 THEN
                        a.day_of_week
                       ELSE
                        0
                     END AS day_type,
                     a.is_weekend,
                     a.is_holiday,
                     a.is_working_day,
                     a.holiday_tag
                FROM alg_prd.dim_date a
               WHERE a.date_key >= '20240101') b
      ON b.ds = a.ds
    LEFT JOIN cmdm.dim_pub_store_basic_lite c
      ON c.ds = TO_CHAR(DATE_SUB(GETDATE(), 1), 'yyyymmdd')
     AND c.store_code = a.store_code
    LEFT JOIN udi.ods_supply_td_shop_df d
      ON d.ds = MAX_PT('udi.ods_supply_td_shop_df')
     AND d.store_name = c.store_name),
base AS
 (SELECT a.store_code,
         a.ds,
         a.table_num,
         ROW_NUMBER() OVER(PARTITION BY a.store_code ORDER BY a.table_num) AS rn1,
         ROW_NUMBER() OVER(PARTITION BY a.store_code ORDER BY a.table_num DESC) AS rn2
    FROM details a
   WHERE a.ds >= '20240115'
     AND a.ds <= '20240128'),
low_base AS
 (SELECT a.store_code, AVG(a.table_num) AS low_num
    FROM base a
   WHERE a.rn1 <= 8
   GROUP BY a.store_code),
high_base AS
 (SELECT a.store_code, AVG(a.table_num) AS high_num
    FROM base a
   WHERE a.rn2 <= 6
   GROUP BY a.store_code)

SELECT a.store_code,
       a.ds,
       a.weekday,
       a.day_type,
       a.is_weekend,
       a.is_holiday,
       a.is_working_day,
       a.holiday_tag,
       a.city_id,
       a.table_num,
       a.day_flag,
       b.low_num,
       c.high_num
  FROM details a
  LEFT JOIN low_base b
    ON b.store_code = a.store_code
  LEFT JOIN high_base c
    ON c.store_code = a.store_code
 WHERE a.ds >= '20240202'
   AND a.ds <= '20240224'
   AND a.table_num > 0"""
    
    t0 = time.time()

    with o.execute_sql(sql).open_reader() as reader:
        df = reader.to_pandas()
    
    t1 = time.time()
    print(f"Execution time: {t1 - t0:.5f} seconds")

    write2oss(df, "houmh/data_out")
    t2 = time.time()
    print(f"Execution time: {t2 - t1:.5f} seconds")
