
---- 看下预定到店的等位时长情况
DROP table if EXISTS hzy_table_touf_ana_1211;
CREATE table if not EXISTS hzy_table_touf_ana_1211 as
with pjsc AS (SELECT store_code,store_name,
    CASE   WHEN bill.is_area_room = 1 THEN '包间'
              WHEN bill.person_cou <= 4 THEN '2~4人桌'
              WHEN bill.person_cou <= 6 THEN '6人桌'
              WHEN bill.person_cou <= 8 THEN '8人桌'
              WHEN bill.person_cou > 8 THEN '8人以上桌'
      END AS zx
      ,CAST(ROUND(AVG((UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time) ) / 3600),0) AS BIGINT ) AS sc
FROM edw_prd.dwd_trd_pos_bill_di AS bill
WHERE bill.ds >= '${bizdate_30}'
  AND bill.pay_status = 2  
  AND bill.sales_mode = 1
  AND bill.person_cou > 0
  --AND store_name = '天津六店'
GROUP BY store_code,store_name,
    CASE   WHEN bill.is_area_room = 1 THEN '包间'
              WHEN bill.person_cou <= 4 THEN '2~4人桌'
              WHEN bill.person_cou <= 6 THEN '6人桌'
              WHEN bill.person_cou <= 8 THEN '8人桌'
              WHEN bill.person_cou > 8 THEN '8人以上桌'
      END), 
yydd AS (
SELECT 
    a.customer_key as mbr_id
      ,st.store_code
      ,st.store_name
      ,dinning_number --AS "用餐人数"
      ,bill.table_no
      ,HOUR(bill_time) as hour
    --   ,REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') AS dinning_time--AS "用餐时间(预定到店时间)"
    --   ,NVL(REPLACE(REPLACE(SUBSTR(bill.open_time,1,13),'-',''),' ',''),REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','')) AS open_time--AS "开台时间"
    --   ,NVL(REPLACE(REPLACE(SUBSTR(bill_time,1,13),'-',''),' ',''),TO_CHAR(DATEADD(TO_DATE(REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ',''),'yyyymmddhh'),sc,'hh'),'yyyymmddhh')) AS bill_time--AS "结账时间"
      ，(unix_timestamp(bill.bill_time) - unix_timestamp(bill.open_time)) AS time_diff_seconds
      ,CASE   WHEN position = '1' THEN '包间'
              WHEN dinning_number <= 4 THEN '2~4人桌'
              WHEN dinning_number <= 6 THEN '6人桌'
              WHEN dinning_number <= 8 THEN '8人桌'
              WHEN dinning_number > 8 THEN '8人以上桌'
      END AS zx--"桌型"
      ,1 AS ydl--"预定量"
      ,IF(status IN ('20','25'),1,0) AS ydddl--"预定到店数量"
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
LEFT JOIN edw_prd.dwd_trd_pos_bill_di AS bill
  ON bill.store_code = st.store_code 
  AND bill.ds = '${bizdate}'
  AND bill.pay_status = 2  
  AND bill.sales_mode = 1
  AND bill.person_cou > 0
  AND a.customer_key = bill.mbr_id
  AND REPLACE(REPLACE(SUBSTR(bill.open_time,1,13),'-',''),' ','') >= TO_CHAR(DATEADD(TO_DATE(REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ',''),'yyyymmddhh'),-1,'hh'),'yyyymmddhh')
  AND REPLACE(REPLACE(SUBSTR(bill.open_time,1,13),'-',''),' ','') <= TO_CHAR(DATEADD(TO_DATE(REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ',''),'yyyymmddhh'),1,'hh'),'yyyymmddhh')
  AND REPLACE(SUBSTR(bill.open_time,1,10),'-','') >= '${bizdate}'
  AND REPLACE(SUBSTR(bill.bill_time,1,10),'-','') <= '${today}'
LEFT JOIN pjsc
  ON st.store_code = pjsc.store_code
 AND CASE   WHEN position = '1' THEN '包间'
              WHEN dinning_number <= 4 THEN '2~4人桌'
              WHEN dinning_number <= 6 THEN '6人桌'
              WHEN dinning_number <= 8 THEN '8人桌'
              WHEN dinning_number > 8 THEN '8人以上桌'
      END = pjsc.zx
WHERE a.ds = '${bizdate}'
  AND status <> '7' --剃掉无效数据
  AND order_type = '1'
  --AND st.store_name = '天津六店'
  AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') >= CAST('${bizdate}' || '08' AS INT)
  AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') < CAST('${today}' || '08' AS INT)
  and bill.mbr_id is not NULL 
),
yydd1 as (
    select bill.mbr_id,bill.store_name,bill.store_code,hour(bill_time) as hour,(unix_timestamp(bill_time) - unix_timestamp(open_time)) AS time_diff_seconds,person_cou,
    CASE   WHEN bill.is_area_room = 1 THEN '包间'
              WHEN bill.person_cou <= 4 THEN '2~4人桌'
              WHEN bill.person_cou <= 6 THEN '6人桌'
              WHEN bill.person_cou <= 8 THEN '8人桌'
              WHEN bill.person_cou > 8 THEN '8人以上桌'
      END as zx,
      bill.table_no,
      bill_time,
      open_time,
      if(yd.mbr_id is not null,1,0) as 是否线上顾客
    from 
    edw_prd.dwd_trd_pos_bill_di AS bill
    left JOIN yydd yd on bill.mbr_id = yd.mbr_id AND bill.store_code = yd.store_code
  where  bill.ds = '${bizdate}'
        AND bill.pay_status = 2  
        AND bill.sales_mode = 1
        AND bill.person_cou > 0
)
-- yydd2 as (
--     select  mbr_id,
--             store_name,
--             store_code,
--             hour,
--             time_diff_seconds,
--             person_cou,
--             zx,
--             table_no,
--             bill_time,
--             open_time,
--             是否线上顾客,
--             max(clear_time) as nearby_time,
--             (unix_timestamp(open_time) - unix_timestamp(max(clear_time))) as gap_time
--              from yydd1  
--             WHERE clear_time IS NOT NULL GROUP BY             
--             mbr_id,
--             store_name,
--             store_code,
--             hour,
--             time_diff_seconds,
--             person_cou,
--             zx,
--             table_no,
--             bill_time,
--             open_time,
--             是否线上顾客
-- )
select * from yydd1;


--- 
SELECT  mbr_id
        ,store_name
        ,store_code
        ,hour
        ,time_diff_seconds
        ,person_cou
        ,zx
        ,table_no
        ,bill_time
        ,open_time
        ,是否线上顾客
FROM    hzy_table_touf_ana_1211
WHERE   store_name = '北京八十九店' GROUP BY mbr_id
        ,store_name
        ,store_code
        ,hour
        ,time_diff_seconds
        ,person_cou
        ,zx
        ,table_no
        ,bill_time
        ,open_time
        ,是否线上顾客
;