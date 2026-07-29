--@exclude_input=cmdm.dim_mbr_basic
--odps sql 
--********************************************************************--
--创建时间:2025-05-22 14:07:08
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di PARTITION (ds='${today}')
SELECT 
    id,order_id,store_id,store_name,customer_key,contact_name,contact_phone,
    backup_phone,gender,dinning_number,dinning_time,dinning_time_long,channel,
    status,order_type,market_type,reserved_time,dinning_type,paihao_id,queue_qr,
    cust_memo,agent_memo,memo,is_payment,is_park_message,is_sms,is_audit,is_issued,
    has_dish,pay_fee,is_refund,refund_fee,is_pull,gmt_order,gmt_create,creator_id,
    gmt_modify,modifier_id,total_fee,table_shape_id,diversion,is_notify,notify_mark,
    tripartite_id,etl_flag,etl_date,etl_time,is_exclusive,peak_id,phone_location,
    contact_phone_encrypt,
    tydc_encrypt_decrypt(contact_phone_encrypt,'decrypt') contact_phone_decrypt,
    nick_name,mbr_name,mbr_mobile,
    SUBSTR(tydc_encrypt_decrypt(contact_phone_encrypt,'decrypt'),1,3) AS contact_mobile_prefix3,
    SUBSTR(tydc_encrypt_decrypt(contact_phone_encrypt,'decrypt'),1,9) AS contact_mobile_prefix9,
    SUBSTR(tydc_encrypt_decrypt(contact_phone_encrypt,'decrypt'),
        LENGTH(tydc_encrypt_decrypt(contact_phone_encrypt,'decrypt'))-1,2) AS contact_mobile_post2,
    '' ip
FROM udi.src_tydc_order_maininfo_hf a 
LEFT JOIN (
    SELECT mbr_id
        ,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mbr_mobile 
        ,nick_name,app_pnp_name mbr_name
    FROM cmdm.dim_mbr_basic  
    WHERE ds=MAX_PT('cmdm.dim_mbr_basic')
)b ON a.customer_key=b.mbr_id
WHERE a.ds='${today}'
-- DROP TABLE dwd_alg_anticheat_tydc_order_maininfo_hf;
-- CREATE TABLE IF NOT EXISTS dwd_alg_anticheat_tydc_order_maininfo_di(
-- 	id BIGINT COMMENT '订单ID,流水号      yyyyMMddxxxxx  订单生成时告知订餐用户的流水号，支持座席查询',
-- 	 order_id STRING COMMENT '规则订单号     ',
-- 	 store_id STRING COMMENT '门店ID      订单属在门店',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 customer_key STRING COMMENT '会员标识',
-- 	 contact_name STRING COMMENT '联系人姓名',
-- 	 contact_phone STRING COMMENT '联系人电话',
-- 	 backup_phone STRING COMMENT '备用号码',
-- 	 gender STRING COMMENT '性别      1-男0-女',
-- 	 dinning_number BIGINT COMMENT '用餐人数',
-- 	 dinning_time DATETIME COMMENT '用餐时间(外送的送餐时间、预订的到店时间、餐带的取餐时间)',
-- 	 dinning_time_long BIGINT COMMENT '用餐时间长整型',
-- 	 channel STRING COMMENT '订单来源,W-网站;Z-坐席;M-门店;S-手机;I-小美机器人;S0-IOS手机;S1-安卓手机;X-微信;MW-美味不用等;',
-- 	 `status` BIGINT COMMENT '订单状态;0-待审核;2-待就餐;7-关闭;9-下发失败;11-未挽留;12-已挽留;22-小美挽留;20-门店已消费;10-关闭失败;25-已达店;',
-- 	 order_type BIGINT COMMENT '订餐类型,0表示外送,1表示订座,2表示外带,3排号,4:扫码排号',
-- 	 market_type BIGINT COMMENT '预定用餐时间的类别:1-午市;2-晚市;3-夜市',
-- 	 reserved_time BIGINT COMMENT '预定座位保留时间(以分为单位)',
-- 	 dinning_type BIGINT COMMENT '用餐类型(如公司聚餐，朋友聚会)1-朋友聚餐;2-其他;3-生日聚会',
-- 	 paihao_id BIGINT COMMENT '排号id',
-- 	 queue_qr STRING COMMENT '扫码排号标识',
-- 	 cust_memo STRING COMMENT '客户备注',
-- 	 agent_memo STRING COMMENT '座席备注',
-- 	 memo STRING COMMENT '备注',
-- 	 is_payment STRING COMMENT '支付状态 0：未支付 1：已支付',
-- 	 is_park_message STRING COMMENT '是否需要发送停车信息（0：不需要；1：需要）',
-- 	 is_sms STRING COMMENT '是否短信通知',
-- 	 is_audit STRING COMMENT '是否审核',
-- 	 is_issued STRING COMMENT '是否下发',
-- 	 has_dish STRING COMMENT '是否点菜. 默认为 0.  1:表示有点菜',
-- 	 pay_fee DECIMAL(38,18) COMMENT '支付金额',
-- 	 is_refund STRING COMMENT '是否退款',
-- 	 refund_fee DECIMAL(38,18) COMMENT '退款金额',
-- 	 is_pull BIGINT COMMENT '是否拉取，默认为0.拉取次数累加',
-- 	 gmt_order DATETIME COMMENT '下单日期',
-- 	 gmt_create DATETIME COMMENT '创建时间',
-- 	 creator_id BIGINT COMMENT '创建人',
-- 	 gmt_modify DATETIME COMMENT '修改时间',
-- 	 modifier_id BIGINT COMMENT '修改人',
-- 	 total_fee DECIMAL(38,18),
-- 	 table_shape_id STRING COMMENT '冗余桌位号，逗号分隔',
-- 	 diversion BIGINT COMMENT '1 门店导流 2时间导流 3桌型导流 4排号导流',
-- 	 is_notify STRING COMMENT '是否消息推送，0：关闭，1：开启',
-- 	 notify_mark BIGINT COMMENT '消息推送标记， 10：成功消息已推送， 20：提前消息已推送， 30：过时消息已推送',
-- 	 tripartite_id STRING COMMENT '三方用户id。有支付宝、微信、口碑等三方用户',
-- 	 etl_flag STRING COMMENT '增删标识',
-- 	 etl_date STRING COMMENT '业务数据变动时间',
-- 	 etl_time STRING COMMENT '增量数据批量写入时间',
-- 	 is_exclusive BIGINT,
-- 	 peak_id BIGINT,
-- 	 phone_location STRING,
--      contact_phone_encrypt STRING COMMENT '手机号加密',
--      contact_phone_decrypt STRING COMMENT '订餐手机号',
--      nick_name STRING COMMENT '会员昵称',
--      mbr_name STRING COMMENT '会员姓名',
--      mbr_mobile STRING COMMENT '会员手机号',
--      contact_mobile_prefix3 STRING COMMENT '订餐手机号前3位',
--      contact_mobile_prefix9 STRING COMMENT '订餐手机号前9位',
--      contact_mobile_post2 STRING COMMENT '订餐手机号后2位',
--      ip STRING
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true');