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
      ,HOUR(bill_time) as hour
      ,REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') AS dinning_time--AS "用餐时间(预定到店时间)"
      ,NVL(REPLACE(REPLACE(SUBSTR(bill.open_time,1,13),'-',''),' ',''),REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','')) AS open_time--AS "开台时间"
      ,NVL(REPLACE(REPLACE(SUBSTR(bill_time,1,13),'-',''),' ',''),TO_CHAR(DATEADD(TO_DATE(REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ',''),'yyyymmddhh'),sc,'hh'),'yyyymmddhh')) AS bill_time--AS "结账时间"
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
    select mbr_id,store_name,store_code,hour(bill_time) as hour,(unix_timestamp(bill_time) - unix_timestamp(open_time)) AS time_diff_seconds,person_cou,
    CASE   WHEN bill.is_area_room = 1 THEN '包间'
              WHEN bill.person_cou <= 4 THEN '2~4人桌'
              WHEN bill.person_cou <= 6 THEN '6人桌'
              WHEN bill.person_cou <= 8 THEN '8人桌'
              WHEN bill.person_cou > 8 THEN '8人以上桌'
      END as zx
    from 
    edw_prd.dwd_trd_pos_bill_di AS bill
  where  bill.ds = '${bizdate}'
        AND bill.pay_status = 2  
        AND bill.sales_mode = 1
        AND bill.person_cou > 0
    AND not EXISTS (SELECT 1 from yydd where bill.mbr_id = yydd.mbr_id)
)
-- select a.hour,a.store_code,a.store_name,a.zx,a.time_diff_seconds,a.ydl,b.time_diff_seconds1,b.skl,a.time_diff_seconds - b.time_diff_seconds1 from(
-- SELECT store_code,store_name,zx,hour,avg(time_diff_seconds) as time_diff_seconds,COUNT(1) as ydl  from yydd  where ydddl=1 GROUP BY store_code,store_name,zx,hour) a 
-- LEFT JOIN (SELECT store_code,store_name,zx,hour,avg(time_diff_seconds) as time_diff_seconds1,count(1) as skl from yydd1 GROUP BY store_code,store_name,zx,hour) b
-- on a.store_code = b.store_code and a.store_name = b.store_name and a.zx=b.zx and a.hour = b.hour
-- where a.hour = 19;
select a.store_code,a.store_name,a.zx,a.time_diff_seconds,a.ydl,b.time_diff_seconds1,b.skl,a.time_diff_seconds - b.time_diff_seconds1 from(
SELECT store_code,store_name,zx,avg(time_diff_seconds) as time_diff_seconds,COUNT(1) as ydl  from yydd  where ydddl=1 GROUP BY store_code,store_name,zx) a 
LEFT JOIN (SELECT store_code,store_name,zx,avg(time_diff_seconds) as time_diff_seconds1,count(1) as skl from yydd1 GROUP BY store_code,store_name,zx) b
on a.store_code = b.store_code and a.store_name = b.store_name and a.zx=b.zx;



----- 北京八十九店-6人桌-19点-1206
select 
*
from alg_prd.dwd_put_in_foundation_di 
where 
 ds='20241206'
and store_name in ('北京三十二店') and capacity='6人桌' and time='18';





----- 北京八十九店-6人桌-19点-1206
select 
*
from alg_prd.dwd_put_in_foundation_di 
where 
 ds='20241206'
and store_name in ('北京三十二店') and capacity='2~4人桌' and time='18';

--- 
SELECT * from 
    edw_prd.dwd_trd_pos_bill_di AS bill
  where  bill.ds = 20241206
        AND bill.pay_status = 2  
        AND bill.sales_mode = 1
        AND bill.person_cou > 0
        and person_cou>=5 
        and person_cou<=6 
        and is_area_room=0 
        and (hour(bill_time) >= 19 and HOUR(open_time)<=19) and store_name in ('北京八十九店');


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
      if(yd.mbr_id is not null,1,0) as 是否线上顾客,
      bill2.clear_time
    from 
    edw_prd.dwd_trd_pos_bill_di AS bill
    left JOIN yydd yd on bill.mbr_id = yd.mbr_id AND bill.store_code = yd.store_code
    left join (select store_code,table_no,clear_time from edw_prd.dwd_trd_pos_bill_di where ds ='${bizdate}' ) AS bill2 on bill.store_code = bill2.store_code and bill.table_no = bill2.table_no and bill2.clear_time<=bill.open_time
  where  bill.ds = '${bizdate}'
        AND bill.pay_status = 2  
        AND bill.sales_mode = 1
        AND bill.person_cou > 0
),
yydd2 as (
    select  mbr_id,
            store_name,
            store_code,
            hour,
            time_diff_seconds,
            person_cou,
            zx,
            table_no,
            bill_time,
            open_time,
            是否线上顾客,
            max(clear_time) as nearby_time,
            (unix_timestamp(open_time) - unix_timestamp(max(clear_time))) as gap_time
             from yydd1  
            WHERE clear_time IS NOT NULL GROUP BY             
            mbr_id,
            store_name,
            store_code,
            hour,
            time_diff_seconds,
            person_cou,
            zx,
            table_no,
            bill_time,
            open_time,
            是否线上顾客
)
select * from yydd2;
-- select store_name,zx,hour,是否线上顾客,AVG(gap_time) as gap_time
-- from yydd2 where store_name in ('北京八十九店','北京三十二店') and gap_time<6100 GROUP BY store_name,zx,HOUR,是否线上顾客;

---
select 是否线上顾客,AVG(gap_time) AS gap_time,COUNT(1) as 数量
from hzy_table_touf_ana_1211 where store_name in ('北京八十九店') and gap_time<3600 GROUP BY 是否线上顾客;

--- 
select 是否线上顾客,AVG(gap_time) AS gap_time,COUNT(1) as 数量
from hzy_table_touf_ana_1211 where store_name in ('北京八十九店') and hour in (18,19,20) and gap_time<3600 GROUP BY 是否线上顾客;


---- 
SELECT  store_code
        ,index1
        ,zx 
        ,COUNT(zx) AS 候补量
        ,SUM(IF(candidate_status = 1,1,0)) AS 候补成功量
        ,SUM(IF(candidate_status = 2,1,0)) AS 候补失败量
        ,SUM(IF(candidate_status = 3,1,0)) AS 用户取消量
FROM    (
            SELECT  a.*
            FROM    udi.ods_tydc_candidate_record_di AS a
            JOIN cmdm.dim_pub_store_basic AS st
              ON a.store_id = st.store_no
             AND st.ds = '${bizdate}'
            WHERE a.ds = '${bizdate}'
            AND     REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') >= CAST('${bizdate}' || '08' AS INT)
            AND     REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') < CAST('${today}' || '08' AS INT)
            and st.store_name = '北京八十九店'
        ) 
GROUP BY store_code
         ,index1
         ,zx
;

--- 
SELECT
  id,
  request_id,
  order_id,
  customer_id,
  member_level,
  contact_name,
  contact_phone,
  cust_memo,
  dinning_time,
  order_src,
  participant_number,
  table_type_id,
  personalized,
  private_rooms,
  sex,
  store_id,
  tripartite_id,
  wechatwithinsource,
  create_time,
  candidate_status,
  handle_type,
  remark,
  dr,
  modify_time,
  etl_flag,
  etl_date,
  etl_time,
  contact_phone_encrypt,
  ds
 FROM udi.ods_tydc_candidate_record_di
 WHERE ds = '20241211';


 --
 
 CREATE TABLE IF NOT EXISTS alg_prd_dev.src_seal_stock_scm_inventory_hour_df(
	id BIGINT COMMENT '主键',
	 shop_code STRING COMMENT '门店编码',
	 shop_name STRING COMMENT '门店名称',
	 shop_id STRING COMMENT 'POS门店ID',
	 province_name STRING COMMENT '省',
	 province_code STRING COMMENT '省code',
	 city_name STRING COMMENT '市',
	 city_code STRING COMMENT '市code',
	 depots_name STRING COMMENT '分库名称',
	 depots_code STRING COMMENT '分库code',
	 material_code STRING COMMENT '物料名称code',
	 material_name STRING COMMENT '物料名称',
	 material_unit_code STRING COMMENT '物料单位code',
	 material_unit STRING COMMENT '物料单位',
	 goods_name STRING COMMENT '货物类型',
	 goods_code STRING COMMENT '货物类型code',
	 open_time DATETIME COMMENT '最新的开货时间',
	 total_inventory DOUBLE COMMENT '总库存',
	 surplus_available_stock DOUBLE COMMENT '剩余库存',
	 available_stock DOUBLE COMMENT '剩余可用库存',
	 loss_inventory DOUBLE COMMENT '报损库存',
	 differences_inventory DOUBLE COMMENT '差异库存',
	 refund_lock_inventory DOUBLE COMMENT '退货预占库存',
	 seal_order_lock_inventory DOUBLE COMMENT '销售订单预占库存',
	 refund_inventory DOUBLE COMMENT '退货库存',
	 `status` STRING COMMENT '数据状态，生效0；未生效1',
	 dr STRING COMMENT 'Y删除；N未删除',
	 creator STRING COMMENT '创建人',
	 modifier STRING COMMENT '修改人',
	 create_time DATETIME COMMENT '创建时间',
	 update_time DATETIME COMMENT '修改时间',
	 mapping_goods_py_full STRING COMMENT '映射物料名称全拼',
	 mapping_goods_py_short STRING COMMENT '映射物料名称简拼',
	 `version` BIGINT COMMENT '版本号（乐观锁）'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='库存查询表-数据处理(每小时跑版本)') 
LIFECYCLE 120;