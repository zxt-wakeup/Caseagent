--odps sql 
--********************************************************************--
--创建时间:2026-06-18 15:24:50
--创建者:李杰-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- with base as (
--     select from_json(get_json_object(config_values_json, '$.shopDtos'),'array<string>') as shopDtos,
--         from_json(get_json_object(config_values_json, '$.wareHouse'),'array<string>') as wareHouse,
--         from_json(get_json_object(config_values_json, '$.categotyDtos'),'array<string>') as categotyDtos,
--         from_json(get_json_object(config_values_json, '$.materialDtos'),'array<string>') as materialDtos,
--         get_json_object(config_values_json, '$.priority') as priority,
--         get_json_object(config_values_json, '$.cutoff') as cutoff
--     from argo_2.src_scm_config_field_value_group_hf
--     where ds = max_pt('argo_2.src_scm_config_field_value_group_hf')
--         and config_id in (
--             select id
--             from argo_2.src_scm_config_field_type_hf
--             where ds = max_pt('argo_2.src_scm_config_field_type_hf')
--             and config_code = 'cutoff'
--         )
--         and status = 0
--         and  get_json_object(config_values_json, '$.status') = '0'
-- ),
-- split_base as (
--     select pos_store_id,
--         area,
--         category_id,
--         material_code,
--         priority,
--         cutoff
--     from base
--     LATERAL VIEW explode(shopDtos) t1 as pos_store_id
--     LATERAL VIEW explode(wareHouse) t1 as area
--     LATERAL VIEW explode(categotyDtos) t2 as category_id
--     LATERAL VIEW explode(materialDtos) t3 as material_code
-- ),
-- material as (
--     select t1.pos_store_id,t1.category_id,t1.material_code,t2.area
--     from 
--     (
--         select pos_store_id,category_id,material_code
--         from argo_2.dwd_jxc_store_material_base_df
--         where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
--     ) t1
--     left join (
--         select shop_id as pos_store_id,area
--         from udi.ods_chain_scm_white_shop_list_receive_df
--         where ds = max_pt('udi.ods_chain_scm_white_shop_list_receive_df')
--     ) t2
--     on t1.pos_store_id = t2.pos_store_id
-- ),
-- join_data as (
--     select t.*,a.cutoff,a.priority
--     from 
--     (select *,'1' as tag from split_base) a
--     inner join 
--     (select *,'1' as tag from material) t
--     on a.tag=t.tag
--         and if(TRIM(a.pos_store_id) = '*',TRIM(t.pos_store_id),TRIM(a.pos_store_id)) = TRIM(t.pos_store_id)
--         and if(TRIM(a.area) = '*',TRIM(t.area),TRIM(a.area)) = TRIM(t.area)
--         and if(TRIM(a.material_code) = '*',TRIM(t.material_code),TRIM(a.material_code)) = TRIM(t.material_code)
--         and if(TRIM(a.category_id) = '*',TRIM(t.category_id),if(TRIM(a.material_code) = '*',TRIM(a.category_id),TRIM(t.category_id))) = TRIM(t.category_id)
-- ),
-- rank_num as (
--     select pos_store_id,material_code,category_id,area,cutoff,
--         row_number() over(partition by pos_store_id,material_code order by priority desc) rn
--     from join_data
-- )
-- select pos_store_id,area,category_id,material_code,cutoff
-- from rank_num
-- where rn = 1;



-- with base as (
--     select from_json(get_json_object(config_values_json, '$.shopDtos'),'array<string>') as shopDtos,
--         from_json(get_json_object(config_values_json, '$.wareHouse'),'array<string>') as wareHouse,
--         from_json(get_json_object(config_values_json, '$.categotyDtos'),'array<string>') as categotyDtos,
--         from_json(get_json_object(config_values_json, '$.materialDtos'),'array<string>') as materialDtos,
--         get_json_object(config_values_json, '$.priority') as priority,
--         get_json_object(config_values_json, '$.cutoff') as cutoff
--     from argo_2.src_scm_config_field_value_group_hf
--     where ds = max_pt('argo_2.src_scm_config_field_value_group_hf')
--         and config_id in (
--             select id
--             from argo_2.src_scm_config_field_type_hf
--             where ds = max_pt('argo_2.src_scm_config_field_type_hf')
--             and config_code = 'cutoff'
--         )
--         and status = 0
--         and  get_json_object(config_values_json, '$.status') = '0'
-- ),
-- split_base as (
--     select pos_store_id,
--         area,
--         category_id,
--         material_code,
--         priority,
--         cutoff
--     from base
--     LATERAL VIEW explode(shopDtos) t1 as pos_store_id
--     LATERAL VIEW explode(wareHouse) t1 as area
--     LATERAL VIEW explode(categotyDtos) t2 as category_id
--     LATERAL VIEW explode(materialDtos) t3 as material_code
-- ),
-- material as (
--     select t1.pos_store_id,t1.category_id,t1.material_code,t2.area
--     from 
--     (
--         select pos_store_id,category_id,material_code
--         from argo_2.dwd_jxc_store_material_base_df
--         where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
--     ) t1
--     left join (
--         select shop_id as pos_store_id,area
--         from udi.ods_chain_scm_white_shop_list_receive_df
--         where ds = max_pt('udi.ods_chain_scm_white_shop_list_receive_df')
--     ) t2
--     on t1.pos_store_id = t2.pos_store_id
-- ),
-- join_data as (
--     select /*+ MAPJOIN(a) */
--         t.*,a.cutoff,a.priority
--     from 
--     (select *,'1' as tag from split_base) a
--     inner join 
--     (select *,'1' as tag from material) t
--     on a.tag=t.tag
--         and if(TRIM(a.pos_store_id) = '*',TRIM(t.pos_store_id),TRIM(a.pos_store_id)) = TRIM(t.pos_store_id)
--         and if(TRIM(a.area) = '*',TRIM(t.area),TRIM(a.area)) = TRIM(t.area)
--         and if(TRIM(a.material_code) = '*',TRIM(t.material_code),TRIM(a.material_code)) = TRIM(t.material_code)
--         and if(TRIM(a.category_id) = '*',TRIM(t.category_id),if(TRIM(a.material_code) = '*',TRIM(a.category_id),TRIM(t.category_id))) = TRIM(t.category_id)
-- ),
-- rank_num as (
--     select pos_store_id,material_code,category_id,area,cutoff,
--         row_number() over(partition by pos_store_id,material_code order by priority desc) rn
--     from join_data
-- )
-- select pos_store_id,area,category_id,material_code,cutoff
-- from rank_num
-- where rn = 1;

create table argo_2_dev.testinventory_test as
select (case when t2.id is null then t1.id else t2.id end) as id
,(case when t2.id is null then t1.task_code else t2.task_code end) as task_code
,(case when t2.id is null then t1.province_name else t2.province_name end) as province_name
,(case when t2.id is null then t1.province_code else t2.province_code end) as province_code
,(case when t2.id is null then t1.city_name else t2.city_name end) as city_name
,(case when t2.id is null then t1.city_code else t2.city_code end) as city_code
,(case when t2.id is null then t1.shop_code else t2.shop_code end) as shop_code
,(case when t2.id is null then t1.shop_name else t2.shop_name end) as shop_name
,(case when t2.id is null then t1.shop_id else t2.shop_id end) as shop_id
,(case when t2.id is null then t1.depots_name else t2.depots_name end) as depots_name
,(case when t2.id is null then t1.depots_code else t2.depots_code end) as depots_code
,(case when t2.id is null then t1.material_code else t2.material_code end) as material_code
,(case when t2.id is null then t1.material_name else t2.material_name end) as material_name
,(case when t2.id is null then t1.material_unit_code else t2.material_unit_code end) as material_unit_code
,(case when t2.id is null then t1.material_unit else t2.material_unit end) as material_unit
,(case when t2.id is null then t1.goods_name else t2.goods_name end) as goods_name
,(case when t2.id is null then t1.goods_code else t2.goods_code end) as goods_code
,(case when t2.id is null then t1.sorting_inventory else t2.sorting_inventory end) as sorting_inventory
,(case when t2.id is null then t1.surplus_available_stock else t2.surplus_available_stock end) as surplus_available_stock
,(case when t2.id is null then t1.status else t2.status end) as status
,(case when t2.id is null then t1.change_amount else t2.change_amount end) as change_amount
,(case when t2.id is null then t1.inventory_date else t2.inventory_date end) as inventory_date
,(case when t2.id is null then t1.inventory_user_code else t2.inventory_user_code end) as inventory_user_code
,(case when t2.id is null then t1.inventory_user_name else t2.inventory_user_name end) as inventory_user_name
,(case when t2.id is null then t1.dr else t2.dr end) as dr
,(case when t2.id is null then t1.creator else t2.creator end) as creator
,(case when t2.id is null then t1.modifier else t2.modifier end) as modifier
,(case when t2.id is null then t1.create_time else t2.create_time end) as create_time
,(case when t2.id is null then t1.update_time else t2.update_time end) as update_time
,(case when t2.id is null then t1.mapping_goods_py_full else t2.mapping_goods_py_full end) as mapping_goods_py_full
,(case when t2.id is null then t1.mapping_goods_py_short else t2.mapping_goods_py_short end) as mapping_goods_py_short
,(case when t2.id is null then t1.general_ledger_code else t2.general_ledger_code end) as general_ledger_code
,(case when t2.id is null then t1.general_ledger_name else t2.general_ledger_name end) as general_ledger_name
,(case when t2.id is null then t1.etl_flag else t2.etl_flag end) as etl_flag
,(case when t2.id is null then t1.etl_date else t2.etl_date end) as etl_date
,(case when t2.id is null then t1.etl_time else t2.etl_time end) as etl_time
,(case when t2.id is null then t1.seal_order_lock_inventory else t2.seal_order_lock_inventory end) as seal_order_lock_inventory
,(case when t2.id is null then t1.available_stock else t2.available_stock end) as available_stock
,(case when t2.id is null then t1.refund_lock_inventory else t2.refund_lock_inventory end) as refund_lock_inventory
,(case when t2.id is null then t1.count_type else t2.count_type end) as count_type

from
(
SELECT
     id
    ,task_code
    ,province_name
    ,province_code
    ,city_name
    ,city_code
    ,shop_code
    ,shop_name
    ,shop_id
    ,depots_name
    ,depots_code
    ,material_code
    ,material_name
    ,material_unit_code
    ,material_unit
    ,goods_name
    ,goods_code
    ,sorting_inventory
    ,surplus_available_stock
    ,status
    ,change_amount
    ,inventory_date
    ,inventory_user_code
    ,inventory_user_name
    ,dr
    ,creator
    ,modifier
    ,create_time
    ,update_time
    ,mapping_goods_py_full
    ,mapping_goods_py_short
    ,general_ledger_code
    ,general_ledger_name
    ,'A'            AS  etl_flag
    ,${bizdate}     AS  etl_date
    ,getdate()      AS  etl_time
    ,seal_order_lock_inventory
    ,available_stock
    ,refund_lock_inventory
    ,count_type
from udi.ods_chain_scm_inventory_count_details_df
where ds = '${bizdate}'
) t1
FULL OUTER JOIN(
SELECT
     id
    ,task_code
    ,province_name
    ,province_code
    ,city_name
    ,city_code
    ,shop_code
    ,shop_name
    ,shop_id
    ,depots_name
    ,depots_code
    ,material_code
    ,material_name
    ,material_unit_code
    ,material_unit
    ,goods_name
    ,goods_code
    ,sorting_inventory
    ,surplus_available_stock
    ,status
    ,change_amount
    ,inventory_date
    ,inventory_user_code
    ,inventory_user_name
    ,dr
    ,creator
    ,modifier
    ,cast(create_time as datetime) as create_time
    ,cast(update_time as datetime) as update_time
    ,mapping_goods_py_full
    ,mapping_goods_py_short
    ,general_ledger_code
    ,general_ledger_name
    ,'A'            AS  etl_flag
    ,${bizdate}     AS  etl_date
    ,getdate()      AS  etl_time
    ,seal_order_lock_inventory
    ,available_stock
    ,refund_lock_inventory
    ,count_type
    from udi_dev.src_chain_scm_inventory_count_details_df_front
    where ds = '${todayhh}'
) t2
on t1.id = t2.id

select *
from argo_2_dev.testinventory_test
limit 100