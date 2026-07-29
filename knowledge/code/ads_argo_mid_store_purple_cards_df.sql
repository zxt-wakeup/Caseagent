--@exclude_input=argo_2.scm_stock_task_new
--@exclude_input=argo_2.scm_stock_task_shop_new
--odps sql 
--********************************************************************--
--创建时间:2026-03-16 16:07:01
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 执行结果得分
with 
dashboard_tasks as (
    select shop_id,shop_name,task_code
    from argo_2.scm_stock_task_shop_new t1
    where pt = max_pt('argo_2.scm_stock_task_shop_new')
    and task_code_group in ('HDL0000000938','HDL0000000955')
),
dp_date as (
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

table as (
    select 
        task_code,
        a.task_code_group,
        city_code,
        city_name,
        province_name,
        province_code,
        shop_code,
        a.shop_name,
        a.shop_id,
        sap_shop_code,
        task_status,
        dr,
        creator,
        modifier,
        operation_code,
        operation_name,
        a.create_time,
        a.update_time,
        own_category_id,
        own_category_name,
        kpad_stop_flag,
        fail_reason,
        overall_dept,
        second_own_category_id_str,
        second_own_category_name_str 
    from argo_2.scm_stock_task_shop_new a 
    where a.pt = max_pt('argo_2.scm_stock_task_shop_new')
    and REPLACE(SUBSTR(a.update_time,1,10),'-','') >= '${today-7}'
    and task_code_group in (select task_code
    from argo_2.src_argo_mid_inventory_task_code_df
    where ds = max_pt('argo_2.src_argo_mid_inventory_task_code_df')
)
 and task_status = 11 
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
,table1 as (
select a.task_code,a.task_code_group,a.shop_name,a.shop_id,b.task_begin_time,b.task_status 
from table a 
left join (
    select task_code,task_code_group,task_begin_time,task_status from argo_2.scm_stock_task_new
    where pt = max_pt('argo_2.scm_stock_task_new')
    and task_status = 11
) b on a.task_code_group = b.task_code_group
and a.task_code = b.task_code
)

,
table2 as (
SELECT busi_date, shop_name,shop_id,b.week_day, COUNT(distinct task_code) AS cnt from (
    select 
    task_code,shop_name,shop_id,
    IF(CAST(SUBSTR(task_begin_time,12,2) AS BIGINT) >= 21, 
    TO_CHAR(dateadd(task_begin_time, 1, 'dd'), 'yyyymmdd'), 
    TO_CHAR(task_begin_time, 'yyyymmdd')) AS busi_date,
    REPLACE(SUBSTR(task_begin_time,1,10),'-','') as task_begin_time 
    from table1
    where shop_name in (
        select store_name from mid_store
    )
    and REPLACE(SUBSTR(task_begin_time,1,10),'-','')<= '${today-1}'
) a
left join (select REPLACE(SUBSTR(use_date,1,10),'-','') as use_date ,week_day from argo_2.ads_alg_ieos_marketing_calendar_df
where ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')) b 
on a.busi_date = b.use_date
GROUP BY busi_date, shop_name,shop_id,b.week_day
)

,shop_daily as (  -- 直接使用子查询获取全局最大周一日期
    SELECT 
        shop_name,
        shop_id,
        busi_date,
        week_day,
        if(busi_date in (select inventory_date from dp_date),0, cnt * 3) AS day_deduction
    FROM table2
)
,datalist as( 
        select pos_store_id,store_name,to_char(exploded_date,'yyyymmdd') create_time
        from mid_store
        LATERAL VIEW explode(
            sequence(
                to_date(to_char(date_sub(next_day(to_date('${today-1}','yyyymmdd'),'MO'),7),'yyyymmdd'), 'yyyymmdd'),
                to_date('${today-1}', 'yyyymmdd'),
            interval 1 day
            )
        ) exploded_table AS exploded_date
)
,shop_daily1 as (
    select store_name,create_time,nvl(day_deduction,0) as day_deduction 
    from datalist a
    left join shop_daily b on a.store_name = b.shop_name
    and a.create_time = b.busi_date
)

,
result1 as (
    select  store_name as shop_name,
            create_time as busi_date,
            LEAST(SUM(day_deduction) OVER (
                PARTITION BY store_name 
                ORDER BY create_time 
                ROWS UNBOUNDED PRECEDING
            ), 21) AS accumulated_deduction
            from shop_daily1 
)


--计算第二个指标
,all_store as (
select a.store_name,b.manager_name,manager_region_name,
    area_city_name,b.pos_store_id,to_char(exploded_date,'yyyymmdd') as busi_date 
from argo_2.src_argo_mid_store_df  a 
left join (
    select store_name,pos_store_id,manager_name, manager_region_name,
    area_city_name from cmdm.dim_pub_store_basic
    where ds = MAX_PT('cmdm.dim_pub_store_basic')
) b 
on a.store_name = b.store_name
LATERAL VIEW explode(
    sequence(
        to_date(to_char(date_sub(next_day(to_date('${today-1}','yyyymmdd'),'MO'),7),'yyyymmdd'), 'yyyymmdd'),
        to_date('${today-1}', 'yyyymmdd'),
    interval 1 day
    )
) exploded_table AS exploded_date
where ds = MAX_PT('argo_2.src_argo_mid_store_df')
and take_date <= to_char(date_sub(next_day(to_date('${today-1}','yyyymmdd'),'MO'),7),'yyyymmdd')
)

,scm_discard_details as (
    
    select b.shop_id,a.task_type,to_char(a.task_begin_time,'yyyymmdd') create_time,count(1) discard_succ_num
    from argo_2.src_scm_central_task_df a
    left join argo_2.src_scm_central_task_shop_df b
    on a.task_code = b.task_code and a.task_code_group = b.task_code_group
    and b.ds = max_pt('argo_2.src_scm_central_task_shop_df')
    where a.ds = max_pt('argo_2.src_scm_central_task_df')
    and b.task_status = '10'
    and to_char(a.task_begin_time,'yyyymmdd') >= '${today-7}'
    and a.task_type = '废弃任务'
    group by b.shop_id,a.task_type,to_char(a.task_begin_time,'yyyymmdd')
)

,scm_collect_details as (
    
    select b.shop_id,a.task_type,to_char(a.task_begin_time,'yyyymmdd') create_time_d,count(1) collect_succ_num
    from argo_2.src_scm_central_task_df a
    left join argo_2.src_scm_central_task_shop_df b
    on a.task_code = b.task_code and a.task_code_group = b.task_code_group
    and b.ds = max_pt('argo_2.src_scm_central_task_shop_df')
    where a.ds = max_pt('argo_2.src_scm_central_task_df')
    and b.task_status = '10'
    and to_char(a.task_begin_time,'yyyymmdd') >= '${today-7}'
    and a.task_type = '领用任务'
    group by b.shop_id,a.task_type,to_char(a.task_begin_time,'yyyymmdd')
)

,information_task as (
    select shop_id,shop_name,create_time,count(1) information_unfinish_num
    from (
        select shop_id,shop_name,task_id,date_format(task_start_time,'yyyymmdd') as create_time
        from argo_2.src_scm_intel_task_shop_df
        where ds = max_pt('argo_2.src_scm_intel_task_shop_df')
        and task_status = 4 and date_format(task_start_time,'yyyymmdd') >= '${today-7}'
    )
    group by shop_id,shop_name,create_time
)

,receive_task as (
    select shop_id,shop_name,receive_date,count(1) receive_late_num
    from (
        select shop_id,shop_name,DATE_FORMAT(receive_date,'yyyymmdd') receive_date--,dateadd(receive_date,36,'hh') new_receive_date,receiving_time,
            --receiving_time > dateadd(receive_date,36,'hh') is_receive_late
        from argo_2.src_scm_receive_bill_df
        where ds = max_pt('argo_2.src_scm_receive_bill_df')
        and DATE_FORMAT(receive_date,'yyyymmdd') >= '${today-7}'
        and receiving_status='1' and is_del ='N' and order_type='REGULAR_ORDER'
        and receiving_time > dateadd(receive_date,36,'hh') 
        union all
        select shop_id,shop_name,DATE_FORMAT(receive_date,'yyyymmdd') receive_date
        from argo_2.src_scm_receive_bill_df
        where ds = max_pt('argo_2.src_scm_receive_bill_df')
        and DATE_FORMAT(receive_date,'yyyymmdd') >= '${today-7}'
        and receiving_status='0' and is_del ='N' and order_type='REGULAR_ORDER'
    )
    group by shop_id,shop_name,receive_date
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
),
inventory as (  
    select shop_id,create_time,inventory_time
    from (
        select shop_id,create_time,inventory_time
        from (
            select shop_id,date_format(create_time,'yyyymmdd') create_time,DAYOFWEEK(create_time) week,min(inventory_time) as inventory_time
            from udi.src_chain_scm_inventory_count_details_hh a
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
            where a.ds = max_pt('udi.src_chain_scm_inventory_count_details_hh')
            and date_format(create_time,'yyyymmdd') >= '${today-7}'
            and exists (
                select 1
                from task b
                where a.task_code = b.task_code
            )
            group by shop_id,date_format(create_time,'yyyymmdd'),DAYOFWEEK(create_time)
        ) t1
        where create_time >= to_char(date_sub(next_day(to_date('${today-1}','yyyymmdd'),'MO'),7),'yyyymmdd') 
            and create_time <= '${today-1}'
    )
    where create_time >= to_char(date_sub(next_day(to_date('${today-1}','yyyymmdd'),'MO'),7),'yyyymmdd') 
        and create_time <= '${today-1}'
),
scm_discard as (
    select t1.shop_id,t1.create_time,count(t2.material_code) discard_num
    from inventory t1
    left join (
        select shop_id,date_format(create_time,'yyyymmdd') create_time,material_code,discard_time
        from argo_2.src_argo_scm_discard_details_df a
        where ds = max_pt('argo_2.src_argo_scm_discard_details_df') 
        and dr = 'N' and discard_status = '1' and date_format(create_time,'yyyymmdd') >= '${today-7}'
        and EXISTS (
            select 1
            from argo_2.dwd_jxc_store_material_base_df b
            where b.ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
            and a.shop_id = b.pos_store_id and a.material_code = b.material_code
        )
    ) t2
    on t1.shop_id = t2.shop_id
    and t1.create_time = t2.create_time
    where unix_timestamp(discard_time)*1000 < inventory_time
    group by t1.shop_id,t1.create_time
),
scm_collect as (
    select t1.shop_id,t1.create_time,count(material_code) collect_num
    from inventory t1
    left join (
        select shop_id,material_code,create_time,date_format(create_time,'yyyymmdd') create_time_d
        from argo_2.src_argo_scm_collect_details_df a
        where ds = max_pt('argo_2.src_argo_scm_collect_details_df')
        and dr = 'N' and collect_process_status != '8' and date_format(create_time,'yyyymmdd') >= '${today-7}'
        and EXISTS (
            select 1
            from argo_2.dwd_jxc_store_material_base_df b
            where b.ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
            and a.shop_id = b.pos_store_id and a.material_code = b.material_code
        )
    ) t2
    on t1.shop_id = t2.shop_id
    and t1.create_time = t2.create_time_d
    where unix_timestamp(t2.create_time)*1000 < inventory_time
    group by t1.shop_id,t1.create_time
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
    select mid_store.pos_store_id,mid_store.store_name,mid_store.create_time,scm_discard.discard_num,scm_collect.collect_num,
        zql.low_zql_cnt,zql.zql_zb,zql.zql_material_cnt,completed_inventory.completed_cnt,scm_collect_details.collect_succ_num,scm_discard_details.discard_succ_num,
        collect_excep_num,discard_excep_num,information_unfinish_num,receive_late_num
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
    left join scm_discard
    on mid_store.pos_store_id = scm_discard.shop_id
    and mid_store.create_time = scm_discard.create_time
    left join scm_collect
    on mid_store.pos_store_id = scm_collect.shop_id
    and mid_store.create_time = scm_collect.create_time
    left join zql
    on mid_store.pos_store_id = zql.pos_store_id
    and mid_store.create_time = zql.inventory_date
    left join completed_inventory
    on mid_store.pos_store_id = completed_inventory.shop_id
    and mid_store.create_time = completed_inventory.busi_date
    left join scm_collect_details
    on mid_store.pos_store_id = scm_collect_details.shop_id
    and mid_store.create_time = scm_collect_details.create_time_d
    left join scm_discard_details
    on mid_store.pos_store_id = scm_discard_details.shop_id
    and mid_store.create_time = scm_discard_details.create_time
    left join collect_excep_num
    on mid_store.pos_store_id = collect_excep_num.shop_id
    and mid_store.create_time = collect_excep_num.create_time
    left join discard_excep_num
    on mid_store.pos_store_id = discard_excep_num.shop_id
    and mid_store.create_time = discard_excep_num.create_time
    left join information_task
    on mid_store.pos_store_id = information_task.shop_id
    and mid_store.create_time = information_task.create_time
    left join receive_task
    on mid_store.pos_store_id = receive_task.shop_id
    and mid_store.create_time = receive_task.receive_date
)
,result4 as (
    select pos_store_id,store_name,create_time,discard_num,collect_num,zql_zb,discard_succ_num,collect_succ_num,information_unfinish_num,LEAST(timeliness,7) timeliness_score,LEAST(all_zql,28) zql_score,
        LEAST(collect_discard_succ_score,14) collect_discard_succ_score,LEAST(collect_discard_excep_score,9) collect_discard_excep_score,LEAST(information_unfinish_score,7) information_unfinish_score,
        LEAST(receive_late_score,14) receive_late_score
    from (
        select pos_store_id,store_name,create_time,discard_num,collect_num,zql_zb,discard_succ_num,collect_succ_num,information_unfinish_num,
            sum(discard_kc_score+collect_kc_score) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) timeliness,
            sum(zql_kc_score) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) all_zql,
            sum(discard_succ_kc_score+collect_succ_kc_score) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) collect_discard_succ_score,
            sum(collect_excep_kc_score+discard_excep_kc_score) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) collect_discard_excep_score,
            sum(information_unfinish_kc_score) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) information_unfinish_score,
            sum(receive_late_kc_score) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) receive_late_score
        from (
            select pos_store_id,store_name,create_time,discard_num,collect_num,zql_zb,discard_succ_num,collect_succ_num,information_unfinish_num,receive_late_num,
                if(create_time in (select inventory_date from dp_date),0, 
                    if(completed_cnt is null or completed_cnt = 0 ,0,
                        if((discard_num is null or discard_num = 0),0.5,0)
                    )
                ) discard_kc_score,
                if(create_time in (select inventory_date from dp_date),0, 
                    if(completed_cnt is null or completed_cnt = 0 ,0,
                        if((collect_num is null or collect_num = 0),0.5,0)
                    )
                ) collect_kc_score,
                if(create_time in (select inventory_date from dp_date),0, 
                    if(completed_cnt is null or completed_cnt = 0 ,0,
                        if(zql_material_cnt <= 5 or zql_material_cnt is null,0,
                            if(zql_zb > 0.25,4,0))
                    )
                ) zql_kc_score,
                if((discard_succ_num is null or discard_succ_num = 0),1,0) as discard_succ_kc_score,
                if((collect_succ_num is null or collect_succ_num = 0),1,0) as collect_succ_kc_score,
                nvl(collect_excep_num,0) as collect_excep_kc_score,
                nvl(discard_excep_num,0) as discard_excep_kc_score,
                if(information_unfinish_num is null or information_unfinish_num = 0,0,1) as information_unfinish_kc_score,
                if(receive_late_num is not null and receive_late_num > 0,2,0) as receive_late_kc_score
            from result3
        )
    )
    order by pos_store_id,create_time
)
-- ranked_result AS (
--     SELECT 
--         pos_store_id,
--         create_time,
--         discard_num,collect_num,zql_zb,discard_succ_num,collect_succ_num,timeliness_score,zql_score,
--         collect_discard_succ_score,collect_discard_excep_score,
--         ROW_NUMBER() OVER (PARTITION BY pos_store_id ORDER BY create_time DESC) AS rn
--     FROM result4
-- )
-- ,result5 as (
-- SELECT 
--     pos_store_id,
--     create_time AS latest_create_time,
--     discard_num,collect_num,zql_zb,discard_succ_num,collect_succ_num,timeliness_score,zql_score,
--         collect_discard_succ_score,collect_discard_excep_score,
-- FROM ranked_result
-- WHERE rn = 1
-- )
,score as (
SELECT 
    a.store_name,
    a.pos_store_id,
    a.manager_name,
    manager_region_name,
    area_city_name,
    a.busi_date,
    nvl(b.accumulated_deduction,0) as result_score,  --扣分
    timeliness_score,zql_score,
    collect_discard_succ_score,collect_discard_excep_score,
    information_unfinish_score,
    receive_late_score
FROM all_store a
LEFT JOIN result1 b 
on a.store_name = b.shop_name
and a.busi_date = b.busi_date
LEFT JOIN result4 d 
on a.pos_store_id = d.pos_store_id
and a.busi_date = d.create_time
)

INSERT OVERWRITE TABLE argo_2.ads_argo_mid_store_purple_cards_df PARTITION(ds)

select busi_date,store_name,manager_name,manager_region_name,area_city_name,take_score,true_score,total_score,
case when total_score>= 90 then '绿灯'
    when total_score>=75  then '黄灯'
    else '红灯'
    end as light_flag,
    busi_date as ds
from (
select store_name ,
        manager_name ,
        manager_region_name,
        area_city_name,
        busi_date,
        63 - result_score - collect_discard_succ_score - information_unfinish_score - timeliness_score - receive_late_score take_score,
        37 - zql_score - collect_discard_excep_score true_score,
        100 - result_score - collect_discard_succ_score - information_unfinish_score - timeliness_score - receive_late_score - zql_score - collect_discard_excep_score total_score
from score
)

;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_mid_store_purple_cards_df_test(
--     busi_date STRING COMMENT '业务日期',
-- 	store_name STRING COMMENT '门店名称',
--     manager_name STRING COMMENT '门店经理',
-- 	 manager_region_name STRING COMMENT '大区经理',
-- 	 area_city_name STRING COMMENT '城市名称',
--      take_score double COMMENT '任务执行率得分',
--      true_score double COMMENT '盘点准确率得分',
--      total_score double COMMENT '门店总分',
--      light_flag STRING COMMENT '红黄绿灯标识'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店紫卡得分情况');

