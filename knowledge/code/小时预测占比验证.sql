--odps sql 
--********************************************************************--
--创建时间:2026-05-26 15:47:05
--创建者:王晓阳-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SELECT
    COUNT(*) AS bad_group_cnt
FROM (
    SELECT
        store_code,
        target_date,
        dish_unicode,
        SUM(hour_sale_ratio) AS ratio_sum
    FROM uat.dish_forecast_hour_0428
    GROUP BY store_code, target_date, dish_unicode
) t
WHERE ABS(ratio_sum - 1) > 0.000001;

WITH t AS (
    SELECT
        store_code,
        target_date,
        dish_unicode,
        COUNT(DISTINCT hh) AS hour_cnt,
        SUM(hour_sale_ratio) AS ratio_sum,
        SUM(hour_sale_cnt) AS hour_sale_sum,
        MAX(day_sale_cnt) AS day_sale_cnt
    FROM uat.dish_forecast_hour_0428
    GROUP BY
        store_code,
        target_date,
        dish_unicode
)
SELECT
    COUNT(*) AS group_cnt,
    SUM(CASE WHEN ABS(ratio_sum - 1) <= 0.000001 THEN 1 ELSE 0 END) AS ratio_ok_cnt,
    SUM(CASE WHEN ABS(ratio_sum - 1) > 0.000001 THEN 1 ELSE 0 END) AS ratio_bad_cnt,
    MIN(ratio_sum) AS min_ratio_sum,
    MAX(ratio_sum) AS max_ratio_sum,
    AVG(ratio_sum) AS avg_ratio_sum,
    SUM(CASE WHEN hour_cnt = 24 THEN 1 ELSE 0 END) AS full_24h_cnt,
    SUM(CASE WHEN hour_cnt < 24 THEN 1 ELSE 0 END) AS less_24h_cnt
FROM t;


SELECT  * 
from uat.dish_forecast_hour_0428