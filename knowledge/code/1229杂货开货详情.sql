
----门店 物料 上次盘点日 库存 上上次盘点日 库存 开货日天数 开货量（基本单位）  桌数 开货明细json
WITH op AS (
SELECT 
    d.sap_code          -- sap门店编码
    ,d.short_name       -- 门店简称
    ,d.customer_code    -- 客户编码
    ,f.store_code       -- 门店编码 
    ,f.store_name AS shopName   -- 门店名称
    ,f.pos_store_id AS shopId   -- pos门店id
    ,d.sap_product_code AS material_code    -- 物料编码
    ,e.material_name                        -- 物料名称
    ,d.create_date                      -- 交货日期
    ,cast(sum(nvl(d.real_ship_num*e.unit_molecule/e.unit_denominator,0))AS DOUBLE) as onTheWayNum  -- 在途数量
    ,e.material_base_unit_code AS onTheWayUnitCode  -- 在途物料基本单位编码
    ,e.unit_name AS onTheWayUnit            -- 在途物料基本单位名称
FROM (
    SELECT 
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.create_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,IF(CAST(SUBSTR(create_time,12,2) AS BIGINT ) >=8,TO_CHAR(create_time,'yyyymmdd'),TO_CHAR(dateadd(create_time,-1,'dd'),'yyyymmdd'))  AS create_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        AND create_time >= TO_DATE('20230101','yyyymmdd') 
        ) a 
    INNER JOIN (
        SELECT  
            order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        -- AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) c 
    ON a.customer_code = c.code
    ) d 
LEFT JOIN (
    SELECT 
        DISTINCT 
        material_code               -- 物料编码
        ,material_name              -- 物料名称
        ,material_base_unit_code    -- 物料基本单位
        ,t2.unit_name               -- 物料基本单位名称
        ,material_unit_code         -- 物料开货单位编码
        ,unit_denominator           -- 开货单位转基本单位分母
        ,unit_molecule              -- 开货单位转基本单位分子
    FROM edw_prd.dws_itm_scm_material_unit_conversion_df t1
    LEFT JOIN (
        SELECT 
            unit_code   -- 基本单位编码
            ,unit_name  -- 基本单位名称
        FROM (
            SELECT 
                unit_code,unit_name,ROW_NUMBER() OVER(PARTITION BY unit_code ORDER BY unit_name) AS rn  
            FROM (
                SELECT 
                    msehi AS unit_code -- 单位编码
                    ,mseht AS unit_name -- 单位名称
                FROM udi.ods_chain_t006a_df 
                WHERE ds = MAX_PT('udi.ods_chain_t006a_df')
                AND spras = '1'
                GROUP BY msehi,mseht
                )a
            )b
        WHERE rn=1
    ) t2 
    ON t1.material_base_unit_code = t2.unit_code
    WHERE ds=MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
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
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic ')
    ) f 
ON d.sap_code = f.sap_store_id
--WHERE f.store_name = '北京四十五店'
GROUP BY 
    d.sap_code
    ,d.short_name
    ,d.customer_code
    ,f.store_code
    ,f.store_name
    ,f.pos_store_id
    ,d.sap_product_code
    ,e.material_name
    ,d.create_date
    ,e.material_base_unit_code
    ,e.unit_name
)
,
ity AS (
    SELECT werks,matnr,menge_pd
    FROM uds.ads_supply_sap_inentory_snapshot_df
    WHERE ds = MAX_PT('uds.ads_supply_sap_inentory_snapshot_df')
    GROUP BY 
)



-----查找最近一次大盘剩余库存
select shop_id
      ,material_code
      ,surplus_available_stock
      ,change_time
from udi.ods_chain_scm_material_change_record_df AS a 
where change_type in ("ADD_INVENTORY_PROFIT","REDUCE_INVENTORY_LOSS") 
  AND ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
  AND EXISTS(SELECT 1
                FROM alg_prd.src_jxc_scm_stock_task_new_df AS b
                WHERE b.ds = MAX_PT('alg_prd.src_jxc_scm_stock_task_new_df')
                AND b.task_type IN ('月中大盘','月末大盘')
                AND a.extend_item_id = b.task_code
                )
  AND EXISTS(SELECT 1
                FROM alg_prd.ads_ixc_scm_stock_large_market_hi AS b
                WHERE b.ds = MAX_PT('alg_prd.ads_ixc_scm_stock_large_market_hi')
                AND b.own_category_parent_name = '常温'
                AND b.own_category_name = '调味酱料'
                AND a.material_code = b.material_code
                )
  AND a.shop_name = '北京四十五店'
;


