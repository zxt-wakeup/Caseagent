--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_input=argo_2.scm_stock_task_new
--@exclude_input=argo_2.scm_stock_task_shop_new
--@exclude_input=argo_2.dwd_jxc_store_material_base_df
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--odps sql 
--********************************************************************--
--创建时间:2026-03-16 17:15:08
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
,unfinish_task as (
SELECT
    busi_date,
    shop_name,
    shop_id,
    week_day,
    cnt AS unfinish_task,
    if(busi_date in (select inventory_date from dp_date),0,LEAST(cnt * 3, 21)) AS unfinish_task_deduct   -- 确保最大值为30
FROM table2
)

-- ,data_real as (
--     SELECT
--         x.busi_date,
--         x.shop_name,
--         c.week_day,
--         x.zero_count * 1.0 / x.total_count AS zero_rate
--     FROM (
--         SELECT
--             CASE
--                 WHEN CAST(SUBSTR(inventory_date, 12, 2) AS BIGINT) >= 21
--                     THEN TO_CHAR(DATEADD(inventory_date, 1, 'dd'), 'yyyymmdd')
--                 ELSE TO_CHAR(inventory_date, 'yyyymmdd')
--             END AS busi_date,
--             shop_name,
--             COUNT(*) AS total_count,
--             SUM(CASE WHEN change_amount = 0 THEN 1 ELSE 0 END) AS zero_count
--         FROM udi.src_chain_scm_inventory_count_details_hh t1
--         join (
--             select pos_store_id,material_code,ds
--             from argo_2.dwd_jxc_store_material_base_df a
--             where ds >= concat('${today-7}','11')
--                 and not exists (
--                     SELECT 1 
--                     FROM argo_2.src_scm_material_configuration_item_df AS zh
--                     WHERE zh.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
--                         AND a.material_code = zh.material_code
--                         AND zh.dr = 'N' and zh.config_type = 'LABEL'
--                         AND zh.config_value = 'WASTAGE'
--                 )
--         ) sm
--         on t1.shop_id = sm.pos_store_id 
--         and t1.material_code = sm.material_code
--         and concat(CASE
--             WHEN CAST(SUBSTR(inventory_date, 12, 2) AS BIGINT) >= 21
--                 THEN TO_CHAR(DATEADD(inventory_date, 1, 'dd'), 'yyyymmdd')
--             ELSE TO_CHAR(inventory_date, 'yyyymmdd')
--         END,'11') = sm.ds
--         WHERE t1.ds = MAX_PT('udi.src_chain_scm_inventory_count_details_hh')
--           AND shop_name IN (
--               SELECT store_name
--               FROM mid_store
--           )
--           AND count_type IN ('1', '3')
--           and date_format(create_time,'yyyymmdd') >= '${today-7}'
--         GROUP BY
--             CASE
--                 WHEN CAST(SUBSTR(inventory_date, 12, 2) AS BIGINT) >= 21
--                     THEN TO_CHAR(DATEADD(inventory_date, 1, 'dd'), 'yyyymmdd')
--                 ELSE TO_CHAR(inventory_date, 'yyyymmdd')
--             END,
--             shop_name
--         HAVING COUNT(*) > 30
--     ) x
--     LEFT JOIN (
--         SELECT
--             REPLACE(SUBSTR(use_date, 1, 10), '-', '') AS use_date,
--             week_day
--         FROM argo_2.ads_alg_ieos_marketing_calendar_df
--         WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
--     ) c
--       ON x.busi_date = c.use_date
-- )
-- ,data_real_deduct as (
-- SELECT
--     busi_date,
--     shop_name,
--     week_day,
--     zero_rate,
--     CASE WHEN zero_rate > 0.35 THEN 0 ELSE 1 END AS data_real,
--     if(busi_date in (select inventory_date from dp_date),0,CASE WHEN zero_rate <= 0.35 THEN 0 ELSE 5 END) AS data_real_deduct
-- FROM data_real
-- )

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

,result3 as (
    select mid_store.pos_store_id,mid_store.store_name,mid_store.create_time,scm_collect_details.collect_succ_num,scm_discard_details.discard_succ_num,
        scm_discard.discard_num,scm_collect.collect_num,
        completed_inventory.completed_cnt,information_unfinish_num,receive_late_num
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
    left join completed_inventory
    on mid_store.pos_store_id = completed_inventory.shop_id
    and mid_store.create_time = completed_inventory.busi_date
    left join scm_collect_details
    on mid_store.pos_store_id = scm_collect_details.shop_id
    and mid_store.create_time = scm_collect_details.create_time_d
    left join scm_discard_details
    on mid_store.pos_store_id = scm_discard_details.shop_id
    and mid_store.create_time = scm_discard_details.create_time
    left join information_task
    on mid_store.pos_store_id = information_task.shop_id
    and mid_store.create_time = information_task.create_time
    left join receive_task
    on mid_store.pos_store_id = receive_task.shop_id
    and mid_store.create_time = receive_task.receive_date
)

,result4 as (
    select pos_store_id,store_name,create_time,discard_num,collect_num,discard_succ_num,collect_succ_num,information_unfinish_num,receive_late_num,LEAST(discard_kc_score+collect_kc_score,7) timeliness_score,
        LEAST(discard_succ_kc_score+collect_succ_kc_score,14) collect_discard_succ_score,discard_succ_kc_score,collect_succ_kc_score,LEAST(information_unfinish_kc_score,7) information_unfinish_score,
        LEAST(receive_late_kc_score,14) receive_late_score
    from (
        -- select pos_store_id,store_name,create_time,discard_num,collect_num,discard_succ_kc_score,collect_succ_kc_score,information_unfinish_num,receive_late_num,discard_succ_num,collect_succ_num,
        --     sum(discard_kc_score+collect_kc_score) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) timeliness,
        --     sum(discard_succ_kc_score+collect_succ_kc_score) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) collect_discard_succ_score,
        --     sum(information_unfinish_kc_score) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) information_unfinish_score,
        --     sum(receive_late_kc_score) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) receive_late_score
        -- from (
            select pos_store_id,store_name,create_time,discard_num,collect_num,discard_succ_num,collect_succ_num,information_unfinish_num,receive_late_num,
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
                if((discard_succ_num is null or discard_succ_num = 0),1,0) as discard_succ_kc_score,
                if((collect_succ_num is null or collect_succ_num = 0),1,0) as collect_succ_kc_score,
                if(information_unfinish_num is null or information_unfinish_num = 0,0,1) as information_unfinish_kc_score,
                if(receive_late_num is not null and receive_late_num > 0,2,0) as receive_late_kc_score
            from result3
        -- )
    )
)

INSERT OVERWRITE TABLE argo_2.ads_argo_mid_store_task_abnormal_details_v2_df PARTITION(ds)
select 
    create_time,
    store_name,
    nvl(unfinish_task,0) as unfinish_task,
    nvl(unfinish_task_deduct,0) as unfinish_task_deduct,
    discard_succ_kc_score,
    collect_succ_kc_score,
    nvl(collect_discard_succ_score,0) as collect_discard_succ_score, 
    cast(information_unfinish_num as int),
    nvl(information_unfinish_score,0) as information_unfinish_score,
    if((discard_num is null or discard_num = 0),1,0),
    if((collect_num is null or collect_num = 0),1,0),
    nvl(timeliness_score,0) as timeliness_score,
    cast(receive_late_num as int),
    nvl(receive_late_score,0) as receive_late_score,
    nvl(unfinish_task_deduct,0)+nvl(timeliness_score,0)+nvl(collect_discard_succ_score,0)+nvl(information_unfinish_score,0)+nvl(receive_late_score,0) as deduct_score,
    create_time as ds
from result4 a
left join unfinish_task b
on a.store_name = b.shop_name
and a.create_time = b.busi_date
--WHERE create_time = '${today-1}'
;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_mid_store_task_abnormal_details_v2_df(
-- 	create_time STRING COMMENT '业务日期',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 unfinish_task STRING COMMENT '盘点任务未完成数量',
--      unfinish_task_deduct DOUBLE COMMENT '未完成任务扣分',
--     discard_succ_num DOUBLE COMMENT '废弃未完成次数',
--     collect_succ_num DOUBLE COMMENT '领用未完成次数',
--     collect_discard_succ_score DOUBLE COMMENT '领用/废弃未完成扣除分数',
--     information_succ_num int COMMENT '情报任务未完成数量',
--     information_score DOUBLE COMMENT '情报任务扣除分数',
--     discard_num int COMMENT '废弃不及时次数',
--     collect_num int COMMENT '领用不及时次数',
--     timeliness_score DOUBLE COMMENT '领用/废弃不及时扣除分数',
--     receive_late_num int COMMENT '收货任务不及时次数',
--     receive_late_score DOUBLE COMMENT '收货不及时扣除分数',
--     deduct_score DOUBLE COMMENT '总扣分'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店紫卡得分明细');



