--odps sql 
--********************************************************************--
--创建时间:2023-04-24 18:49:43
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


CREATE TABLE uat.pypk0428 LIFECYCLE 3 AS 

SELECT 
b.shop_name AS shop_name1
,b.py_amount
,c.shop_name AS shop_name2
,c.pk_amount
FROM 
(
SELECT 
shop_name
--,COUNT(1) AS py_count
,SUM(change_amount) AS py_amount
FROM 
(
SELECT shop_name
        ,material_name
        ,change_amount
        ,CASE WHEN change_amount >0 THEN 'py'
        ELSE 'pk' END AS tag
        --,SUM(CAST(change_amount AS DOUBLE)) AS total_change_amonut -- 总盘亏盘盈(变化量)
FROM udi.ods_chain_scm_inventory_count_details_df
WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = '20230428'
--AND REPLACE(SUBSTR(inventory_date,1,10),'-','') BETWEEN '20230428' AND '20230428'
--AND  shop_name = '武汉四十八店' 
) a 
WHERE tag = 'py'
GROUP BY 
shop_name
) b

FULL JOIN 

(
SELECT 
shop_name
--,COUNT(1) AS pk_count
,SUM(change_amount) AS pk_amount
FROM 
(
SELECT shop_name
       ,material_name
       ,change_amount
       ,CASE WHEN change_amount >0 THEN 'py'
       ELSE 'pk' END AS tag
       --,SUM(CAST(change_amount AS DOUBLE)) AS total_change_amonut -- 总盘亏盘盈(变化量)
FROM udi.ods_chain_scm_inventory_count_details_df
WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = '20230428'
--AND REPLACE(SUBSTR(inventory_date,1,10),'-','') BETWEEN '20230428' AND '20230428'
--AND  shop_name = '武汉四十八店' 
) a 
WHERE tag = 'pk'
GROUP BY 
shop_name
) c
ON b.shop_name = c.shop_name
--WHERE b.shop_name = '武汉四十八店';
;
SELECT * FROM uat.pypk0428 ;