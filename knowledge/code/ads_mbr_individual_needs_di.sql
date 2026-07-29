--odps sql 
--********************************************************************--
--创建时间:2023-06-19 15:41:09
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_mbr_individual_needs_di PARTITION (ds='${bizdate}')
SELECT 
uuid() AS data_id
,bill_time
,belong_store_name
,manager_region_name
,mbr_cnt
,no_personal_needs_cnt
,not_change_cnt
,is_change_cnt
,not_master_waiter
,is_master_waiter
,not_slave_waiter
,is_slave_waiter
,getdate() AS etl_time
FROM 
alg_prd.dwd_mbr_individual_needs_di
WHERE 
ds = '${bizdate}'



--CREATE TABLE if NOT EXISTS alg_prd_dev.ads_mbr_individual_needs_di (
--    data_id string COMMENT 'data_id',
--    bill_time string COMMENT '日期',
--    belong_store_name string COMMENT '归属门店',
--    manager_region_name string COMMENT '大区经理',
--    mbr_cnt string COMMENT '归属门店会员数',
--    no_personal_needs_cnt string COMMENT '无个性需求会员数',
--    not_change_cnt string COMMENT '无变更会员数',
--    is_change_cnt string COMMENT '有变更会员数',
--    not_master_waiter string COMMENT '未绑定主客户经理会员数',
--    is_master_waiter string COMMENT '绑定主客户经理会员数' ,
--    not_slave_waiter string COMMENT '未绑定次客户经理会员数',
--    is_slave_waiter string COMMENT '绑定次客户经理会员数',
--    etl_time DATETIME  COMMENT 'etl_time'
--)COMMENT'会员个性需求变更与是否绑定主次客户经理'
--PARTITIONED BY (ds string);