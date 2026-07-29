--odps sql 
--********************************************************************--
--创建时间:2023-04-20 14:05:17
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;

CREATE TABLE IF NOT EXISTS uat.L_m_20230423 LIFECYCLE 3 AS --创建临时表

SELECT 
d1.sap_store_name AS store_name
,d1.category_name AS category_name
,d1.sku_name AS sku_name
,d1.labst AS "3月期初库存"
,d1.unit_name AS unit_name

,d2.category_name AS category_name2
,d2.sku_name AS sku_name2
,d2.labst AS "3月期末库存"
,d2.unit_name AS unit_name2

,d3.category_name AS category_name3
,d3.sku_name AS sku_name3
,d3.labst AS "3月开货到店酒水"
,d3.unit_name AS unit_name3
FROM
(
--3月份 大陆全店 期初 和 期末 酒水类大盘数据
SELECT 
sap_store_name,category_name,sku_name,labst,unit_name,'3月期初' AS class
FROM 
(
SELECT  *
FROM    (
            SELECT  werks AS sap_store_code
                    ,REPLACE(matnr,'00000000000','') AS material_code
                    ,labst
            FROM    udi.ods_caiwu_mard_df
            WHERE   ds = '20230228' --'20230228' --'20230331'
            AND     mandt = 800
        ) a
INNER  JOIN   (
                SELECT  sap_store_id
                        ,sap_store_name
                FROM    cmdm.dim_pub_store_basic --找门店
                WHERE   ds = ${bizdate}
            ) b
ON      b.sap_store_id = a.sap_store_code
WHERE sap_store_name IS NOT NULL 
) a 
JOIN    (
            --1.0找酒水编码
            SELECT  material_code
                    ,category_name
            FROM    udi.ods_chain_scm_material_category_rel_df --物料分类
            WHERE   ds = '20230418'
            AND     parent_category_name = '酒水'
            GROUP BY material_code
                     ,category_name
        ) c
ON      c.material_code = a.material_code
LEFT JOIN   (
                SELECT  sku_name
                        ,sap_code
                        ,unit_code
                        ,unit_name
                FROM    udi.ods_chain_scm_customer_product_rel_df --找物料名称
                WHERE   ds = '20230418'
                GROUP BY sku_name
                         ,sap_code
                         ,unit_name
                         ,unit_code
            ) d
ON      d.sap_code = c.material_code
ORDER BY sap_store_name
) d1

FULL  JOIN 

(

SELECT 
sap_store_name,category_name,sku_name,labst,unit_name,'3月期末' AS class
FROM 
(
SELECT  *
FROM    (
            SELECT  werks AS sap_store_code
                    ,REPLACE(matnr,'00000000000','') AS material_code
                    ,labst
            FROM    udi.ods_caiwu_mard_df
            WHERE   ds = '20230331' --'20230228' --'20230331'
            AND     mandt = 800
        ) a
INNER  JOIN   (
                SELECT  sap_store_id
                        ,sap_store_name
                FROM    cmdm.dim_pub_store_basic --找门店
                WHERE   ds = ${bizdate}
            ) b
ON      b.sap_store_id = a.sap_store_code
WHERE sap_store_name IS NOT NULL 
) a 
JOIN    (
            --1.0找酒水编码
            SELECT  material_code
                    ,category_name
            FROM    udi.ods_chain_scm_material_category_rel_df --物料分类
            WHERE   ds = '20230418'
            AND     parent_category_name = '酒水'
            GROUP BY material_code
                     ,category_name
        ) c
ON      c.material_code = a.material_code
LEFT JOIN   (
                SELECT  sku_name
                        ,sap_code
                        ,unit_code
                        ,unit_name
                FROM    udi.ods_chain_scm_customer_product_rel_df --找物料名称
                WHERE   ds = '20230418'
                GROUP BY sku_name
                         ,sap_code
                         ,unit_name
                         ,unit_code
            ) d
ON      d.sap_code = c.material_code
ORDER BY sap_store_name

) d2

ON d2.sap_store_name = d1.sap_store_name
AND d2.category_name = d1.category_name
AND d2.sku_name = d1.sku_name



FULL  JOIN 
--UNION ALL 

(

--3月 开货到店酒水数据
SELECT 
shop_name AS sap_store_name
,category_name
,sku_name 
,arrive_amount AS labst
,unit_name
--,a.material_code
--,material_unit
--,change_type_name
,'3月开货到店酒水' AS class
FROM 
(
--3月份，开货到店酒水数据
SELECT 
        shop_id
        ,shop_name
        ,material_code
        --,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
        ,material_unit
        ,ABS(ROUND(SUM(NVL(change_amount,0)),2)) AS arrive_amount
        ,change_type  
        ,change_type_name 
    FROM udi.ods_chain_scm_material_change_record_df
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'ADD_ORDER_GOODS'  --开货收货入库
    AND change_time 
    BETWEEN '2023-03-01 08:00:00'
    AND '2023-04-01 08:00:00'
    --AND shop_name = '成都十九店' AND material_code = '4769583'
    GROUP BY 
        shop_id
        ,shop_name
        ,material_code
        ,material_unit
        ,change_type
        ,change_type_name
        --,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
) a
JOIN 
(
--1.0找酒水编码
SELECT 
material_code
,category_name
FROM udi.ods_chain_scm_material_category_rel_df --物料分类
WHERE ds = '20230418'
AND parent_category_name = '酒水'
GROUP BY material_code
,category_name
) b
ON a.material_code = b.material_code
LEFT JOIN   (
SELECT  sku_name
        ,sap_code
        ,unit_code
        ,unit_name
FROM    udi.ods_chain_scm_customer_product_rel_df --找物料名称
WHERE   ds = '20230418'
GROUP BY sku_name
         ,sap_code
         ,unit_name
         ,unit_code
            ) d
ON      d.sap_code = b.material_code

) d3

ON d3.sap_store_name = d1.sap_store_name
AND d3.category_name = d1.category_name
AND d3.sku_name = d1.sku_name

ORDER BY store_name DESC ;


--CREATE TABLE AS ;
--SHOW CREATE TABLE uat.L_m_20230423 ;
--CREATE TABLE IF NOT EXISTS uat.L_m_20230420 ;
--CREATE TABLE IF NOT EXISTS uat.L_m_20230420 LIFECYCLE 3 AS --创建临时表 ;
