--@exclude_input=udi.ods_chain_scm_white_shop_list_receive_df
--odps sql 
--********************************************************************--
--创建时间:2025-12-24 11:06:55
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

create table if not EXISTS argo_2.dwd_jxc_cutoff_material_deal_df(
    pos_store_id string comment 'pos门店id',
    area string comment '大区',
    categoty_id string comment '分类id',
    material_code string comment '物料编码',
    cutoff string comment '早截单'
)
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='早截单店物料');


with base as (
    select from_json(get_json_object(config_values_json, '$.shopDtos'),'array<string>') as shopDtos,
        from_json(get_json_object(config_values_json, '$.wareHouse'),'array<string>') as wareHouse,
        from_json(get_json_object(config_values_json, '$.categotyDtos'),'array<string>') as categotyDtos,
        from_json(get_json_object(config_values_json, '$.materialDtos'),'array<string>') as materialDtos,
        get_json_object(config_values_json, '$.priority') as priority,
        get_json_object(config_values_json, '$.cutoff') as cutoff
    from argo_2.src_scm_config_field_value_group_hf
    where ds = max_pt('argo_2.src_scm_config_field_value_group_hf')
        and config_id in (
            select id
            from argo_2.src_scm_config_field_type_hf
            where ds = max_pt('argo_2.src_scm_config_field_type_hf')
            and config_code = 'cutoff'
        )
        and status = 0
        and  get_json_object(config_values_json, '$.status') = '0'
),
split_base as (
    select pos_store_id,
        area,
        category_id,
        material_code,
        priority,
        cutoff
    from base
    LATERAL VIEW explode(shopDtos) t1 as pos_store_id
    LATERAL VIEW explode(wareHouse) t1 as area
    LATERAL VIEW explode(categotyDtos) t2 as category_id
    LATERAL VIEW explode(materialDtos) t3 as material_code
),
material as (
    select t1.pos_store_id,t1.category_id,t1.material_code,t2.area
    from 
    (
        select pos_store_id,category_id,material_code
        from argo_2.dwd_jxc_store_material_base_df
        where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
    ) t1
    left join (
        select shop_id as pos_store_id,area
        from udi.ods_chain_scm_white_shop_list_receive_df
        where ds = max_pt('udi.ods_chain_scm_white_shop_list_receive_df')
    ) t2
    on t1.pos_store_id = t2.pos_store_id
),
join_data as (
    select /*+ MAPJOIN(a) */
        t.*,a.cutoff,a.priority
    from 
    (select *,'1' as tag from split_base) a
    inner join 
    (select *,'1' as tag from material) t
    on a.tag=t.tag
        and if(TRIM(a.pos_store_id) = '*',TRIM(t.pos_store_id),TRIM(a.pos_store_id)) = TRIM(t.pos_store_id)
        and if(TRIM(a.area) = '*',TRIM(t.area),TRIM(a.area)) = TRIM(t.area)
        and if(TRIM(a.material_code) = '*',TRIM(t.material_code),TRIM(a.material_code)) = TRIM(t.material_code)
        and if(TRIM(a.category_id) = '*',TRIM(t.category_id),if(TRIM(a.material_code) = '*',TRIM(a.category_id),TRIM(t.category_id))) = TRIM(t.category_id)
),
rank_num as (
    select pos_store_id,material_code,category_id,area,cutoff,
        row_number() over(partition by pos_store_id,material_code order by priority desc) rn
    from join_data
)

insert overwrite table argo_2.dwd_jxc_cutoff_material_deal_df partition(ds='${todayhh}')
select pos_store_id,area,category_id,material_code,cutoff
from rank_num
where rn = 1;

