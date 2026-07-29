--odps sql 
--********************************************************************--
--创建时间:2023-07-12 16:45:40
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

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
SELECT  *--collect_time
        --,shop_name
        --,material_code
        --,material_name
        --,collect_number
        --,material_unit_name
        --,material_unit_code --物料基本单位编码
        --,unit_price
        --,total_price
        --,collect_type_name
        --,collect_reason
        --,CONCAT(general_ledger_name,'-',general_ledger_code) AS general_ledger_name
        --,CONCAT(cost_name,'-',cost_code) AS cost_name
        --,CONCAT(prctr_text,'_',prctr_code) AS  prctr_text
        --,sap_code
        --,CASE   WHEN charge_against_status = 0 THEN '已领用'
        --        WHEN charge_against_status = 1 THEN '已作废'
        --        ELSE charge_against_status
        --END AS charge_against_status --0:未冲销（已领用），1:已冲销(已作废)
        --,CASE   WHEN collect_status = 0 THEN '已过账'
        --        WHEN collect_status = 1 THEN '未过账'
        --        ELSE '计入成本'
        --END AS collect_status
        --,shop_id
        --,COALESCE(sap_batch_id,batch_id) AS sap_batch_id
        --,CASE   WHEN collect_type_code = 'SCM_COLLECT_TYPE_NEW_03' THEN 'Z11'
        --        ELSE '201'
        --END AS collect_type_code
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
WHERE ds = ${bizdate}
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