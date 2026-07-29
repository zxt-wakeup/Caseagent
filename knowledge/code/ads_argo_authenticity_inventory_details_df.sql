--@exclude_input=argo_2.dwd_jxc_material_grading_df
--odps sql 
--********************************************************************--
--创建时间:2026-03-30 17:57:16
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table if not EXISTS argo_2_dev.ads_argo_authenticity_inventory_details_df(
--     busi_date string comment '日期',
--     store_name string comment '门店名称',
--     task_type string comment '任务类型',
--     material_code string comment '盘点物料编码',
--     material_name string comment '盘点物料名称',
--     parent_category_name string comment '物料类别',
--     material_unit_name string comment '物料单位',
--     inventory_num string comment '盘点数量',
--     change_amount string comment '盘点差异',
--     available_stock string comment '盘点前可用库存',
--     inventory_user_name string comment '盘点人员'
-- )
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='数据真实性扣分物料明细（只用看差异为0的那部分）')
-- ;


with mid_store as (
    select pos_store_id,a.store_name,mid_operation,take_date
    from argo_2.src_argo_mid_store_df a
    left join argo_2.ads_algo_gyl_base_organization_day_df b
    on a.store_name = b.store_name
    and b.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    where a.ds = max_pt('argo_2.src_argo_mid_store_df')
    and take_date <= to_char(date_sub(next_day(to_date('${today-1}','yyyymmdd'),'MO'),7),'yyyymmdd')
),
data_real as (
    SELECT
        CASE
            WHEN CAST(SUBSTR(inventory_date, 12, 2) AS BIGINT) >= 21
                THEN TO_CHAR(DATEADD(inventory_date, 1, 'dd'), 'yyyymmdd')
            ELSE TO_CHAR(inventory_date, 'yyyymmdd')
        END AS busi_date,
        shop_name,
        count_type,
        a.material_code,
        material_name,
        material_unit,
        sorting_inventory,
        change_amount,
        available_stock,
        inventory_user_name
    FROM udi.src_chain_scm_inventory_count_details_hh a
    join (
        select pos_store_id,material_code,ds
        from argo_2.dwd_jxc_store_material_base_df a
        where ds >= concat('${today-7}','11')
            and not exists (
                SELECT 1 
                FROM argo_2.src_scm_material_configuration_item_df AS zh
                WHERE zh.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
                    AND a.material_code = zh.material_code
                    AND zh.dr = 'N' and zh.config_type = 'LABEL'
                    AND zh.config_value = 'WASTAGE'
            )
    ) sm
    on a.shop_id = sm.pos_store_id 
    and a.material_code = sm.material_code
    and concat(CASE
        WHEN CAST(SUBSTR(inventory_date, 12, 2) AS BIGINT) >= 21
            THEN TO_CHAR(DATEADD(inventory_date, 1, 'dd'), 'yyyymmdd')
        ELSE TO_CHAR(inventory_date, 'yyyymmdd')
    END,'11') = sm.ds
    WHERE a.ds = MAX_PT('udi.src_chain_scm_inventory_count_details_hh')
        AND shop_name IN (
            SELECT store_name
            FROM mid_store
        )
        AND count_type IN ('1', '3')
        and change_amount = 0
        and date_format(create_time,'yyyymmdd') >= '${today-7}'
)

insert overwrite table argo_2.ads_argo_authenticity_inventory_details_df partition(ds = '${today-1}')
select busi_date,shop_name,count_type,a.material_code,material_name,parent_category_name,material_unit,
    sorting_inventory,change_amount,available_stock,inventory_user_name
from data_real a
left join (
    select material_code,max(parent_category_name) parent_category_name
    from argo_2.dwd_jxc_material_grading_df
    where ds = max_pt('argo_2.dwd_jxc_material_grading_df')
    group by material_code
) b
on a.material_code = b.material_code
where busi_date = '${today-1}'