--odps sql 
--********************************************************************--
--创建时间:2026-03-07 11:37:57
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with 
table1 as (
SELECT 门店名称,实际沽清是否剔除 FROM argo_2_dev.gyl_store
                WHERE   实际沽清是否剔除 IN ('否','仅剔除果蔬')
)
,
table2 as (
select store_name,shop_id,material_code,
parent_category_name,inventory,reduce_sale_out
from argo_2.dwd_algo_seal_stock_all_index_df
--from alg_prd.ads_seal_stock_all_index_di
where 
ds >= '${start_dt}' and ds <= '${end_dt}'
and reduce_sale_out <> 0
and is_recommend = 1
and store_name  in ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
)
-- and parent_category_name <>'杂货'
-- and parent_category_name <> '手作饮品类'
)
,
table3 as (
SELECT t2.store_name,t2.material_code,t2.parent_category_name,   
    CASE 
        WHEN t2.inventory < 0 THEN 0 
        ELSE t2.inventory 
    END AS inventory,
    reduce_sale_out
FROM table2 t2
JOIN table1 t1 ON t2.store_name = t1.门店名称
WHERE (t1.实际沽清是否剔除 = '否') 
   OR (t1.实际沽清是否剔除 = '仅剔除果蔬' AND t2.parent_category_name != '果蔬')
)
select sum(inventory)/sum(reduce_sale_out) as 周转
from table3
;

--中台化门店
---2月份菜品在售信息
create table st_dish_code_02 AS 
WITH tb AS (
    SELECT  store_code, store_name,实际沽清是否剔除
    FROM    (
                SELECT  store_code, store_name, pos_store_id
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) a
    JOIN    (
                SELECT  门店名称,实际沽清是否剔除
                FROM    gyl_store a
                WHERE   实际沽清是否剔除 IN ('否','仅剔除果蔬')
            ) b
    ON      a.store_name = b.门店名称
    WHERE store_name in ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店')
)
,st AS (    
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb AS b
  ON a.store_code = b.store_code
WHERE ds >= 20260201
AND ds <= 20260223
AND dish_type_parent_name not in ('小份菜','省心拼盘')
AND is_sale = 'Y'
AND is_delete = 'N'
AND a.dish_code not in (select dish_code from dish_code_0306 where 是否剔除 = '是')
AND 实际沽清是否剔除 = '否'
GROUP BY a.ds,a.store_name,a.dish_code
UNION
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb AS b
  ON a.store_code = b.store_code
WHERE ds >= 20260201
AND ds <= 20260223
AND dish_type_parent_name not in ('小份菜','省心拼盘')
--AND dish_type_children_name NOT LIKE '%鲜切%'
--AND dish_type_children_name NOT IN ('蔬菜类','菌菇类','鲜榨果汁','鲜品特选','鲜活海鲜','鲜蔬季','河/海鲜类')
AND is_sale = 'Y'
AND is_delete = 'N'
AND a.dish_code not in (select dish_code from dish_code_0306 where 是否剔除 IN ('是','果蔬'))
AND 实际沽清是否剔除 = '仅剔除果蔬'
GROUP BY a.ds,a.store_name,a.dish_code
)
SELECT *
FROM st AS a
;
 -- 最终算法用数--分母
SELECT COUNT(DISTINCT a.dish_code) AS dish_cnt
FROM st_dish_code_02 AS a
;