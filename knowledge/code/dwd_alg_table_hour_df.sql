--odps sql 
--********************************************************************--
--创建时间:2026-03-25 15:13:31
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH jq AS (
            SELECT replace(substr(use_date,1,10),'-','') AS adb_time
            FROM alg_prd.ads_alg_ieos_marketing_calendar_df
            WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
            AND ((date_attribute = '1'
                    AND rest_day_status = '2')
                OR NVL(REPLACE(festival_holiday,'\N',''),'') <> ''
            )
            ) 
insert overwrite table argo_2.dwd_alg_table_hour_df PARTITION (ds = '${bizdate}')
SELECT
    t.store_code,
    st.pos_store_id AS shop_id,
    t.store_name,
    t.ds AS adb_time,
    CONCAT(
        LPAD(CAST(hour_num AS STRING), 2, '0'),
        '~',
        LPAD(CAST(hour_num + 1 AS STRING), 2, '0')
    ) AS open_time,
    table_cnt,
    day_table_cnt,
    CASE 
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
FROM
(
    SELECT
        store_code,
        store_name,
        ds,
        HOUR(open_time) AS hour_num,
        SUM(NVL(busi_table_cou,0)) AS table_cnt,
        SUM(SUM(NVL(busi_table_cou,0))) OVER (
            PARTITION BY store_code, store_name, ds
        ) AS day_table_cnt
    FROM edw_prd.dwd_trd_pos_bill_di
    WHERE open_time IS NOT NULL
      AND ds = '${bizdate}'
      AND pay_status = 2
      --AND store_name = '北京四十五店'
    GROUP BY
        store_code,
        store_name,
        ds,
        HOUR(open_time)
) t
LEFT JOIN cmdm.dim_pub_store_basic  AS st  
  ON t.store_code = st.store_code
  AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
;