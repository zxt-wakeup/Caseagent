--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-09-25 17:25:08
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（菜品点击率历史样本）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--今日工作日明日工作日
--今日工作日明日节假日
--今日节假日明日工作日
--今日节假日明日节假日

WITH jq AS (SELECT replace(substr(date_time,1,10),'-','') AS adb_time
            FROM cmdm.dim_date_ya
            WHERE (holiday_type NOT IN ('1','9') OR is_working_day = '0' OR other_holiday_type <> '1')
          AND replace(substr(date_time,1,10),'-','') NOT IN ('20231023','20231101'))
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_statistics_di PARTITION (ds = '${bizdate}')
SELECT a.store_code
      ,a.dish_unicode
      ,a.sale_quantity
      ,b.real_qty
      ,NVL(a.sale_quantity,0)/NVL(b.real_qty,0) AS ratio
      ,CASE 
        WHEN '${bizdate}' NOT IN (SELECT adb_time FROM jq)
         AND TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
        THEN 1 --今日工作日明日工作日
        WHEN '${bizdate}' NOT IN (SELECT adb_time FROM jq)
         AND TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
        THEN 2 --今日工作日明日节假日
        WHEN '${bizdate}' IN (SELECT adb_time FROM jq)
         AND TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
        THEN 3 --今日节假日明日工作日
        WHEN '${bizdate}' IN (SELECT adb_time FROM jq)
         AND TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
        THEN 4 --今日节假日明日节假日
      ELSE NULL END AS date_type
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di AS a 
JOIN (SELECT store_code 
                 ,SUM(real_qty) AS real_qty  --实际桌数
             FROM alg_prd.ods_forecast_sale_table_basedata_di
             WHERE ds = '${bizdate}'
       GROUP BY store_code
            ) b
  ON a.store_code = b.store_code
WHERE a.ds = '${bizdate}'
;

