

----
SELECT
  shop_id,
  material_code,
  material_base_unit_code,
  t_7_arrive,
  t_1_arrive,
  t_1_out,
  t_arrive,
  t_out,
  replace_yesterday_out,
  replace_max30_in,
  ds
 FROM alg_prd.ods_change_record_static_hf
 WHERE ds = '2025051911_old';
 
 
 
 ---
 select a.shop_id,a.material_code,a.max_qty,a.reduce_last1,b.replace_yesterday_out,b.replace_max30_in 
 from alg_prd.ads_algo_material_recommend_check_df a 
 left JOIN (SELECT
  shop_id,
  material_code,
  material_base_unit_code,
  t_7_arrive,
  t_1_arrive,
  t_1_out,
  t_arrive,
  t_out,
  replace_yesterday_out,
  replace_max30_in,
  ds
 FROM alg_prd.ods_change_record_static_hf
 WHERE ds = '2025051911') b ON a.shop_id = b.shop_id AND a.material_code = b.material_code
 WHERE a.ds=2025051911 and a.reduce_last1=nvl(b.replace_yesterday_out,0) and a.max_qty=b.replace_max30_in;

 ---

 ----
SELECT COUNT(1) from(select shop_id,material_code,type 
            from uat.ai_order_temporary_0515 GROUP BY  shop_id,material_code,type);


----

--
SELECT 
        ds,SUBSTR(change_time,1,10)
    FROM udi.src_chain_scm_material_change_record_hi a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds >=20250506
    AND change_type = 'ADD_ORDER_GOODS' and change_time
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today-6}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY ds,SUBSTR(change_time,1,10);

---
SELECT
 max(change_time),MIN(change_time)
 FROM udi.src_chain_scm_material_change_record_hi
 WHERE ds = '20250513';

 ---
 SELECT * from uat.ai_order_temporary_0515_new ORDER BY shop_id,material_code,material_base_unit_code;

  SELECT * from uat.ai_order_temporary_0515 ORDER BY shop_id,material_code,material_base_unit_code;

---
SELECT COUNT(1) from uat.ai_order_temporary_0515_new;
SELECT COUNT(1) from uat.ai_order_temporary_0515;



----
SELECT  a.shop_id
        ,a.material_code
        ,a.material_base_unit_code
        ,a.t_1_out
        ,b.t_1_out AS t2
        ,a.t_1_arrive
        ,b.t_1_arrive AS a2
FROM    uat.ai_order_temporary_0515_new a
LEFT JOIN uat.ai_order_temporary_0515 b
ON      a.shop_id = b.shop_id
AND     a.material_code = b.material_code
AND     a.material_base_unit_code = b.material_base_unit_code
WHERE   abs(a.t_1_arrive - nvl(b.t_1_arrive, 0))>0.01 
;
---

----
SELECT  a.shop_id
        ,a.material_code
        ,a.material_base_unit_code
        ,a.t_1_out
        ,b.t_1_out AS t2
        ,a.t_1_arrive
        ,b.t_1_arrive AS a2
        ,a.t_out
        ,b.t_out AS t21
        ,a.t_arrive
        ,b.t_arrive AS a21
        ,a.t_7_arrive
        ,b.t_7_arrive AS a22
FROM    alg_prd.ods_change_record_static_hf a
LEFT JOIN alg_prd.ods_change_record_static_hf b
ON      a.shop_id = b.shop_id
AND     a.material_code = b.material_code
AND     a.material_base_unit_code = b.material_base_unit_code
WHERE   abs(a.t_arrive - nvl(b.t_arrive, 0))>0.01 and a.ds='${todayhh}' and b.ds='${todayhh}_old';

--
----
SELECT  a.shop_id
        ,a.material_code
        ,a.material_base_unit_code
        ,a.t_1_out
        ,b.t_1_out AS t2
        ,a.t_1_arrive
        ,b.t_1_arrive AS a2
        ,a.t_out
        ,b.t_out AS t21
        ,a.t_arrive
        ,b.t_arrive AS a21
        ,a.t_7_arrive
        ,b.t_7_arrive AS a22
FROM    alg_prd.ods_change_record_static_hf a
LEFT JOIN alg_prd.ods_change_record_static_hf b
ON      a.shop_id = b.shop_id
AND     a.material_code = b.material_code
AND     a.material_base_unit_code = b.material_base_unit_code
WHERE   abs(a.t_arrive - nvl(b.t_arrive, 0))>0.01 and a.ds='${todayhh}' and b.ds='${todayhh}_old';



---
SELECT
  shop_id,
  material_code,
  material_base_unit_code,
  t_7_arrive,
  t_1_arrive,
  t_1_out,
  t_arrive,
  t_out,
  ds
 FROM alg_prd.ods_change_record_static_hf
 WHERE ds = '2025051516';




--- 
SELECT * from udi.src_chain_scm_material_change_record_hi WHERE ds='${bizdate}'
and shop_id='49E73CB00DC64452000163E32A492001'
 and material_code='4733327';



---- 核查数据对比
select max_qty,reduce_last1,add_last1,reduce_last1,forecast_inventory_avg,redeuce_today from 
alg_prd.ads_algo_material_recommend_check_df where ds='2025052010';

---
select max_qty,reduce_last1,add_last1,reduce_last1,forecast_inventory_avg,redeuce_today from 
alg_prd_dev.ads_algo_material_recommend_check_df where ds='2025052010';




---
SELECT
prd.max_qty AS prd_max_qty,
dev.max_qty AS dev_max_qty,
prd.reduce_last1 AS prd_reduce_last1,
dev.reduce_last1 AS dev_reduce_last1,
prd.add_last1 AS prd_add_last1,
dev.add_last1 AS dev_add_last1,
prd.forecast_inventory_avg AS prd_forecast_inventory_avg,
dev.forecast_inventory_avg AS dev_forecast_inventory_avg,
prd.redeuce_today AS prd_redeuce_today,
dev.redeuce_today AS dev_redeuce_today,
prd.store_code,
prd.material_code,
prd.store_name
FROM
(
SELECT
max_qty,
reduce_last1,
add_last1,
forecast_inventory_avg,
redeuce_today,
store_code,
material_code,store_name
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025052018'
) prd
LEFT JOIN
(
SELECT
max_qty,
reduce_last1,
add_last1,
forecast_inventory_avg,
redeuce_today,
store_code,
material_code
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025052015'
) dev
ON prd.store_code = dev.store_code AND prd.material_code = dev.material_code where abs(prd.forecast_inventory_avg - nvl(dev.forecast_inventory_avg,0))>0.1;


---
--
SELECT * from udi.src_chain_scm_material_change_record_hi WHERE ds='${bizdate}'
and shop_name='杭州六店'
 and material_code='4028107';
--

--- 
select * from alg_prd.ads_algo_material_recommend_check_df 
where ds='2025052014' and store_name='宸海记济南品牌一店'
and material_code='4051954';
--

---
select order_type,count(1) from alg_prd.ads_algo_material_recommend_check_df 
where ds='2025052014' and is_distribute='是' GROUP BY order_type;

--

SELECT store_name,capacity,total_table from alg_prd.ads_monitor_summary_aipush_di_new 
where ds=MAX_PT('alg_prd.ads_monitor_summary_aipush_di_new') GROUP BY store_name,capacity,total_table;

--
with cutoff as (
SELECT shop_name,category_name,1 AS cutoff_flag FROM alg_prd.src_algo_material_recommend_cutoff_df
WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df'))

SELECT store_code,a.shop_name,material_code,a.cutoff_flag,a.category_name,parent_category_name
from alg_prd.dwd_strategy_inputdata_merge_di a 
left join cutoff on a.shop_name=cutoff.shop_name and a.category_name=cutoff.category_name
where a.ds=2025052014 and a.shop_name='宸海记济南品牌一店'
and material_code='4051954';

--
SELECT store_code,shop_name,material_code,cutoff_flag,category_name,parent_category_name
from alg_prd.dwd_strategy_inputdata_merge_di where ds=2025052014 and shop_name='宸海记济南品牌一店'
and category_name='蔬菜';

---
SELECT shop_name,category_name,1 AS cutoff_flag FROM alg_prd.src_algo_material_recommend_cutoff_df
WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df');
--


--
with cutoff as (
SELECT shop_name,category_name,1 AS cutoff_flag FROM alg_prd.src_algo_material_recommend_cutoff_df
WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df'))
SELECT store_code,a.shop_name,material_code,a.cutoff_flag,a.category_name,parent_category_name,cutoff.cutoff_flag,a.material_code,pos_store_id
from alg_prd.dwd_strategy_inputdata_merge_di a 
left join cutoff on a.shop_name=cutoff.shop_name and a.category_name=cutoff.category_name
where a.ds=2025052014 and a.shop_name='宸海记济南品牌一店'
and a.category_name='蔬菜';


--
with cutoff as (
SELECT shop_name,category_name,1 AS cutoff_flag FROM alg_prd.src_algo_material_recommend_cutoff_df
WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df'))
SELECT store_code,a.shop_name,material_code,a.cutoff_flag,a.category_name,parent_category_name,cutoff.cutoff_flag as f2,a.material_code,pos_store_id
from alg_prd.dwd_strategy_inputdata_merge_di a 
left join cutoff on a.shop_name=cutoff.shop_name and a.category_name=cutoff.category_name
where a.ds=2025052015  and a.cutoff_flag =1;

--
SELECT cutoff_flag from alg_prd.dwd_strategy_inputdata_remake where ds=2025052011
and pos_store_id='46CE2960531C7692000163E32A49202D' and material_code='4051954';

---
SELECT cutoff_flag from alg_prd.dwd_strategy_inputdata_remake where ds=2025052011
and  cutoff_flag is not NULL ;


---
SELECT cutoff_flag,COUNT(1) 
from alg_prd.dwd_strategy_inputdata_merge_di a
 where ds='2025052015' GROUP BY cutoff_flag;

 ---
 select recent_order_forbid_date_cnt,sales_days,COUNT(1)
 from alg_prd.ads_algo_material_recommend_check_df where ds=2025052111 and is_distribute='是'
 GROUP BY recent_order_forbid_date_cnt,sales_days
 ;