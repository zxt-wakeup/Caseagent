--odps sql 
--********************************************************************--
--创建时间:2023-05-17 14:15:28
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--账单的日期、是否登录了会员、看台服务员
日期	门店	订单编号	是否登录会员	看台服务员	桌号

----会员基础信息表
cmdm.dim_mbr_basic
----支付账单事实表
edw_prd.dwd_trd_pos_bill_di


------数据报表
SELECT t_bill.ds
      ,t_st.country_name
      ,t_st.province_name
      ,t_st.city_name
      ,t_bill.store_code
      ,t_bill.store_name
      ,t_bill.bill_no
      ,t_bill.open_time
      ,t_bill.bill_time
      ,IF(t_bill.mbr_id IS NULL,'否','是') AS is_mbr
      ,t_bill.stand_emp_id
      ,t_bill.stand_emp_name
      ,t_bill.table_no
FROM edw_prd.dwd_trd_pos_bill_di AS t_bill
LEFT JOIN cmdm.dim_pub_store_basic AS t_st 
       ON t_bill.store_code = t_st.store_code
      AND t_st.ds = MAX_PT('cmdm.dim_pub_store_basic')
WHERE t_bill.ds = '${bizdate}'
  AND t_bill.pay_status = '2'
  AND t_bill.store_name = '深圳五十三店'
;

CREATE TABLE IF NOT EXISTS uds_dev.ads_trd_bill_mbr_di(
	adb_time STRING COMMENT '营业日期',
	country_name STRING COMMENT '国家',
	province_name STRING COMMENT '省份',
	city_name STRING COMMENT '城市',
	store_code STRING COMMENT '门店编码',
	store_name STRING COMMENT '门店名称',
	bill_no STRING COMMENT '账单编号',
	open_time DATETIME COMMENT '开台时间',
	bill_time DATETIME COMMENT '结账时间',
	is_mbr STRING COMMENT '是否登录会员',
	stand_emp_id STRING COMMENT '看台服务员ID',
	stand_emp_name STRING COMMENT '看台服务员姓名',
	table_no BIGINT COMMENT '桌位名称'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='账单会员登录信息');
