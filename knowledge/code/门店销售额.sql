--odps sql 
--********************************************************************--
--创建时间:2026-06-08 19:24:33
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

insert overwrite table argo_2_dev.money_test0608 partition(ds='2026069')
select shop_name,REPLACE(SUBSTR(busi_date,1,10),'-','') as busi_date,sum(sale_money) as sale_money from (
SELECT
  shop_id,
  shop_name,
  areas_id,
  areas_name,
  dish_id,
  dish_name,
  dish_code,
  dish_parent_class,
  dish_class_id,
  dish_class_name,
  dish_class_code,
  dish_type,
  standard_id,
  standard_name,
  unit,
  dish_price,
  sale_quantity,
  sale_money,
  retreat_quantity,
  retreat_money,
  gift_quantity,
  gift_money,
  free_quantity,
  free_money,
  pay_quantity,
  pay_money,
  busi_date,
  avg_bill_discount_money,
  ignore_money,
  gift_card_money,
  dish_discount_money,
  shop_table_num,
  sale_product_money,
  tax,
  net,
  dish_rate,
  exchange_rate,
  ts,
  create_time,
  sale_status,
  company_id,
  company_name,
  dr,
  is_mainland,
  coupon_quantity,
  coupon_money,
  etl_flag,
  etl_date,
  etl_time,
  dish_unicode,
  ds
 FROM udi.ods_pos_rep_dish_sale_shop_df
 WHERE ds = '20260607'
 and REPLACE(SUBSTR(busi_date,1,10),'-','') >= 20260101) 
 GROUP BY shop_name,busi_date;                 






 CREATE TABLE IF NOT EXISTS argo_2_dev.task_sale_money0610(
    store_code STRING COMMENT '门店编码',
    busi_date STRING COMMENT '日期',
    task_sale_money double COMMENT '动促优惠额'

)
PARTITIONED BY (ds STRING COMMENT '分区日期')
STORED AS aliorc
TBLPROPERTIES (
    'columnar.nested.type'='true',
    'comment'='门店动促优惠额'
);


--insert overwrite table argo_2_dev.task_sale_money0610 partition(ds='20260609')
with result as (
select store_name,biz_date,sum(pay_money) as pay_money,sum(task_sale_money) as task_sale_money from (
SELECT
  customer_code,
  pos_store_id,
  store_code,
  store_name,
  prov_name,
  city_name,
  mid_store_flag,
  dish_name,
  dish_code,
  dish_unicode,
  dish_type_parent_name,
  dish_type_children_name,
  standard_name,
  is_dish_sale,
  is_abc,
  pay_quantity,
  pay_money,
  unit_cost,
  total_cost,
  gross_profit_money,
  task_sales_quantity,
  task_sale_money,
  dish_sellout_numerator,
  dish_sellout_denominator,
  dish_sellout_rate,
  material_sellout_numerator,
  material_sellout_denominator,
  material_sellout_rate,
  task_sale_rate,
  sale_quantity,
  forecast_t1,
  forecast_t2,
  t1_forecast_comprehensive_deviation,
  t2_forecast_comprehensive_deviation,
  biz_date,
  ds
 FROM argo_2_dev.dwd_jxc_store_dish_data_base_df
 WHERE ds >= '20260608'
)
GROUP BY store_name,biz_date
)
insert overwrite table argo_2_dev.task_sale_money0615 partition(ds='20260609')
select store_name,biz_date,pay_money,nvl(task_sale_money,0) as task_sale_money  from result 
where pay_money is not NULL 
;


insert overwrite table argo_2_dev.task_sale_money0609 partition(ds='20260615')
select busi_date,store_name,  CAST( sum(task_sale_money) AS DOUBLE) AS task_sale_money from (
    select busi_date
            ,store_code
            ,store_name
            ,standard_name
            ,dish_code
            ,dish_unicode
            ,dish_price
            ,task_id
            ,task_price 
            ,sale_quantity as task_sales_quantity
            , nvl((dish_price - task_price) * sale_quantity,0) as task_sale_money
            -- ,ori_sale_money
            -- ,real_dish_quantity
            -- ,complete_quantity
            -- ,adjust_reason
            ,type
    from edw_prd.dwt_trd_dish_sale_task_shop_di
    where ds >= 20260608
    and busi_date = ds
    and dr = 'N'
    and sale_quantity > 0 
)
GROUP BY busi_date,store_code,store_name
    ;


CREATE TABLE IF NOT EXISTS argo_2_dev.task_sale_money0615(
	store_code STRING COMMENT '门店编码',
	 busi_date STRING COMMENT '日期',
     pay_money STRING COMMENT "营业额",
	 task_sale_money DOUBLE COMMENT '动促优惠额'
) 
PARTITIONED BY (ds STRING COMMENT '分区日期') STORED AS aliorc 
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='门店动促优惠额');





select * from argo_2.dwd_jxc_store_material_agg_data_base_df
where ds = MAX_PT('argo_2.dwd_jxc_store_material_agg_data_base_df')
   and parent_category_name in ('大宗零库存','员工餐')
   and wastage_material_flag = "1"


;


    SELECT  material_code, pos_store_id, dish_unicode 
    from argo_2.dwd_dish_status_df 
    WHERE   ds = MAX_PT('argo_2.dwd_dish_status_df')
    and is_sale = 'Y'
    and is_delete = 'N'
    AND pos_store_id = 'C13352C0B4000000A60000000016E000'
    and material_code = '4725151'

;


select * from argo_2.dwd_jxc_store_material_data_base_df
where ds = MAX_PT('argo_2.dwd_jxc_store_material_data_base_df')
   and parent_category_name in ('大宗零库存','员工餐')
   and wastage_material_flag = "1"