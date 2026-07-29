--odps sql 
--********************************************************************--
--create time:2025-10-22 15:21:24
--********************************************************************--

WITH mat_type AS (
    SELECT material_code
      ,parent_category_id
      ,MAX(parent_category_name) AS parent_category_name
FROM udi.ods_chain_scm_material_category_rel_df
WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
GROUP BY material_code
      ,parent_category_id 
)
,ls_ts AS (
    SELECT shop_id,material_code,delivery_time
    FROM argo_2.dws_chain_algo_history_month_inventory_df
    WHERE ds = '${bizdate}' 
    --AND shop_id = '64A878F69404BB08000163E32A492017'
    AND CAST(onthewaynum AS DOUBLE) > 0
    AND CAST(delivery_time AS INT) > 1
    GROUP BY shop_id,material_code,delivery_time
)
,ck_ys AS (
    SELECT pos_store_id
          ,material_code
          ,GET_JSON_OBJECT(order_date, '$[0]') AS start_date
          ,NVL(GET_JSON_OBJECT(order_date, '$[1]'),'99999999') AS end_start
          ,NVL(DATEDIFF(
              TO_DATE(GET_JSON_OBJECT(order_date, '$[1]'), 'yyyymmdd'),
              TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),
              'dd'
          ),90) AS day_diff
    FROM argo_2.dwd_jxc_scm_store_material_order_freq_hf
    WHERE SUBSTR(ds,1,8) = '${today}'
    AND ds LIKE '%10'
    --AND pos_store_id = '64A878F69404BB08000163E32A492017'
)

,ck_4_old_l AS (
    SELECT ck_ys.pos_store_id
          ,ck_ys.material_code
          ,ck_ys.start_date
          ,ck_ys.end_start
          ,mat_type.parent_category_id
          --,ABS(ck_ys.day_diff - ls_ts.delivery_time) AS abs_day
          ,ls_ts.delivery_time AS day_diff
          ,row_number() OVER (PARTITION BY ck_ys.pos_store_id, ck_ys.material_code ORDER BY CAST(ABS(ck_ys.day_diff - ls_ts.delivery_time) AS INT) ASC) AS rn 
FROM ck_ys
LEFT JOIN mat_type
  ON ck_ys.material_code = mat_type.material_code
JOIN ls_ts
  ON ck_ys.pos_store_id = ls_ts.shop_id
 AND ck_ys.material_code = ls_ts.material_code
 --AND CAST(ck_ys.day_diff AS INT) >= CAST(ls_ts.delivery_time AS INT) --备货天数大于历史备货天数
WHERE CAST(ck_ys.day_diff AS INT) >= 4  --大于等于4天的备货天数
)
,new_day AS (
    SELECT pos_store_id
            ,parent_category_id
            ,day_diff
            ,start_date
            ,end_start
    FROM (
            SELECT pos_store_id
            ,parent_category_id
            ,day_diff
            ,start_date
            ,end_start
            ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,parent_category_id ORDER BY COUNT(1) DESC) AS rn
            ,count(1) AS cs
        FROM ck_4_old_l
        WHERE rn = 1
        GROUP BY pos_store_id
            ,parent_category_id
            ,day_diff
            ,start_date
            ,end_start
    )
    WHERE rn = 1
)
,ck_4_old AS (
    SELECT ck_ys.pos_store_id
          ,ck_ys.material_code
          ,ck_ys.start_date
          ,ck_ys.end_start
          ,mat_type.parent_category_id
          --,ck_ys.day_diff
          --,ABS(ck_ys.day_diff - ls_ts.delivery_time) AS abs_day
          ,ls_ts.delivery_time AS day_diff
          ,row_number() OVER (PARTITION BY ck_ys.pos_store_id, ck_ys.material_code ORDER BY CAST(ABS(ck_ys.day_diff - ls_ts.delivery_time) AS INT) ASC) AS rn 
FROM ck_ys
LEFT JOIN mat_type
  ON ck_ys.material_code = mat_type.material_code
JOIN ls_ts
  ON ck_ys.pos_store_id = ls_ts.shop_id
 AND ck_ys.material_code = ls_ts.material_code
 --AND CAST(ck_ys.day_diff AS INT) >= CAST(ls_ts.delivery_time AS INT) --备货天数大于历史备货天数
WHERE CAST(ck_ys.day_diff AS INT) >= 4  --大于等于4天的备货天数
)
,ck AS (
SELECT ck_4_old.pos_store_id
      ,ck_4_old.material_code
      ,new_day.start_date
      ,TO_CHAR(DATEADD(TO_DATE(new_day.start_date,'yyyymmdd'),CAST(new_day.day_diff AS INT),'dd'),'yyyymmdd') AS end_start
      ,CAST(new_day.day_diff AS INT) AS day_diff      
      ,CAST(ck_4_old.day_diff AS INT) AS day_diff_old
      ,new_day.parent_category_id
FROM ck_4_old
JOIN new_day
  ON ck_4_old.pos_store_id = new_day.pos_store_id
 AND ck_4_old.parent_category_id = new_day.parent_category_id
 AND ck_4_old.start_date = new_day.start_date
 AND ck_4_old.end_start = new_day.end_start
WHERE rn = 1
UNION ALL 
SELECT pos_store_id
      ,material_code
      ,start_date
      ,end_start
      ,CAST(day_diff AS INT) AS day_diff   
      ,0 AS  day_diff_old
      ,NULL AS  parent_category_id
    FROM ck_ys
    WHERE CAST(ck_ys.day_diff AS INT) < 4
)
,table_zs AS 
(SELECT COALESCE(b.store_code,c.store_code) as store_code
       ,a.ds
       ,COALESCE(b.pos_store_id,c.pos_store_id) as pos_store_id
       ,SUM(a.forecast_qty) AS forecast_qty 
FROM alg_prd.ads_forecast_table_evaluation_di AS a 
left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b
    ON a.store_code = b.store_code 
   AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
left join argo_2.ads_algo_gyl_base_organization_day_df as c
    on a.store_code = c.store_old_code
    and c.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
WHERE a.model = 'final'
  AND a.ds >= '${bizdate30}'
  and COALESCE(b.pos_store_id,c.pos_store_id) is not null
GROUP BY COALESCE(b.store_code,c.store_code)
      ,COALESCE(b.pos_store_id,c.pos_store_id)
      ,a.ds
union 
select a.store_code,a.ds,a.pos_store_id,forecast_qty
from
(
    select store_code,forecast_date as ds,pos_store_id,sum(forecast_qty) as forecast_qty
    from argo_2.dwd_algo_table_forecast_day_di
    where ds >= '${bizdate30}' and ds < '${bizdate}'
        and to_char(DATE_ADD(to_date(ds,'yyyymmdd'),1),'yyyymmdd') = forecast_date
    group by store_code,forecast_date,pos_store_id
    union 
    select store_code,forecast_date as ds,pos_store_id,sum(forecast_qty) as forecast_qty
    from argo_2.dwd_algo_table_forecast_day_di
    where ds = '${bizdate}'
    group by store_code,forecast_date,pos_store_id
) a
join argo_2.ads_algo_gyl_base_organization_day_df b
on a.pos_store_id = b.pos_store_id
and b.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)
,mb AS (
    SELECT ck.pos_store_id AS shop_id
      ,table_zs.store_code
      ,ck.material_code
      ,ck.start_date
      ,ck.end_start
      ,ck.day_diff
      ,ck.day_diff_old
      ,SUM(table_zs.forecast_qty) AS forecast_qty --预测桌数 
FROM ck
JOIN table_zs
     ON ck.pos_store_id = table_zs.pos_store_id
    AND REPLACE(SUBSTR(DATEADD(TO_DATE(ck.start_date,'yyyymmdd'),2,'dd'),1,10),'-','') <= table_zs.ds
    AND REPLACE(SUBSTR(DATEADD(TO_DATE(ck.end_start,'yyyymmdd'),2,'dd'),1,10),'-','') > table_zs.ds
WHERE day_diff > 1
GROUP BY ck.pos_store_id
      ,table_zs.store_code
      ,ck.material_code
      ,ck.start_date
      ,ck.end_start
      ,ck.day_diff
      ,ck.day_diff_old
)
,m_type AS (
    SELECT material_code 
      ,MAX(parent_category_id) AS parent_category_id 
      ,MAX(parent_category_name) AS parent_category_name
FROM udi.ods_chain_scm_material_category_rel_df
WHERE ds = max_pt('udi.ods_chain_scm_material_category_rel_df')
  --AND parent_category_name IN ('火锅底料','常温','冷冻')
GROUP BY material_code
)
,px AS (
    SELECT  shop_id,
            store_code,
            material_code,
            material_base_unit_code,
            store_name,
            delivery_time,
            onthewaynum_1,
            onthewaynum_2,
            onthewaynum_3,
            onthewaynum_4,
            onthewaynum_5,
            forecast_qty_1,
            forecast_qty_2,
            forecast_qty_3,
            forecast_qty_4,
            forecast_qty_5,
            row_number() OVER (PARTITION BY shop_id, material_code ORDER BY delivery_time DESC) AS rn
    FROM argo_2.dws_chain_algo_history_month_inventory_level_df AS a
    WHERE ds = '${bizdate}'
      AND delivery_time IN (2,3)
      AND NOT EXISTS(SELECT 1
                    FROM argo_2.dws_chain_algo_history_month_inventory_level_df AS b
                    WHERE b.ds = '${bizdate}'
                      AND a.shop_id = b.shop_id
                      AND a.material_code = b.material_code
                      AND b.delivery_time >= 4
                    )
),
px_new AS (
    SELECT  shop_id,
            store_code,
            material_code,
            material_base_unit_code,
            store_name,
            delivery_time,
            onthewaynum_1,
            onthewaynum_2,
            onthewaynum_3,
            onthewaynum_4,
            onthewaynum_5,
            forecast_qty_1,
            forecast_qty_2,
            forecast_qty_3,
            forecast_qty_4,
            forecast_qty_5
    FROM px
    WHERE rn = 1
)
,zc AS (
    SELECT mb.shop_id
      ,mb.store_code
      ,mb.material_code
      ,mb.start_date
      ,mb.end_start
      ,mb.day_diff
      ,mb.day_diff_old
      --,mb.parent_category_id
      ,ROUND(CASE WHEN forecast_qty <= forecast_qty_1 THEN onthewaynum_1
            WHEN forecast_qty <= forecast_qty_2 THEN onthewaynum_2
            WHEN forecast_qty <= forecast_qty_3 THEN onthewaynum_3
            WHEN forecast_qty <= forecast_qty_4 THEN onthewaynum_4
            WHEN forecast_qty <= forecast_qty_5 THEN onthewaynum_5
            WHEN forecast_qty > forecast_qty_5 AND mb.day_diff IN (2,3) THEN onthewaynum_5--*1.2
            WHEN forecast_qty > forecast_qty_5 AND CAST(mb.day_diff AS INT)>=4 THEN onthewaynum_5--*1.1
             END,4) AS onthewaynum
      ,m_type.parent_category_id 
      ,m_type.parent_category_name
FROM mb
JOIN argo_2.dws_chain_algo_history_month_inventory_level_df AS b
  ON mb.shop_id = b.shop_id
 AND mb.material_code = b.material_code
 AND IF(mb.day_diff>=4,4,mb.day_diff) = b.delivery_time
 AND b.ds = '${bizdate}'
JOIN m_type
  ON mb.material_code = m_type.material_code
JOIN argo_2.ads_algo_gyl_base_organization_day_df AS st  
  ON mb.shop_id = st.pos_store_id
   AND st.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
   --AND st.store_name LIKE '%福州%'
WHERE mb.start_date IN ('${today}','${today_1}') 
  --AND mb.day_diff IN (2,3)
)
INSERT OVERWRITE TABLE argo_2.dws_chain_algo_next_frequency_forecast_df PARTITION(ds = '${bizdate}')
SELECT shop_id
      ,store_code
      ,material_code
      ,start_date
      ,end_start
      ,day_diff
      ,onthewaynum
      ,parent_category_id 
      ,parent_category_name
      --,day_diff_old
FROM zc
UNION ALL 
SELECT mb.shop_id
      ,mb.store_code
      ,mb.material_code
      ,mb.start_date
      ,mb.end_start
      ,mb.day_diff
      ,ROUND(CASE WHEN forecast_qty <= forecast_qty_1 THEN onthewaynum_1
            WHEN forecast_qty <= forecast_qty_2 THEN onthewaynum_2
            WHEN forecast_qty <= forecast_qty_3 THEN onthewaynum_3
            WHEN forecast_qty <= forecast_qty_4 THEN onthewaynum_4
            WHEN forecast_qty <= forecast_qty_5 THEN onthewaynum_5
            WHEN forecast_qty > forecast_qty_5 AND mb.day_diff IN (2,3) THEN onthewaynum_5
            WHEN forecast_qty > forecast_qty_5 AND CAST(mb.day_diff AS INT)>=4 THEN onthewaynum_5
             END,4) AS onthewaynum
      ,m_type.parent_category_id 
      ,m_type.parent_category_name
      --,day_diff_old
FROM mb
JOIN px_new AS b
  ON mb.shop_id = b.shop_id
 AND mb.material_code = b.material_code
 --AND mb.day_diff = b.delivery_time
JOIN m_type
  ON mb.material_code = m_type.material_code
JOIN argo_2.ads_algo_gyl_base_organization_day_df AS st  
  ON mb.shop_id = st.pos_store_id
   AND st.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
   --AND st.store_name LIKE '%福州%'
WHERE mb.start_date IN ('${today}','${today_1}') 
  AND CAST(mb.day_diff AS INT) > 3
  AND NOT EXISTS(SELECT 1
                FROM zc
                WHERE mb.shop_id = zc.shop_id
                  AND mb.material_code = zc.material_code
                )
;



-- CREATE TABLE IF NOT EXISTS argo_2.dws_chain_algo_next_frequency_forecast_df(
-- 	shop_id STRING COMMENT '门店ID',
-- 	 store_code STRING COMMENT '门店code',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 start_date STRING COMMENT '开货日期',
-- 	 end_start STRING COMMENT '截止日期',
-- 	 day_diff STRING COMMENT '备货天数',
-- 	 onthewaynum STRING COMMENT '备货数量(基本单位)',
-- 	 parent_category_id STRING COMMENT '物料类别编码',
-- 	 parent_category_name STRING COMMENT '物料类别名称'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='未来备货目标库存数据');