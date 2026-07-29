--odps sql 
--********************************************************************--
--创建时间:2025-12-09 16:16:54
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH tran_avg as (
    select pos_store_id,store_name, sum(tran_veg) as tran_avg from (
select a.adb_time,a.store_code,a.store_name,a.tran_veg,nvl(b.pos_store_id,c.pos_store_id) as pos_store_id
 FROM uds.ads_fin_emp_clock_num_di a
 left join (
     select * from 
argo_2.ads_algo_gyl_base_organization_day_df
where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
 ) b 
 on a.store_code = b.store_code
  left join (
     select * from 
argo_2.ads_algo_gyl_base_organization_day_df
where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
 ) c
 on a.store_code = c.store_old_code
 WHERE a.ds >= '${today_14}'
 AND  a.ds <='${today}'
 and a.tran_veg >0
)
GROUP BY  pos_store_id,store_name
)
,sale_num as ( --店菜品的近15天销售明细数据
select shop_id,sum(sale_quantity) as sale_quantity from (
select a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,a.dish_unicode,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','') as sale_date
from udi.ods_pos_rep_dish_sale_shop_df a
JOIN cmdm.dim_pub_store_basic AS st 
  ON a.shop_id = st.pos_store_id
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
--  left join (
--      select * --dish_id,dish_unicode
--      from cmdm.dim_itm_dish
--      where ds=max_pt('cmdm.dim_itm_dish')
--      ) b
--      on a.dish_id = b.dish_id
--      and a.standard_name =b.standard_name
where a.ds = '${bizdate}'
AND REPLACE(SUBSTR(busi_date, 1, 10), '-', '') >=  '${today_14}'
and REPLACE(SUBSTR(busi_date,1,10),'-','')<'${today}'
)
GROUP BY shop_id
)
,
avg_dish_tran as (
select pos_store_id,store_name,tran_avg,sale_quantity, sale_quantity/tran_avg as avg_dish_tran from tran_avg a 
left join sale_num b 
on a.pos_store_id = b.shop_id
)
,sum_dish_sales_hh as (
select pos_store_id,hh,sum(hour_sale_cnt) as sum_dish_sales_hh from (
SELECT
  pos_store_id,
  store_code,
  busi_date,
  forecast_date,
  date_type,
  dish_unicode,
  hh,
  hour_sale_cnt,
  day_sale_cnt,
  hour_sale_ratio,
  dish_type_parent_code,
  dish_type_parent_name,
  dish_type_children_code,
  dish_type_children_name
 FROM argo_2.dwd_dish_hour_forecast_df
 WHERE ds = MAX_PT('argo_2.dwd_dish_hour_forecast_df')
 and  forecast_date = '${today+1}'
--  and dish_type_children_name in (
--     '河鲜海鲜类','毛肚类','牛肉类','猪产品','丸滑鱼糜类','禽蛋类','羊肉类','组合','叶菜类','根茎类','豆制品','菌类','组合类','粉面类','笋类','海菜类','套餐'
-- )
)
GROUP BY pos_store_id,hh
)
select 
    a.pos_store_id,
    b.store_name,
    '${today+1}' as forecast_date,
    a.hh,
    a.sum_dish_sales_hh,
    b.avg_dish_tran,
    ceil(sum_dish_sales_hh / avg_dish_tran) as tran_num
from sum_dish_sales_hh a 
left join avg_dish_tran b 
on a.pos_store_id = b.pos_store_id


;