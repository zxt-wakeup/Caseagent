--odps sql 
--********************************************************************--
--创建时间:2023-08-09 13:39:40
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;
CREATE TABLE uat.liuj_01 LIFECYCLE 1 AS  
SELECT  
        ds AS 日期
        ,store_name
        ,dish_full_name
        ,dish_type_children_name
        ,REPLACE(REPLACE(practice,'放同一边',''),'放对角','') AS 口味
        ,SUM(quantity) AS 销量
FROM    edw_prd.dwd_trd_order_di a 
INNER JOIN 
    (SELECT
        
                        mdm_dish_id,
                        dish_type_children_name
                    FROM cmdm.dim_itm_dish
                    WHERE ds = '${bizdate}' 
                    AND dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类')
    ) b
ON a.dish_connect_stan_id = b.mdm_dish_id
WHERE   ds >= '${bizdate_30}'
AND     ds <= '${bizdate}'
AND     is_combo_detail = 'N' --不取套餐明细数据
AND     dish_type IN ('3')
AND store_name IN ('北京三店',
'北京十一店',
'北京十七店',
'北京十九店',
'北京三十五店',
'北京四十三店',
'北京五十店',
'北京五十一店',
'北京五十五店',
'北京九十三店')
GROUP BY ds
         ,store_name
         ,dish_full_name
         ,dish_type_children_name
         ,REPLACE(REPLACE(practice,'放同一边',''),'放对角','')
;