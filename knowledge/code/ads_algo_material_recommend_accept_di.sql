--@exclude_input=udi.src_chain_scm_material_category_rel_df
--@exclude_input=udi.ods_caiwu_t006a_df
--@exclude_input=alg_prd.dwd_jxc_scm_stock_material_unit_df
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=alg_prd.ads_material_recommend_num_di
--odps sql 
--********************************************************************--
--创建时间:2023-02-27 15:21:21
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
        ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,deduct
    FROM 
        (SELECT 
            shopid,shopname,material_code,material_name,store_code
            ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,ROUND(GET_JSON_OBJECT(calc_log,'$.deduct.deduct'),2) AS deduct
            ,ROW_NUMBER() OVER(PARTITION BY shopid,material_code ORDER BY version) rn
        FROM 
            alg_prd.ads_material_recommend_num_di 
        WHERE
            ds = '${bizdate}'
        )
    WHERE
        rn = 1   
    )
, sales_order AS 
    (SELECT 
        shop_id,material_code,recommend_num,actual_num,recommend_unit_code,actual_unit_code,create_time
    FROM 
        alg_prd.ads_algo_sales_order_item_df
    WHERE 
        ds = '${bizdate}'
    AND REPLACE(create_time,'-','') >= CONCAT('${bizdate}',' 08:00:00')
    AND REPLACE(create_time,'-','') < CONCAT('${today}',' 08:00:00')
    )
,store AS 
    (SELECT 
        store_code,store_name,pos_store_id,sap_store_id,code,city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = '${today}' AND hh= '8' ) b 
    ON a.sap_store_id = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
,unit AS 
    (SELECT 
        material_unit_code,material_code,unit_denominator ,unit_molecule,material_base_unit_code,unit_name AS material_base_unit_name 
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
INSERT OVERWRITE TABLE alg_prd.ads_algo_material_recommend_accept_di PARTITION (ds = '${bizdate}')
SELECT
    UUID()
    ,'${bizdate}'
    ,a.store_code
    ,a.shopname
    ,d.parent_category_name
    ,d.parent_category_id
    ,d.category_name
    ,d.category_id
    ,a.material_code
    ,a.material_name
    ,NVL(((b.recommend_num * c2.unit_molecule) / c2.unit_denominator),((a.recommendnum * c1.unit_molecule) / c1.unit_denominator)) AS recommendnum
    ,(b.actual_num * c3.unit_molecule) / c3.unit_denominator AS actual_num
    ,a.deduct AS recommend_deduct
    ,b.create_time
    ,TO_DATE('${bizdate}','yyyymmdd') AS adb_time
    ,GETDATE() AS etl_time
FROM 
    material_recommend a 
LEFT JOIN 
    sales_order b 
ON  a.shopid = b.shop_id 
AND a.material_code = b.material_code
LEFT JOIN 
    unit c1 
ON  a.recommendunitcode = c1.material_unit_code
AND a.material_code = c1.material_code
LEFT JOIN 
    unit c2
ON  b.recommend_unit_code = c2.material_unit_code
AND b.material_code = c2.material_code
LEFT JOIN 
    unit c3
ON  b.actual_unit_code = c3.material_unit_code
AND b.material_code = c3.material_code
LEFT JOIN 
    material_category d 
ON  a.material_code = d.material_code

;

