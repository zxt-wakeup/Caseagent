--odps sql 
--********************************************************************--
--create time:2025-09-22 14:25:04
--********************************************************************--
with 
store as (
select 
    store_code,
    store_name,
    pos_store_id,
    sap_store_id,
    customer_code
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = '${todayhh}'
)

,order_item AS 
(
    SELECT  t.order_code
            ,t.customer_code
            ,t.delivery_date
            ,t.create_time
            ,t.unit_no
            ,t.unit_name
            ,t.last_modifier_time
            ,t.sap_product_code
            ,product_name
            ,SUM(t.total_real_ship_num) AS total_real_ship_num_sum
    FROM    (
                SELECT  b.order_code
                        ,b.customer_code
                        ,b.delivery_date
                        ,b.create_time
                        ,a.unit_no
                        ,a.unit_name
                        ,a.last_modifier_time
                        ,a.sap_product_code
                        ,a.product_name
                        ,a.real_ship_num AS total_real_ship_num
                FROM    (
                            SELECT  order_code
                                    ,sap_product_code
                                    ,SUM(NVL(real_ship_num,order_num)) AS real_ship_num
                                    ,unit_no
                                    ,unit_name
                                    ,last_modifier_time
                                    ,product_name
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = '${today}'
                            AND     hh = ${hour}
                            and     item_status <> 'cancel'
                            GROUP BY order_code
                                     ,sap_product_code
                                     ,unit_no
                                     ,unit_name
                                     ,last_modifier_time
                                     ,product_name
                        ) a
                INNER JOIN  (
                                SELECT  order_code
                                        ,customer_code
                                        ,delivery_date
                                        ,create_time
                                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                                WHERE   ds = '${today}'
                                AND     hh = ${hour}
                                AND     order_status <> 'cancel'
                                AND     create_time <= delivery_date
                            ) b
                ON      a.order_code = b.order_code
                -- WHERE   REPLACE(SUBSTR(b.delivery_date,1,10),'-','') = '${today}'
            ) t
    GROUP BY t.order_code
             ,t.customer_code
             ,t.delivery_date
             ,t.create_time
             ,t.unit_no
             ,t.unit_name
             ,t.last_modifier_time
             ,t.sap_product_code
             ,product_name
)
,unit_data AS 
(
    SELECT  DISTINCT material_code -- 物料编码
            ,material_name -- 物料名称
            ,material_base_unit_code -- 物料基本单位
            ,material_base_unit_name
            ,material_unit_code -- 物料开货单位编码
            ,unit_denominator -- 开货单位转基本单位分母
            ,unit_molecule -- 开货单位转基本单位分子
    FROM    alg_prd.dwd_jxc_scm_stock_material_unit_df t1
    WHERE   ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
)
,real_order1 AS 
(
    -- 做单位处理
    SELECT  t1.order_code
            ,t1.customer_code
            ,REPLACE(SUBSTR(t1.delivery_date,1,10),'-','') AS delivery_date
            ,REPLACE(SUBSTR(t1.create_time,1,10),'-','') AS create_time
            ,t1.unit_no
            ,t1.unit_name
            ,t1.last_modifier_time
            ,t2.material_base_unit_code
            ,t2.material_base_unit_name
            ,t1.product_name
            ,t1.total_real_ship_num_sum as open_num
            ,t1.sap_product_code AS material_code --,t1.total_real_ship_num_sum
            ,CAST(NVL(t2.unit_molecule / t2.unit_denominator,0) AS DOUBLE) AS standard_quantity --转基本单位的理论规格
            ,CAST(NVL(t1.total_real_ship_num_sum * t2.unit_molecule / t2.unit_denominator,0) AS DOUBLE) AS real_order
            ,t3.store_code
            ,t3.store_name
            ,t3.pos_store_id
    FROM    order_item t1 -- 明细表
    LEFT JOIN unit_data t2
    ON      t1.sap_product_code = t2.material_code
    AND     t1.unit_no = t2.material_unit_code
    LEFT JOIN store t3
    ON      t1.customer_code = t3.customer_code
    WHERE   t1.total_real_ship_num_sum > 0
)
INSERT OVERWRITE TABLE argo_2.ads_gyl_real_order_num_item_hi PARTITION (ds = ${today},hh = ${hour})
    SELECT  
            customer_code
            ,store_code
            ,store_name
            ,pos_store_id
            ,material_code
            ,delivery_date
            ,create_time
            ,last_modifier_time
            ,CAST(open_num AS DOUBLE) AS open_num
            ,unit_no
            ,unit_name
            ,material_base_unit_name
            ,material_base_unit_code
            ,SUM(real_order) AS real_order
            ,product_name

    FROM    real_order1
    GROUP BY 
            customer_code
            ,store_code
            ,store_name
            ,pos_store_id
            ,material_code
            ,delivery_date
            ,create_time
            ,open_num
            ,unit_no
            ,unit_name
            ,last_modifier_time
            ,material_base_unit_name
            ,product_name
            ,material_base_unit_code
            ;




--  CREATE TABLE IF NOT EXISTS argo_2.ads_gyl_real_order_num_item_hi(
--      customer_code STRING COMMENT '客户编码', 
-- 	store_code STRING COMMENT '门店编码',
-- 	store_name STRING COMMENT '门店名称',
--     pos_store_id STRING COMMENT 'POS门店编码',
--     material_code STRING COMMENT '物料编码',
--     delivery_date STRING COMMENT '物料名称',
--     create_time STRING COMMENT '创建时间',
--     last_modifier_time STRING COMMENT '更新时间',
--     open_num DOUBLE COMMENT '开货数量',
--     unit_no STRING COMMENT '开货单位编码',
--     unit_name STRING COMMENT '开货单位名称',
--     material_base_unit_name STRING COMMENT '基本单位单位名称',
--     material_base_unit_code STRING COMMENT '基本单位单位编码',
--     real_order DOUBLE COMMENT '基本单位订货数',
--     product_name STRING COMMENT '产品名称'
-- )
-- COMMENT '内销订单表-转基本单位开货量'
-- PARTITIONED BY (ds STRING,
-- 	 hh STRING)
-- LIFECYCLE 365
-- ;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_gyl_real_order_num_item_hi(
-- 	customer_code STRING COMMENT '蜀海门店编码',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 pos_store_id STRING COMMENT 'POS门店编码',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 delivery_date STRING COMMENT '到货时间',
-- 	 create_time STRING COMMENT '创建时间',
-- 	 last_modifier_time STRING COMMENT '更新时间',
-- 	 open_num DOUBLE COMMENT '开货数量',
-- 	 unit_no STRING COMMENT '开货单位编码',
-- 	 unit_name STRING COMMENT '开货单位名称',
-- 	 material_base_unit_name STRING COMMENT '基本单位单位名称',
-- 	 material_base_unit_code STRING COMMENT '基本单位单位编码',
-- 	 real_order DOUBLE COMMENT '基本单位订货数',
-- 	 product_name STRING COMMENT '产品名称'
-- ) 
-- PARTITIONED BY (ds STRING,
-- 	 hh STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='内销订单表-转基本单位开货量') 
-- LIFECYCLE 30;

