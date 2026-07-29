--odps sql 
--********************************************************************--
--创建时间:2023-08-15 13:26:31
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- CREATE TABLE IF NOT EXISTS alg_prd.ads_mbr_dailyactive_data_di (
--   data_id STRING COMMENT "",
--   mbr_id STRING COMMENT "",
--   mbr_level_name STRING COMMENT "会员等级名称",
--   mbr_mobile STRING COMMENT "手机号",
--   reg_time STRING COMMENT "注册时间",
--   reg_channel STRING COMMENT "注册渠道(参考枚举值)",
--   cur_growth STRING COMMENT "成长值",
--   rfm_type STRING COMMENT "rfm类型",
--   mbr_status_code STRING COMMENT "状态码", 
--   belong_store_name STRING COMMENT "归属门店名称",
--   first_bill_time STRING COMMENT "首次消费时间",
--   last_bill_time STRING COMMENT "末次消费时间",
--   pos_num_90 STRING COMMENT "90天订单数",
--   pos_num_180 STRING COMMENT "180天订单数",
--   pos_num_360 STRING COMMENT "360天订单数",
--   actual_bill_money_90 DOUBLE COMMENT "90天实际消费金额",
--   actual_bill_money_180 DOUBLE COMMENT "180天实际消费金额",
--   actual_bill_money_360 DOUBLE COMMENT "360天实际消费金额",
--   dinner_num_td BIGINT COMMENT "历史截止当日到店次数",
--   actual_amt_td DOUBLE COMMENT "历史截止当日消费金额",
--   adb_time STRING COMMENT "",
--   data_time DATETIME COMMENT "",
--   etl_time DATETIME COMMENT ""
-- )
-- COMMENT '日消费/领券会员数据'
-- PARTITIONED BY (ds STRING);


with user as 
(select mbr_id 
from edw_prd.dwd_trd_pos_bill_di  --账单表
WHERE ds = '${bizdate}'
union 
select mbr_id 
from edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = '${bizdate}'
and to_char(send_time,'yyyymmdd') = '${bizdate}'),

mbr as 
(select  mbr_id   --会员id
       ,mbr_level_code  --会员等级码(红海=1,银海=2,金海=3,黑海=4,潜在=0）)
       ,mbr_level_name  --会员等级名称
       ,mbr_mobile  --手机号 
       ,reg_channel  --注册渠道(参考枚举值)
       ,reg_time  --注册时间
       ,mbr_status_code   --状态码(有效=0,删除=1,注销=2,禁用=3,作废=4,潜在=5）
       ,nick_name  --昵称(会员不可见)
       ,app_pnp_name --捞粉名(会员可见)
       ,mbr_sex_name  --性别
       ,mbr_discnt_name  --折扣名称
       ,birthday_solar --出生日期（阳历）
       ,is_hkh    --是否是黑客户(0=否,1=是)
       ,is_emp    --是否内部员工
from cmdm.dim_mbr_basic  --会员信息表
WHERE  ds = TO_CHAR(date_sub(TO_DATE('${bizdate}','yyyymmdd'),1),'yyyymmdd')),

mbr_belong as 
(SELECT 
   mbr_id  --会员ID
   ,busi_date  --计算时间
   ,belong_store_code  --归属门店ID
   ,belong_city_name  --归属门店所在城市
   ,belong_province_name  --归属门店所在省份
   ,bill_cou  --归属门店的消费次数
   ,last_bill_time  --在归属门店最近一次消费时间
   ,belong_store_name  --归属门店名称
FROM edw_prd.dws_mbr_belong_df --会员归属门店
WHERE ds = TO_CHAR(date_sub(TO_DATE('${bizdate}','yyyymmdd'),1),'yyyymmdd')),

mbr_bill as 
(SELECT 
     mbr_id  --会员id
   ,busi_date  --日期
   ,last_bill_time  --最近一次消费时间
   ,table_num_td  --历史截止当日消费总桌数
   ,actual_amt_td  --历史截止当日消费金额
   ,dinner_num_td  --历史截止当日到店次数
   ,first_bill_time  --第一次消费时间
   ,first_store  --第一次消费门店
   ,last_store  --最近一次消费门店
   ,pos_num_90  --近90天的订单数
   ,actual_bill_money_90  --近90天实付金额总数
   ,pos_num_180  --近180天的订单数
   ,actual_bill_money_180  --近180天实付金额总数
   ,pos_num_360  --近360天的订单数
   ,actual_bill_money_360  --近360天实付金额总数
FROM edw_prd.dws_mbr_bill_df --会员消费汇总表
WHERE ds = TO_CHAR(date_sub(TO_DATE('${bizdate}','yyyymmdd'),1),'yyyymmdd')),

growth as 
(SELECT mbr_id,cur_growth
FROM edw_prd.dws_mbr_score_growth_df --会员捞币成长值日表
WHERE ds = TO_CHAR(date_sub(TO_DATE('${bizdate}','yyyymmdd'),1),'yyyymmdd')),

rfm as 
(select mbr_id,rfm_type
from uds.ads_mbr_rfm_mi
where ms = to_char(DATEADD(to_date('${bizdate}','yyyymmdd'),-1,'mm'),'yyyymm'))

INSERT OVERWRITE TABLE alg_prd.ads_mbr_dailyactive_data_di PARTITION (ds='${bizdate}')
SELECT 
  uuid() AS data_id
  ,user.mbr_id
  ,mbr.mbr_level_name
  ,mbr.mbr_mobile
  ,mbr.reg_time
  ,mbr.reg_channel
  ,growth.cur_growth
  ,rfm.rfm_type as rfm_type
  ,mbr.mbr_status_code
  ,mbr_belong.belong_store_name
  ,mbr_bill.first_bill_time
  ,mbr_bill.last_bill_time
  ,mbr_bill.pos_num_90 
  ,mbr_bill.pos_num_180 
  ,mbr_bill.pos_num_360 
  ,mbr_bill.actual_bill_money_90 
  ,mbr_bill.actual_bill_money_180 
  ,mbr_bill.actual_bill_money_360 
  ,mbr_bill.dinner_num_td 
  ,mbr_bill.actual_amt_td
  ,'${bizdate}' as adb_time
  ,TO_DATE('${bizdate}','yyyymmdd') as data_time
  ,getdate() AS etl_time
FROM user 
left join mbr on user.mbr_id = mbr.mbr_id 
left join mbr_belong on user.mbr_id = mbr_belong.mbr_id 
left join mbr_bill on user.mbr_id = mbr_bill.mbr_id 
left join growth on user.mbr_id = growth.mbr_id 
left join rfm on user.mbr_id = rfm.mbr_id
