--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--odps sql 
--********************************************************************--
--创建时间:2026-05-16 21:39:42
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--


--********************************************************************--
-- 日维度订货门店物料价格表
-- 参数：${today} 订单业务日期 yyyymmdd
-- 说明：每天只扫当天订单分区，落一张轻量日表，供 material_stock_detail 读取近30日窗口
--********************************************************************--

SET odps.sql.type.system.odps2 = TRUE;


-- DROP TABLE IF EXISTS argo_2_dev.dwd_jxc_order_store_material_price_df;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_order_store_material_price_df(
--     customer_code STRING COMMENT '客户编码',
--     store_code STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
--     pos_store_id STRING COMMENT 'pos门店id',
--     city_code STRING COMMENT '城市编码',
--     city_name STRING COMMENT '城市名称',
--     material_code STRING COMMENT '物料编码',
--     price DOUBLE COMMENT '当天该客户物料最近一次有效开货单价',
--     create_time STRING COMMENT '当天该客户物料最近一次有效开货时间',
--     unit_no STRING COMMENT '当天该客户物料最近一次有效开货单位',
--     base_unit_price DOUBLE COMMENT '当天该客户物料最近一次有效开货单价（转基本单位）'

-- )
-- COMMENT '日维度订货客户/门店物料价格'
-- PARTITIONED BY (
--     ds STRING COMMENT '订单业务日期yyyymmdd'
-- );

WITH
store_org AS (
    SELECT  store_code
            ,store_name
            ,pos_store_id
            ,customer_code
            ,city_code
            ,city_name
    FROM    (
                SELECT  store_code
                        ,store_name
                        ,pos_store_id
                        ,customer_code
                        ,city_code
                        ,city_name
                        ,ROW_NUMBER() OVER (
                            PARTITION BY customer_code
                            ORDER BY store_code
                                    ,pos_store_id
                        ) AS rn
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                AND     customer_code IS NOT NULL
            ) t
    WHERE   rn = 1
)
,order_item_line AS (
    SELECT  sap_product_code AS material_code
            ,customer_code
            ,create_time
            ,price
            ,storage_prop
            ,unit_no
    FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
    WHERE   ds = '${today}'
    AND     REPLACE(SUBSTR(create_time, 1, 10), '-', '') > TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'),-30,'dd'),'yyyymmdd') --最近30天的开货单
    AND     hh IN (11, 20)
    AND     item_status <> 'cancel'
    AND     customer_code IS NOT NULL
    AND     sap_product_code IS NOT NULL
    GROUP BY sap_product_code
             ,customer_code
             ,create_time
             ,price
             ,storage_prop
             ,unit_no
)

,customer_material_base AS (
    SELECT  customer_code
            ,material_code
    FROM    order_item_line
    GROUP BY customer_code
             ,material_code
)
,customer_material_price AS (
    SELECT  customer_code
            ,material_code
            ,price
            ,create_time
            ,unit_no
    FROM    (
                SELECT  customer_code
                        ,material_code
                        ,price
                        ,create_time
                        ,unit_no
                        ,ROW_NUMBER() OVER (
                            PARTITION BY customer_code, material_code
                            ORDER BY create_time DESC
                        ) AS rn
                FROM    order_item_line
                WHERE   (storage_prop <> 3 OR storage_prop IS NULL)
                AND     price is not null 
            ) t
    WHERE   rn = 1
)

,customer_material_unit_price AS (
    select cmp.customer_code
            ,cmp.material_code
            ,cmp.price
            ,cmp.create_time
            ,cmp.unit_no
            ,ROUND(cmp.price * b.unit_denominator / b.unit_molecule,4) AS base_unit_price
    FROM customer_material_price cmp
    left join (
        select distinct material_code, material_unit_code, unit_molecule, unit_denominator
        FROM  argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) b 
    ON cmp.unit_no = b.material_unit_code
    AND cmp.material_code = b.material_code
)

INSERT OVERWRITE TABLE argo_2_dev.dwd_jxc_order_store_material_price_df PARTITION (ds = '${today}')
SELECT  b.customer_code
        ,s.store_code
        ,s.store_name
        ,s.pos_store_id
        ,s.city_code
        ,s.city_name
        ,b.material_code
        ,CAST(p.price AS DOUBLE) AS price
        ,p.create_time
        ,p.unit_no
        ,CAST(p.base_unit_price AS DOUBLE) AS base_unit_price
FROM    customer_material_base b
INNER JOIN store_org s
ON      b.customer_code = s.customer_code
LEFT JOIN customer_material_unit_price p
ON      b.customer_code = p.customer_code
AND     b.material_code = p.material_code
WHERE   s.store_code IS NOT NULL
;
