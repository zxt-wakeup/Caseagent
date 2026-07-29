--odps sql 
--********************************************************************--
--创建时间:2026-05-20 15:58:42
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;
	
-- open_num_low
-- double
-- 低峰日均开货量
-- 否
-- -

-- 19
-- open_num_high
-- double
-- 高峰日均开货量
-- open_low_goods_arrived,open_tall_goods_arrived 单物料高低峰到货 
-- sell_num_low,sell_num_high
SELECT  sell_num_low,sell_num_hight
FROM    argo_2.dwd_algo_material_recommend_check_df
WHERE   ds = 2026051211
AND     store_name = '北京二十二店'
AND     material_code = '4064681'
;

---
 SELECT
  shop_id,
  shop_name,
  material_code,
  set_low_goods_arrived,
  set_tall_goods_arrived,
  one_low_goods_arrived,
  one_tall_goods_arrived,
  ds
 FROM argo_2.dws_chain_scm_material_wlj_dwl_df
 WHERE ds = '20260511' and shop_name='北京二十二店' and material_code='4064681';

 --
 SELECT *
FROM argo_2.dws_chain_scm_material_record_df
WHERE ds = '20260520'
  AND shop_name = '北京二十二店'
  AND material_code = '4064681'
  AND is_type IN ('1','3')
ORDER BY busi_date, change_type;


--
SELECT
  shop_id,
  shop_name,
  material_name,
  material_code,
  avg_dailysales_7,
  material_unit,
  material_unit_code,
  version,
  avg_hight_dailysales,
  avg_low_dailysales,
  ds
 FROM argo_2.ads_algo_material_avg_dailysales_fix_df
 WHERE ds > '20260507' and shop_name='深圳新十三店'
 and material_code ='4052466';

 --

 SELECT  *
FROM    argo_2.dwd_algo_material_recommend_check_df
WHERE   ds = 2026050811
AND     store_name = '深圳新十三店'
AND     material_code = '4052466'
;


---
 SELECT  *
FROM    argo_2.dwd_algo_material_recommend_check_df
WHERE   ds = 2026050811  and store_name='北京六十五店' and material_code='3030245';
---
SELECT
  store_code,
  material_code,
  dish_unicode,
  is_sale,
  is_delete,
  pos_store_id,
  ds
 FROM argo_2_dev.dwd_dish_status_df
 WHERE ds = '20260525' and pos_store_id='F91A83CFCC000000877400000014B030' and material_code='3030245';
 --
 SELECT
  store_code,
  material_code,
  dish_unicode,
  is_sale,
  is_delete,
  pos_store_id,
  ds
 FROM argo_2.dwd_dish_status_df
 WHERE ds = '20260525' and pos_store_id='F91A83CFCC000000877400000014B030' and material_code='3030245';

 ---
 SELECT *
 from argo_2.dwd_dish_hour_forecast_df 
 where ds =${bizdate} and forecast_date = ${tommorrow} and store_code='115126'
 and dish_unicode in (1022339,1022340);



 ---
 SELECT *
    FROM argo_2.dwd_dish_hour_forecast_monitor_df a
WHERE a.ds = 20260527 and store_code='115126';



---
SELECT * FROM    argo_2.dwd_dish_hour_forecast_df
where store_code='115126' and dish_unicode='1022339' AND ds>20260501;



--
SELECT
  no_mid_gq_num,
  no_mid_sale_num,
  no_mid_gq_ratio,
  mid_gq_num,
  mid_sale_num,
  mid_gq_ratio,
  ds
 FROM argo_2.ads_argo_guqing_ratio_df
 WHERE ds > '20260501' ;