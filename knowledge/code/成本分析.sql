--odps sql 
--********************************************************************--
--创建时间:2026-04-13 20:48:29
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as (
SELECT
  year,
  adbtime,
    REPLACE(store_name, ' ', '') AS store_name,
    REPLACE(month, ' ', '') AS month,
  in_come,
  cost,
  gross_profit,
  city,
  opentime,
  open_status,
  area
 FROM argo_2_dev.src_feishu_argo_gross_profit_df a 
 WHERE ds = '20260409' 
 and area = ' 张小军 '
       AND REPLACE(store_name, ' ', '') IN (
        SELECT store_name
        FROM argo_2.src_feishu_argo_mid_store_df
        WHERE ds = 2026041210
          AND flag = '是'
      )
)
-- select store_name from table1 where month in ('1月','11月','2月') GROUP BY store_name;
select 
avg(in_come) as in_come,
 avg(cost) as cost
 from table1
 --where month = '3月';
 where month in ('1月','11月','12月');



with
 mid_turn as (
select store_name,shop_id,a.material_code,
parent_category_name,inventory,reduce_sale_out,manager_region_name
from argo_2.dwd_algo_seal_stock_all_index_df a
--from alg_prd.ads_seal_stock_all_index_di
where ds >= '20260301'
and ds <= '20260331'
and reduce_sale_out <> 0
and manager_region_name = '张小军'
and is_recommend = 1
and store_name in    
(
            select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = 2026041111
and flag = '是'
)
AND  parent_category_name in ('酒水','果蔬','保鲜',"常温",'冷冻','火锅底料')
and    NOT  EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )

-- union ALL 
-- select store_name,shop_id,a.material_code,
-- parent_category_name,inventory,reduce_sale_out,manager_region_name
-- from alg_prd.ads_seal_stock_all_index_di a
-- --from alg_prd.ads_seal_stock_all_index_di
-- where ds >= '20260301'
-- and ds <= '20260331'
-- and reduce_sale_out <> 0
-- and manager_region_name = '张小军'
-- and is_recommend = 1
-- and store_name not in    
-- (
--             select store_name from 
-- argo_2.src_feishu_argo_mid_store_df
-- where ds = 2026041111
-- and flag = '是'
-- )
-- and    NOT  EXISTS(SELECT 1 
--             FROM argo_2.src_scm_material_configuration_item_df AS xlt
--             WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
--               AND a.material_code = xlt.material_code
--               AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
--               AND xlt.config_value = 'WASTAGE'
--             )

)
select sum(inventory)/sum(reduce_sale_out) from mid_turn
;
--select * from mid_turn;
select avg(turn_day) from (
select 
inventory/reduce_sale_out as turn_day 
from mid_turn
)
;


INSERT OVERWRITE TABLE argo_2.ads_argo_turnove_days_df PARTITION(ds='${bizdate}')
select 
 (select sum(inventory)/sum(reduce_sale_out) from no_mid_turn) as  非中台门店周转天数,
 (select sum(inventory)/sum(reduce_sale_out) from mid_turn) as  中台门店周转天数;


 ;

 select parent_category_name
 from  argo_2.dwd_algo_seal_stock_all_index_df
 where ds = MAX_PT('argo_2.dwd_algo_seal_stock_all_index_df')
 GROUP BY parent_category_name

 ;

WITH 
mid_turn as (
select store_name,shop_id,a.material_code,
parent_category_name,inventory,reduce_sale_out,manager_region_name
from argo_2.dwd_algo_seal_stock_all_index_df a
--from alg_prd.ads_seal_stock_all_index_di
where ds >= '20260301'
and ds <= '20260331'
and reduce_sale_out <> 0
and manager_region_name = '张小军'
and is_recommend = 1
and store_name in    
(
            select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = 2026041111
and flag = '是'
))
select store_name
from mid_turn
group by store_name
;

select store_name,take_date from 
argo_2.src_feishu_argo_mid_store_df
where ds = 2026041111
and city = '深圳'

;











;
WITH 
 mid_turn as (
select store_name,shop_id,a.material_code,
parent_category_name,inventory,reduce_sale_out,manager_region_name
from argo_2.dwd_algo_seal_stock_all_index_df a
--from alg_prd.ads_seal_stock_all_index_di
where ds >= '20260301'
and ds <= '20260331'
and reduce_sale_out <> 0
and manager_region_name = '张小军'
and is_recommend = 1
and store_name not in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
AND  parent_category_name in ('酒水','果蔬','保鲜',"常温",'冷冻','火锅底料')
and    NOT  EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
 )
select sum(inventory)/sum(reduce_sale_out) from mid_turn
;




