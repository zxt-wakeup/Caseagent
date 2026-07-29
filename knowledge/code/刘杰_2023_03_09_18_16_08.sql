--odps sql 
--********************************************************************--
--创建时间:2023-03-09 18:16:13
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
        shopid,shopname,material_code,material_name,store_code,ds
        ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,deduct
    FROM 
        (SELECT 
            shopid,shopname,material_code,material_name,store_code,ds
            ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,ROUND(GET_JSON_OBJECT(calc_log,'$.deduct.deduct'),2) AS deduct
            ,ROW_NUMBER() OVER(PARTITION BY shopid,material_code,ds ORDER BY version) rn
        FROM 
            alg_prd.ads_material_recommend_num_di 
        WHERE
            ds >= '20230228' AND ds <= '20230307'
        )
    WHERE
        rn = 1
    AND status IN ('0','3')
    AND ds <> 'result'
    AND material_name <> '青岛9度（500ML*12瓶/件）'
    AND shopname IN ('西安四十店',
'西安六十四店',
'西安二十六店',
'西安十六店')
    )
, sales_order AS 
    (SELECT 
        shop_id,material_code,recommend_num,actual_num,recommend_unit_code,actual_unit_code,create_time
        ,IF(CAST(SUBSTR(create_time,12,2) AS BIGINT ) >=8,TO_CHAR(create_time,'yyyymmdd'),TO_CHAR(dateadd(create_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
    FROM 
        alg_prd.ads_algo_sales_order_item_df
    WHERE 
        ds = '${bizdate}'  
    )
,outbound AS 
    (SELECT 
        shop_id
        ,shop_name
        ,material_code
        ,material_name
        ,material_unit_code
        ,material_unit
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,ABS(ROUND(SUM(NVL(change_amount,0)),2)) AS sale_quantity        
    FROM udi.ods_chain_scm_material_change_record_df
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE' 
    AND TO_CHAR(change_time,'yyyymmdd') >= '20230301' 
    GROUP BY 
        shop_id
        ,shop_name
        ,material_code
        ,material_name
        ,material_unit_code
        ,material_unit
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
, material_category AS 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    AND parent_category_name NOT IN ('杂货','测试菜单分类1')
    )
,interval AS 
    (SELECT 
        shop_id,material_code,material_name,surplus_available_stock,material_unit,ds
    FROM 
        udi.src_seal_stock_scm_inventory_hf
    WHERE 
        ds >= '20230301' 
    AND surplus_available_stock > 0
    )
,unit AS 
    (SELECT 
        material_unit_code,material_code,unit_denominator ,unit_molecule,material_base_unit_code,unit_name AS material_base_unit_name 
    FROM 
        edw_prd.dws_itm_scm_material_unit_conversion_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,mseht AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi,mseht
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    WHERE 
        ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
    )
,inventory_count AS 
    (SELECT 
        shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date
        ,sorting_inventory,change_amount,material_code
    FROM 
        (SELECT 
            shop_id,inventory_date,sorting_inventory,change_amount,material_code
            ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
        )
    WHERE rn = 1    
    )
SELECT 
    TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') AS T销售日
    ,a.shopname 门店名称
    ,g.parent_category_name 一级分类
    ,g.category_name 二级分类
    ,a.material_name 物料名称
    ,(NVL(a.recommendnum,0) * unit_molecule)/unit_denominator AS T_2订货日推荐订货量
    ,(NVL(b.actual_num,0) * unit_molecule)/unit_denominator AS T_2订货日实际订货量
    ,NVL(d.sorting_inventory,0) AS T日真实期初库存
    ,(((NVL(a.recommendnum,0) - NVL(b.actual_num,0)) * unit_molecule) / unit_denominator) + NVL(d.sorting_inventory,0) T日仿真期初库存
    ,NVL(c.sale_quantity,0) AS T日销量
FROM 
    material_recommend a
LEFT JOIN 
    sales_order b 
ON a.shopid = b.shop_id
AND a.material_code = b.material_code
AND a.ds = b.busi_date
LEFT JOIN 
    outbound c 
ON a.shopid = c.shop_id
AND a.material_code = c.material_code
AND a.ds = TO_CHAR(DATEADD(TO_DATE(c.busi_date,'yyyymmdd'),-2,'dd'),'yyyymmdd')
LEFT JOIN 
    inventory_count d
ON a.shopid = d.shop_id
AND a.material_code = d.material_code
AND a.ds = TO_CHAR(DATEADD(TO_DATE(d.inventory_date,'yyyymmdd'),-2,'dd'),'yyyymmdd')
LEFT JOIN 
    material_category e
ON a.material_code = e.material_code 
LEFT JOIN 
    unit f 
ON a.material_code = f.material_code 
AND NVL(b.actual_unit_code,a.recommendunitcode) = f.material_unit_code
LEFT JOIN
    material_category g 
ON a.material_code = g.material_code
-- WHERE 
--     NVL(a.recommendnum,0) - NVL(b.actual_num,0) <> 0 
;






WITH material_recommend AS 
    (SELECT 
        shopid,shopname,material_code,material_name,store_code,ds
        ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,deduct
    FROM 
        (SELECT 
            shopid,shopname,material_code,material_name,store_code,ds
            ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,ROUND(GET_JSON_OBJECT(calc_log,'$.deduct.deduct'),2) AS deduct
            ,ROW_NUMBER() OVER(PARTITION BY shopid,material_code,ds ORDER BY version) rn
        FROM 
            alg_prd.ads_material_recommend_num_di 
        WHERE
            ds >= '20230221' AND ds <= '20230227'
        )
    WHERE
        rn = 1
    AND status IN ('0','3')
    AND ds <> 'result'
    AND material_name <> '青岛9度（500ML*12瓶/件）'
    AND shopname IN ('西安四十店',
'西安六十四店',
'西安二十六店',
'西安十六店')
    )
, sales_order AS 
    (SELECT 
        shop_id,material_code,recommend_num,actual_num,recommend_unit_code,actual_unit_code,create_time
        ,IF(CAST(SUBSTR(create_time,12,2) AS BIGINT ) >=8,TO_CHAR(create_time,'yyyymmdd'),TO_CHAR(dateadd(create_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
    FROM 
        alg_prd.ads_algo_sales_order_item_df
    WHERE 
        ds = '${bizdate}'  
    )
,outbound AS 
    (SELECT 
        shop_id
        ,shop_name
        ,material_code
        ,material_name
        ,material_unit_code
        ,material_unit
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,ABS(ROUND(SUM(NVL(change_amount,0)),2)) AS sale_quantity        
    FROM udi.ods_chain_scm_material_change_record_df
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE' 
    AND TO_CHAR(change_time,'yyyymmdd') >= '20230221' 
    GROUP BY 
        shop_id
        ,shop_name
        ,material_code
        ,material_name
        ,material_unit_code
        ,material_unit
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
, material_category AS 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    AND parent_category_name NOT IN ('杂货','测试菜单分类1')
    )
,interval AS 
    (SELECT 
        shop_id,material_code,material_name,surplus_available_stock,material_unit,ds
    FROM 
        udi.src_seal_stock_scm_inventory_hf
    WHERE 
        ds >= '20230221' 
    AND surplus_available_stock > 0
    )
,unit AS 
    (SELECT 
        material_unit_code,material_code,unit_denominator ,unit_molecule,material_base_unit_code,unit_name AS material_base_unit_name 
    FROM 
        edw_prd.dws_itm_scm_material_unit_conversion_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,mseht AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi,mseht
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    WHERE 
        ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
    )
,inventory_count AS 
    (SELECT 
        shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date
        ,sorting_inventory,change_amount,material_code
    FROM 
        (SELECT 
            shop_id,inventory_date,sorting_inventory,change_amount,material_code
            ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
        )
    WHERE rn = 1    
    )
SELECT 
    TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') AS T销售日
    ,a.shopname 门店名称
    ,g.parent_category_name 一级分类
    ,g.category_name 二级分类
    ,a.material_name 物料名称
    ,(NVL(a.recommendnum,0) * unit_molecule)/unit_denominator AS T_2订货日推荐订货量
    ,(NVL(b.actual_num,0) * unit_molecule)/unit_denominator AS T_2订货日实际订货量
    ,NVL(d.sorting_inventory,0) AS T日真实期初库存
    ,(((NVL(a.recommendnum,0) - NVL(b.actual_num,0)) * unit_molecule) / unit_denominator) + NVL(d.sorting_inventory,0) T日仿真期初库存
    ,NVL(c.sale_quantity,0) AS T日销量
FROM 
    material_recommend a
LEFT JOIN 
    sales_order b 
ON a.shopid = b.shop_id
AND a.material_code = b.material_code
AND a.ds = b.busi_date
LEFT JOIN 
    outbound c 
ON a.shopid = c.shop_id
AND a.material_code = c.material_code
AND a.ds = TO_CHAR(DATEADD(TO_DATE(c.busi_date,'yyyymmdd'),-2,'dd'),'yyyymmdd')
LEFT JOIN 
    inventory_count d
ON a.shopid = d.shop_id
AND a.material_code = d.material_code
AND a.ds = TO_CHAR(DATEADD(TO_DATE(d.inventory_date,'yyyymmdd'),-2,'dd'),'yyyymmdd')
LEFT JOIN 
    material_category e
ON a.material_code = e.material_code 
LEFT JOIN 
    unit f 
ON a.material_code = f.material_code 
AND NVL(b.actual_unit_code,a.recommendunitcode) = f.material_unit_code
LEFT JOIN
    material_category g 
ON a.material_code = g.material_code
;