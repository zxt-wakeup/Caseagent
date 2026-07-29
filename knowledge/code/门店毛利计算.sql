--odps sql 
--********************************************************************--
--创建时间:2026-04-09 19:40:03
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT
  year,
  month,
  adbtime,
  a.store_name,
  in_come,
  cost,
  gross_profit,
  city,
  opentime,
  open_status,
  b.take_date,
  area
 FROM argo_2_dev.src_feishu_argo_gross_profit_df a 
 left join (
    select
        store_name,
        substr(take_date, 1, 10) as take_date
    from argo_2.src_feishu_argo_mid_store_df
    where ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
 ) b
 on a.store_name = b.store_name
 WHERE ds = '20260409' 
 and city = ' 北京 '
 and month = ' 3月 '
' 北京八十八店 '

;






WITH tmp_a AS (
    SELECT
        year,
        month,
        adbtime,
        store_name,
        in_come,
        cost,
        gross_profit,
        city,
        opentime,
        open_status,
        area,
        ds,
        REPLACE(store_name, ' ', '') AS store_name_clean,
        REPLACE(city, ' ', '') AS city_clean,
        REPLACE(month, ' ', '') AS month_clean,
        CAST(REGEXP_REPLACE(REPLACE(month, ' ', ''), '月', '') AS BIGINT) AS month_num,
        CAST(REGEXP_REPLACE(REPLACE(year, ' ', ''), '年', '') AS BIGINT) AS year_num
    FROM argo_2_dev.src_feishu_argo_gross_profit_df
),
tmp_b AS (
    SELECT
        REPLACE(store_name, ' ', '') AS store_name_clean,
        CASE
            WHEN take_date IS NULL OR take_date = '\N' THEN NULL
            WHEN LENGTH(take_date) = 8 THEN
                CONCAT(SUBSTR(take_date, 1, 4), '-', SUBSTR(take_date, 5, 2), '-', SUBSTR(take_date, 7, 2))
            ELSE SUBSTR(take_date, 1, 10)
        END AS take_date
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
)
,result as (
SELECT
    a.year,
    a.month,
    a.adbtime,
    a.store_name,
    a.in_come,
    a.cost,
    a.gross_profit,
    a.city,
    a.opentime,
    a.open_status,
    b.take_date,
    a.area,
    CASE
        WHEN b.take_date IS NULL THEN 2

        -- 接管日期在当月前
        WHEN SUBSTR(b.take_date, 1, 7) <
             CONCAT(CAST(a.year_num AS STRING), '-', LPAD(CAST(a.month_num AS STRING), 2, '0')) THEN 1

        -- 接管日期在当月，且 10号前（含10号）
        WHEN SUBSTR(b.take_date, 1, 7) =
             CONCAT(CAST(a.year_num AS STRING), '-', LPAD(CAST(a.month_num AS STRING), 2, '0'))
             AND CAST(SUBSTR(b.take_date, 9, 2) AS BIGINT) <= 30 THEN 1

        ELSE 2
    END AS flag
FROM tmp_a a
LEFT JOIN tmp_b b
    ON a.store_name_clean = b.store_name_clean
WHERE a.ds = '20260409'
  AND a.city_clean IN ('深圳','北京')
) 
select month,flag,count(1) from result
group by month,flag
;


select month,flag , (in_come-cost) /in_come as gross_profit from (
select month,flag,sum(in_come) as in_come, sum(cost) as cost 
from result
GROUP BY month,flag
)

;
  --AND a.month_clean = '3月';