--odps sql 
--********************************************************************--
--创建时间:2026-05-28 11:20:45
--创建者:吴兴宇-宋振组 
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
select pos_store_id,store_code,hh,sum(hour_sale_cnt) as sum_dish_sales_hh from (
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
  dish_type_children_name,
  category_name
 FROM argo_2.dwd_dish_hour_forecast_df
 WHERE ds = MAX_PT('argo_2.dwd_dish_hour_forecast_df')
 and  forecast_date = '${today+1}'
 and category_name in (
    '河鲜海鲜类','毛肚类','牛肉类','猪产品','丸滑鱼糜类','禽蛋类','羊肉类','组合','叶菜类','根茎类','豆制品','菌类','组合类','粉面类','笋类','海菜类','套餐'
)
)
GROUP BY pos_store_id,store_code,hh
)
,result as (
select 
    a.pos_store_id,
    a.store_code,
    b.store_name,
    '${today+1}' as forecast_date,
    a.hh,
      group_role_code,
  group_role_name,
    a.sum_dish_sales_hh,
    b.avg_dish_tran,
    sum_dish_sales_hh / avg_dish_tran as tran_num,
    c.serving_standard_seconds
from sum_dish_sales_hh a 
left join avg_dish_tran b 
on a.pos_store_id = b.pos_store_id
 left join (

            SELECT
            id,
            store_code,
            store_name,
            serving_standard_seconds,
            last_import_batch_no,
            create_time,
            update_time,
            create_by,
            update_by,
            ds
            FROM argo_2.src_t_dish_prepare_serving_config
            WHERE ds = MAX_PT('argo_2.src_t_dish_prepare_serving_config')
            and store_name = '北京八十三店'
 ) c
 ON a.store_code = c.store_code
left join(
    SELECT
  store_code,
  store_name,
  group_role_code,
  group_role_name,
  workday_shift_minutes,
  holiday_shift_minutes,
  last_import_batch_no,
  create_time,
  update_time,
  create_by,
  update_by
 FROM argo_2.src_t_dish_prepare_shift_config
 WHERE ds = MAX_PT('argo_2.src_t_dish_prepare_shift_config')
 and group_role_name like "上菜%"
) d
 ON a.store_code = d.store_code
where b.store_name = '北京八十三店'
)
,final as (
SELECT
    pos_store_id,
    store_code,
    store_name,
    forecast_date,
    hh,
    group_role_code,
    group_role_name,
    sum_dish_sales_hh,
    tran_num,
    serving_standard_seconds,
    tran_num * serving_standard_seconds as pass_dish_time_hh
from result 
)


INSERT OVERWRITE TABLE argo_2.ads_argo_pass_dish_pallet_day_df PARTITION(ds='${today}')

select   
        pos_store_id,
        store_code,
        store_name,
        forecast_date,
        group_role_code,
        group_role_name,
        sum(sum_dish_sales_hh) as day_sales,
        ceil(sum(tran_num)) as day_trans,
        CAST(serving_standard_seconds AS DOUBLE) AS serving_standard_seconds,
        ceil(sum(tran_num))*serving_standard_seconds as pass_dish_time_day
from final
group by 
        pos_store_id,
        store_code,
        store_name,
        forecast_date,
        group_role_code,
        group_role_name,
        serving_standard_seconds

  ;


-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_pass_dish_pallet_day_df(
-- 	pos_store_id STRING COMMENT 'POS系统门店ID，门店唯一标识',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 forecast_date STRING COMMENT '预测日期',
--      group_role_code STRING COMMENT '岗位编码',
--      group_role_name STRING COMMENT '岗位名称',
-- 	 day_sales DOUBLE COMMENT '菜品全天预测销量',
-- 	 day_trans DOUBLE COMMENT '单日原始上菜预测托盘量（∑单日各个小时原始上菜预测托盘量)',
-- 	 serving_standard_seconds DECIMAL(38,18)  COMMENT '上菜标准工时（秒）',
--      pass_dish_time_day DECIMAL(38,18) COMMENT '单日原始上菜预测工时（秒）单日原始上菜预测托盘量×上菜标准工时（秒）'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '分区日期') STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='单日上菜托盘数预测');

