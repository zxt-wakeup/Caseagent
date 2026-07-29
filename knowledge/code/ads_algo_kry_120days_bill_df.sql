--odps sql 
--********************************************************************--
--创建时间:2026-01-27 16:29:52
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.type.system.odps2 = true;

WITH  table1 as (
SELECT
  a.data_id as 数据ID,
  a.adb_time as 数据日期,
  a.data_time as 数据时间,
  a.busi_date as 营业日期,
  b.delivery_dept_name AS 对应外送部门名称,
  b.manager_region_name as 大区经理,
  b.store_name as 门店名称,
  NVL(c.ts_store_name,b.store_name) as 门店名称_合并,
  b.manager_comm_name as 外送区域经理,
  b.wm_counselor_name as 辅导员,
  b.type as 业务类型,
  b.store_type as 门店属性,
  NVL(c.ts_store_code,b.ts_store_code) as 堂食门店编码,
  a.kry_store_id as 客如云门店ID,
  a.kry_store_name as 客如云门店名称,
  a.source_name as 订单来源,
  a.time_region as 归属时段,
  a.time_region_name as 归属时段名称,
  a.pay_mode as 支付方式,
  a.deliver_type as 就餐类型,
  a.order_channel as 订单渠道,
  a.deliver_free /100 as 配送费,
  a.shop_actual_amount /100 as 商户实收,
  a.cust_actual_pay /100  as 顾客实付,
  a.origin_amount /100 as 账单原始金额,
  a.privileges_total /100 as 优惠金额直取,
  a.privileges_amount /100 as 优惠金额求和,
  a.shop_privilege_amount /100 as 商户优惠金额,
  a.service_privilege_amount /100 as 平台优惠金额,
  a.service_charge /100 as 服务费,
  a.kry_amount_tax  /100 as 客如云收入金额含税,
  a.kry_amount /100 as 客如云收入金额不含税,
  a.trade_num as 订单数,
  NVL(c.ts_store_code,b.ts_store_code) as 门店编码_合并
FROM
  uds.ads_trd_krywm_store_bill_sum_di a
  left JOIN (
    select
      t.*
    from
      (
        select
          *,
          row_number() over (
            partition by plat_code
          ) as rn
        from
          uds.ads_feishu_manual_pub_store_map_info_df
      ) t
    where
      t.rn = 1
  ) b 
  on a.kry_store_id = b.plat_code
left join (
            SELECT kry_id
            ,kry_name
            ,ts_store_code
            ,ts_store_name
            ,REPLACE(start_date,'-','') AS  start_date
            ,REPLACE(end_date,'-','')   AS  end_date
            ,'day' AS join_on
        FROM udi.ods_feishu_manual_zjz_join_ts_df
        WHERE ds = MAX_PT('udi.ods_feishu_manual_zjz_join_ts_df')
) c on a.kry_store_id = c.kry_id
where a.adb_time>= '${today-120}'
AND a.ds >= '${today-120}'
)

,table2 as (
select 数据日期 data_time,营业日期 busi_date,对应外送部门名称 wm_store_name,门店名称_合并 store_name,堂食门店编码 store_code,
业务类型 busi_type,客如云收入金额含税 income_tax,订单数 order_num,订单渠道 order_channel
from table1
)
-- 不同业务下的收入和单量
, table3 as (
select 
data_time,
wm_store_name,
store_name,
store_code,
busi_type,
sum(income_tax) as income_tax,
sum(order_num) as order_num
from  table2
group by data_time,
wm_store_name,
store_name,
store_code,
busi_type
)
,table4 as (
select 
data_time,
wm_store_name,
store_name,
store_code,
sum(income_tax) as income_tax_all,
sum(order_num) as order_num_all
from  table2
group by data_time,
wm_store_name,
store_name,
store_code
)
INSERT OVERWRITE TABLE argo_2.ads_algo_kry_120days_bill_df PARTITION (ds = '${bizdate}')
select 
a.data_time,
a.wm_store_name,
a.store_name,
a.store_code,
a.busi_type,
a.income_tax,
a.order_num,
b.income_tax_all,
b.order_num_all
from table3 a 
left join table4 b 
on a.data_time = b.data_time 
and a.store_code = b.store_code

;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_algo_kry_120days_bill_df(
-- 	data_time STRING COMMENT '业务日期',
-- 	 wm_store_name STRING COMMENT '外卖门店名称',
-- 	 store_name STRING COMMENT '堂食门店名称',
-- 	 store_code STRING COMMENT '堂食门店编码',
-- 	 busi_type STRING COMMENT '业务类型',
-- 	 income_tax STRING COMMENT '业务收入金额含税',
-- 	 order_num STRING COMMENT '业务订单量',
-- 	 income_tax_all STRING COMMENT '全天外卖总收入金额含税',
-- 	 order_num_all STRING COMMENT '全天外卖订单量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='考核门店经营日报');