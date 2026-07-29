--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=alg_prd.interval1
--@exclude_input=udi.src_seal_stock_scm_inventory_hf
--@exclude_input=alg_prd.ads_material_recommend_num_di
--@exclude_input=alg_prd.store
--@exclude_input=udi.ods_chain_scm_material_change_record_df
--@exclude_input=udi.ods_chain_t_customer_product_rel_df
--@exclude_input=alg_prd.material_recommend
--@exclude_input=alg_prd.dwd_jxc_scm_stock_material_unit_df
--odps sql 
--********************************************************************--
--创建时间:2023-02-15 18:05:11
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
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
            ,ROW_NUMBER() OVER(PARTITION BY shopid,material_code ORDER BY version) rn
        FROM 
            alg_prd.ads_material_recommend_num_di 
        WHERE
            ds = '${bizdate}'
        )
    WHERE
        rn = 1   
    )
,open_gyl AS
    (SELECT  
        order_code          -- 订单编码
        ,customer_code
        ,sap_product_code   -- 物料编码
        ,order_num
        ,unit_no           
        ,unit_name
        ,create_time
        ,creator
        ,delivery_type
    FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
    WHERE ds = '${today}'
    AND hh = '8'
    AND REPLACE(create_time,'-','') >= CONCAT('${bizdate}',' ','08:00:00')
    AND REPLACE(create_time,'-','') < CONCAT('${today}',' ','08:00:00')
    )
-- ,open_sealstock AS
--     (SELECT 
--         sales_order_id,material_code,material_name,store_code,recommend_num,actual_num,recommend_unit
--         ,actual_unit,recommend_unit_code,actual_unit_code,create_time,creator
--     FROM 
--         alg_prd.ads_algo_sales_order_item_df
--     WHERE 
--         ds = '${bizdate}'
--     AND REPLACE(create_time,'-','') >= CONCAT('${bizdate}',' ','08:00:00')
--     AND REPLACE(create_time,'-','') < CONCAT('${today}',' ','08:00:00')   
--     )
,interval1 AS 
    (SELECT 
        shop_id,material_code,new_amount,change_time,material_unit,material_unit_code
    FROM
        udi.ods_chain_scm_material_change_record_df
    WHERE 
        ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND REPLACE(change_time,'-','') >= CONCAT('${bizdate-2}',' ','08:00:00')
    AND REPLACE(change_time,'-','') < CONCAT('${today}',' ','08:00:00')
    )
,interval2 AS 
    (SELECT 
        shop_id,material_code,available_stock,material_unit
    FROM 
        udi.src_seal_stock_scm_inventory_hf
    WHERE 
        ds = '${bizdate}'
    )
, zs AS 
    (SELECT 
        customer_code,sap_code,business_type
    FROM 
        udi.ods_chain_t_customer_product_rel_df
    WHERE 
        ds = MAX_PT('udi.ods_chain_t_customer_product_rel_df')
    AND status = 1
    GROUP BY 
        customer_code,sap_code,business_type
    )
,store AS 
    (SELECT 
        store_code,store_name,pos_store_id,sap_store_id,code,city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = '${today}' 
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '${today}') 
        ) b 
    ON a.sap_store_id = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
,unit AS 
    (SELECT 
        material_unit_code,material_code,unit_denominator ,unit_molecule,material_base_unit_code,unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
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
        ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    )
, material_category AS 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    )
INSERT OVERWRITE TABLE alg_prd.ads_algo_sealstock_choose_store_df PARTITION (ds = '${bizdate}')
SELECT
    UUID() AS data_id
    ,city_name
    ,store_code
    ,store_name
    ,parent_category_name
    ,parent_category_id
    ,category_name
    ,category_id
    ,material_code
    ,material_name
    ,orderdate
    ,order_code
    ,CAST (recommendnum AS DOUBLE ) AS recommendnum
    ,CAST (order_num AS DOUBLE ) AS order_num
    ,CAST (inventory AS DOUBLE ) AS inventory
    ,inventory_time
    ,material_base_unit_code
    ,material_base_unit_name
    ,version
    ,creator 
    ,create_time
    ,business_type
    ,TO_DATE(orderdate,'yyyymmdd') AS adb_date
    ,GETDATE() AS etl_time 
FROM 
    (SELECT 
        b.city_name
        ,b.store_name
        ,b.store_code
        ,a.material_code
        ,a.material_name
        ,d.order_code
        ,d.create_time
        ,a.orderdate
        ,a.version
        ,(a.recommendnum * c1.unit_molecule) / c1.unit_denominator AS recommendnum
        ,(d.order_num * c2.unit_molecule) / c2.unit_denominator AS order_num
        ,d.creator
        ,d.delivery_type
        ,a.STATUS 
        ,(NVL(e.new_amount,g.available_stock) * c3.unit_molecule) / c3.unit_denominator AS inventory
        ,e.change_time AS inventory_time
        ,f.business_type
        ,h.parent_category_name
        ,h.parent_category_id
        ,h.category_name
        ,h.category_id
        ,NVL(NVL(c1.material_base_unit_code,c2.material_base_unit_code),c3.material_base_unit_code) AS material_base_unit_code
        ,NVL(NVL(c1.unit_name,c2.unit_name),c3.unit_name) AS material_base_unit_name
        ,ROW_NUMBER() OVER(PARTITION BY b.store_code,a.material_code,d.order_code ORDER BY DATEDIFF(NVL(d.create_time,GETDATE()),NVL(e.change_time,GETDATE()),'mi') ASC) rn 
    FROM 
        material_recommend a 
    INNER JOIN 
        store b 
    ON  a.store_code = b.store_code
    LEFT JOIN 
        open_gyl d 
    ON  b.code = d.customer_code
    AND a.material_code = d.sap_product_code
    LEFT JOIN   
        interval1 e 
    ON  b.pos_store_id = e.shop_id
    AND a.material_code = e.material_code
    LEFT JOIN 
        zs f 
    ON  b.code = f.customer_code
    AND a.material_code = f.sap_code
    LEFT JOIN 
        interval2 g 
    ON  b.pos_store_id = g.shop_id
    AND a.material_code = g.material_code
    LEFT JOIN 
        material_category h 
    ON  a.material_code = h.material_code
    LEFT JOIN 
        unit c1 
    ON  a.material_code = c1.material_code
    AND a.recommendunitcode = c1.material_unit_code
    LEFT JOIN 
        unit c2
    ON  d.sap_product_code = c2.material_code
    AND d.unit_no = c2.material_unit_code
    LEFT JOIN 
        unit c3
    ON  e.material_code = c3.material_code
    AND e.material_unit_code = c3.material_unit_code
    )
WHERE 
    rn = 1
;

