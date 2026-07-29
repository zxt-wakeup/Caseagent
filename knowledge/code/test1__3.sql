--odps sql 
--********************************************************************--
--创建时间:2024-11-27 17:57:03
--创建者:李泰航-孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
bizdate = 20241126
select * from edw_prd.dwd_trd_pos_bill_di where ds = '${bizdate}' limit 10;

select * from edw_prd.dwd_trd_order_di where ds = '${bizdate}' limit 10;


show PARTITIONS cmdm.dim_mbr_basic
select * from cmdm.dim_mbr_basic limit 10

select * from alg_prd.ads_algo_material_recommend_check_df
where ds = '2024120611'
limit 100

CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_material_check_simple_df  (
  `city_name`  STRING COMMENT '城市',
  `store_code`  STRING COMMENT '门店编码',
  `material_code`  STRING COMMENT '物料编码',
  `is_recommend`  STRING COMMENT '是否配置智能开货'
)
PARTITIONED BY (ds STRING)
TBLPROPERTIES ('comment'='智能开货店物料核查表的精简版,服务于quickBI');

DROP TABLE IF EXISTS alg_prd.dwd_material_check_simple_df;

DROP TABLE IF EXISTS alg_prd_dev.dwd_material_check_simple_df;

select * from alg_prd.dwd_material_check_simple_df
where ds = '20241203'

select DATEADD(SECOND, CAST(create_time AS BIGINT), '1970-01-01T00:00:00') AS date_from_timestamp1, DATEADD(SECOND,  CAST(modify_time AS BIGINT), '1970-01-01T00:00:00') AS date_from_timestamp2 FROM udi.ods_pos_pro_pay_order_df WHERE ds = '20241210'


select FROM_UNIXTIME(CAST(create_time/1000 AS BIGINT)), DATE(FROM_UNIXTIME(CAST(create_time/1000 AS BIGINT))) FROM udi.ods_pos_pro_pay_order_df WHERE ds = '20241210'

select * from alg_prd.src_scm_config_field_value_group_df  -- 配置值聚合分组表-中台使用 config_values_json(该字段经历哪些处理操作？) ->算法核查规则
WHERE ds = '20241219'
order by create_time desc
limit 100

select * from alg_prd.src_scm_check_tools_config_df -- 核查工具表  【常温】修改状态码并排查问题
WHERE ds = '20241211'
order by config_name
limit 10

select * from alg_prd.dwd_scm_check_tools_config_df -- 核查工具表 推送任务 该表->scm_check_tools_config_bi_push
WHERE ds = '20241211'

show partitions alg_prd.dwd_scm_check_tools_config_df

select * from alg_prd.ads_algo_material_recommend_check_df  -- 智能开货店物料核查表
where ds = '2024121811' and parent_category_name = '常温' and data_status = '菜品未售卖' and trans_inventory_all_real>0
limit 100

select * from alg_prd.dws_anticheat_rule_hi
where ds = '20241213'

show PARTITIONS scm_config_field_value_group

replace(substr(DATE(FROM_UNIXTIME(CAST(a.create_time/1000 AS BIGINT))),1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd") -- 近60天的支付宝账户数


-- 商城近60天的订单 
select *, replace(substr(DATE(FROM_UNIXTIME(CAST(create_time/1000 AS BIGINT))),1,10),'-','') AS create_time_ds from udi.ods_ldhh_ret_order_delivery_df
where ds = '20241217' and replace(substr(DATE(FROM_UNIXTIME(CAST(create_time/1000 AS BIGINT))),1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")


select order_id, receive_name, create_time from udi.ods_ldhh_ret_order_delivery_df
where ds = '20241217' and order_id = '2306016856209648926907'


-- 订单号码和会员id
max(IF(is_valid_phone_numsber='无效手机号码',1,0)) is_valid_phone_numsber,

-- 现订单表
select customer_id, max(IF(is_valid_phone_number='不符合手机号规则',1,0)) is_valid_phone_number, count(*) as order_cnt_60days from
(
select customer_id, receive_mobile,CASE WHEN receive_mobile RLIKE '^1[3-9][0-9].{4}\\d{4}$' THEN '符合手机号规则'  ELSE '不符合手机号规则' END AS is_valid_phone_number, replace(substr(DATE(FROM_UNIXTIME(CAST(create_time/1000 AS BIGINT))),1,10),'-','') as create_time_ds  
from udi.ods_hi_mall_mall_order_df
where ds = '20241217' and receive_mobile is not NULL and replace(substr(DATE(FROM_UNIXTIME(CAST(create_time/1000 AS BIGINT))),1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")
)mall_order
GROUP BY customer_id


-- 原订单表
select customer_id, max(IF(is_valid_phone_number='不符合手机号规则',1,0)) is_valid_phone_number, count(*) as order_cnt_60days from
(
select customer_id, receive_mobile,CASE WHEN receive_mobile RLIKE '^1[3-9][0-9].{4}\\d{4}$' THEN '符合手机号规则'  ELSE '不符合手机号规则' END AS is_valid_phone_number, replace(substr(DATE(FROM_UNIXTIME(CAST(create_time/1000 AS BIGINT))),1,10),'-','') as create_time_ds  
from udi.ods_himall_order_df
where ds = '20241217' and receive_mobile is not NULL and replace(substr(DATE(FROM_UNIXTIME(CAST(create_time/1000 AS BIGINT))),1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")
)mall_order
GROUP BY customer_id





select customer_id, create_time, replace(substr(FROM_UNIXTIME(CAST(create_time/1000 AS BIGINT)),1,10),'-','') from udi.ods_hi_mall_mall_order_df
where ds = '20241217'



select CASE WHEN receive_mobile RLIKE '^1[3-9][0-9].{4}\\d{4}$' THEN '符合手机号规则'  ELSE '不符合手机号规则' 

and receive_mobile not LIKE '%***%'


select * from alg_prd.dws_anticheat_rule_hi
where ds >='20241220' and key = 'n-12946096'