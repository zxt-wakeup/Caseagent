--odps sql 
--********************************************************************--
--创建时间:2025-02-26 17:33:21
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_unintelligent_opening_df PARTITION (ds = '${todayhh}')
with realnum as(
    SELECT 
    d.sap_code          -- sap门店编码
    ,d.customer_code    -- 客户编码
    ,f.store_code       -- 门店编码 
    ,f.pos_store_id AS shopId   -- pos门店id
    ,d.sap_product_code AS material_code    -- 物料编码
    ,d.create_date
    ,d.order_storage_type 
    ,e.unit_name 
    ,e.material_base_unit_code                  
    ,cast(sum(nvl(d.real_ship_num*e.unit_molecule/e.unit_denominator,0))AS DOUBLE) as onTheWayNum  -- 在途数量
FROM (
    SELECT 
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.create_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
        ,a.order_storage_type

    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,TO_CHAR(create_time,'yyyymmdd')  AS create_date
            ,order_storage_type
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
        AND hh=(SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
        AND create_time >= TO_DATE('20250201','yyyymmdd') 
        and order_storage_type = 'RCKH'
        ) a 
    INNER JOIN (
        SELECT  
            order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
        AND hh=(SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND hh=(SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df'))
        ) c 
    ON a.customer_code = c.code
    ) d 
LEFT JOIN (
    SELECT  DISTINCT material_code -- 物料编码
            ,material_name -- 物料名称
            ,material_base_unit_code -- 物料基本单位
            ,t2.unit_name AS unit_name -- 物料基本单位名称
            ,material_unit_code -- 物料开货单位编码
            ,unit_denominator -- 开货单位转基本单位分母
            ,unit_molecule -- 开货单位转基本单位分子
    FROM    alg_prd.dwd_jxc_scm_stock_material_unit_df t1
    LEFT JOIN   (
                    SELECT  unit_code -- 基本单位编码
                            ,unit_name -- 基本单位名称
                    FROM    (
                                SELECT  unit_code
                                        ,unit_name
                                        ,ROW_NUMBER() OVER (PARTITION BY unit_code ORDER BY unit_name ) AS rn
                                FROM    (
                                            SELECT  msehi AS unit_code -- 单位编码
                                                    ,mseht AS unit_name -- 单位名称
                                            FROM    udi.ods_chain_t006a_df
                                            WHERE   ds = MAX_PT('udi.ods_chain_t006a_df')
                                            AND     spras = '1'
                                            GROUP BY msehi
                                                     ,mseht
                                        ) a
                            ) b
                    WHERE   rn = 1
                ) t2
    ON      t1.material_base_unit_code = t2.unit_code
    WHERE   ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) e 
ON d.sap_product_code = e.material_code
AND d.unit_no = e.material_unit_code
INNER JOIN (
    SELECT 
        pos_store_id    -- pos门店id
        ,store_code     -- 门店编码
        ,store_name     -- 门店名称
        ,sap_store_id   -- sap门店id
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
    ) f 
ON d.sap_code = f.sap_store_id
GROUP BY 
    d.sap_code
    ,d.customer_code
    ,f.store_code
    ,f.pos_store_id
    ,d.sap_product_code
    ,d.create_date
    ,d.order_storage_type
    ,e.unit_name
    ,e.material_base_unit_code
),

all_data AS (
    SELECT *
    FROM alg_prd.ads_material_recommend_num_result_di
    WHERE ds BETWEEN '20250201' AND '20250225'
    -- WHERE ds >= '20250201'
    -- AND substr(ds, 9, 2) = '10'
    -- AND substr(ds, 1, 8) >= '20250201'
    -- SELECT * 
    -- FROM alg_prd.ads_material_recommend_num_di
    -- WHERE ds = MAX_PT('alg_prd.ads_material_recommend_num_di')
),
check_data AS (
    SELECT store_code, store_name, material_code, material_name
    FROM alg_prd.ads_algo_material_recommend_check_df
    --WHERE ds = MAX_PT('alg_prd.ads_algo_material_recommend_check_df')
    where  substr(ds, 9, 2) = '10'
    AND substr(ds, 1, 8) >= '20250201'
    GROUP BY store_code, store_name, material_code, material_name
),
nointelligent as (
SELECT a.*
FROM all_data a
WHERE NOT EXISTS (
    SELECT 1
    FROM check_data b
    WHERE a.store_code = b.store_code
      AND a.material_code = b.material_code
)
)
,unit as(
    SELECT  DISTINCT material_code -- 物料编码
            ,material_name -- 物料名称
            ,material_base_unit_code -- 物料基本单位
            ,t2.unit_name AS unit_name -- 物料基本单位名称
            ,material_unit_code -- 物料开货单位编码
            ,unit_denominator -- 开货单位转基本单位分母
            ,unit_molecule -- 开货单位转基本单位分子
    FROM    alg_prd.dwd_jxc_scm_stock_material_unit_df t1
    LEFT JOIN   (
                    SELECT  unit_code -- 基本单位编码
                            ,unit_name -- 基本单位名称
                    FROM    (
                                SELECT  unit_code
                                        ,unit_name
                                        ,ROW_NUMBER() OVER (PARTITION BY unit_code ORDER BY unit_name ) AS rn
                                FROM    (
                                            SELECT  msehi AS unit_code -- 单位编码
                                                    ,mseht AS unit_name -- 单位名称
                                            FROM    udi.ods_chain_t006a_df
                                            WHERE   ds = MAX_PT('udi.ods_chain_t006a_df')
                                            AND     spras = '1'
                                            GROUP BY msehi
                                                     ,mseht
                                        ) a
                            ) b
                    WHERE   rn = 1
                ) t2
    ON      t1.material_base_unit_code = t2.unit_code
    WHERE   ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) 

SELECT 
    COALESCE(t1.store_code, t2.store_code) as store_code,
    t1.shopname,
    COALESCE(t1.material_code, t2.material_code) as material_code,
    t1.material_name,
    t1.recommendnum,
    cast(sum(nvl(t1.recommendnum*e.unit_molecule/e.unit_denominator,0))AS DOUBLE) as recommendnum_unit_num,
    --cast((nvl(t1.recommendnum*e.unit_molecule/e.unit_denominator,0))AS DOUBLE) as recommendnum_unit,
    e.unit_name as recommendunit,
    t1.recommendunitcode,
    nvl(t2.onTheWayNum,0) as onTheWayNum,
    t2.unit_name,
    t2.material_base_unit_code,
    t1.orderdate,
    t2.create_date
    -- e.unit_molecule,
    -- e.unit_denominator
FROM nointelligent t1
full JOIN realnum t2
    ON t1.store_code = t2.store_code
   AND t1.material_code = t2.material_code
   and t1.orderdate = t2.create_date
 -- WHERE t2.onTheWayNum > 0
 -- ORDER BY t1.store_code,t1.material_code
left join unit e
ON t1.material_code = e.material_code
AND t1.recommendunitcode = e.material_unit_code
GROUP BY   
    t1.store_code,
    t2.store_code,
    t2.material_code,
    t1.shopname,
    t1.material_code,
    t1.material_name,
    t1.recommendnum,
     e.unit_name,
    --t1.recommendunit,
    t1.recommendunitcode,
    t2.onTheWayNum,
    t2.unit_name,
    t2.material_base_unit_code,
    t1.orderdate,
    t2.create_date
    -- e.unit_molecule,
    -- e.unit_denominator

;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_unintelligent_opening_df(
--     store_code STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
-- 	material_code STRING COMMENT '物料名称code',
-- 	 material_name STRING COMMENT '物料名称',
--      recommendnum STRING COMMENT '推荐订货数',
--      recommendnum_unit_num STRING COMMENT '基本单位推荐订货数',
--      recommendunit STRING COMMENT '推荐订货单位',
--      recommendunitcode STRING COMMENT '推荐订货单位code',
--      onTheWayNum STRING COMMENT '在途订货数',
--      unit_name STRING COMMENT '基本单位',
-- 	 material_base_unit_code STRING COMMENT '基本单位code',
--      orderdate STRING COMMENT '算法推荐的订货日',
--      create_date STRING COMMENT '实际下单创建日期'


-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='非智能开货门店物料20250201起，推荐开货数和实际下单数对比');
-- ;
-- DROP TABLE alg_prd_dev.ads_algo_unintelligent_opening_df;
SELECT count(*)
FROM alg_prd_dev.ads_algo_unintelligent_opening_df
WHERE ds = MAX_PT('alg_prd_dev.ads_algo_unintelligent_opening_df')
and store_name LIKE '%北京%'
--and store_name='北京六十四店'
--and create_date is not NULL 

;
SELECT 
    store_name AS `门店名称`,
    COUNT(*) AS `总订单数`,
    SUM(CASE WHEN recommendnum_unit_num = onthewaynum THEN 1 ELSE 0 END) AS `推荐数与实际订货数相等的订单数`,
    (SUM(CASE WHEN recommendnum_unit_num = onthewaynum THEN 1 ELSE 0 END) * 100.0 / COUNT(*)) AS `采纳率`
FROM alg_prd_dev.ads_algo_unintelligent_opening_df
WHERE 
    ds = MAX_PT('alg_prd_dev.ads_algo_unintelligent_opening_df')
    AND store_name LIKE '%北京%'
    and (create_date is not NULL 
    or orderdate is not null)
GROUP BY store_name;