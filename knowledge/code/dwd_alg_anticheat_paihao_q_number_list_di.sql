--odps sql 
--********************************************************************--
--创建时间:2025-05-23 15:35:40
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dwd_alg_anticheat_paihao_q_number_list_di PARTITION (ds='${today}')
SELECT 
id,q_number_name,q_table_type,q_time_type,q_start_date,q_end_time,
q_person_number,q_phone_number,q_number_status,q_customer_key,
q_customer_name,q_customer_level,q_table_id,q_random,q_orderby_number,
q_number_source,q_section_tableid,q_data_version,q_institution,
q_data_status,q_data_creater,q_data_create_time,q_data_editor,
q_data_editor_time,q_data_remark,q_number_type,q_sectiontable_name,
q_receive_sms,q_open_id,q_synchronization,q_isbespeak,q_bespeakdate,
q_issign,q_signtime,q_cater_paihao_id,q_cater_order_id,etl_flag,etl_date,
etl_time,q_call_time,
b.nick_name,b.mbr_name,b.mbr_mobile,'' ip
FROM 
udi.src_paihao_q_number_list_hf a 
LEFT JOIN 
(SELECT mbr_id
        ,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mbr_mobile 
        ,nick_name,app_pnp_name mbr_name
    FROM cmdm.dim_mbr_basic  
    WHERE ds=MAX_PT('cmdm.dim_mbr_basic')
)b ON a.q_customer_key=b.mbr_id
WHERE a.ds='${today}'
GROUP BY 
id,q_number_name,q_table_type,q_time_type,q_start_date,q_end_time,
q_person_number,q_phone_number,q_number_status,q_customer_key,
q_customer_name,q_customer_level,q_table_id,q_random,q_orderby_number,
q_number_source,q_section_tableid,q_data_version,q_institution,
q_data_status,q_data_creater,q_data_create_time,q_data_editor,
q_data_editor_time,q_data_remark,q_number_type,q_sectiontable_name,
q_receive_sms,q_open_id,q_synchronization,q_isbespeak,q_bespeakdate,
q_issign,q_signtime,q_cater_paihao_id,q_cater_order_id,etl_flag,etl_date,
etl_time,q_call_time,
b.nick_name,b.mbr_name,b.mbr_mobile

-- CREATE TABLE IF NOT EXISTS dwd_alg_anticheat_paihao_q_number_list_di(
-- 	id STRING,
-- 	 q_number_name BIGINT COMMENT '号码名称',
-- 	 q_table_type BIGINT COMMENT '桌位类型 ；1：小桌；2：大桌；3：中桌；',
-- 	 q_time_type BIGINT COMMENT '市别；1：午市；2：晚市；3：夜市；',
-- 	 q_start_date STRING COMMENT '号码日期',
-- 	 q_end_time DATETIME COMMENT '结束时间',
-- 	 q_person_number BIGINT COMMENT '用餐人数',
-- 	 q_phone_number STRING COMMENT '手机号码',
-- 	 q_number_status BIGINT COMMENT '号码状态',
-- 	 q_customer_key STRING COMMENT '会员key关联会员表',
-- 	 q_customer_name STRING COMMENT '会员名称',
-- 	 q_customer_level STRING COMMENT '会员等级',
-- 	 q_table_id STRING COMMENT '就餐桌位',
-- 	 q_random STRING COMMENT '验证码',
-- 	 q_orderby_number STRING COMMENT '号码顺序',
-- 	 q_number_source STRING,
-- 	 q_section_tableid STRING,
-- 	 q_data_version BIGINT,
-- 	 q_institution STRING,
-- 	 q_data_status STRING,
-- 	 q_data_creater STRING,
-- 	 q_data_create_time DATETIME,
-- 	 q_data_editor STRING,
-- 	 q_data_editor_time DATETIME,
-- 	 q_data_remark STRING,
-- 	 q_number_type BIGINT COMMENT '排号类型；0：门店排号；2：未签到预约排号；3：过号重排；4：已签到预约排号',
-- 	 q_sectiontable_name STRING COMMENT '等位区名称',
-- 	 q_receive_sms BIGINT COMMENT '是否接收短信；1：是；0：否',
-- 	 q_open_id STRING,
-- 	 q_synchronization BIGINT COMMENT '是否同步到支付中心；1：是；0：否',
-- 	 q_isbespeak BIGINT,
-- 	 q_bespeakdate STRING,
-- 	 q_issign BIGINT,
-- 	 q_signtime STRING,
-- 	 q_cater_paihao_id STRING,
-- 	 q_cater_order_id STRING,
-- 	 etl_flag STRING COMMENT '增删标识',
-- 	 etl_date STRING COMMENT '业务数据变动时间',
-- 	 etl_time STRING COMMENT '增量数据批量写入时间',
-- 	 q_call_time BIGINT,
--      nick_name STRING COMMENT '会员昵称',
--      mbr_name STRING COMMENT '会员姓名',
--      mbr_mobile STRING COMMENT '会员手机号',
--      ip STRING
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='号码备份表');
