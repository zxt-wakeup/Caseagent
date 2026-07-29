--@exclude_input=argo_2.dwd_dishnew_bom_material_df
--@exclude_input=udi.ods_supply_td_shop_df
--@exclude_input=cmdm.dim_pub_store_basic_lite
--@exclude_input=argo_2.src_feishu_dwd_dish_new_df
--@exclude_input=alg_prd.ads_open_dish_off_di
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=udi.manual_feishu_jm_store_mapping
--odps sql 
--********************************************************************--
--create time:2025-11-07 15:48:51
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_algo_dish_new_days_type_df(
-- 	shop_id STRING COMMENT '门店id',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 updown_time STRING COMMENT '上架时间',
-- 	 dish_updown_type STRING COMMENT '上架类型',
-- 	 dish_dd STRING COMMENT '新品已售天数',
-- 	 dish_new_online_dd STRING COMMENT '新品上线天数',
-- 	 is_new_type STRING COMMENT '新品类型：1有销售记录，2有对标品，3纯新品'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='新品销售天数和类型');

WITH store AS (
    SELECT 
        store_code,store_name,pos_store_id,sap_store_id
        ,customer_code as code,city_name,store_old_code,NVL(city_code,1) AS city_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)
,material AS (
    SELECT  a.pos_store_id
        ,a.store_name shop_name
        ,a.material_code
        ,a.material_name
        ,b.store_code
        ,b.code as customer_code
    FROM (
        select *
        from argo_2.dwd_jxc_store_material_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df') 
    ) A
    left JOIN store b
    ON a.pos_store_id = b.pos_store_id
    GROUP BY a.pos_store_id,a.store_name,a.material_code,a.material_name,b.store_code,b.code
),
 table1 AS (
    select dish_updown_type
            ,updown_time
            ,process_type
            ,COALESCE(t2.store_code,t3.store_code) as store_code 
            ,COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
            ,COALESCE(t2.store_name,t3.store_name) as store_name 
            ,dish_code 
            ,dish_name 
            ,material_code
            ,material_name
            ,ds
    from (
        SELECT  dish_updown_type
            ,updown_time
            ,process_type
            ,store_code 
            ,store_name 
            ,dish_code 
            ,dish_name 
            ,material_code
            ,material_name
            ,SUBSTRING(ds, 1, 8) as ds
        FROM alg_prd.ads_open_dish_off_di
        where SUBSTRING(ds, 1, 8) >=  TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-14,'dd'),'yyyymmdd')
            AND dish_updown_type = '门店上架'
    ) t1
    left join store t2
    on t1.store_code = t2.store_code
    left join store t3
    on t1.store_code = t3.store_old_code
)
,ranked AS (
    SELECT 
        *,
        ROW_NUMBER() OVER (
            PARTITION BY pos_store_id, material_code
            ORDER BY updown_time DESC
        ) as rn
    FROM table1
)
,rank1 as (
    select * from ranked where rn = 1
),
table_day AS (  -- 售卖天数
    select COALESCE(t2.store_code,t3.store_code) as store_code 
        ,COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
        ,COALESCE(t2.store_name,t3.store_name) as store_name 
        ,dish_code
        ,dish_name
        ,dish_dd
    from (
        SELECT  store_code
                ,store_name
                ,dish_code
                ,dish_name
                ,dish_dd
        FROM argo_2.src_feishu_dwd_dish_new_df
        WHERE ds = MAX_PT('argo_2.src_feishu_dwd_dish_new_df')
    ) t1
    left join store t2
    on t1.store_code = t2.store_code
    left join store t3
    on t1.store_code = t3.store_old_code
)
,dish_material as (
    SELECT pos_store_id,dish_code,material_code
    FROM (
        SELECT a.pos_store_id,a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
            ,b.stock_unit_code,b.stock_unit --物料单位
            ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
            ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS double) DESC) rn1
        FROM (
            SELECT pos_store_id,store_code,dish_code,bom_relate_id
            FROM argo_2.dwd_bom_relate_view_df
            where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
        ) a 
        INNER JOIN (
            SELECT 
                bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                ,priority
            FROM udi.src_aidish_pro_bom_stock_consume_df 
            WHERE ds = '${bizdate}' AND status = 'Y' AND dr ='N'
        ) b
        ON a.bom_relate_id = b.bom_relate_id
        -- AND a.rn = 1
    )
    WHERE rn1 = 1
    GROUP BY pos_store_id,dish_code,material_code
)
,table2 as (
    SELECT sub.pos_store_id,
        sub.store_code,
       sub.store_name,
       sub.dish_code,
       sub.dish_name,
       sub.dish_dd,
       sub.material_code
    FROM (
        SELECT a.pos_store_id,
            a.store_code,
           a.store_name,
           a.dish_code,
           a.dish_name,
           a.dish_dd,
           b.material_code,
           ROW_NUMBER() OVER (PARTITION BY a.pos_store_id, b.material_code ORDER BY a.dish_dd ASC) AS rn
        FROM table_day a
        LEFT JOIN dish_material b
        ON a.dish_code = b.dish_code
        AND a.pos_store_id = b.pos_store_id
    ) AS sub
    WHERE sub.rn = 1
)


---------------
,result as  (
    select 
        a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,b.dish_updown_type
        ,b.updown_time
        ,b.process_type
        ,b.store_name 
        ,b.dish_code 
        ,b.dish_name 
    from material a
    left join rank1 b
    on a.pos_store_id = b.pos_store_id
    and a.material_code = b.material_code
)
,result1 as(
    select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,a.dish_updown_type
        ,a.updown_time
        ,a.process_type
        ,t2.dish_dd
        ,a.dish_code
        ,a.dish_name
    from result a
    left join table2 t2
    on a.pos_store_id = t2.pos_store_id
    and a.material_code = t2.material_code
)
 ,result2 as (
    SELECT 
        r.dish_updown_type,
        r.updown_time,
        r.process_type,
        r.pos_store_id,
        r.shop_name,
        r.dish_name,
        r.dish_code,
        r.material_code,
        r.material_name,
        r.store_code,
        r.dish_dd,
        CASE 
            when DATEDIFF(
                TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
                TO_DATE(updown_time)) < 0 THEN '未上架'
            when DATEDIFF(
                TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
                TO_DATE(updown_time)) BETWEEN 0 AND 3 THEN '0-3天'
            when DATEDIFF(
                TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
                TO_DATE(updown_time)) BETWEEN 3 AND 7 THEN '3-7天'
            when DATEDIFF(
                TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
                TO_DATE(updown_time)) BETWEEN 7 AND 14 THEN '7-14天'
            when DATEDIFF(
                TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
                TO_DATE(updown_time)) >= 15 THEN '>=15天'
            ELSE NULL
        END AS dish_new_online_dd
    FROM result1 r   
)
  
INSERT OVERWRITE TABLE argo_2.dwd_algo_dish_new_days_type_df PARTITION (ds = '${todayhh}')
select a.pos_store_id,
    a.store_code,
    a.material_code,
    a.material_name,
    a.updown_time,
    a.dish_updown_type,
    a.dish_dd,                  --新品已售天数
    a.dish_new_online_dd,       --新品上线天数
    b.is_new_type                --新品类型：1有销售记录，2有对标品，3纯新品
from result2 a
left join (
    select pos_store_id,store_code,material_code,material_name,is_type as is_new_type,if_buffer
    from argo_2.dwd_dishnew_bom_material_df
    where ds=MAX_PT('argo_2.dwd_dishnew_bom_material_df')
) b
on a.pos_store_id=b.pos_store_id
and a.material_code=b.material_code
;