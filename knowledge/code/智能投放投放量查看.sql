
set odps.sql.hive.compatible=true;
create table if NOT EXISTS  hzy_toufangl_ana0930 as
SELECT
  store_code,
  store_name,
  table_allowance as 投放量,
  table_type as 桌型,
  position,
from_unixtime(unix_timestamp(concat(ds, ' ', start_time_str), 'yyyyMMdd HH:mm')) as  start_time,
 from_unixtime(unix_timestamp(concat(ds, ' ', end_time_str), 'yyyyMMdd HH:mm')) as  end_time ,
  time_slot as 投放时间段,
  template_type as 模板类型,
  total_table as 总桌数参考,
  priority_level as 会员等级,
  ds
 FROM edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds > '20240426' and  store_name like "%北京%";



 select * from   edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds > '20240426' and  store_name like "%北京%";

select * from   edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds =20240924 and  store_name="上海五店";

SELECT  store_code
        ,ds
        ,store_name
        ,table_allowance
        ,table_type
        ,template_id
        ,position
        ,start_time_str
        ,end_time_str
        ,time_slot
        ,table_shape_id
        ,template_type
        ,total_table
        ,priority_level
FROM    edw_prd.dwd_pub_tydc_table_launch_di
WHERE   ds = 20241011
AND     store_name = "北京九十一店"
;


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
 WHERE ds >= '20230701' and xs_tfl>100;



select calc_log from  alg_prd.ads_material_recommend_num_di where ds='result' limit 1;


----
SELECT daytype,week_type 
from alg_prd_dev.dwd_put_in_learn_num_di where ds=20250525 
GROUP BY daytype,week_type;