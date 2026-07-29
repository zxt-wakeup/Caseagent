--odps sql 
--********************************************************************--
--创建时间:2023-08-14 19:21:51
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--- 算法运营开货偏移量
--CREATE TABLE uat.liuj_002 LIFECYCLE 1 AS 
WITH list AS 
    (SELECT 
            shopid,material_code,shopname
        FROM 
            alg_prd.ads_material_recommend_num_di 
        WHERE
        ds = 'result'  
        --AND version = '20230910093252'
        -- AND shopname IN ('北京十一店','北京十九店','北京九十三店','北京三店','北京十七店','北京三十五店','北京五十五店','北京四十三店','北京五十店','北京五十一店','西安四十七店','西安十一店','西安三十八店')
        AND shopname IN ('北京二十六店','北京一百零三店','北京六十一店','北京六十店','北京八十二店')
        -- AND shopname IN ('北京八十二店')
        --AND status IN (0,3)
        -- AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('酒水','水位线法')
        -- AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('底料','出库法')
        --AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('冷冻')
        AND GET_JSON_OBJECT(calc_log,'$.route_categories') NOT IN ('底料','出库法','酒水','水位线法')
    GROUP BY 
        shopid,material_code,shopname
    )
,algo_recommend1 AS                           
    (SELECT 
        shopid AS shop_id,shopname,material_code,material_name,store_code
        ,ds,recommendnum,recommendunit,recommendunitcode,version,status
    FROM 
        (SELECT 
            shopid,shopname,material_code,material_name,store_code
            ,ds,recommendnum,recommendunit,recommendunitcode,version,status
            ,ROW_NUMBER() OVER(PARTITION BY shopid,material_code,ds ORDER BY version DESC) rn 
        FROM 
            alg_prd.ads_material_recommend_num_di 
        WHERE
            -- ds = '20231026'
            ds >= '20231020'
        AND ds <= '20231027'  
        AND version LIKE ds||'17%' 
        -- AND shopname IN ('北京十一店','北京十九店','北京九十三店','北京三店','北京十七店','北京三十五店','北京五十五店','北京四十三店','北京五十店','北京五十一店','西安四十七店','西安十一店','西安三十八店')
        -- AND shopname IN ('北京二十六店','北京一百零三店','北京六十一店','北京六十店','北京八十二店')
        --AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('酒水')
        --AND material_code = '4033857'
        --AND ds = '20230804'
        )
     WHERE rn = 1 
    )
,unit AS 
    (
    SELECT 
        DISTINCT 
        material_code               -- 物料编码
        ,material_base_unit_code    -- 物料基本单位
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
,algo_recommend AS 
    (SELECT 
        shop_id,shopname,a.material_code,material_name,store_code
        ,ds,cast(nvl(a.recommendnum*b.unit_molecule/b.unit_denominator,0)AS DOUBLE) AS recommendnum_algo
    FROM 
        algo_recommend1 a 
    INNER JOIN 
        unit b
    ON  a.material_code = b.material_code 
    AND a.recommendunitcode = b.material_unit_code
    )

,leading_time AS 
    (SELECT 
        store_code,material_code,ds,leading_time
    FROM 
        (SELECT 
            material_code,store_code,ds
            ,GET_JSON_OBJECT(calc_log,'$.fc_inv.leading_time') AS leading_time
            ,ROW_NUMBER() OVER(PARTITION BY shopid,material_code,ds ORDER BY version DESC) rn 
        FROM 
            alg_prd.ads_material_recommend_num_di 
        WHERE
            ds >= '20230706'
        AND version LIKE ds||'17%' 
        )
     WHERE rn = 1)
,real_recommend AS 
    (SELECT 
    d.sap_code          -- sap门店编码
    ,d.customer_code    -- 客户编码
    ,f.store_code       -- 门店编码 
    ,f.pos_store_id AS shopId   -- pos门店id
    ,d.sap_product_code AS material_code    -- 物料编码
    ,d.create_date                    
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
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,TO_CHAR(create_time,'yyyymmdd')  AS create_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
        AND hh=(SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
        AND create_time >= TO_DATE('20230706','yyyymmdd') 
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
    ,d.customer_code
    ,f.store_code
    ,f.pos_store_id
    ,d.sap_product_code
    ,d.create_date
)
,sale AS 
    (SELECT 
            shop_id,material_code,material_base_unit_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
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
        AND change_time >= CONCAT(TO_CHAR(TO_DATE('20230706','yyyymmdd'),'yyyy-mm-dd'),' ','12:00:00')
        GROUP BY shop_id,material_code,material_base_unit_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
,inventory AS 
    (SELECT 
        shop_id,material_code,surplus_available_stock,ds,material_unit_code
    FROM 
        alg_prd.src_seal_stock_scm_inventory_12_df
    WHERE 
        ds >= '20230706'
    )
SELECT 
    TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),(CAST((NVL(e.leading_time,1)+1) AS INT)),'dd'),'yyyymmdd') AS 日期
    ,a.shopname
    ,a.material_name
    ,a.ds
    ,IF((NVL(c.surplus_available_stock,0) + (NVL(a.recommendnum_algo,0)-NVL(d.onTheWayNum,0)))<0,0,NVL(c.surplus_available_stock,0) + (NVL(a.recommendnum_algo,0)-NVL(d.onTheWayNum,0))) 
        AS 算法期初库存
    ,NVL(c.surplus_available_stock,0) AS 运营期初库存
    ,ABS(NVL(b.open_num_today,0)) AS 销量
    ,IF(NVL(c.surplus_available_stock,0) + (NVL(a.recommendnum_algo,0)-NVL(d.onTheWayNum,0))<0,0,NVL(c.surplus_available_stock,0) + (NVL(a.recommendnum_algo,0)-NVL(d.onTheWayNum,0))) - ABS(NVL(b.open_num_today,0)) 
        AS 算法偏差值
    ,NVL(c.surplus_available_stock,0) - ABS(NVL(b.open_num_today,0)) AS 运营偏差值
    ,a.recommendnum_algo AS 算法推荐量
    ,d.onTheWayNum AS 实际订货量
    --,e.leading_time
FROM 
    list x 
LEFT JOIN
    algo_recommend a
ON x.shopid = a.shop_id AND x.material_code = a.material_code
LEFT JOIN   
    leading_time e 
ON  a.store_code = e.store_code AND a.material_code = e.material_code AND a.ds = e.ds
LEFT JOIN 
    real_recommend d 
ON  a.store_code = d.store_code AND a.material_code = d.material_code AND a.ds = d.create_date 
LEFT JOIN 
    sale b 
ON  a.shop_id = b.shop_id AND a.material_code = b.material_code 
AND a.ds = TO_CHAR(DATEADD(TO_DATE(b.busi_date,'yyyymmdd'),-(CAST((NVL(e.leading_time,1)+1) AS INT)),'dd'),'yyyymmdd')
LEFT JOIN 
    inventory c 
ON  a.shop_id = c.shop_id AND a.material_code = c.material_code 
AND a.ds = TO_CHAR(DATEADD(TO_DATE(c.ds,'yyyymmdd'),-(CAST((NVL(e.leading_time,1)+1) AS INT)),'dd'),'yyyymmdd')
WHERE 
    NVL(c.surplus_available_stock,0) > 0
;

--对照组开货偏移量
WITH sale AS 
    (SELECT 
            shop_id,material_code,material_base_unit_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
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
        AND change_time >= CONCAT(TO_CHAR(TO_DATE('20230801','yyyymmdd'),'yyyy-mm-dd'),' ','12:00:00')
        GROUP BY shop_id,material_code,material_base_unit_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
,inventory AS 
    (SELECT 
        shop_id,material_code,surplus_available_stock,ds,material_unit_code,material_name,shop_name
    FROM 
        alg_prd.src_seal_stock_scm_inventory_12_df
        WHERE
            ds >= '20231023'
        AND ds <= '20231029'
    AND shop_name IN ('北京三十八店','北京十四店','北京新八店','北京三十三店','北京二十六店','北京九十九店','北京一百零四店','北京六十八店','北京八十九店','北京四十一店','西安三十五店','西安二十三店','西安五十四店')
    
    AND material_code IN (SELECT material_code
FROM udi.ods_chain_scm_material_category_rel_df
WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
  AND parent_category_name = '酒水')
    )
SELECT 
    a.ds AS 日期
    ,a.shop_name
    ,a.material_name
    ,NVL(a.surplus_available_stock,0) AS 期初库存
    ,ABS(NVL(b.open_num_today,0)) AS 销量
    ,NVL(a.surplus_available_stock,0) - ABS(NVL(b.open_num_today,0)) AS 偏差值
FROM 
    inventory a
LEFT JOIN 
    sale b 
ON  a.shop_id = b.shop_id AND a.material_code = b.material_code 
AND a.ds = b.busi_date
WHERE 
    NVL(a.surplus_available_stock,0) > 0
;




