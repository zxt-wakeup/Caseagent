--@exclude_input=argo_2.dwd_jxc_store_material_base_df
--@exclude_input=argo_2.scm_stock_task_shop_new
--@exclude_input=argo_2.dwd_jxc_material_grading_df
--@exclude_input=argo_2.dwd_jxc_consumables_strategy_deal_df
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--odps sql 
--********************************************************************--
--创建时间:2026-03-18 17:05:58
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with task as (
    select t1.task_code
    from argo_2.scm_stock_task_shop_new t1
    where pt = max_pt('argo_2.scm_stock_task_shop_new')
    and EXISTS (
        select 1
        from argo_2.src_argo_mid_inventory_task_code_df t2
        where ds = max_pt('argo_2.src_argo_mid_inventory_task_code_df')
        and t1.task_code_group = t2.task_code
    )
),
mid_store as (
    select pos_store_id,a.store_name,mid_operation,take_date
    from argo_2.src_argo_mid_store_df a
    left join argo_2.ads_algo_gyl_base_organization_day_df b
    on a.store_name = b.store_name
    and b.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    where a.ds = max_pt('argo_2.src_argo_mid_store_df')
    and take_date <= to_char(date_sub(next_day(to_date('${today-1}','yyyymmdd'),'MO'),7),'yyyymmdd')
)
,zql as (
    
        select a.pos_store_id,a.store_name,b.material_code,b.inventory_date,b.material_name,
            available_stock,no_abs_change_amount as change_amount,
            if((1-change_amount/if(available_stock = 0,0.1,available_stock)) <= 0 or (1-change_amount/if(available_stock = 0,0.1,available_stock)) > 1,0,
            (1-change_amount/if(available_stock = 0,0.1,available_stock))) zql
            ,change_amount as abs_change_amount,inventory_user_name,count_type,sorting_inventory,material_unit,parent_category_name
        from mid_store a 
        left join (
            select shop_id,shop_name,t1.material_code,material_name,
                TO_CHAR(inventory_date, 'yyyymmdd') inventory_date,
                abs(available_stock) available_stock,ABS(change_amount) change_amount,change_amount as no_abs_change_amount,goods_name,inventory_user_name,count_type,sorting_inventory,material_unit
            from udi.src_chain_scm_inventory_count_details_hh t1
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
            on t1.shop_id = sm.pos_store_id 
            and t1.material_code = sm.material_code
            and concat( TO_CHAR(inventory_date, 'yyyymmdd'),'11') = sm.ds
            where t1.ds = max_pt('udi.src_chain_scm_inventory_count_details_hh')
            and TO_CHAR(inventory_date, 'yyyymmdd') >= '${today-7}'
            and (exists (
                    select 1
                    from task t2
                    where t1.task_code = t2.task_code
                )
            )
            and inventory_user_name not in (
                select mid_operation
                from mid_store
            )
            and not EXISTS (
                select 1
                from argo_2.dwd_jxc_consumables_strategy_deal_df t2
                where ds = max_pt('argo_2.dwd_jxc_consumables_strategy_deal_df')
                and t1.material_code = t2.material_code
                and t1.shop_id = t2.pos_store_id
            )
        ) b
        on a.pos_store_id = b.shop_id
        left join (
            select material_code,max(parent_category_name) parent_category_name
            from argo_2.dwd_jxc_material_grading_df
            where ds = max_pt('argo_2.dwd_jxc_material_grading_df')
            group by material_code
        ) c
        on b.material_code = c.material_code
        where c.parent_category_name not in ('杂货','大宗零库存')

    
)
INSERT OVERWRITE TABLE argo_2.ads_argo_inventory_detail_df PARTITION(ds)
    select 
        mid_store.create_time,
        mid_store.store_name,
        count_type,
        zql.material_code,
        zql.material_name,
        parent_category_name,
        material_unit,
        sorting_inventory,
        change_amount,
        zql.available_stock,
        zql.abs_change_amount,
        zql.zql,
        inventory_user_name,
        mid_store.create_time as ds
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
    ) mid_store
    left join zql
    on mid_store.pos_store_id = zql.pos_store_id
    and mid_store.create_time = zql.inventory_date
    where zql <= 0.7 and abs_change_amount >= 5
    --and mid_store.create_time = '${today-1}'



;
-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_inventory_detail_df(
--     busi_date STRING COMMENT '业务日期',
-- 	store_name STRING COMMENT '门店名称',
--     count_type STRING COMMENT '盘点类型',
--     material_code STRING COMMENT '盘点物料编码',
--     material_name STRING COMMENT '盘点物料名称',
--     parent_category_name STRING COMMENT '盘点物料类别',
--     material_unit STRING COMMENT '盘点物料单位',
--     sorting_inventory DECIMAL(38,18) COMMENT '盘点数量',
--     change_amount DECIMAL(38,18) COMMENT '盘点差异',
--     available_stock DECIMAL(38,18) COMMENT '盘点前可用库存',
--     abs_change_amount DECIMAL(38,18) COMMENT '盘点差异绝对值',
--     zql DECIMAL(38,18) COMMENT '盘点准确率',
--     inventory_user_name STRING COMMENT '盘点人'
    
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店紫卡盘点明细情况');
