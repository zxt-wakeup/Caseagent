SELECT
  forecast_date,
  a.store_code,
  time,
 case when capacity='8人桌' then 3
  when capacity='2~4人桌' then 1
  when capacity='6人桌' then 2
  when capacity='8人以上桌' then 4
  when capacity='包间' then 5
  ELSE NULL 
  end as capacity ,
  disperse_num,
  open_time,
  reserve_num,
  ds
 FROM alg_prd.ods_forecast_put_in_foundation_di a
  left JOIN (SELECT
  store_code,
  store_name
 FROM cmdm.dim_pub_store_basic
 WHERE ds=MAX_PT('cmdm.dim_pub_store_basic') GROUP BY store_code,
  store_name) b
 ON  a.store_code = b.store_code
 WHERE a.ds = 20250119 and b.store_name = '北京八十九店' and forecast_date = '20250120';
 
 --- 没有 9 -11点的预测值 
 select * from edw_prd.dws_mbr_pos_bill_di where store_name='北京八十九店' and ds=20250119 ORDER BY open_time;

---
 SELECT * from alg_prd.ads_put_in_foundation_di where adb_time = '20250119' and ds='20250118' and store_name = '北京八十九店';
---

