--odps sql 
--********************************************************************--
--创建时间:2025-02-10 17:28:53
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
select store_old_code,store_new_name  from udi.manual_feishu_jm_store_mapping;
---
SELECT * from cmdm.dim_pub_store_basic  where ds=MAX_PT('cmdm.dim_pub_store_basic') and store_code='114650';
---
with md AS (SELECT a.store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')

SELECT --门店
    md.store_code,md.store_name,bom_relate_id,dish_code
    ,3 AS rn --将门店级别设置为3
FROM 
    udi.src_aidish_pro_bom_area_df AS a --bom区域
JOIN md
ON a.area_name = md.store_name
WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
AND a.ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
AND a.change_status = "1" 
--AND a.nation_code = 'CN'
AND channel_code = 'POS'
AND a.dr ='N';
---

select * from alg_prd.ads_alg_materia_relate_di WHERE ds>2025021000 and shopid='45C25EC3ABF7EC3C000163E06011D037' and material_code='4052004';

---
SELECT --门店
    area_name,bom_relate_id,dish_code
    ,3 AS rn --将门店级别设置为3
FROM 
    udi.src_aidish_pro_bom_area_df AS a --bom区域
WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
AND a.ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
AND a.change_status = "1" 
--AND a.nation_code = 'CN'
AND channel_code = 'POS'
AND a.dr ='N';


----
SELECT * from alg_prd.src_algo_material_recommend_cutoff_df 
where ds=MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df');

---
SELECT json_base FROM alg_prd.dwd_algo_material_recommend_input_data_di WHERE hi = 2025021011 and  json_base like '%兰州一店%';

--
select *  from udi.manual_feishu_jm_store_mapping;
---
select * from alg_prd.ads_algo_material_recommend_check_df where ds='2025020911' and store_name='和派兰州品牌一店' and category_name='蔬菜';

---
select * from alg_prd.ads_scm_order_freq_conf_df 
where hs=MAX_PT('alg_prd.ads_scm_order_freq_conf_df') limit 100;


----
select * from alg_prd.ads_forecast_dish_sale_data_fusion_di 
where  ds=MAX_PT('alg_prd.ads_forecast_dish_sale_data_fusion_di') limit 100;

---
SELECT
  store_name,
  abd_time,
  month,
  year,
  day_of_week_name,
  weekofyear,
  is_holiday,
  time,
  capacity,
  total_table,
  real_tabs_num,
  manager_region_name,
  city_name,
  province_name,
  bus_open_date,
  dc_ftl,
  candidate,
  auto_cancel,
  hand_cancel,
  is_candidate_empty,
  is_candidate_empty_rate,
  bt_table_nue,
  open_table_num,
  ftl,
  effect_table,
  effect_ftl,
  xs_tfl,
  xs_tfl_recommend,
  dc_table_num,
  user_cancel,
  empty_table,
  if_accept,
  if_reasonable,
  ds
 FROM alg_prd.ads_monitor_summary_aipush_di
 WHERE ds = '20250216';
