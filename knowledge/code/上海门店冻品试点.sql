--odps sql 
--********************************************************************--
--创建时间:2023-04-11 10:00:27
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH material_recommend AS 
    (SELECT 
        shopid,shopname,material_code,material_name,store_code
        ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status
    FROM 
        (SELECT 
            shopid,shopname,material_code,material_name,store_code
            ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status
            ,ROW_NUMBER() OVER(PARTITION BY shopid,material_code,ds ORDER BY version DESC) rn 
        FROM 
            alg_prd.ads_material_recommend_num_di 
        WHERE
            ds >= '20230601'
        AND ds <= '20230722'  
        AND version LIKE ds||'13%' 
        AND shopname LIKE '上海%' 
        AND status IN (0,3)
        AND GET_JSON_OBJECT(calc_log,'$.route_categories') = '冷冻'
        )
     WHERE rn = 1
    )
,material_real AS 
    (SELECT 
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
        AND create_time >= TO_DATE('20230601','yyyymmdd') 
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
,unit AS 
    (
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
    )
, sell_out AS 
    (SELECT 
        material_code,adb_time,store_code
    FROM 
        (SELECT dish_code,material_code
        FROM (SELECT a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id
                    ,ROW_NUMBER() OVER(PARTITION BY dish_code,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
                    FROM 
                        udi.src_aidish_pro_bom_area_df 
                    WHERE
                        ds = '${bizdate}' AND change_status = "1" AND dr ='N'
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                AND a.rn = 1)
    GROUP BY dish_code,material_code) a 
    INNER JOIN    
        (SELECT store_code 
        ,store_name 
        ,dish_code 
        ,dish_name 
        ,IF(CAST(SUBSTR(sell_out_date,12,2) AS BIGINT ) >=8,TO_CHAR(sell_out_date,'yyyymmdd'),TO_CHAR(dateadd(sell_out_date,-1,'dd'),'yyyymmdd')) AS adb_time
    FROM uds.ads_itm_dish_sell_out_detail_di
    WHERE ds >= '20230601'
    AND is_sell_out = 'Y'
    ) b
    ON a.dish_code = b.dish_code
    )
, sell_out1 AS 
    (SELECT 
            shop_id,material_code,material_base_unit_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            AS busi_date
            ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
        FROM udi.ods_chain_scm_material_change_record_df a 
        LEFT JOIN 
            (SELECT 
                material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
            FROM 
                edw_prd.dws_itm_scm_material_unit_conversion_df
            WHERE ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
            ) b 
        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
        AND change_type = 'REDUCE_SALE'
        AND change_time >= CONCAT(TO_CHAR(TO_DATE('20230601','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        AND (CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12 OR CAST(SUBSTR(change_time,12,2) AS BIGINT ) <8)
        GROUP BY shop_id,material_code,material_base_unit_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
,inventory AS 
    (SELECT 
        shop_id,material_code,surplus_available_stock,ds,material_unit_code
    FROM 
        alg_prd.src_seal_stock_scm_inventory_12_df
    WHERE 
        ds >= '20230601'
    )
SELECT 
    a.shopname
    ,a.material_name
    ,a.orderdate
    ,b.unit_name
    ,cast(nvl(a.recommendnum*b.unit_molecule/b.unit_denominator,0)AS DOUBLE) AS recommendnum
    ,NVL(c.onTheWayNum,0) AS real_num
    ,ABS(NVL(e.open_num_today,0)) AS sell
    ,NVL(f.surplus_available_stock,0) - NVL(g.onTheWayNum,0) AS available_stock
FROM 
    material_recommend a 
INNER JOIN 
    unit b    
ON  a.material_code = b.material_code 
AND a.recommendunitcode = b.material_unit_code 
LEFT JOIN 
    material_real c 
ON  a.material_code = c.material_code
AND a.store_code = c.store_code
AND a.orderdate = c.create_date
LEFT JOIN 
    sell_out d 
ON  a.material_code = d.material_code
AND a.store_code = d.store_code
AND a.orderdate = TO_CHAR(DATEADD(TO_DATE(d.adb_time,'yyyymmdd'),-3,'dd'),'yyyymmdd')
LEFT JOIN 
    sell_out1 e 
ON  a.material_code = e.material_code
AND a.shopid = e.shop_id
AND a.orderdate = TO_CHAR(DATEADD(TO_DATE(e.busi_date,'yyyymmdd'),-3,'dd'),'yyyymmdd')
LEFT JOIN 
    inventory f 
ON  a.material_code = f.material_code
AND a.shopid = f.shop_id
AND a.orderdate = TO_CHAR(DATEADD(TO_DATE(f.ds,'yyyymmdd'),-3,'dd'),'yyyymmdd')
LEFT JOIN 
    material_real g 
ON  a.material_code = g.material_code
AND a.store_code = g.store_code
AND a.orderdate = TO_CHAR(DATEADD(TO_DATE(g.create_date,'yyyymmdd'),-1,'dd'),'yyyymmdd')
    
--WHERE NVL(c.onTheWayNum,0) <> cast(nvl(a.recommendnum*b.unit_molecule/b.unit_denominator,0)AS DOUBLE)
;