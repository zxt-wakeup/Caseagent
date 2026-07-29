SELECT
  mbr_id,
  uplift,
  config_id,
  filter_date,
  type,
  ds
 FROM alg_prd.ai_marking_mbr_uplift_record
 WHERE ds = '20251127';

 ---
 SELECT
  ds,config_id,type,AVG(uplift) as avg_uplift,COUNT(1) as cnt
 FROM alg_prd.ai_marking_mbr_uplift_record
 WHERE ds >0 GROUP BY ds,config_id,type;
 
 
 
 ---
 SELECT
  filter_config_id,
  filter_date,
  batch_num,
  status,
  file_name,
  ds
 FROM udi.dwd_cdp_package_filter_flag_init
 WHERE ds = '2025112717';


 --- 
 WITH table1 as (
      SELECT
  ds,config_id,type,AVG(uplift) as avg_uplift,COUNT(1) as cnt
 FROM alg_prd.ai_marking_mbr_uplift_record
 WHERE ds >0 GROUP BY ds,config_id,type
 ),
 table2 as (
 SELECT
    a.filter_config_id AS config_id,
    a.filter_date,
    a.batch_num,
    0 as STATUS,
    a.file_name,
    b.filter_ratio,
    b.output_package_name,
    b.output_package_id,
    b.algorithm_model_code
FROM
    udi.src_cdp_package_filter_queen a
LEFT JOIN
    udi.src_cdp_algorithm_filter_config b
ON
    a.filter_config_id = b.id and a.ds = b.ds
LEFT JOIN
    udi.src_cdp_coupon_rule_config c
ON
    a.filter_config_id = c.filter_config_id
    AND a.ds = c.ds
WHERE
    a.ds>0
    AND a.status = 0
    AND a.filter_date = CONCAT(
        SUBSTR(a.ds, 1, 4),
        '-',
        SUBSTR(a.ds, 5, 2),
        '-',
        SUBSTR(a.ds, 7, 2)
    )
)
select b.*,a.type,a.avg_uplift,a.cnt from table2 b 
left join table1 a
on b.config_id = a.config_id
and replace(b.filter_date,'-','') = a.ds
;


---
SELECT
  task_type,
  task_name,
  cohort_cdp_id,
  cohort_cdp_name,
  cohort_cdp_counts,
  p_date,
  duizhaozu_cdp_id,
  is_dx,
  is_coupon2,
  is_private,
  template_id,
  template_type,
  wenan,
  ds
 FROM alg_prd.ai_markting_auto_update_activity
 WHERE ds = '20251130' limit 1000;



 ----
--  SELECT
--   activity_name
--  FROM uds.ads_cdp_mbr_message_push_record_df
--  WHERE ds = '20251201' and status=1 and replace(SUBSTR(send_time,1,10),'-','')>=20250101 GROUP BY activity_name;

 ---
 CREATE table if not exists ai_sale_advertising_A1128 LIFECYCLE 30 as 
WITH ai_sale_advertising_A0922 AS (
        SELECT  
            mbr_id,
            ds,
            id
        FROM (
            SELECT  
                a.id,
                COALESCE(b.mbr_id, a.mbr_id) AS mbr_id, -- 优先取关联后的mbr_id
                a.ds
            FROM (
                SELECT  
                    di.id,
                    di.mbr_id,
                    di.ds
                FROM udi.ods_cdp_segmentations_detail_di_new di
                WHERE di.ds = 20251128
                    AND di.id IN (1020484,1020448)
            ) a
            LEFT JOIN (
                SELECT  
                    mbr_id,
                    unionid
                FROM cmdm.dim_mbr_private_basic
                WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
                GROUP BY mbr_id, unionid -- 确保唯一性
            ) b ON a.mbr_id = b.unionid
        ) 
        GROUP BY mbr_id, ds, id
    )
SELECT  
        mbr_id,
        ds,
        id
    FROM ai_sale_advertising_A0922
    GROUP BY mbr_id, ds, id
;


----
 CREATE table if not exists ai_sale_advertising_A1121 LIFECYCLE 30 as 
WITH ai_sale_advertising_A0922 AS (
        SELECT  
            mbr_id,
            ds,
            id
        FROM (
            SELECT  
                a.id,
                COALESCE(b.mbr_id, a.mbr_id) AS mbr_id, -- 优先取关联后的mbr_id
                a.ds
            FROM (
                SELECT  
                    di.id,
                    di.mbr_id,
                    di.ds
                FROM udi.ods_cdp_segmentations_detail_di_new di
                WHERE di.ds = 20251121
                    AND di.id IN (1020195,1020196,1020192)
            ) a
            LEFT JOIN (
                SELECT  
                    mbr_id,
                    unionid
                FROM cmdm.dim_mbr_private_basic
                WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
                GROUP BY mbr_id, unionid -- 确保唯一性
            ) b ON a.mbr_id = b.unionid
        ) 
        GROUP BY mbr_id, ds, id
    )
SELECT  
        mbr_id,
        ds,
        id
    FROM ai_sale_advertising_A0922
    GROUP BY mbr_id, ds, id
;

-----
CREATE table if not exists ai_sale_advertising_A1017 LIFECYCLE 30 as 
WITH ai_sale_advertising_A0922 AS (
        SELECT  
            mbr_id,
            ds,
            id
        FROM (
            SELECT  
                a.id,
                COALESCE(b.mbr_id, a.mbr_id) AS mbr_id, -- 优先取关联后的mbr_id
                a.ds
            FROM (
                SELECT  
                    di.id,
                    di.mbr_id,
                    di.ds
                FROM udi.ods_cdp_segmentations_detail_di_new di
                WHERE di.ds = 20251017
                    AND di.id IN (1018856,1018857)
            ) a
            LEFT JOIN (
                SELECT  
                    mbr_id,
                    unionid
                FROM cmdm.dim_mbr_private_basic
                WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
                GROUP BY mbr_id, unionid -- 确保唯一性
            ) b ON a.mbr_id = b.unionid
        ) 
        GROUP BY mbr_id, ds, id
    )
SELECT  
        mbr_id,
        ds,
        id
    FROM ai_sale_advertising_A0922
    GROUP BY mbr_id, ds, id
;

--
select COUNT(1) from ai_sale_advertising_A1128 a where EXISTS (SELECT 1 from ai_sale_advertising_A1121 b where a.mbr_id = b.mbr_id);
SELECT COUNT(1) from ai_sale_advertising_A1121 a where EXISTS (SELECT 1 from ai_sale_advertising_A1017 b where a.mbr_id = b.mbr_id);
SELECT COUNT(1) from ai_sale_advertising_A1017;


---
DROP table if exists ai_marking_mbr_uplift_record_test_1202;
CREATE TABLE IF NOT EXISTS ai_marking_mbr_uplift_record_test_1202 LIFECYCLE 3 AS
 SELECT mbr_id,uplift,config_id
 FROM alg_prd.ai_marking_mbr_uplift_record
 WHERE ds >0 and type = 'all' and config_id in (100130,100132,100252,100253);
 
 


---
DROP table if exists ai_marking_mbr_uplift_record_test_1203;

---
SELECT type
FROM alg_prd.ai_marking_mbr_uplift_record
WHERE ds =20251107 GROUP BY type;
--- 


drop table if exists ai_marking_mbr_uplift_record_test_1203;
CREATE TABLE IF NOT EXISTS ai_marking_mbr_uplift_record_test_1203 LIFECYCLE 3 AS
    SELECT mbr_id,uplift,config_id
    FROM alg_prd.ai_marking_mbr_uplift_record
    WHERE ds >0 and type = 'all' and config_id in (100221,100222,100104,100106); 
 


---
SELECT COUNT(1) from ai_marking_mbr_uplift_record_test_1203;

---1121
SELECT a.mbr_id,uplift,config_id，if(SUM(IF(c.mbr_id IS NOT NULL, 1, 0))!=0,1,0) AS LABEL 

FROM alg_prd.ai_marking_mbr_uplift_record a 
    LEFT JOIN (
        SELECT *
        FROM edw_prd.dws_mbr_pos_bill_di
        WHERE ds > 20251001
    ) c ON a.mbr_id = c.mbr_id
        AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(20251121, 'yyyymmdd') -- 发券日开始
        AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(20251121, 'yyyymmdd'), 6, 'dd')
WHERE a.ds >0 and a.type = 'select' and a.config_id in (100228,100230,100232)
GROUP BY a.mbr_id,uplift,config_id;

---
WITH uplift_groups AS (
    SELECT 
        a.mbr_id,
        a.uplift,
        a.config_id,
        IF(SUM(IF(c.mbr_id IS NOT NULL, 1, 0)) != 0, 1, 0) AS label,
        FLOOR(a.uplift / 0.01) * 0.01 AS uplift_group -- 按每隔0.02分组
    FROM alg_prd.ai_marking_mbr_uplift_record a
    LEFT JOIN (
        SELECT *
        FROM edw_prd.dws_mbr_pos_bill_di
        WHERE ds > 20251001
    ) c ON a.mbr_id = c.mbr_id
        AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(20251121, 'yyyymmdd') -- 发券日开始
        AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(20251121, 'yyyymmdd'), 6, 'dd')
    WHERE a.ds > 0 AND a.type = 'select' AND a.config_id IN (100228, 100230, 100232)
    GROUP BY a.mbr_id, a.uplift, a.config_id
)
SELECT config_id,
    uplift_group,
    round(AVG(label),6) AS avg_label,
    COUNT(1) as cnt 
     -- 计算每个uplift组的label均值
FROM uplift_groups
GROUP BY config_id,uplift_group
ORDER BY config_id,uplift_group;


--
SELECT config_id,type,MAX(uplift),MIN(uplift)
FROM alg_prd.ai_marking_mbr_uplift_record a 
WHERE a.ds >0 and a.config_id in (100228,100230,100232)
GROUP BY type,config_id;

---
SELECT SUBSTR(ds,1,6),round(SUM(account_money)/1000000,5) as sum_money,COUNT(1) as cnt,AVG(discount_rate) as avg_discount
FROM edw_prd.dws_mbr_pos_bill_di
WHERE ds > 20231201 GROUP BY SUBSTR(ds,1,6);


--
SELECT * 
FROM edw_prd.dws_mbr_pos_bill_di
WHERE ds = 20251201 limit 10;