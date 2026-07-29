--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2024-09-12 13:44:04
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

set odps.sql.hive.compatible=true;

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
          ,SUM(total_table) AS total_table
          ,CASE WHEN position = 1 THEN '包间'
                WHEN capacity <= 4 THEN 4
                WHEN capacity > 8 THEN 10
            ELSE capacity END AS capacity
          ,1 AS tt
    FROM udi.ods_tydc_table_shape_df AS zx
    WHERE zx.ds = MAX_PT('udi.ods_tydc_table_shape_df')
      AND zx.status = 1
      AND zx.total_table IS NOT NULL 
      --AND zx.diversion_chair = 0 
    GROUP BY store_id,CASE WHEN position = 1 THEN '包间'
                WHEN capacity <= 4 THEN 4
                WHEN capacity > 8 THEN 10
            ELSE capacity END
)
,ft AS (
    SELECT '${bizdate}' AS adb_time
      ,st.store_code
      ,st.store_name
      ,CAST(IF(tb.time>=24,tb.time-24,tb.time) AS INT)  AS time
      ,st.real_tabs_num  --总桌数
      ,CASE WHEN capacity = '包间' THEN '包间'
            WHEN capacity > 8 THEN '8人以上桌'
            WHEN capacity <= 4 THEN '2~4人桌'
        ELSE capacity|| '人桌'
             END AS capacity --最大可做人数
      ,total_table --桌型桌子数 
      ,SUM(CASE WHEN bill.is_area_room = 1 AND capacity = '包间' THEN bill.busi_table_cou
                WHEN bill.person_cou <= 4 AND capacity <= 4 THEN bill.busi_table_cou 
                WHEN bill.person_cou <= 6 AND bill.person_cou > 4 AND capacity = 6 THEN bill.busi_table_cou 
                WHEN bill.person_cou <= 8 AND bill.person_cou > 6 AND capacity = 8 THEN bill.busi_table_cou 
                WHEN bill.person_cou > 8 AND capacity > 8 THEN bill.busi_table_cou 
      ELSE 0 END) AS busi_table_cou --营业桌数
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
      ,CASE WHEN capacity = '包间' THEN '包间'
            WHEN capacity > 8 THEN '8人以上桌'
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
  --AND store_name = '天津六店'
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
  --AND st.store_name = '天津六店'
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
,kz AS (SELECT store_code,store_name,zx,fs
            ,FLOOR(percentile(sc, 0.8)) AS sc
        FROM (SELECT store_code,store_name,
                CASE   WHEN bill.is_area_room = 1 THEN '包间'
                        WHEN bill.person_cou <= 4 THEN '2~4人桌'
                        WHEN bill.person_cou <= 6 THEN '6人桌'
                        WHEN bill.person_cou <= 8 THEN '8人桌'
                        WHEN bill.person_cou > 8 THEN '8人以上桌'
                END AS zx
            ,ds
            ,SUBSTR(bill_time,12,2) AS fs
            ,COUNT(1) AS sc
        FROM edw_prd.dwd_trd_pos_bill_di AS bill
        WHERE bill.ds >= '${bizdate_30}'
        AND bill.pay_status = 2  
        AND bill.sales_mode = 1
        AND bill.person_cou > 0
        --AND store_name = '天津六店'
        GROUP BY store_code,store_name,ds,SUBSTR(bill_time,12,2),
            CASE   WHEN bill.is_area_room = 1 THEN '包间'
                    WHEN bill.person_cou <= 4 THEN '2~4人桌'
                    WHEN bill.person_cou <= 6 THEN '6人桌'
                    WHEN bill.person_cou <= 8 THEN '8人桌'
                    WHEN bill.person_cou > 8 THEN '8人以上桌'
            END)
            GROUP BY store_code,store_name,zx,fs
        ) 
,ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '${bizdate_30}'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num) 
,hl_old AS (
    SELECT
  store_code,
  store_name,
  table_allowance,-- as 投放量,
  table_type,-- as 桌型,
  position,
from_unixtime(unix_timestamp(concat(ds, ' ', start_time_str), 'yyyyMMdd HH:mm')) as  start_time,
 from_unixtime(unix_timestamp(concat(ds, ' ', end_time_str), 'yyyyMMdd HH:mm')) as  end_time ,
  start_time_str,
  end_time_str ,
  time_slot,-- as 投放时间段,
  template_type,-- as 模板类型,
  total_table,-- as 总桌数参考,
  priority_level,-- as 会员等级,
  ds
 FROM edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds = '${bizdate}' 
)
,hl AS (
    SELECT 
    store_code,
    store_name,
    table_allowance,-- as 投放量,
    table_type,-- as 桌型,
    position, --大厅还是包间,
    SUBSTR(start_time_str,4,1) AS st,
    SUBSTR(end_time_str,4,1) AS en,
    CAST(IF(SUBSTR(start_time_str,0,2) < 8,SUBSTR(start_time_str,0,2)+24,SUBSTR(start_time_str,0,2)) AS BIGINT ) AS start_time_str,
    CAST(IF(SUBSTR(end_time_str,0,2) < 8,SUBSTR(end_time_str,0,2)+24,SUBSTR(end_time_str,0,2)) AS BIGINT ) AS end_time_str,
    ROUND(table_allowance/((unix_timestamp(end_time,'yyyy-MM-dd HH:mm:ss') - unix_timestamp(start_time,'yyyy-MM-dd HH:mm:ss'))/3600),1) AS xs_tfl
    ,'1' AS flog
    FROM hl_old
)
,time_tf AS (
        SELECT tb.time 
        ,hl.store_code 
        ,CASE WHEN position = '包间' THEN '包间'
            WHEN table_type <= 4 THEN '2~4人桌'
            WHEN table_type <= 6 THEN '6人桌'
            WHEN table_type <= 8 THEN '8人桌'
            WHEN table_type > 8 THEN '8人以上桌'
        END AS position
        ,FLOOR(SUM(IF((hl.start_time_str = tb.time AND st = 3) OR (hl.end_time_str = tb.time AND en = 3),hl.xs_tfl/2,hl.xs_tfl))) AS xs_tfl
        ,SUM(hl.table_allowance) AS table_allowance -- as 投放量,
        FROM tb
        JOIN hl
        ON tb.time >= hl.start_time_str
        AND tb.time <= IF(en>0,hl.end_time_str,hl.end_time_str-1)
        AND tb.tt = hl.flog
        --AND hl.store_code = '108679'
        GROUP BY tb.time 
            ,hl.store_code 
            ,CASE WHEN position = '包间' THEN '包间'
                WHEN table_type <= 4 THEN '2~4人桌'
                WHEN table_type <= 6 THEN '6人桌'
                WHEN table_type <= 8 THEN '8人桌'
                WHEN table_type > 8 THEN '8人以上桌'
            END
)
-- INSERT OVERWRITE TABLE alg_prd.dwd_put_in_foundation_di PARTITION (ds = '${bizdate}')
SELECT ft.adb_time
      ,ft.store_code
      ,ft.store_name
      ,ft.time
      ,ft.real_tabs_num  --总桌数
      ,ft.capacity --桌型
      ,ft.total_table --桌型桌子数 
      ,ft.busi_table_cou --营业桌数
      ,ROUND(ft.busi_table_cou/ft.total_table,2) AS busi_table_rate --翻台率
      ,NVL(ddsj.ydl,0)   AS ydl     --"预定量"
      ,NVL(ddsj.ydddl,0) AS ydddl  --"预定到店数量"
      ,ddsj_qj.ydddlfb    --预定到店营业桌数
      ,ft.total_table + NVL(kz.sc,0) AS zdczzu  --最大承载桌数
      ,ft.busi_table_cou - NVL(ddsj_qj.ydddlfb,0) AS sk --散客数
      ,ft.total_table + NVL(kz.sc,0) - ft.busi_table_cou AS empty_tab --空桌数
      ,NVL(候补量,0) AS candidate
      ,NVL(候补成功量,0) AS candidate_success
      ,NVL(候补失败量,0) AS candidate_fail
      ,NVL(用户取消量,0) AS user_cancel
      ,ftl.ftl
      ,time_tf.xs_tfl
      ,time_tf.table_allowance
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
JOIN kz --历史30天有过销售的小时段取分位数为80的翻台数据
  ON ft.store_code = kz.store_code
 AND ft.time = CAST(kz.fs AS INT)
 AND ft.capacity = kz.zx 
JOIN ftl 
  ON ft.store_code = ftl.store_code 
LEFT JOIN time_tf
  ON ft.store_code = time_tf.store_code 
 AND ft.time = CAST(IF(time_tf.time >= 24,time_tf.time-24,time_tf.time)AS INT)
 AND ft.capacity = time_tf.position
 where ft.store_name='北京二十八店'
;


---
SELECT st.store_code,st.store_name,st.real_tabs_num
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '${bizdate_30}'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    --AND store_name = '天津六店'
    GROUP BY st.store_code,st.store_name,st.real_tabs_num;
---
SELECT *
 FROM edw_prd.dwd_trd_pos_bill_di WHERE ds>20250101 and store_name='北京二十八店';


 --
 select store_status_code,store_status_name from  cmdm.dim_pub_store_basic 
 where  ds=MAX_PT('cmdm.dim_pub_store_basic') GROUP BY store_status_code,store_status_name;;