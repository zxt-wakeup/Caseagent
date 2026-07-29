--@exclude_input=udi.ods_chain_makt_df
--@exclude_input=udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
--odps sql 
--********************************************************************--
--create time:2025-10-17 19:18:08
--********************************************************************--

-- create table if not EXISTS argo_2.dwd_jxc_store_material_sale_data_df(
--     pos_store_id STRING COMMENT 'pos门店id',
--     store_code string comment '门店编码',
--     store_name string comment '门店名称',
--     material_code string comment '物料编码',
--     material_name string comment '物料名称',
--     material_sale string comment '物料销售情况(物料7日均销、14日均销json)',
--     new_material_flag string comment '新品标识',
--     new_material_json string comment '新品昨日销量'
-- )
-- COMMENT '物料销售数据(7、14日均销，新品销量)'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- );


with 
material AS (
    SELECT 
        pos_store_id,dish_code,material_code,material_name,standard_name,stock_usage
        ,stock_unit_code,stock_unit,dish_unicode,standard_relate_id
    FROM (
        SELECT 
            a.pos_store_id,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
            ,b.stock_unit_code,b.stock_unit,b.dish_unicode,b.standard_relate_id
            ,ROW_NUMBER() OVER(PARTITION BY pos_store_id,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS double) DESC) rn1
        FROM (
            SELECT pos_store_id,store_code,dish_code,bom_relate_id
            FROM argo_2.dwd_bom_relate_view_df
            where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
        ) a 
        INNER JOIN (
            SELECT 
                bom_relate_id_b AS bom_relate_id,materia_relate_id,material_code,material_name_b AS material_name,standard_name,standard_relate_id
                ,stock_usage,stock_unit,stock_unit_code,dish_unicode
            FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
            WHERE ds = Max_pt('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
        ) b
        ON  a.bom_relate_id = b.bom_relate_id
            
    )
    WHERE rn1 = 1
),
dish_sale AS (
    SELECT a.pos_store_id, a.dish_unicode, SUM(NVL(b.sale_quantity,0)) AS sale_quantity, a.ds_date AS ds
    FROM (
        SELECT pos_store_id, dish_unicode, mdm_dish_id, ds AS ds_date
        FROM cmdm.dim_itm_dish
        WHERE dish_type IN ('1','2') 
            AND is_delete = 'N' 
            AND ds >= '${biz-14}' 
            AND ds <= '${bizdate}'
    ) a 
    LEFT JOIN (
        SELECT dish_connect_stan_id, CAST(SUM(sale_quantity) AS BIGINT) AS sale_quantity, ds AS ds_date
        FROM edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds >= '${biz-14}' 
            AND ds <= '${bizdate}'
        GROUP BY dish_connect_stan_id, ds
    ) b
    ON a.mdm_dish_id = b.dish_connect_stan_id 
        AND a.ds_date = b.ds_date
    WHERE NVL(b.sale_quantity,0) > 0
    GROUP BY a.pos_store_id, a.dish_unicode, a.ds_date
),
material_sale_view as (
    SELECT 
        material_code,pos_store_id,stock_unit_code
        ,ROUND(SUM(IF(ds >= '${biz-7}',sale_quantity,0)) / 7,2) AS avg_sale_7
        ,ROUND(SUM(sale_quantity) / 14,2) AS avg_sale_14
    FROM (
        SELECT 
            b.material_code,a.pos_store_id,b.stock_unit_code,a.ds
            ,SUM(a.sale_quantity * b.stock_usage) AS sale_quantity
        FROM dish_sale a 
        INNER JOIN material b 
        ON a.pos_store_id = b.pos_store_id 
            and a.dish_unicode = b.dish_unicode
        GROUP BY 
            b.material_code,a.pos_store_id,b.stock_unit_code,a.ds 
    ) a 
    GROUP BY 
        material_code,pos_store_id,stock_unit_code
),
material_safe_day_view as (
    -- SELECT
    --     CAST(CAST(a.matnr AS BIGINT) AS STRING) as material_code, 
    --     b.maktx as material_name,
    --     meins as material_base_unit_code,
    --     mhdhb as safe_day
    -- FROM udi.ods_chain_mara_df a 
    -- LEFT JOIN udi.ods_chain_makt_df b
    -- on a.matnr = b.matnr and a.ds=b.ds
    -- WHERE a.ds='${bizdate}'
    select material_code,max(cast(safe_day as DOUBLE)) as safe_day
    from argo_2.dwd_jxc_store_material_base_df
    where ds=max_pt('argo_2.dwd_jxc_store_material_base_df')
    group by material_code
),
inputMaterialSale AS (
    SELECT  pos_store_id
        ,material_code
        ,safe_day
        ,TO_JSON(map('material_sale',
                NAMED_STRUCT('stock_unit_code',stock_unit_code,
                            'avg_sale_7',avg_sale_7,
                            'avg_sale_14',avg_sale_14))
        ) AS material_sale
    FROM (
        SELECT  a.material_code,pos_store_id,stock_unit_code,avg_sale_7,avg_sale_14,b.safe_day
            ,ROW_NUMBER() OVER (PARTITION BY a.material_code,a.pos_store_id,b.safe_day ORDER BY a.avg_sale_7 DESC,a.avg_sale_14 DESC) AS rn
        FROM (
            SELECT  
                material_code,
                pos_store_id,
                stock_unit_code,
                avg_sale_7,
                avg_sale_14
            FROM material_sale_view
            GROUP BY material_code,pos_store_id,stock_unit_code,avg_sale_7,avg_sale_14
        ) a
        JOIN  material_safe_day_view b
        ON a.material_code = b.material_code
    ) tmp
    WHERE   rn = 1
),
materialflag as (
    SELECT 
        pos_store_id,
        material_code,
        is_type AS new_material_flag,  -- 字段重命名
        TO_JSON(
            NAMED_STRUCT(
            'new_material_flag', is_type,
            'sale_quantity', sale_quantity,
            'rate', rate
            )
        ) AS new_material_json
    FROM argo_2.dws_algo_new_material_sale_trend_df
    WHERE ds = MAX_PT('argo_2.dws_algo_new_material_sale_trend_df')
)


insert overwrite table argo_2.dwd_jxc_store_material_sale_data_df partition(ds='${bizdate}')
select t1.pos_store_id,
    t1.store_code,
    t1.store_name,
    t1.material_code,
    t1.material_name,
    t2.material_sale,
    t3.new_material_flag,
    t3.new_material_json
from 
(
    select *
    from argo_2.dwd_jxc_store_material_base_df
    where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
) t1
left join inputMaterialSale t2
on t1.pos_store_id = t2.pos_store_id and t1.material_code = t2.material_code
left join materialflag t3
on t1.pos_store_id = t3.pos_store_id and t1.material_code = t3.material_code
;