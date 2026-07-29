--odps sql 
--********************************************************************--
--创建时间:2023-05-08 13:49:20
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--udi_dev.src_caiwu_mard_df 手动跑
---第一步 第二步 
SELECT COUNT(1)
FROM (SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
            ,labst
        FROM udi_dev.src_caiwu_mard_df AS b  --SAP全量库存数据
        WHERE ds = MAX_PT('udi_dev.src_caiwu_mard_df')
            AND mandt = '800'
            --AND labst != 0
            ) AS a
LEFT JOIN(
        SELECT sap_store_id AS sap_store_code,pos_store_id AS shop_id,store_name
        FROM cmdm.dim_pub_store_basic_lite 
        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
    )conn
 ON a.sap_store_code = conn.sap_store_code
JOIN(SELECT shop_id,material_code
        FROM udi.ods_chain_scm_inventory_df --海豹库存表
        WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_df')
    ) AS b
 ON conn.shop_id = b.shop_id
AND a.material_code = b.material_code
;

--SELECT COUNT(1) FROM uat.cz_01_sql;
--SELECT COUNT(1) FROM uat.cz_02_sql;
--第三步 第四步
--CREATE TABLE uat.cz_01_sql LIFECYCLE 3 AS 
CREATE TABLE uat.cz_02_sql LIFECYCLE 3 AS 
SELECT a.sap_store_code,a.material_code,conn.shop_id,conn.store_name,tp.parent_category_name,a.labst
,CONCAT('update scm_inventory set total_inventory=0,surplus_available_stock=',a.labst,',loss_inventory=0,differences_inventory=0,refund_inventory=0,refund_lock_inventory=0,available_stock=',a.labst,',seal_order_lock_inventory=0 where id = ',b.id,';') AS up
FROM (SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
            ,labst
        FROM udi_dev.src_caiwu_mard_df AS b  --SAP全量库存数据
        WHERE ds = MAX_PT('udi_dev.src_caiwu_mard_df')
            AND mandt = '800'
            --AND werks = '3149'
            --AND replace(matnr,'00000000000','') = '4022770'
            --AND labst != 0
            ) AS a
LEFT JOIN(
        SELECT sap_store_id AS sap_store_code,pos_store_id AS shop_id,store_name
        FROM cmdm.dim_pub_store_basic_lite 
        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
    )conn
 ON a.sap_store_code = conn.sap_store_code
JOIN(SELECT shop_id,material_code,id
        FROM udi.ods_chain_scm_inventory_df --海豹库存表
        WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_df')
    ) AS b
 ON conn.shop_id = b.shop_id
AND a.material_code = b.material_code
LEFT JOIN (SELECT material_code,parent_category_name
                FROM udi.ods_chain_scm_material_category_rel_df AS tc
                WHERE tc.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')) AS tp 
 ON a.material_code = tp.material_code
WHERE NOT EXISTS(SELECT 1 ---剔除所有酒水类
                FROM udi.ods_chain_scm_material_category_rel_df AS tc
                WHERE tc.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                AND tc.parent_category_name = '酒水'
                AND b.material_code = tc.material_code)
AND NOT EXISTS(SELECT 1 ---剔除所有酒水类
                FROM udi.ods_chain_scm_material_category_rel_df AS tc
                WHERE tc.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                AND tc.parent_category_name = '冻库试点物料'
                AND b.material_code = tc.material_code
                AND conn.store_name IN ('上海三十四店','上海四十九店')
                )
--AND (conn.store_name LIKE '%一店' OR conn.store_name LIKE '%三店' OR conn.store_name LIKE '%五店'
--     OR conn.store_name LIKE '%七店' OR conn.store_name LIKE '%九店')
AND (conn.store_name LIKE '%二店' OR conn.store_name LIKE '%四店' OR conn.store_name LIKE '%六店'
     OR conn.store_name LIKE '%八店' OR conn.store_name LIKE '%十店')
;


--SELECT COUNT(1) FROM uat.bcz_01_sql;
--SELECT COUNT(1) FROM uat.bcz_02_sql;
--CREATE TABLE uat.bcz_01_sql LIFECYCLE 3 AS 
CREATE TABLE uat.bcz_02_sql LIFECYCLE 3 AS 
SELECT b.shop_id,b.material_code,b.material_name,b.material_unit,conn.store_name
,CONCAT('update scm_inventory set total_inventory=0,surplus_available_stock=0,loss_inventory=0,differences_inventory=0,refund_inventory=0,refund_lock_inventory=0,available_stock=0,seal_order_lock_inventory=0 where id = ',b.id,';') AS up
FROM (SELECT shop_id,material_code,material_name,material_unit,id
        FROM udi.ods_chain_scm_inventory_df --海豹库存表
        WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_df')
            --AND labst != 0
            ) AS b
LEFT JOIN(
        SELECT sap_store_id AS sap_store_code,pos_store_id AS shop_id,store_name
        FROM cmdm.dim_pub_store_basic_lite 
        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
    )conn
 ON b.shop_id = conn.shop_id
WHERE NOT EXISTS(SELECT werks AS sap_store_code --剔除sap库存数据
            ,replace(matnr,'00000000000','') AS material_code
            ,labst
        FROM udi_dev.src_caiwu_mard_df AS a  --SAP全量库存数据
        WHERE ds = MAX_PT('udi_dev.src_caiwu_mard_df')
            AND mandt = '800'
            AND conn.sap_store_code = a.werks
            AND replace(matnr,'00000000000','') = b.material_code
    )
AND NOT EXISTS(SELECT 1 ---剔除所有酒水类
                FROM udi.ods_chain_scm_material_category_rel_df AS tc
                WHERE tc.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                AND tc.parent_category_name = '酒水'
                AND b.material_code = tc.material_code)
AND NOT EXISTS(SELECT 1 ---剔除所有酒水类
                FROM udi.ods_chain_scm_material_category_rel_df AS tc
                WHERE tc.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                AND tc.parent_category_name = '冻库试点物料'
                AND b.material_code = tc.material_code
                AND conn.store_name IN ('上海三十四店','上海四十九店')
                )
--AND (conn.store_name LIKE '%一店' OR conn.store_name LIKE '%三店' OR conn.store_name LIKE '%五店'
--     OR conn.store_name LIKE '%七店' OR conn.store_name LIKE '%九店')
AND (conn.store_name LIKE '%二店' OR conn.store_name LIKE '%四店' OR conn.store_name LIKE '%六店'
     OR conn.store_name LIKE '%八店' OR conn.store_name LIKE '%十店')
;

--导出
tunnel download  -h=true -c=gbk -cf=true bcz_01_sql C:/Users/sunwr/Desktop/sunwr/bcz_01_sql.csv;
tunnel download  -h=true -c=gbk -cf=true bcz_02_sql C:/Users/sunwr/Desktop/sunwr/bcz_02_sql.csv;
tunnel download  -h=true -c=gbk -cf=true cz_01_sql C:/Users/sunwr/Desktop/sunwr/cz_01_sql.csv;
tunnel download  -h=true -c=gbk -cf=true cz_02_sql C:/Users/sunwr/Desktop/sunwr/cz_02_sql.csv;


---校验
WITH tb AS (SELECT shop_id,material_code FROM uat.bcz_01_sql
        UNION ALL
        SELECT shop_id,material_code FROM uat.bcz_02_sql)
SELECT COUNT(1)
FROM (SELECT shop_id,material_code FROM uat.cz_01_sql
        UNION ALL
        SELECT shop_id,material_code FROM uat.cz_02_sql) AS a 
WHERE not EXISTS(SELECT 1 FROM tb where a.shop_id = tb.shop_id AND a.material_code = tb.material_code)
;

