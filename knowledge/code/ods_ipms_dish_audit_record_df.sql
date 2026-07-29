--@exclude_input=udi.src_ipms_dish_audit_record_di
--@exclude_input=udi.src_ipms_dish_off_di
--odps sql 
--********************************************************************--
--创建时间:2026-01-13 15:33:27
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--取订单中心ES的dish_audit_record索引 
-- processType ： 1.新品提报，2.菜品上架 3.菜品下架 4.新店菜单

-- DROP TABLE ods_ipms_dish_audit_record_df;
-- CREATE TABLE IF NOT EXISTS ods_ipms_dish_audit_record_df(
-- 	id BIGINT,
--     order_id STRING COMMENT '订单号',
--     section_key STRING,
--     section_value STRING,
--     `version` BIGINT COMMENT '版本',
--     create_by STRING,
--     update_by STRING,
--     create_time TIMESTAMP,
--     update_time TIMESTAMP,
--     data_state BIGINT 
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='订单中心dish_audit_record涉及新品提报/菜品上架/菜品下架/新店菜单') 
-- LIFECYCLE 36500;

insert overwrite table argo_2.ods_ipms_dish_audit_record_df PARTITION (ds = '${bizdate}')
select
    if(add_t.order_id is not null and add_t.section_key is not null,add_t.id,all_t.id) as id,
    if(add_t.order_id is not null and add_t.section_key is not null,add_t.order_id,all_t.order_id) as order_id,
    if(add_t.order_id is not null and add_t.section_key is not null,add_t.section_key,all_t.section_key) as section_key,
    if(add_t.order_id is not null and add_t.section_key is not null,add_t.section_value,all_t.section_value) as section_value,
    if(add_t.order_id is not null and add_t.section_key is not null,add_t.version,all_t.version) as version,
    if(add_t.order_id is not null and add_t.section_key is not null,add_t.create_by,all_t.create_by) as create_by,
    if(add_t.order_id is not null and add_t.section_key is not null,add_t.update_by,all_t.update_by) as update_by,
    if(add_t.order_id is not null and add_t.section_key is not null,add_t.create_time,all_t.create_time) as create_time,
    if(add_t.order_id is not null and add_t.section_key is not null,add_t.update_time,all_t.update_time) as update_time,
    if(add_t.order_id is not null and add_t.section_key is not null,add_t.data_state,all_t.data_state) as data_state
from
(
    select id,order_id,section_key,order_item_decompress(section_value) section_value,version,create_by,update_by,create_time,update_time,data_state
    from udi.src_ipms_dish_audit_record_di
    where ds='${bizdate}'
) add_t
full join 
(
    select id,order_id,section_key,section_value,version,create_by,update_by,create_time,update_time,data_state
    from argo_2.ods_ipms_dish_audit_record_df
    where ds='${t_2}'
) all_t
on add_t.order_id = all_t.order_id and add_t.section_key = all_t.section_key
;