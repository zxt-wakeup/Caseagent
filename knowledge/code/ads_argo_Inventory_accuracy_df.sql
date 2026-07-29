--@exclude_input=argo_2.dwd_jxc_store_material_base_df
--@exclude_input=argo_2.dwd_jxc_material_grading_df
--@exclude_input=argo_2.dwd_jxc_consumables_strategy_deal_df
--@exclude_input=argo_2.scm_stock_task_new
--@exclude_input=argo_2.scm_stock_task_shop_new
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--odps sql 
--********************************************************************--
--创建时间:2026-03-18 17:02:50
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



with 
dashboard_tasks as (
    select shop_id,shop_name,task_code
    from argo_2.scm_stock_task_shop_new t1
    where pt = max_pt('argo_2.scm_stock_task_shop_new')
    and task_code_group in ('HDL0000000938','HDL0000000955')
)
,dp_date as (
    select to_char(exploded_date,'yyyymmdd') inventory_date
    from (
        select min(inventory_date) inventory_date
        from (
            select t1.shop_id,to_char(inventory_date,'yyyymmdd') inventory_date
            from udi.src_chain_scm_inventory_count_details_hh t1
            where ds = max_pt('udi.src_chain_scm_inventory_count_details_hh')
            and date_format(create_time,'yyyymmdd') >= '${today-8}'
            and EXISTS (
                select 1
                from dashboard_tasks t2
                where t1.shop_id = t2.shop_id
                and t1.task_code = t2.task_code
            )
        )
    )
    LATERAL VIEW explode(
        sequence(
            date_add(to_date(inventory_date, 'yyyymmdd'),-1),
            date_add(to_date(inventory_date, 'yyyymmdd'),1),
        interval 1 day
        )
    ) exploded_table AS exploded_date
),
completed_inventory as (
    select shop_id,shop_name,busi_date,count(1) completed_cnt
    from (
        select a.task_code,a.task_code_group,a.shop_name,a.shop_id,
            IF(CAST(SUBSTR(task_begin_time,12,2) AS BIGINT) >= 21, 
            TO_CHAR(dateadd(task_begin_time, 1, 'dd'), 'yyyymmdd'), 
            TO_CHAR(task_begin_time, 'yyyymmdd')) AS busi_date
        from (
            select 
                a.shop_name,
                a.shop_id,
                a.task_code,
                a.task_code_group
            from argo_2.scm_stock_task_shop_new a 
            where a.pt = MAX_PT('argo_2.scm_stock_task_shop_new')
            and REPLACE(SUBSTR(a.update_time,1,10),'-','') >= '${today-7}'
            and task_code_group in (
                select task_code
                from argo_2.src_argo_mid_inventory_task_code_df
                where ds = MAX_PT('argo_2.src_argo_mid_inventory_task_code_df')
            )
            and task_status = 10
        ) a
        left join (
            select task_code,task_code_group,task_begin_time,task_status from argo_2.scm_stock_task_new
            where pt = MAX_PT('argo_2.scm_stock_task_new')
            -- and task_status = 10
        ) b on a.task_code_group = b.task_code_group
        and a.task_code = b.task_code
    )
    group by shop_id,shop_name,busi_date
)
,task as (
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
    select pos_store_id,store_name,inventory_date,
        count(1) zql_material_cnt,
        sum(if(zql<=0.7 and change_amount>=5,1,0)) low_zql_cnt,
        sum(if(zql<=0.7 and change_amount>=5,1,0))/count(1) zql_zb
    from (
        select a.pos_store_id,a.store_name,b.material_code,b.inventory_date,
            available_stock,change_amount,
            if((1-change_amount/if(available_stock = 0,0.1,available_stock)) <= 0 or (1-change_amount/if(available_stock = 0,0.1,available_stock)) > 1,0,
            (1-change_amount/if(available_stock = 0,0.1,available_stock))) zql
        from mid_store a 
        left join (
            select shop_id,shop_name,t1.material_code,material_name,
                TO_CHAR(inventory_date, 'yyyymmdd') inventory_date,
                abs(available_stock) available_stock,ABS(change_amount) change_amount,goods_name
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
            and concat(TO_CHAR(inventory_date, 'yyyymmdd'),'11') = sm.ds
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
    group by pos_store_id,store_name,inventory_date
    
)
,collect_excep_num as (
    select shop_id,create_time,count(1) collect_excep_num
    from (
        select shop_id,material_code,date_format(create_time,'yyyymmdd') create_time,collect_number
        from argo_2.src_argo_scm_collect_details_df a
        where ds = max_pt('argo_2.src_argo_scm_collect_details_df')
        and dr = 'N' and collect_process_status != '8' and date_format(create_time,'yyyymmdd') >= '${today-7}'
        and collect_number >= 10
        and collect_reason not like '%收货即领用%' and collect_type_name not in ('锅底加汤','服装费','宿舍费用','物料消耗')
        and EXISTS (
            select 1
            from argo_2.dwd_jxc_store_material_base_df b
            where b.ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
            and a.shop_id = b.pos_store_id and a.material_code = b.material_code
        )
        and material_code not in ('4066522','4065866','4066468','4065865','4066467','4066521')
    )
    group by shop_id,create_time
)
,discard_excep_num as (
    select shop_id,create_time,count(1) discard_excep_num
    from (
        select shop_id,date_format(create_time,'yyyymmdd') create_time,material_code,discard_time,discard_number
        from argo_2.src_argo_scm_discard_details_df a
        where ds = max_pt('argo_2.src_argo_scm_discard_details_df') 
        and dr = 'N' and discard_status = '1' and date_format(create_time,'yyyymmdd') >= '${today-7}'
        and discard_number >= 10
        and EXISTS (
            select 1
            from argo_2.dwd_jxc_store_material_base_df b
            where b.ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
            and a.shop_id = b.pos_store_id and a.material_code = b.material_code
        )
        and material_code not in ('4066522','4065866','4066468','4065865','4066467','4066521')
    )
    group by shop_id,create_time
)
,result3 as (
    select mid_store.pos_store_id,mid_store.store_name,mid_store.create_time,
        zql.low_zql_cnt,zql.zql_zb,zql.zql_material_cnt,completed_inventory.completed_cnt,
        collect_excep_num,discard_excep_num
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
    left join completed_inventory
    on mid_store.pos_store_id = completed_inventory.shop_id
    and mid_store.create_time = completed_inventory.busi_date
    left join collect_excep_num
    on mid_store.pos_store_id = collect_excep_num.shop_id
    and mid_store.create_time = collect_excep_num.create_time
    left join discard_excep_num
    on mid_store.pos_store_id = discard_excep_num.shop_id
    and mid_store.create_time = discard_excep_num.create_time
)
INSERT OVERWRITE TABLE argo_2.ads_argo_inventory_accuracy_v2_df PARTITION(ds)
select create_time,
        store_name,
        cast(low_zql_cnt as int),
        cast(zql_material_cnt as int),
        cast(zql_zb as DOUBLE),
        if(create_time in (select inventory_date from dp_date),0, 
            if(completed_cnt is null or completed_cnt = 0 ,0,
                if(zql_material_cnt <= 5 or zql_material_cnt is null,0,
                    if(zql_zb > 0.25,4,0))
            )
        ) zql_kc_score,
        cast(collect_excep_num as int),
        cast(discard_excep_num as int),
        LEAST(nvl(collect_excep_num,0)+nvl(discard_excep_num,0),9) as collect_discard_excep_kc_score,
        if(create_time in (select inventory_date from dp_date),0, 
            if(completed_cnt is null or completed_cnt = 0 ,0,
                if(zql_material_cnt <= 5 or zql_material_cnt is null,0,
                    if(zql_zb > 0.25,4,0))
            )
        ) + LEAST(nvl(collect_excep_num,0)+nvl(discard_excep_num,0),9) all_kc_score
        ,create_time as ds
from result3
--WHERE create_time = '${today-1}'
;



-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_inventory_accuracy_v2_df(
--     busi_date STRING COMMENT '业务日期',
-- 	store_name STRING COMMENT '门店名称',
--     low_zql_cnt int COMMENT '盘点低准确率物料数',
--     zql_material_cnt int COMMENT '盘点总物料数',
--     zql_zb double COMMENT '盘点准确率',
-- 	zql_kc_score double COMMENT '盘点准确率扣除分数',
--     collect_excep_num int COMMENT '领用异常物料数',
--     discard_excep_num int COMMENT '废弃异常物料数',
--     collect_discard_excep_kc_score double COMMENT '领用废弃异常扣除分数',
--     all_kc_score double COMMENT '总扣除分数'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店紫卡盘点准确率情况');
