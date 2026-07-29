--odps sql 
--********************************************************************--
--创建时间:2026-07-14 15:42:07
--创建者:李杰-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table if not EXISTS argo_2.src_jxc_algo_smooth_carpool_store_df(
--     pos_store_id string COMMENT '门店id'
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='平滑订货拼车门店')
-- ;

with base as (
    select from_json(get_json_object(config_values_json, '$.shopDtos'),'array<string>') as shopDtos,
        get_json_object(config_values_json, '$.priority') as priority,
        get_json_object(config_values_json, '$.carpool') as carpool
    from argo_2.src_scm_config_field_value_group_hf
    where ds = max_pt('argo_2.src_scm_config_field_value_group_hf')
        and config_id in (
            select id
            from argo_2.src_scm_config_field_type_hf
            where ds = max_pt('argo_2.src_scm_config_field_type_hf')
            and config_code = 'smoothordercarpoolstore'
        )
        and status = 0
        and  get_json_object(config_values_json, '$.status') = '0'
),
split_base as (
    select pos_store_id,carpool
    from base
    LATERAL VIEW explode(shopDtos) t1 as pos_store_id
)

insert overwrite table argo_2.src_jxc_algo_smooth_carpool_store_df partition(ds='${today}')
select pos_store_id
from split_base
group by pos_store_id
;