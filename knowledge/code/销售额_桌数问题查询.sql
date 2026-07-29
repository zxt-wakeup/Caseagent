--odps sql 
--********************************************************************--
--创建时间:2022-09-01 09:38:55
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT b.ds,b.store_code, b.time_region
,SUM(b.buss_income_total) AS "原始营业额"
,SUM(b.real_qty) AS "原始桌数"
,SUM(a.buss_income_total) AS "清洗营业额"
,SUM(a.real_qty) AS "清洗桌数"
,SUM(c.forecast_sale) AS "预测桌数"
,SUM(c.real_sale) AS "预测表实际桌数"
FROM alg_prd.ods_forecast_sale_table_basedata_di b
left join alg_prd.ods_forecast_sale_table_basedata_fix_di a 
on a.store_code = b.store_code
AND a.time_region = b.time_region
AND a.ds = b.ds
--AND (A.buss_income_total <> B.buss_income_total or a.real_qty <> b.real_qty)
AND a.cycle='1'
left join alg_prd.ads_forecast_sale_table_calssify_evaluation_di c 
on b.store_code = c.store_code
AND b.time_region = c.time_region
AND b.ds = c.adb_time
AND c.ds > 20220801
AND c.type = 'qty'
WHERE b.ds > 20220801
AND b.store_code = '108445'
GROUP BY b.ds,b.store_code, b.time_region;

--桌数 和 之前的比对
SELECT a.adb_time,a.store_code,a.time_region
,SUM(a.forecast_qty) AS "预测桌数"
,SUM(a.real_qty) AS "预测表实际桌数"
,SUM(a.forecast_qty) - SUM(nvl(a.real_qty,0)) AS "差值"
,SUM(c.forecast_sale) AS "预测桌数"
,SUM(c.real_sale) AS "预测表实际桌数"
,SUM(c.forecast_sale) - SUM(nvl(c.real_sale,0)) AS "差值"
--,SUM(B.real_qty) "清洗实际桌数"
FROM alg_prd.ads_forecast_table_evaluation_di a
-- left join alg_prd.ods_forecast_table_basedata_fix_di b
-- on a.store_code = b.store_code
-- AND a.time_region = if(b.time_region!="22:00-(次)07:59","day","night")
-- AND a.ds = b.ds
left join alg_prd.ads_forecast_sale_table_calssify_evaluation_di c 
on a.store_code = c.store_code
AND a.time_region = c.time_region
AND a.adb_time = c.adb_time
AND c.ds > 20220801
AND c.type = 'qty'
WHERE a.ds > 20220801
AND a.store_code = '108445'
GROUP BY a.adb_time,a.store_code,a.time_region;

SELECT * FROM alg_prd.ods_forecast_table_basedata_fix_di WHERE ds = '20220830';
 


SELECT pred_date,count(1) FROM alg_prd.dws_forecast_dish_result_di WHERE ds = 20220830
group by pred_date





SELECT REPLACE(SUBSTR(date_time,1,10),'-','') AS date_day
 FROM cmdm.dim_date_ya
-------------------------------------------------------------------
(SELECT            store_code
                  ,adb_time
                  ,time_region
                  ,real_qty
                  ,row_number() OVER (PARTITION BY t2,store_code,time_region ORDER BY adb_time ASC) AS ab_day --bizdate当天如果=2即未来7天预测均填0
            FROM (SELECT a.date_day AS adb_time
                        ,ds
                        ,a.store_code
                        ,'day' AS time_region
                        ,NVL(b.real_qty,0) AS real_qty
                        ,rank() over(partition by a.store_code order by a.date_day)
                        ,a.date_day - rank() over(partition by a.store_code order by a.date_day) as t
                        ,date_sub(TO_DATE(a.date_day,'yyyymmdd'),rank() over(partition by a.store_code order by a.date_day)) as t2
                        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,b.store_code
                              FROM cmdm.dim_date_ya a 
                              left join cmdm.dim_pub_store_basic_status b 
                              ON REPLACE(SUBSTR(a.date_time,1,10),'-','') = b.ds
                              AND b.ds <= '${bizdate}'
                              AND b.ds >= '${bizdate_1}'
                              WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '${bizdate}'
                              AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '${bizdate_1}') a
                        LEFT JOIN alg_prd.ods_forecast_sale_table_basedata_di b 
                        ON a.date_day = b.ds 
                          AND a.store_code = b.store_code
                          AND time_region = 'day'
                        WHERE (NVL(b.real_qty,0) < 5 OR b.real_qty = '')
                  UNION ALL
                  SELECT a.date_day AS adb_time
                        ,ds
                        ,a.store_code
                        ,'night' AS time_region
                        ,NVL(b.real_qty,0) AS real_qty
                        ,rank() over(partition by a.store_code order by a.date_day)
                        ,a.date_day - rank() over(partition by a.store_code order by a.date_day) as t
                        ,date_sub(TO_DATE(a.date_day,'yyyymmdd'),rank() over(partition by a.store_code order by a.date_day)) as t2
                        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,b.store_code
                              FROM cmdm.dim_date_ya a 
                              left join cmdm.dim_pub_store_basic_status b 
                              ON REPLACE(SUBSTR(a.date_time,1,10),'-','') = b.ds
                              AND b.ds <= '${bizdate}'
                              AND b.ds >= '${bizdate_1}'
                              WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '${bizdate}'
                              AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '${bizdate_1}') a
                        LEFT JOIN alg_prd.ods_forecast_sale_table_basedata_di b 
                        ON a.date_day = b.ds 
                          AND a.store_code = b.store_code
                          AND time_region = 'night'
                        WHERE (NVL(b.real_qty,0) < 5 OR b.real_qty = '')
                        
                        --AND mhy = 'raw'
                        ))

SELECT *
                       FROM alg_prd.ods_forecast_sale_table_basedata_di b 
                       WHERE store_code = '108445'
                       AND ds <= '${bizdate}'
                       AND ds >= '${bizdate_1}';
                        




SELECT * FROM cmdm.dim_pub_store_basic_status b WHERE ds = '20220903';
SELECT * FROM cmdm.dim_pub_store_basic_status b WHERE ds = '20220904';


SELECT forecast_date,
SUM(forecast_qty),
ds
FROM alg_prd.dws_forecast_dish_calss_result_di
WHERE ds = '20220904'
group by forecast_date,ds;

SELECT forecast_date,
SUM(forecast_qty),
ds
FROM alg_prd.dws_forecast_dish_calss_result_di
WHERE ds = '20220905'
group by forecast_date,ds;

SELECT forecast_date,
SUM(forecast_qty),
ds
FROM alg_prd.dws_forecast_dish_calss_result_di
WHERE ds = '20220906'
group by forecast_date,ds;