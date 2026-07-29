--定稿字段：统计日、销售日、周几、销量、周同比(节假日跟上周六比较)、综合偏差率 

WITH tb AS (
    SELECT ds
        ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS wekday
        ,store_code
        ,row_number() OVER (PARTITION BY store_code,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY ds DESC) AS rn
        ,SUM(real_qty) AS real_qty
    FROM alg_prd.ods_forecast_sale_table_basedata_di AS a
    JOIN cmdm.dim_date_ya AS c
       ON a.ds = REPLACE(SUBSTR(c.date_time,1,10),'-','')
      AND c.holiday_type NOT IN ('3','4','5','6','7','8','9','10')  
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-14,'dd'),'yyyymmdd')
      AND ds <'${bizdate}'
    GROUP BY ds,store_code
)
,tb_re AS (
    SELECT ds
        ,wekday
        ,store_code
        ,real_qty
    FROM tb
    WHERE rn = 1
)
,tb_fe AS (
    SELECT ds,store_code
        ,IF(c.holiday_type IN ('3','4','5','6','7','8','9','10'),5,WEEKDAY(TO_DATE(ds,'yyyymmdd'))) AS wekday
        ,SUM(IF(ds = '${bizdate}',a.real_qty,a.forecast_qty)) AS qty  --实际销量.预测销量
        ,SUM(a.forecast_qty) AS forecast_qty  --预测销量
    FROM alg_prd.ads_forecast_table_evaluation_all_di AS a
    JOIN cmdm.dim_date_ya AS c
       ON a.ds = REPLACE(SUBSTR(c.date_time,1,10),'-','')
    WHERE ds >= '${bizdate}'
    AND model = 'final'
    AND calc_date_t = 0
    GROUP BY ds,store_code,c.holiday_type)

SELECT '${today}' AS calc_date
      ,a.ds
      ,a.wekday + 1
      ,ROUND(SUM(a.qty)/COUNT(1),2) AS qty
      ,ROUND(SUM(a.qty)/SUM(b.real_qty),2) AS zhb
      ,ROUND(SUM(ABS(a.qty-a.forecast_qty))/SUM(a.qty),4) AS ddr
FROM tb_fe AS a
JOIN tb_re AS b
     ON a.store_code = b.store_code
    AND a.wekday = b.wekday
GROUP BY a.ds
      ,a.wekday
  ;

  
--------------------------------节假日预测加量-------------------------------------------------
WITH date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       ,holiday_type
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8,9)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
       ,holiday_type
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023','2024') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')  
    )
,date_ya2 AS 
     (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,0 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,1,'dd')
    WHERE rn = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
    AND a.holiday_type IN ('3','4','5','6','7','10','8','9') 
     )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )
,date_ya AS (
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya2
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,jjr AS (
    SELECT REPLACE(SUBSTR(date_time,1,10),'-','') AS date_time
        ,wk,holiday_day--,rn,flg
        ,'6' AS holiday,'劳动节' AS holiday_name
    FROM date_ya
    --WHERE REPLACE(SUBSTR(date_time,1,10),'-','') >= '${bizdate}'
    --  AND REPLACE(SUBSTR(date_time,1,10),'-','') <= '${today_7}'
)
,tb AS (
    SELECT ds
        ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS wekday
        ,store_code
        ,row_number() OVER (PARTITION BY store_code,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY ds DESC) AS rn
        ,SUM(real_qty) AS real_qty
    FROM alg_prd.ods_forecast_sale_table_basedata_di AS a 
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-21,'dd'),'yyyymmdd')
      AND ds <'${bizdate}'
      AND ds NOT IN (SELECT date_time FROM jjr)  --剔除节假日
      AND WEEKDAY(TO_DATE(ds,'yyyymmdd')) = 5 --只要周六的数据
    GROUP BY ds,store_code
)
,tb_re AS (
    SELECT ds
        ,wekday
        ,store_code
        ,real_qty
    FROM tb
    WHERE rn = 1
)
,tb_fe AS (
    SELECT ds,store_code
        ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS wekday
        ,SUM(IF(ds <= '${bizdate}',a.real_qty,a.forecast_qty)) AS qty  --实际销量.预测销量
        ,SUM(a.forecast_qty) AS forecast_qty  --预测销量
        ,holiday,holiday_day
    FROM alg_prd.ads_forecast_table_evaluation_all_di AS a
    JOIN jjr
      ON a.ds = jjr.date_time
    WHERE ds >= '${bizdate}'
    AND ds <= '${today_7}'
    AND model = 'final'
    AND calc_date_t = 0
    GROUP BY ds,store_code,jjr.holiday,holiday_day)

SELECT CAST('${today}' AS INT) || '日' AS calc_date
      ,CAST(a.ds AS INT) || '日' AS ds
      ,'周' || CAST(a.wekday + 1 AS INT) AS wekday
      ,ROUND(SUM(a.qty)/COUNT(1),2) AS qty
      ,ROUND(IF(a.wekday IN ('0','1','2','3')
                    ,(SUM(a.qty)/COUNT(1)*4 + SUM(b.real_qty)/COUNT(1)*IF(c.wkke_0 > 1.2,1.2,c.wkke_0))/5
                    ,(SUM(a.qty)/COUNT(1)*4 + SUM(b.real_qty)/COUNT(1)*IF(c.wkke_1 > 1.2,1.2,c.wkke_1))/5
                    ),2) AS jyz
      ,ROUND(SUM(ABS(a.qty-a.forecast_qty))/SUM(a.qty),4) AS ddr
FROM tb_fe AS a
JOIN tb_re AS b
     ON a.store_code = b.store_code
    --AND a.wekday = b.wekday
JOIN alg_prd_dev.sg_jjr_xs_df AS c
    ON a.holiday = c.holiday_type
   AND c.ds = MAX_PT('alg_prd_dev.sg_jjr_xs_df')
WHERE holiday_day = 1
GROUP BY a.ds
      ,a.wekday
      ,c.wkke_0
      ,c.wkke_1
ORDER BY a.ds DESC

SELECT TO_CHAR(DATEADD(TO_DATE(20240501,'yyyymmdd'),1,'dd'),'yyyymmdd')

--定稿字段：统计日、销售日、节日类型、周几、销量、周同比(节假日跟上周六比较)、综合偏差率 

WITH tb AS (SELECT REPLACE(SUBSTR(cur_day,1,10),'-','') AS date_time
                  ,CASE WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') LIKE '%0520%' THEN 1
                        WHEN holiday_name = '七夕' THEN 2
                        WHEN holiday_name = '中秋节' THEN 3
                        WHEN holiday_name = '元宵节' THEN 4
                        WHEN holiday_name = '元旦' THEN 5
                        WHEN holiday_name = '劳动节' THEN 6
                        WHEN holiday_name = '国庆节' THEN 7
                        WHEN holiday_name = '圣诞节' THEN 8
                        WHEN holiday_name = '平安夜' THEN 9
                        WHEN holiday_name = '情人节' THEN 10
                        WHEN holiday_name = '春节' THEN 11
                        WHEN holiday_name = '清明节' THEN 12
                        WHEN holiday_name = '端午节' THEN 13
                        WHEN holiday_name = '调休上班' THEN 14
                        WHEN holiday_name = '除夕' THEN 15
                        WHEN holiday_name = '端午节' THEN 16
                        WHEN REPLACE(SUBSTR(cur_day,1,10),'-','') LIKE '%1231%' THEN 17
                        WHEN holiday_name = '父亲节' THEN 18
                        WHEN holiday_name = '母亲节' THEN 19
                        WHEN holiday_name = '儿童节' THEN 20
                        ELSE 21
                        END AS holiday_type
                    ,holiday_name
                    ,week_day
FROM cmdm.dim_pub_day
WHERE ys >= 2021
  AND ys <= 2024
)
,tb_l AS (
    SELECT ds
          ,SUM(real_qty)/COUNT(DISTINCT store_code) AS avg_qty
          ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS wekday
    FROM alg_prd.ods_forecast_sale_table_basedata_di
    WHERE ds > 0
      AND store_code IN (SELECT store_code 
                        FROM cmdm.dim_pub_store_basic 
                        WHERE store_type = '大陆'
                          AND ds = MAX_PT('cmdm.dim_pub_store_basic '))
    GROUP BY ds
)
SELECT tb.*
FROM tb
WHERE holiday_type NOT IN ('14','21')


CREATE TABLE IF NOT EXISTS alg_prd_dev.sg_jjr_xs_df(
	holiday_type STRING COMMENT '节假日编码',
	holiday_name STRING COMMENT '节假日名称',
	wkke_0 DOUBLE COMMENT '周中系数',
	wkke_1 DOUBLE COMMENT '周末系数'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='节假日加量系数');


INSERT OVERWRITE TABLE alg_prd_dev.sg_jjr_xs_df PARTITION (ds = '20240830')
SELECT '1','520',1.12,1.37 UNION ALL
SELECT '2','七夕',1.21,1.45 UNION ALL
SELECT '3','中秋节',1.12,1.12 UNION ALL
SELECT '4','元宵节',0.87,1.1 UNION ALL
SELECT '5','元旦',1.25,1.25 UNION ALL
SELECT '6','劳动节',1.35,1.35 UNION ALL
SELECT '7','国庆节',1.12,1.12 UNION ALL
SELECT '8','圣诞节',0.81,1.14 UNION ALL
SELECT '9','平安夜',0.84,1 UNION ALL
SELECT '10','情人节',1.1,1.28 UNION ALL
SELECT '11','春节',1.05,1.05 UNION ALL
SELECT '12','清明节',1.14,1.14 UNION ALL
SELECT '13','端午节',1.08,1.08 UNION ALL
SELECT '15','除夕',0.4,0.4 UNION ALL
SELECT '17','1231',1.4,1.4
;
SELECT *
FROM alg_prd_dev.sg_jjr_xs_df
WHERE ds > 0
;

-------------------------------
   WITH date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       ,holiday_type
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8,9)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
       ,holiday_type
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023','2024') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')  
    )
,date_ya2 AS 
     (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,0 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,1,'dd')
    WHERE rn = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
    AND a.holiday_type IN ('3','4','5','6','7','10','8','9') 
     )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )
,date_ya AS (
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya2
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,jjr AS (
    SELECT REPLACE(SUBSTR(date_time,1,10),'-','') AS date_time
        ,wk,holiday_day--,rn,flg
        ,'7' AS holiday,'国庆节' AS holiday_name
    FROM date_ya 
)
,tb AS (
    SELECT ds
        ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS wekday
        ,store_code
        ,row_number() OVER (PARTITION BY store_code,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY ds DESC) AS rn
        ,SUM(real_qty) AS real_qty
    FROM alg_prd.ods_forecast_sale_table_basedata_di AS a 
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-21,'dd'),'yyyymmdd')
      AND ds <'${bizdate}'
      AND ds NOT IN (SELECT date_time FROM jjr)  --剔除节假日
      AND WEEKDAY(TO_DATE(ds,'yyyymmdd')) = 5 --只要周六的数据
    GROUP BY ds,store_code
)
,tb_re AS (
    SELECT ds
        ,wekday
        ,store_code
        ,real_qty
    FROM tb
    WHERE rn = 1
)
,tb_fe AS (
    SELECT ds,store_code
        ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS wekday
        ,SUM(IF(ds <= '${bizdate}',a.real_qty,a.forecast_qty)) AS qty  --实际销量.预测销量
        ,SUM(a.forecast_qty) AS forecast_qty  --预测销量
        ,holiday,holiday_day
    FROM alg_prd.ads_forecast_table_evaluation_all_di AS a
    JOIN jjr
      ON a.ds = jjr.date_time
    WHERE ds >= '${bizdate}'
    AND ds <= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),10,'dd'),'yyyymmdd')
    AND model = 'final'
    AND calc_date_t = 0
    GROUP BY ds,store_code,jjr.holiday,holiday_day)
SELECT CAST('${today}' AS INT) || '日' AS calc_date
      ,CAST(a.ds AS INT) || '日' AS ds
      ,'周' || CAST(a.wekday + 1 AS INT) AS wekday
      ,ROUND(SUM(a.qty)/COUNT(1),2) AS qty
      ,ROUND((SUM(a.qty)/COUNT(1)*4 + SUM(b.real_qty)/COUNT(1)*
                                       CASE WHEN a.ds = '20241001' THEN '1.19'
                                            WHEN a.ds = '20241002' THEN '1.22'
                                            WHEN a.ds = '20241003' THEN '1.13'
                                            WHEN a.ds = '20241004' THEN '1.08'
                                            WHEN a.ds = '20241005' THEN '0.99'
                                            WHEN a.ds = '20241006' THEN '1.01'
                                            WHEN a.ds = '20241007' THEN '0.87'
                                        ELSE NULL
                                        END)/5
                    ,2) AS jyz
      ,ROUND(SUM(ABS(a.qty-a.forecast_qty))/SUM(a.qty),4) AS ddr
      ,CASE WHEN a.ds = '20241001' THEN '1.19'
            WHEN a.ds = '20241002' THEN '1.22'
            WHEN a.ds = '20241003' THEN '1.13'
            WHEN a.ds = '20241004' THEN '1.08'
            WHEN a.ds = '20241005' THEN '0.99'
            WHEN a.ds = '20241006' THEN '1.01'
            WHEN a.ds = '20241007' THEN '0.87'
        ELSE NULL
        END AS jyz_rate
      ,330 AS ckz
FROM tb_fe AS a
JOIN tb_re AS b
     ON a.store_code = b.store_code
    --AND a.wekday = b.wekday
JOIN alg_prd_dev.sg_jjr_xs_df AS c
    ON a.holiday = c.holiday_type
   AND c.ds = MAX_PT('alg_prd_dev.sg_jjr_xs_df')
WHERE holiday_day = 1
GROUP BY a.ds
      ,a.wekday
      ,c.wkke_0
      ,c.wkke_1
ORDER BY a.ds DESC


SELECT ds,SUM(real_qty)/COUNT(DISTINCT store_code) AS qty
FROM alg_prd.ods_forecast_sale_table_basedata_di
WHERE ds = 20240907
GROUP BY ds




WITH pjsc AS (SELECT store_code,store_name,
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
SELECT store_code
      ,store_name
      ,dinning_number --AS "用餐人数"
      ,dinning_time--AS "用餐时间(预定到店时间)"
      ,open_time--AS "开台时间"
      ,bill_time--AS "结账时间"
      ,zx--"桌型"
      ,ydl--"预定量"
      ,ydddl--"预定到店数量"
FROM yydd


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
         ,桌型
;