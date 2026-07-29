--odps sql 
--********************************************************************--
--创建时间:2025-03-05 22:05:55
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--- 状态码不符合预期
select * from alg_prd.ads_algo_material_recommend_check_df 
WHERE ds=2025030311 and material_code='4030692' and store_name='广州五店';
--- 
select * from alg_prd.dwd_dish_status_df 
where ds='20250303' and store_code='102116' and material_code='4030692';
---  40204
select * from alg_prd.ads_algo_material_recommend_check_df 
WHERE ds=2025022611 and material_code='3008794' and store_name='广州二十店';
--
select * from alg_prd.ads_algo_material_recommend_check_df 
WHERE ds=2025022611 and material_replace_code='40204' and store_name='广州二十店';

---
select * from  alg_prd.ads_material_recommend_num_di 
    where ds='20250226' and shopname='广州二十店' and material_code in 
        (3008098,
        3008430,
        3008853,
        4047121,
        3008212,
        4047119,
        3008120,
        3008794,
        3008736,
        3008803) and version='20250226110000';
---- 



---
select version,status,COUNT(1) from alg_prd.ads_material_recommend_num_di where ds=20250306 GROUP BY version,status;
---
select version,avg(recommendnum) from alg_prd.ads_material_recommend_num_di where ds=20250306 GROUP BY version;

----
select VERSION ,COUNT(1) from alg_prd.ads_material_recommend_num_di where ds=20250306 GROUP BY version;

-----
select *  from 
alg_prd.ads_material_recommend_num_di a where ds=20250306 and status =1 
and exists(select 1  from 
alg_prd.ads_material_recommend_num_di b where a.shopname = b.shopname 
and a.material_code=b.material_code and b.status = 2 and b.version='20250305090000' and b.ds=20250305);

--- 
-----
select *  from 
alg_prd.ads_material_recommend_num_di a where ds=20250306 and status =1 
and exists(select 1  from 
alg_prd.ads_material_recommend_num_di b where a.shopname = b.shopname 
and a.material_code=b.material_code and b.status = 2 and b.version='20250305090000' and b.ds=20250305) ;
---
select *  from 
alg_prd.ads_material_recommend_num_di b where status=2 and b.version='20250305090000' 
and b.ds=20250305 and shopname='北京九十二店' and material_code=4736583;

----
select * from alg_prd.dwd_dish_status_df 
where ds='20250305' and store_code='118235' and material_code='4736583';

----
select * from alg_prd.dwd_dish_status_df 
where ds='20250304' and store_code='118235' and material_code='4736583';

---
select * from  alg_prd.dws_stock_goods_inventory_snapshot_day_df where ds = '20250305';


---
SELECT
  *
 FROM alg_prd_dev.ads_put_in_foundation_di a
 WHERE a.ds = '20250424' and not EXISTS (select 1 from  alg_prd.ads_put_in_foundation_di b
 WHERE b.ds = '20250424' and a.store_code =b.store_code and a.time = b.time and a.capacity = b.capacity and a.adb_time=b.adb_time) ;
--

 ---
 select * from alg_prd.ads_aggregate_put_in_foundation_di 
 WHERE ds>'20250401' and store_name='北京二十八店';
---

---
 select * from alg_prd.ads_put_in_foundation_di 
 WHERE ds>'20250401' and store_name='北京二十八店';
--
 ---
SELECT
  store_code,material_code,version,COUNT(1)
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025042419' 
 GROUP BY store_code,material_code,version HAVING COUNT(1) > 1;


 ---
  select VERSION ,shopname,material_code,COUNT(1) 
 from alg_prd.ads_material_recommend_num_di where ds='20250424' and version='20250424200000'
  group by VERSION,shopname,material_code  having COUNT(1) > 1;


---
select shop_name,material_code,COUNT(1) 
from (select DISTINCT * from alg_prd.dwd_strategy_inputdata_merge_di where ds=2025042511) GROUP BY shop_name,material_code HAVING COUNT(1) > 1;;

---
select * from alg_prd.dwd_strategy_inputdata_merge_di 
    where ds=2025042511 and shop_name='西安四十一店' and material_code='1000002';

--- 
select * from alg_prd_dev.ads_put_in_foundation_di where ds=20250425;


---
SELECT
  b.store_name
 FROM alg_prd.ods_forecast_put_in_foundation_di a
  left JOIN (SELECT
  store_code,
  store_name
 FROM cmdm.dim_pub_store_basic
 WHERE ds=MAX_PT('cmdm.dim_pub_store_basic') GROUP BY store_code,
  store_name) b
 ON  a.store_code = b.store_code
 WHERE a.ds = '20250424' and b.store_name in ('北京二十四店','北京二十八店','北京四十一店','北京五十五店','北京九十八店','北京八十七店','北京五十四店','北京九十四店','北京七十三店','北京五十三店','北京七十店','北京七十二店','北京十七店','北京十四店','北京三十六店','北京五十八店','南京十七店','南京二十六店','南京十八店','南京三十三店','南京十三店','南京三十店','北京六十一店','北京三十九店','北京三十二店','北京六十九店','北京八十九店','北京十六店','深圳十三店','中山七店','合肥三店','西安五十七店','北京三十五店','合肥十二店','深圳六十二店')
 GROUP BY b.store_name;




 ---
 SELECT
  adb_time,
  a.store_code,
  store_name,
  time,
  real_tabs_num,
  case when capacity='8人桌' then 3
  when capacity='2~4人桌' then 1
  when capacity='6人桌' then 2
  when capacity='8人以上桌' then 4
  when capacity='包间' then 5
  ELSE NULL 
  end as capacity ,
  total_table,
  busi_table_cou,
  busi_table_rate,
  pre_num,
  pre_store_num,
  pre_store_trade_num,
  max_tab_num,
  disperse_num,
  empty_tab,
  candidate,
  candidate_success,
  candidate_fail,
  user_cancel,
  ftl,
  xs_tfl,
  table_allowance,
  ds
 FROM alg_prd.dwd_put_in_foundation_di a
 WHERE ds >= '20250330' and store_name='北京二十八店';

 ---
 SELECT  *
FROM    alg_prd.dwd_strategy_inputdata_merge_di
WHERE   ds = 2025102314
AND     shop_name = '长沙八店'
AND     (
            material_code = '4036093'
            OR      material_code = '4000843'
)
;
 --- 状态码不符合预期
select * from alg_prd.ads_algo_material_recommend_check_df 
WHERE ds=2025102311 and  (
            material_code = '4036093'
            OR      material_code = '4000843'
) and store_name='长沙八店';