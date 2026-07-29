--odps sql 
--********************************************************************--
--创建时间:2026-05-19 10:02:43
--创建者:李杰-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--业务日期，门店名称，类型，物料名称，物料编码，领用/废弃数量，单位
-- create table if not EXISTS argo_2.ads_argo_collect_discard_details_df (
--     create_time string COMMENT '业务日期',
--     store_name string COMMENT '门店名称',
--     busi_type string COMMENT '业务类型',
--     material_name string COMMENT '物料名称',
--     material_code string COMMENT '物料编码',
--     deal_num string COMMENT '领用/废弃数量',
--     material_unit string COMMENT '物料单位',
--     deal_time string COMMENT '领用/废弃时间'
-- )
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='领用/废弃明细数据');

with 
mid_store as (
    select pos_store_id,a.store_name,mid_operation,take_date
    from argo_2.src_argo_mid_store_df a
    left join argo_2.ads_algo_gyl_base_organization_day_df b
    on a.store_name = b.store_name
    and b.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    where a.ds = max_pt('argo_2.src_argo_mid_store_df')
    and take_date <= to_char(date_sub(next_day(to_date('${today-1}','yyyymmdd'),'MO'),7),'yyyymmdd')
)

,collect_details as (
    select shop_id,shop_name,material_code,material_name,create_time as deal_time,date_format(create_time,'yyyymmdd') busi_date,collect_number as deal_num,material_unit_name,'领用' as busi_type
    from argo_2.src_argo_scm_collect_details_df a
    where ds = max_pt('argo_2.src_argo_scm_collect_details_df')
    and dr = 'N' and collect_process_status != '8' and date_format(create_time,'yyyymmdd') >= '${today-7}' and collect_number >= 10
    and collect_reason not like '%收货即领用%' and collect_type_name not in ('锅底加汤','服装费','宿舍费用','物料消耗')
    and EXISTS (
        select 1
        from argo_2.dwd_jxc_store_material_base_df b
        where b.ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
        and a.shop_id = b.pos_store_id and a.material_code = b.material_code
    )
    and material_code not in ('4066522','4065866','4066468','4065865','4066467','4066521')
)
,discard_details  as (
    select shop_id,shop_name,date_format(create_time,'yyyymmdd') busi_date,create_time as deal_time,material_code,material_name,discard_time,discard_number as deal_num,material_unit_name,'废弃' as busi_type
    from argo_2.src_argo_scm_discard_details_df a
    where ds = max_pt('argo_2.src_argo_scm_discard_details_df') 
    and dr = 'N' and discard_status = '1' and date_format(create_time,'yyyymmdd') >= '${today-7}' and discard_number >= 10
    and EXISTS (
        select 1
        from argo_2.dwd_jxc_store_material_base_df b
        where b.ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
        and a.shop_id = b.pos_store_id and a.material_code = b.material_code
    )
    and material_code not in ('4066522','4065866','4066468','4065865','4066467','4066521')
)


insert overwrite table argo_2.ads_argo_collect_discard_details_df PARTITION(ds)--(ds='${today-1}')
select a.create_time,a.store_name,b.busi_type,b.material_name,b.material_code,deal_num,material_unit_name,deal_time,a.create_time as ds
from (
    select pos_store_id,store_name,to_char(exploded_date,'yyyymmdd') create_time
    from mid_store
    LATERAL VIEW explode(
        sequence(
            to_date(to_char(date_sub(next_day(to_date('${today-1}','yyyymmdd'),'MO'),7),'yyyymmdd'), 'yyyymmdd'),
            to_date('${today-1}', 'yyyymmdd'),
        interval 1 day
        )
    ) exploded_table AS exploded_date
) a
left join (
    select shop_id,shop_name,busi_date,material_code,material_name,deal_num,material_unit_name,busi_type,deal_time
    from collect_details
    union all
    select shop_id,shop_name,busi_date,material_code,material_name,deal_num,material_unit_name,busi_type,deal_time
    from discard_details
) b
on a.pos_store_id = b.shop_id
and a.create_time = b.busi_date
where b.busi_type is not null --and a.create_time = '${today-1}'
;