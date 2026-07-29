--odps sql 
--********************************************************************--
--创建时间:2023-07-07 14:52:15
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE uat.liujie_001 LIFECYCLE 1 AS 
SELECT 

    f.store_name AS shopName   -- 门店名称
    ,d.sap_product_code AS material_code    -- 物料编码
    ,e.material_name                        -- 物料名称
    ,cast(sum(nvl(d.real_ship_num*e.unit_molecule/e.unit_denominator,0))AS DOUBLE) as onTheWayNum  -- 在途数量
    ,e.material_base_unit_code AS onTheWayUnitCode  -- 在途物料基本单位编码
    ,e.unit_name AS onTheWayUnit            -- 在途物料基本单位名称
FROM (
    SELECT 
        c.short_name       -- 门店简称
        ,b.sap_product_code -- 物料编码
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
        ,c.sap_code
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        AND create_time >= TO_DATE('20230601','yyyymmdd') 
        AND create_time < TO_DATE('20230630','yyyymmdd')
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
        AND sap_product_code IN (SELECT 
        material_code
    FROM 
        alg_prd.ads_jxc_material_grading_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    and parent_category_name = '火锅底料'
    GROUP BY
    material_code )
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
GROUP BY 

    f.store_name
    ,d.sap_product_code
    ,e.material_name
    ,e.material_base_unit_code
    ,e.unit_name
;

