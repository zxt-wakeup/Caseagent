SELECT COUNT(1) AS order_count --预定量
      ,SUM(IF(status IN ('20','25'),1,0)) AS is_pay --预定到店数量
FROM udi.ods_tydc_order_maininfo_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 AND a.store_id = st.store_no
WHERE a.ds = MAX_PT('udi.ods_tydc_order_maininfo_di')
  AND status NOT IN ('7') --剃掉无效数据
  AND order_type = '1'
;

SELECT *
FROM cmdm.dim_pub_store_basic 
WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
;

SELECT *
FROM edw_prd.dwd_trd_pos_bill_di AS a
JOIN 
WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic')
  AND 
;

SELECT st.store_code
      ,st.store_name
      ,dinning_number  --用餐人数
      ,dinning_time    --用餐时间(预定到店时间)
      ,customer_key    --会员标识
      ,channel         --渠道
      ,status          --订单状态(是一个变化的过程，除去关闭7的都是有效预定，到店为20和10)
      ,
FROM udi.ods_tydc_order_maininfo_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 AND a.store_id = st.store_no
JOIN edw_prd.dwd_trd_pos_bill_di AS b
  ON b.ds = MAX_PT('edw_prd.dwd_trd_pos_bill_di')
WHERE a.ds = MAX_PT('udi.ods_tydc_order_maininfo_di')
  AND st.store_name = '北京四十五店'
;

SELECT *
FROM udi.ods_tydc_available_quantity_template_df
WHERE ds = MAX_PT('udi.ods_tydc_available_quantity_template_df')
;

---实际桌子数
SELECT store_code
      ,store_name
      ,real_tabs_num
FROM cmdm.dim_pub_store_basic
WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
;

---桌型数据
SELECT store_id AS "门店ID"
      ,capacity AS "最大可做人数"
      ,position AS "是否包间"
FROM udi.ods_tydc_table_shape_df
WHERE ds = MAX_PT('udi.ods_tydc_table_shape_df')
  AND status = 1
  AND total_table IS NOT NULL 
  AND diversion_chair = 0 
;



WITH tb AS (
    SELECT 8 AS time,1 AS tt UNION ALL SELECT 9 AS time,1 AS tt UNION ALL SELECT 10 AS time,1 AS tt UNION ALL SELECT 11 AS time,1 AS tt  UNION ALL 
    SELECT 12 AS time,1 AS tt UNION ALL SELECT 13 AS time,1 AS tt UNION ALL SELECT 14 AS time,1 AS tt UNION ALL SELECT 15 AS time,1 AS tt  UNION ALL
    SELECT 17 AS time,1 AS tt UNION ALL SELECT 18 AS time,1 AS tt UNION ALL SELECT 19 AS time,1 AS tt UNION ALL SELECT 20 AS time,1 AS tt UNION ALL
    SELECT 21 AS time,1 AS tt UNION ALL SELECT 22 AS time,1 AS tt UNION ALL SELECT 23 AS time,1 AS tt UNION ALL SELECT 24 AS time,1 AS tt UNION ALL   
    SELECT 25 AS time,1 AS tt UNION ALL SELECT 26 AS time,1 AS tt UNION ALL SELECT 27 AS time,1 AS tt UNION ALL SELECT 28 AS time,1 AS tt UNION ALL
    SELECT 29 AS time,1 AS tt UNION ALL SELECT 30 AS time,1 AS tt UNION ALL SELECT 31 AS time,1 AS tt UNION ALL SELECT 16 AS time,1 AS tt
)
,st AS (
    SELECT store_code
          ,store_name
          ,real_tabs_num
          ,store_no
          ,1 AS tt
    FROM cmdm.dim_pub_store_basic
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,zz AS (
    SELECT st.store_code
      ,st.store_name
      ,CAST(IF(tb.time>24,tb.time-24,tb.time) AS INT)  AS time
      ,st.real_tabs_num 
      ,CASE WHEN bill.is_area_room = 1 THEN '包间'
            WHEN bill.person_cou <= 2 AND zx.total_table IS NOT NULL THEN '2人桌'
            WHEN bill.person_cou <= 4 THEN '4人桌'
            WHEN bill.person_cou <= 6 THEN '6人桌'
            WHEN bill.person_cou <= 8 THEN '8人桌'
            WHEN bill.person_cou > 8 AND zx.total_table IS NULL THEN '8人桌'
            WHEN bill.person_cou > 8 THEN '8人以上桌'
            END AS tol
      ,zx.total_table
      ,SUM(bill.busi_table_cou) AS busi_table_cou
FROM tb
JOIN st
  ON tb.tt = st.tt
JOIN edw_prd.dwd_trd_pos_bill_di AS bill
  ON bill.store_code = st.store_code 
  AND bill.ds = '${bizdate}'
  AND bill.pay_status = 2  
  AND bill.sales_mode = 1
  AND bill.person_cou > 0
  AND CAST(IF(SUBSTR(bill.open_time,12,2)<=7,SUBSTR(bill.open_time,12,2)+24,SUBSTR(bill.open_time,12,2)) AS INT) <= tb.time
  AND CAST(IF(SUBSTR(bill.bill_time,12,2)<=7,SUBSTR(bill.bill_time,12,2)+24,SUBSTR(bill.bill_time,12,2)) AS INT) >= tb.time
  AND REPLACE(SUBSTR(bill.open_time,1,10),'-','') >= '${bizdate}'
  AND REPLACE(SUBSTR(bill.bill_time,1,10),'-','') <= '${today}'
LEFT JOIN udi.ods_tydc_table_shape_df AS zx
   ON zx.ds = MAX_PT('udi.ods_tydc_table_shape_df')
  AND zx.status = 1
  AND zx.total_table IS NOT NULL 
  AND zx.diversion_chair = 0 
  AND zx.store_id = st.store_no
  AND CASE WHEN bill.is_area_room = 1 THEN '包间'
            WHEN bill.person_cou <= 2 THEN '2人桌'
            WHEN bill.person_cou <= 4 THEN '4人桌'
            WHEN bill.person_cou <= 6 THEN '6人桌'
            WHEN bill.person_cou <= 8 THEN '8人桌'
            WHEN bill.person_cou > 8 THEN '8人以上桌'
            END = CASE WHEN zx.position = 1 THEN '包间'
                       WHEN zx.capacity <= 2 THEN '2人桌'
                       WHEN zx.capacity <= 4 THEN '4人桌'
                       WHEN zx.capacity <= 6 THEN '6人桌'
                       WHEN zx.capacity <= 8 THEN '8人桌'
                       WHEN zx.capacity > 8 THEN '8人以上桌'
                       END
WHERE st.store_name = '北京四十五店'
GROUP BY st.store_code
      ,st.store_name
      ,tb.time
      ,st.real_tabs_num  --总桌子数
      ,CASE WHEN bill.is_area_room = 1 THEN '包间'
            WHEN bill.person_cou <= 2 AND zx.total_table IS NOT NULL THEN '2人桌'
            WHEN bill.person_cou <= 4 THEN '4人桌'
            WHEN bill.person_cou <= 6 THEN '6人桌'
            WHEN bill.person_cou <= 8 THEN '8人桌'
            WHEN bill.person_cou > 8 AND zx.total_table IS NULL THEN '8人桌'
            WHEN bill.person_cou > 8 THEN '8人以上桌'
            END
      ,zx.total_table
)
SELECT store_code AS "门店编码"
      ,store_name AS "门店名称"
      ,time  AS "分时段"
      ,real_tabs_num  AS "总桌子数"
      ,tol AS "桌型"
      ,total_table AS "桌型数量"
      ,busi_table_cou AS "使用桌数"
      --,SUM(busi_table_cou) AS "使用桌数"
FROM zz

;

---桌型数据
SELECT a.store_id AS "门店ID"
      ,a.capacity AS "最大可做人数"
      ,a.position AS "是否包间"
      ,a.total_table
FROM udi.ods_tydc_table_shape_df AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 AND a.store_id = st.store_no
WHERE a.ds = MAX_PT('udi.ods_tydc_table_shape_df')
  AND status = 1
  AND a.total_table IS NOT NULL 
  AND a.diversion_chair = 0 
  AND st.store_name = '北京四十五店'
;

SELECT *
FROM edw_prd.dwd_trd_pos_bill_di AS bill
WHERE  bill.ds = '${bizdate}'
  AND bill.pay_status = 2  
  AND bill.sales_mode = 1
  AND bill.person_cou > 0
  AND store_name = '北京四十五店'
;
-----------------------------
WITH tb AS (
    SELECT 8 AS time,1 AS tt UNION ALL SELECT 9 AS time,1 AS tt UNION ALL SELECT 10 AS time,1 AS tt UNION ALL SELECT 11 AS time,1 AS tt  UNION ALL 
    SELECT 12 AS time,1 AS tt UNION ALL SELECT 13 AS time,1 AS tt UNION ALL SELECT 14 AS time,1 AS tt UNION ALL SELECT 15 AS time,1 AS tt  UNION ALL
    SELECT 17 AS time,1 AS tt UNION ALL SELECT 18 AS time,1 AS tt UNION ALL SELECT 19 AS time,1 AS tt UNION ALL SELECT 20 AS time,1 AS tt UNION ALL
    SELECT 21 AS time,1 AS tt UNION ALL SELECT 22 AS time,1 AS tt UNION ALL SELECT 23 AS time,1 AS tt UNION ALL SELECT 24 AS time,1 AS tt UNION ALL   
    SELECT 25 AS time,1 AS tt UNION ALL SELECT 26 AS time,1 AS tt UNION ALL SELECT 27 AS time,1 AS tt UNION ALL SELECT 28 AS time,1 AS tt UNION ALL
    SELECT 29 AS time,1 AS tt UNION ALL SELECT 30 AS time,1 AS tt UNION ALL SELECT 31 AS time,1 AS tt UNION ALL SELECT 16 AS time,1 AS tt
)
,st AS (
    SELECT store_code
          ,store_name
          ,real_tabs_num
          ,store_no
          ,1 AS tt
    FROM cmdm.dim_pub_store_basic
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,zx AS (
    SELECT store_id
          --,capacity --最大可做人数
          ,total_table
          ,IF(position = 1,'包间',capacity) AS capacity
          ,1 AS tt
    FROM udi.ods_tydc_table_shape_df AS zx
    WHERE zx.ds = MAX_PT('udi.ods_tydc_table_shape_df')
      AND zx.status = 1
      AND zx.total_table IS NOT NULL 
      AND zx.diversion_chair = 0 
)
    SELECT st.store_code
      ,st.store_name
      ,CAST(IF(tb.time>=24,tb.time-24,tb.time) AS INT)  AS time
      ,st.real_tabs_num  --总桌数
      ,CASE WHEN capacity > 8 THEN '8人以上'
            WHEN capacity <= 4 THEN '4人以下'
        ELSE capacity
             END AS capacity --最大可做人数
      ,total_table --桌型桌子数 
      ,SUM(CASE WHEN bill.is_area_room = 1 AND capacity = '包间' THEN bill.busi_table_cou
                WHEN bill.person_cou <= 4 AND capacity <= 4 THEN bill.busi_table_cou 
                WHEN bill.person_cou <= 6 AND bill.person_cou > 4 AND capacity = 6 THEN bill.busi_table_cou 
                WHEN bill.person_cou <= 8 AND bill.person_cou > 6 AND capacity = 8 THEN bill.busi_table_cou 
                WHEN bill.person_cou > 8 AND capacity > 8 THEN bill.busi_table_cou 
      ELSE 0 END) AS busi_table_cou
FROM tb
JOIN st
  ON tb.tt = st.tt
JOIN zx
  ON tb.tt = zx.tt
 AND zx.store_id = st.store_no
LEFT JOIN edw_prd.dwd_trd_pos_bill_di AS bill
  ON bill.store_code = st.store_code 
  AND bill.ds = '${bizdate}'
  AND bill.pay_status = 2  
  AND bill.sales_mode = 1
  AND bill.person_cou > 0
  AND CAST(IF(SUBSTR(bill.open_time,12,2)<=7,SUBSTR(bill.open_time,12,2)+24,SUBSTR(bill.open_time,12,2)) AS INT) <= tb.time
  AND CAST(IF(SUBSTR(bill.bill_time,12,2)<=7,SUBSTR(bill.bill_time,12,2)+24,SUBSTR(bill.bill_time,12,2)) AS INT) >= tb.time
  AND REPLACE(SUBSTR(bill.open_time,1,10),'-','') >= '${bizdate}'
  AND REPLACE(SUBSTR(bill.bill_time,1,10),'-','') <= '${today}' 
GROUP BY st.store_code
      ,st.store_name
      ,tb.time
      ,st.real_tabs_num  --总桌数
      ,CASE WHEN capacity > 8 THEN '8人以上'
            WHEN capacity <= 4 THEN '4人以下'
        ELSE capacity END --最大可做人数
      ,total_table --桌型桌子数
;


SELECT *
FROM edw_prd.dwd_trd_pos_bill_di AS bill
WHERE bill.ds = '${bizdate}'
  AND bill.pay_status = 2  
  AND bill.sales_mode = 1
  AND bill.person_cou > 0
  AND bill.store_name = '北京四十五店' 
  AND CAST(IF(SUBSTR(bill.open_time,12,2)<=7,SUBSTR(bill.open_time,12,2)+24,SUBSTR(bill.open_time,12,2)) AS INT) <= 18
  AND CAST(IF(SUBSTR(bill.bill_time,12,2)<=7,SUBSTR(bill.bill_time,12,2)+24,SUBSTR(bill.bill_time,12,2)) AS INT) >= 18
;



------合并
WITH tb AS (
    SELECT 8 AS time,1 AS tt UNION ALL SELECT 9 AS time,1 AS tt UNION ALL SELECT 10 AS time,1 AS tt UNION ALL SELECT 11 AS time,1 AS tt  UNION ALL 
    SELECT 12 AS time,1 AS tt UNION ALL SELECT 13 AS time,1 AS tt UNION ALL SELECT 14 AS time,1 AS tt UNION ALL SELECT 15 AS time,1 AS tt  UNION ALL
    SELECT 17 AS time,1 AS tt UNION ALL SELECT 18 AS time,1 AS tt UNION ALL SELECT 19 AS time,1 AS tt UNION ALL SELECT 20 AS time,1 AS tt UNION ALL
    SELECT 21 AS time,1 AS tt UNION ALL SELECT 22 AS time,1 AS tt UNION ALL SELECT 23 AS time,1 AS tt UNION ALL SELECT 24 AS time,1 AS tt UNION ALL   
    SELECT 25 AS time,1 AS tt UNION ALL SELECT 26 AS time,1 AS tt UNION ALL SELECT 27 AS time,1 AS tt UNION ALL SELECT 28 AS time,1 AS tt UNION ALL
    SELECT 29 AS time,1 AS tt UNION ALL SELECT 30 AS time,1 AS tt UNION ALL SELECT 31 AS time,1 AS tt UNION ALL SELECT 16 AS time,1 AS tt
)
,st AS (
    SELECT store_code
          ,store_name
          ,real_tabs_num
          ,store_no
          ,1 AS tt
    FROM cmdm.dim_pub_store_basic
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,zx AS (
    SELECT store_id
          --,capacity --最大可做人数
          ,total_table
          ,IF(position = 1,'包间',capacity) AS capacity
          ,1 AS tt
    FROM udi.ods_tydc_table_shape_df AS zx
    WHERE zx.ds = MAX_PT('udi.ods_tydc_table_shape_df')
      AND zx.status = 1
      AND zx.total_table IS NOT NULL 
      AND zx.diversion_chair = 0 
)
,ft AS (SELECT '${bizdate}' AS adb_time
      ,st.store_code
      ,st.store_name
      ,CAST(IF(tb.time>=24,tb.time-24,tb.time) AS INT)  AS time
      ,st.real_tabs_num  --总桌数
      ,CASE WHEN capacity > 8 THEN '8人以上桌'
            WHEN capacity <= 4 THEN '2~4人桌'
        ELSE capacity|| '人桌'
             END AS capacity --最大可做人数
      ,total_table --桌型桌子数 
      ,SUM(CASE WHEN bill.is_area_room = 1 AND capacity = '包间' THEN bill.busi_table_cou
                WHEN bill.person_cou <= 4 AND capacity <= 4 THEN bill.busi_table_cou 
                WHEN bill.person_cou <= 6 AND bill.person_cou > 4 AND capacity = 6 THEN bill.busi_table_cou 
                WHEN bill.person_cou <= 8 AND bill.person_cou > 6 AND capacity = 8 THEN bill.busi_table_cou 
                WHEN bill.person_cou > 8 AND capacity > 8 THEN bill.busi_table_cou 
      ELSE 0 END) AS busi_table_cou
FROM tb
JOIN st
  ON tb.tt = st.tt
JOIN zx
  ON tb.tt = zx.tt
 AND zx.store_id = st.store_no
LEFT JOIN edw_prd.dwd_trd_pos_bill_di AS bill
  ON bill.store_code = st.store_code 
  AND bill.ds = '${bizdate}'
  AND bill.pay_status = 2  
  AND bill.sales_mode = 1
  AND bill.person_cou > 0
  AND CAST(IF(SUBSTR(bill.open_time,12,2)<=7,SUBSTR(bill.open_time,12,2)+24,SUBSTR(bill.open_time,12,2)) AS INT) <= tb.time
  AND CAST(IF(SUBSTR(bill.bill_time,12,2)<=7,SUBSTR(bill.bill_time,12,2)+24,SUBSTR(bill.bill_time,12,2)) AS INT) >= tb.time
  AND REPLACE(SUBSTR(bill.open_time,1,10),'-','') >= '${bizdate}'
  AND REPLACE(SUBSTR(bill.bill_time,1,10),'-','') <= '${today}' 
WHERE st.store_name = '北京四十五店'
GROUP BY st.store_code
      ,st.store_name
      ,tb.time
      ,st.real_tabs_num  --总桌数
      ,CASE WHEN capacity > 8 THEN '8人以上桌'
            WHEN capacity <= 4 THEN '2~4人桌'
        ELSE capacity|| '人桌' END --最大可做人数
      ,total_table --桌型桌子数
)
,pjsc AS (SELECT store_code,store_name,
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
  AND store_name = '北京四十五店'
GROUP BY store_code,store_name,
    CASE   WHEN bill.is_area_room = 1 THEN '包间'
              WHEN bill.person_cou <= 4 THEN '2~4人桌'
              WHEN bill.person_cou <= 6 THEN '6人桌'
              WHEN bill.person_cou <= 8 THEN '8人桌'
              WHEN bill.person_cou > 8 THEN '8人以上桌'
      END)
,yydd AS (
SELECT st.store_code
      ,st.store_name
      ,dinning_number --AS "用餐人数"
      ,REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') AS dinning_time--AS "用餐时间(预定到店时间)"
      ,NVL(REPLACE(REPLACE(SUBSTR(bill.open_time,1,13),'-',''),' ',''),REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','')) AS open_time--AS "开台时间"
      ,NVL(REPLACE(REPLACE(SUBSTR(bill_time,1,13),'-',''),' ',''),TO_CHAR(DATEADD(TO_DATE(REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ',''),'yyyymmddhh'),sc,'hh'),'yyyymmddhh')) AS bill_time--AS "结账时间"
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
  AND st.store_name = '北京四十五店'
  AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') >= CAST('${bizdate}' || '08' AS INT)
  AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') < CAST('${today}' || '08' AS INT)
)
,ddsj AS (
    SELECT store_code
      ,store_name
      ,open_time--AS "开台时间"
      ,zx--"桌型"
      ,SUM(ydl) AS ydl      --"预定量"
      ,SUM(ydddl) AS ydddl  --"预定到店数量"
FROM yydd
GROUP BY store_code
      ,store_name
      ,open_time
      ,zx--"桌型"
)
,ddsj_qj AS (
    SELECT ft.store_code
          ,ft.store_name
          ,ft.time
          ,ft.capacity--"桌型"
          ,SUM(ydddl) AS ydddlfb  --"预定到店分布时间"
FROM ft
LEFT JOIN yydd
  ON ft.store_code = yydd.store_code
 AND CAST(SUBSTR(yydd.open_time,9,2) AS INT) <= ft.time
 AND CAST(SUBSTR(yydd.bill_time,9,2) AS INT) >= ft.time
 AND ft.capacity = yydd.zx 
GROUP BY ft.store_code
        ,ft.store_name
        ,ft.time
        ,ft.capacity--"桌型"
)
,hb AS (
    SELECT  store_code
        ,index1
        ,zx 
        ,COUNT(zx) AS 候补量
        ,SUM(IF(candidate_status = 1,1,0)) AS 候补成功量
        ,SUM(IF(candidate_status = 2,1,0)) AS 候补失败量
        ,SUM(IF(candidate_status = 3,1,0)) AS 用户取消量
FROM    (
            SELECT  store_code
                    ,'${bizdate}' AS busi_day
                    ,dinning_time
                    ,SUBSTR(dinning_time,12,2) AS index1
                    ,candidate_status
                    ,CASE   WHEN private_rooms = '1' THEN '包间'
                            WHEN table_type_id <= 4 THEN '2~4人桌'
                            WHEN table_type_id <= 6 THEN '6人桌'
                            WHEN table_type_id <= 8 THEN '8人桌'
                            WHEN table_type_id > 8 THEN '8人以上桌'
                    END AS zx --"桌型"
                    ,participant_number AS 人数
            FROM    udi.ods_tydc_candidate_record_di AS a
            JOIN cmdm.dim_pub_store_basic AS st
              ON a.store_id = st.store_no
             AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
            WHERE a.ds = MAX_PT("udi.ods_tydc_candidate_record_di")
            AND     REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') >= CAST('${bizdate}' || '08' AS INT)
            AND     REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') < CAST('${today}' || '08' AS INT)
        ) 
GROUP BY store_code
         ,index1
         ,zx
)
SELECT ft.adb_time
      ,ft.store_code
      ,ft.store_name
      ,ft.time
      ,ft.real_tabs_num  --总桌数
      ,ft.capacity --桌型
      ,ft.total_table --桌型桌子数 
      ,ft.busi_table_cou --营业桌数
      ,ROUND(ft.busi_table_cou/ft.real_tabs_num,2) AS busi_table_rate --翻台率
      ,NVL(ddsj.ydl,0)   AS ydl     --"预定量"
      ,NVL(ddsj.ydddl,0) AS ydddl  --"预定到店数量"
      ,ddsj_qj.ydddlfb    --预定到店营业桌数
      ,候补量
      ,候补成功量
      ,候补失败量
      ,用户取消量
FROM ft 
LEFT JOIN ddsj
  ON ft.store_code = ddsj.store_code
 AND ft.time = CAST(SUBSTR(ddsj.open_time,9,2) AS INT)
 AND ft.capacity = ddsj.zx 
LEFT JOIN ddsj_qj
  ON ft.store_code = ddsj_qj.store_code
 AND ft.time = ddsj_qj.time
 AND ft.capacity = ddsj_qj.capacity 
LEFT JOIN hb
  ON ft.store_code = hb.store_code
 AND ft.time = CAST(hb.index1 AS INT)
 AND ft.capacity = hb.zx 
;



