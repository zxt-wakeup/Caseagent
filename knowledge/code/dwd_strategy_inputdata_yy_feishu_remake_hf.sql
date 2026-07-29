--odps sql 
--********************************************************************--
--create time:2025-09-28 10:19:10
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as(
select 
    replace(substr(col1_new,1,10),'-','') as col1_new,
    'X' as ind  lateral view explode(sequence(cast(TO_DATE(${today}, 'yyyymmdd') as DATETIME ),
    cast(TO_DATE(${today90}, 'yyyymmdd') as DATETIME ), interval 1 DAY )) adTable as col1_new
            )
,
table2 as(
SELECT COLLECT_LIST(col1_new) as col1_new from (select cast(col1_new as string) from table1))
,
table3 as(  --- 潜在的风险
SELECT  
        pos_store_id
        ,material_code
        ,order_date_source
        ,order_date
        ,(select col1_new from table2) as col1_new
FROM    argo_2.dwd_jxc_scm_store_material_order_freq_hf
WHERE   ds = MAX_PT('argo_2.dwd_jxc_scm_store_material_order_freq_hf')
)

,intellgient_ordeing_order_freq as (
    select a.pos_store_id
        ,c.store_code
        ,c.store_name
        ,a.material_code
        ,order_date_source
        ,order_date
        ,consist_json_order_conf(order_date,col1_new) as order_freq
        ,b.material_name
        ,b.category_name
        from table3 a
        left join(
            SELECT
                store_code,
                pos_store_id,
                store_name
                FROM argo_2.ads_algo_gyl_base_organization_day_df
                WHERE ds =MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')) c 
                on a.pos_store_id=c.pos_store_id
        inner join (select 
                    pos_store_id,material_code,store_name,material_name,category_name 
                    from argo_2.dwd_jxc_store_material_base_df
                    where ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
                    GROUP BY pos_store_id,material_code,store_name,material_name,category_name
                    ) b 
                    on a.material_code = b.material_code 
                    and a.pos_store_id = b.pos_store_id
)
,
--下线，从开货店物料取work_time
-- ,inputMaterialThawTime AS (
--     SELECT 
--         material_code,
--         stockpile_type,
--         thaw_time 
    -- FROM argo_2.src_algo_material_recommend_thawtime_df
--     WHERE ds = MAX_PT('argo_2.src_algo_material_recommend_thawtime_df')
-- ),
---- 目标库存强配数据  下线
-- materialManual AS (
-- SELECT store_name,material_name,order_result as order_result_manual
-- FROM argo_2.src_algo_material_recommend_manual_df
--  WHERE ds = MAX_PT('argo_2.src_algo_material_recommend_manual_df')
--  AND status = 'Y' AND REPLACE(order_date,'/','') >= '${today}')
 -- 物料优先级回抽，没用，下掉
 
--  materialPrioity AS (
-- SELECT store_name AS shop_name,materia_relate_id,prioity_type,material_code,prioity 
-- FROM alg_prd.src_algo_material_recommend_prioity_df
-- WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_prioity_df'))
-- 果蔬保鲜黑名单，-- 没有数据
-- ,
-- shortBlack as (
-- SELECT material_code,1 AS short_black FROM alg_prd.src_algo_material_recommend_short_black_df
-- WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_short_black_df')),
-- 供应商信息 下线
materialMinQuantity as (
SELECT 
  shop_name,
  TO_JSON(
    NAMED_STRUCT(
      'supplier', COLLECT_LIST(
        NAMED_STRUCT(
          'supplier', supplier,
          'material_code', material_code,
          'source_code', source_code,
          'min_quantity', min_quantity
        )
      )
    )
  ) AS supplier
FROM (
  SELECT 
    store_name AS shop_name,
    supplier,
    material_code,
    sourceCode AS source_code,
    min_quantity
  FROM argo_2.src_algo_material_min_quantity_df
  WHERE ds = MAX_PT('argo_2.src_algo_material_min_quantity_df')
) tmp
GROUP BY shop_name),

-- # 抄码冻品最小起做量数据

-- materialMinQty as (
-- SELECT store_name,material_code,spec as min_spec,unit as min_unit 
-- FROM  argo_2.src_algo_material_recommend_min_qty_df WHERE ds = MAX_PT('argo_2.src_algo_material_recommend_min_qty_df'))
-- ,

new_old_store as (
    select store_name,store_old_name,pos_store_id
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
),
--早截单标识
cutoff as (
    -- select COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id,
    --     category_name,max(cutoff_flag) as cutoff_flag
    -- from (
    --     SELECT shop_name,category_name,1 AS cutoff_flag FROM argo_2.src_algo_material_recommend_cutoff_df
    --     WHERE ds = MAX_PT('argo_2.src_algo_material_recommend_cutoff_df')
    -- ) t1
    -- left join new_old_store t2
    -- on t1.shop_name = t2.store_name
    -- left join new_old_store t3
    -- on t1.shop_name = t3.store_old_name
    -- group by COALESCE(t2.pos_store_id,t3.pos_store_id),category_name
    select pos_store_id,material_code,1 as cutoff_flag
    from argo_2.dwd_jxc_cutoff_material_deal_df
    where ds = max_pt('argo_2.dwd_jxc_cutoff_material_deal_df')
)


INSERT OVERWRITE table argo_2.dwd_strategy_inputdata_yy_feishu_remake_hf PARTITION(ds=${todayhh})
select  a.pos_store_id
        ,a.store_code
        ,a.store_name
        ,a.material_code
        ,a.order_date
        ,a.order_freq
        ,a.material_name
        ,a.category_name
        -- ,'0' as short_black
        -- ,b.stockpile_type
        -- ,b.thaw_time
        -- ,c.order_result_manual
        ,d.supplier
        -- ,e.min_spec
        -- ,e.min_unit
        ,f.cutoff_flag
from intellgient_ordeing_order_freq a
-- left join inputMaterialThawTime b 
-- on a.material_code = b.material_code
-- left join materialManual c 
-- on a.store_name = c.store_name
-- and a.material_name = c.material_name
left join materialMinQuantity d 
on a.store_name = d.shop_name
-- left join materialMinQty e 
-- on a.store_name = e.store_name 
-- and a.material_code = e.material_code
left join cutoff f 
on a.pos_store_id = f.pos_store_id
and a.material_code = f.material_code
;



-- CREATE TABLE IF NOT EXISTS argo_2.dwd_strategy_inputdata_yy_feishu_remake_hf(
-- 	pos_store_id STRING COMMENT '门店ID',
-- 	 store_code STRING COMMENT '门店编码',
--      store_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
--     order_date STRING COMMENT '订货日期',
--     order_freq string comment '开货频率',
--     material_name string comment '物料名称',
--     category_name string comment '类别名称',
--     -- short_black string comment '黑名单',
--     -- stockpile_type STRING COMMENT '库存类型',
--     -- thaw_time STRING COMMENT '解冻时间',
--     -- order_result_manual DOUBLE COMMENT '手动订单结果',
--     supplier STRING COMMENT '供应商',
-- 	--  min_spec STRING COMMENT '最小规格',
-- 	--  min_unit STRING COMMENT '最小单位',
--      cutoff_flag INT COMMENT '早截单标志'
--      ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='飞书回抽基本数据') 
-- LIFECYCLE 100;
