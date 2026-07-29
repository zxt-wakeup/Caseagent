--odps sql 
--********************************************************************--
--创建时间:2026-01-26 19:08:58
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- CREATE TABLE IF NOT EXISTS argo_2_dev.dws_algo_material_recommend_cutoff_df(
-- 	shop_id STRING COMMENT '门店ID',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 parent_category_id STRING COMMENT '一级分类编码',
-- 	 parent_category_name STRING COMMENT '一级分类',
-- 	 category_id STRING COMMENT '二级分类编码',
-- 	 category_name STRING COMMENT '二级分类'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='早截单信息') 
-- LIFECYCLE 60;

-- select shop_name from alg_prd.dws_algo_material_recommend_cutoff_df
-- where ds = MAX_PT('alg_prd.dws_algo_material_recommend_cutoff_df')
-- GROUP BY shop_name

;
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
)
,t1 as (
select pos_store_id,category_id from split_base
group by pos_store_id,category_id
)
,t2 as (
    select parent_category_id,parent_category_name,category_id,category_name
from 
argo_2.dwd_strategy_inputdata_merge_hf
where ds = '${todayhh}'
GROUP BY parent_category_id,parent_category_name,category_id,category_name
)
INSERT OVERWRITE TABLE argo_2.dws_algo_material_recommend_cutoff_df PARTITION(ds=${today})

select t1.pos_store_id,
        store_name,
        parent_category_id,
        parent_category_name,
        t1.category_id,
        category_name
from t1 t1
left join (
    select * from argo_2.ads_algo_gyl_base_organization_day_df 
where ds = '${todayhh}'
        ) a 
on t1.pos_store_id = a.pos_store_id
left join t2 t2
on t1.category_id = t2.category_id


;
