--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2024-09-25 15:23:19
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-------平均投放量
WITH t_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),1,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),2,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),3,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),4,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),5,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),6,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),7,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),8,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),9,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),10,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),11,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),12,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),13,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),14,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),15,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),16,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),17,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),18,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),19,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),20,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),21,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),22,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),23,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),24,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),25,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),26,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),27,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),28,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),29,'dd'),'yyyymmdd') AS forecast_date UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),30,'dd'),'yyyymmdd') AS forecast_date
    )
,jq AS (SELECT replace(substr(date_time,1,10),'-','') AS adb_time
        FROM cmdm.dim_date_ya
        WHERE (holiday_type NOT IN ('1','9') OR is_working_day = '0' OR other_holiday_type <> '1')
          AND replace(substr(date_time,1,10),'-','') NOT IN ('20231023','20231101')
          )
,fd AS (
        SELECT forecast_date
            ,CASE 
                WHEN forecast_date NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
                THEN 2 --今日工作日明日节假日
                WHEN forecast_date IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                THEN 3 --今日节假日明日工作日
                WHEN forecast_date IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
                THEN 4 --今日节假日明日节假日
                WHEN forecast_date NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(forecast_date,'YYYYMMDD')) = 2
                THEN 11 --今日工作日明日工作日 星期一
                WHEN forecast_date NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(forecast_date,'YYYYMMDD')) = 3
                THEN 12 --今日工作日明日工作日 星期二
                WHEN forecast_date NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(forecast_date,'YYYYMMDD')) = 4
                THEN 13 --今日工作日明日工作日 星期三
                WHEN forecast_date NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(forecast_date,'YYYYMMDD')) = 5
                THEN 14 --今日工作日明日工作日 星期四
            ELSE 11 END AS date_type
        FROM t_date AS a)
,ls_old AS (
    SELECT a.ds
      ,a.store_code
      ,a.time
      ,a.capacity
      ,IF(a.disperse_num<0,0,a.disperse_num) AS disperse_num --散客数
      ,CASE 
                WHEN a.ds NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
                THEN 2 --今日工作日明日节假日
                WHEN a.ds IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                THEN 3 --今日节假日明日工作日
                WHEN a.ds IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
                THEN 4 --今日节假日明日节假日
                WHEN a.ds NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(a.ds,'YYYYMMDD')) = 2
                THEN 11 --今日工作日明日工作日 星期一
                WHEN a.ds NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(a.ds,'YYYYMMDD')) = 3
                THEN 12 --今日工作日明日工作日 星期二
                WHEN a.ds NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(a.ds,'YYYYMMDD')) = 4
                THEN 13 --今日工作日明日工作日 星期三
                WHEN a.ds NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(a.ds,'YYYYMMDD')) = 5
                THEN 14 --今日工作日明日工作日 星期四
            ELSE 11 END AS date_type
FROM alg_prd.dwd_put_in_foundation_di AS a  
WHERE a.ds >= '${bizdate_30}'
  --AND a.store_code = '100644'
)
,ls AS (
    SELECT store_code
      ,time
      ,capacity
      ,date_type
      ,AVG(disperse_num) AS disperse_num
FROM ls_old
GROUP BY store_code
      ,time
      ,capacity
      ,date_type
)
,yd AS (
    SELECT st.store_code 
      ,REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') AS dinning_time--AS "用餐时间(预定到店时间)"
      ,CASE   WHEN position = '1' THEN '包间'
              WHEN dinning_number <= 4 THEN '2~4人桌'
              WHEN dinning_number <= 6 THEN '6人桌'
              WHEN dinning_number <= 8 THEN '8人桌'
              WHEN dinning_number > 8 THEN '8人以上桌'
      END AS zx--"桌型"
      ,COUNT(1) AS reserve_num
FROM udi.ods_tydc_order_maininfo_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 AND a.store_id = st.store_no
LEFT JOIN   (SELECT  order_id
                    ,position
            FROM    udi.src_tydc_order_table_df
            WHERE   ds > '${bizdate_30}'
            GROUP BY order_id
                    ,position
            ) b
ON      a.order_id = b.order_id
WHERE a.ds = '${bizdate}'
  AND status <> '7' --剃掉无效数据
  AND order_type = '1'
  --AND st.store_name = '北京五十九店'
  AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') >= CAST('${today}' || '08' AS INT)
  AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') < CAST('${today_30}' || '08' AS INT)
GROUP BY st.store_code 
      ,REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') --AS "用餐时间(预定到店时间)"
      ,CASE   WHEN position = '1' THEN '包间'
              WHEN dinning_number <= 4 THEN '2~4人桌'
              WHEN dinning_number <= 6 THEN '6人桌'
              WHEN dinning_number <= 8 THEN '8人桌'
              WHEN dinning_number > 8 THEN '8人以上桌'
      END
)
INSERT OVERWRITE TABLE alg_prd.ods_forecast_put_in_foundation_di PARTITION (ds = '${bizdate}')
SELECT fd.forecast_date
      --,fd.date_type
      ,ls.store_code
      ,ls.time
      ,ls.capacity
      ,ls.disperse_num
      ,IF(ls.time<8,TO_CHAR(DATEADD(TO_DATE(fd.forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd')||ls.time,fd.forecast_date||ls.time) AS open_time
      ,NVL(yd.reserve_num,0) AS reserve_num
FROM fd
JOIN ls
  ON fd.date_type = ls.date_type
LEFT JOIN yd
  ON ls.store_code = yd.store_code
 AND IF(ls.time<8,TO_CHAR(DATEADD(TO_DATE(fd.forecast_date,'yyyymmdd'), 1,'dd'),'yyyymmdd')||ls.time,fd.forecast_date||ls.time) = yd.dinning_time
 AND ls.capacity = yd.zx
--WHERE ls.store_code = '100656'
;
