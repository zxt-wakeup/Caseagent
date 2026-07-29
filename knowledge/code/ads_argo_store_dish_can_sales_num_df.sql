--odps sql 
--********************************************************************--
--创建时间:2026-05-29 11:22:39
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



with
tb AS (

                SELECT store_code, store_name
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                and prov_name in ('北京市','广东省')

)
,st AS (    
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb AS b
  ON a.store_code = b.store_code
WHERE ds >='${today-8}'
-- AND ds <= '${today-2}'
AND is_sale = 'Y'
AND is_delete = 'N'
GROUP BY a.ds,a.store_name,a.dish_code
UNION
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb AS b
  ON a.store_code = b.store_code
WHERE ds >= '${today-8}'
-- AND ds <='${today-2}'
--AND dish_type_children_name NOT LIKE '%鲜切%'
--AND dish_type_children_name NOT IN ('蔬菜类','菌菇类','鲜榨果汁','鲜品特选','鲜活海鲜','鲜蔬季','河/海鲜类')
AND is_sale = 'Y'
AND is_delete = 'N'
-- AND a.dish_code not in (select dish_code from dish_code_0306 where 是否剔除 IN ('是','果蔬'))
-- AND 实际沽清是否剔除 = '仅剔除果蔬'
GROUP BY a.ds,a.store_name,a.dish_code
)

INSERT OVERWRITE TABLE argo_2.ads_argo_store_dish_can_sales_num_df PARTITION (pt = '${bizdate}')
--select sum(dish_cnt) from (
SELECT a.ds,a.store_name,COUNT(DISTINCT a.dish_code) AS dish_cnt
FROM st AS a
group by a.ds,a.store_name
--)
;




-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_store_dish_can_sales_num_df(
-- 	ds STRING COMMENT '时间',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 dish_cnt double COMMENT '在售数'
-- ) 
-- PARTITIONED BY (pt STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='shoumai');
-- ;
