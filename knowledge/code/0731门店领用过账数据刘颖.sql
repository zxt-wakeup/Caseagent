--比如北京一店 7月1-12，已领用未过账的物料数量是200条
WITH  a AS (
SELECT 
shop_name,category,COUNT(1) AS cnt
FROM 
(
SELECT 
shop_name
,CASE WHEN parent_category_name = "酒水" THEN '酒水'
ELSE  "其它" END AS category
,material_name
FROM 
 (
SELECT  *
FROM    udi.ods_chain_scm_collect_df
WHERE   ds = '${bizdate}'
AND collect_time >= '2023-07-01 00:00:00'
AND charge_against_status = 0 AND  collect_status = 1
AND collect_type_name NOT IN ("外卖成本领用","锅底加汤")
--AND     REPLACE(SUBSTR(collect_time,1,10),'-','') ='${bizdate}'
) a    
JOIN 
(
SELECT 
material_code
,category_name
,parent_category_name --一级
FROM 
udi.ods_chain_scm_material_category_rel_df --物料分类表
WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
) b 
ON a.material_code = b.material_code
)
GROUP BY shop_name,category
)
SELECT a.shop_name,a.cnt AS "酒水未过账",b.cnt AS "其它未过账",a.cnt+b.cnt AS "未过账总计" FROM 
(SELECT * FROM a  WHERE category="酒水") a
JOIN 
(SELECT * FROM a  WHERE category="其它") b
ON a.shop_name = b.shop_name
;