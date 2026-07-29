with table as (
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
where a.pt = MAX_PT('argo_2.scm_stock_task_shop_new')
and REPLACE(SUBSTR(a.update_time,1,10),'-','') >= ${today-7}
and task_code_group in (select task_code
from argo_2.src_argo_mid_inventory_task_code_df
where ds = MAX_PT('argo_2.src_argo_mid_inventory_task_code_df')
)
 and task_status = 11 
)

,table1 as (
select a.task_code,a.task_code_group,a.shop_name,a.shop_id,b.task_begin_time,b.task_status from table a 
left join (
    select task_code,task_code_group,task_begin_time,task_status from argo_2.scm_stock_task_new
    where pt = MAX_PT('argo_2.scm_stock_task_new')
    and task_status = 11
) b on a.task_code_group = b.task_code_group
and a.task_code = b.task_code
)

,
table2 as (
SELECT busi_date, shop_name,shop_id,b.week_day, COUNT(*) AS cnt from (
select 
task_code,shop_name,shop_id,
IF(CAST(SUBSTR(task_begin_time,12,2) AS BIGINT) >= 21, 
   TO_CHAR(dateadd(task_begin_time, 1, 'dd'), 'yyyymmdd'), 
   TO_CHAR(task_begin_time, 'yyyymmdd')) AS busi_date,
REPLACE(SUBSTR(task_begin_time,1,10),'-','') as task_begin_time 
from table1
where shop_name in (
    select store_name from argo_2.src_argo_mid_store_df
where ds = MAX_PT('argo_2.src_argo_mid_store_df')
)
and REPLACE(SUBSTR(task_begin_time,1,10),'-','')< '${today}'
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
        cnt * 5 AS day_deduction
    FROM table2
    WHERE busi_date >= (
        SELECT MAX(busi_date) 
        FROM table2 
        WHERE week_day = '星期一'
    )
)
,result1 as (
SELECT 
    shop_name,
    shop_id,
    busi_date,
    week_day,
    LEAST(SUM(day_deduction) OVER (
        PARTITION BY shop_name 
        ORDER BY busi_date 
        ROWS UNBOUNDED PRECEDING
    ), 30) AS accumulated_deduction
FROM shop_daily
ORDER BY shop_name, busi_date
)

,data_real as (
    SELECT
        x.busi_date,
        x.shop_name,
        c.week_day,
        x.zero_count * 1.0 / x.total_count AS zero_rate
    FROM (
        SELECT
            CASE
                WHEN CAST(SUBSTR(inventory_date, 12, 2) AS BIGINT) >= 21
                    THEN TO_CHAR(DATEADD(inventory_date, 1, 'dd'), 'yyyymmdd')
                ELSE TO_CHAR(inventory_date, 'yyyymmdd')
            END AS busi_date,
            shop_name,
            COUNT(*) AS total_count,
            SUM(CASE WHEN change_amount = 0 THEN 1 ELSE 0 END) AS zero_count
        FROM udi.src_chain_scm_inventory_count_details_hh
        WHERE ds = MAX_PT('udi.src_chain_scm_inventory_count_details_hh')
          AND shop_name IN (
              SELECT store_name
              FROM argo_2.src_argo_mid_store_df
              WHERE ds = MAX_PT('argo_2.src_argo_mid_store_df')
          )
          AND count_type IN ('1', '3')
        GROUP BY
            CASE
                WHEN CAST(SUBSTR(inventory_date, 12, 2) AS BIGINT) >= 21
                    THEN TO_CHAR(DATEADD(inventory_date, 1, 'dd'), 'yyyymmdd')
                ELSE TO_CHAR(inventory_date, 'yyyymmdd')
            END,
            shop_name
        HAVING COUNT(*) > 30
    ) x
    LEFT JOIN (
        SELECT
            REPLACE(SUBSTR(use_date, 1, 10), '-', '') AS use_date,
            week_day
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
    ) c
      ON x.busi_date = c.use_date
)
,store_base as (
    -- 直接使用子查询获取全局最大周一日期
    SELECT 
        shop_name,
        busi_date,
        week_day,
        zero_rate,
        CASE WHEN zero_rate > 0.35 THEN 5 ELSE 0 END AS daily_deduction
    FROM data_real
    WHERE busi_date >= (
        SELECT MAX(busi_date) 
        FROM data_real
        WHERE week_day = '星期一'
    )
)
-- 按门店、日期累计扣分，上限10分
,result2 as ( 
SELECT 
    shop_name,
    busi_date,
    week_day,
    LEAST(SUM(daily_deduction) OVER (
        PARTITION BY shop_name 
        ORDER BY busi_date 
        ROWS UNBOUNDED PRECEDING
    ), 10) AS accumulated_deduction
FROM store_base
ORDER BY shop_name, busi_date
)
,
all_store as (
select a.store_name,b.manager_name,manager_region_name,
    area_city_name,b.pos_store_id,'${today}' as busi_date 
from argo_2.src_argo_mid_store_df  a 
left join (
    select store_name,pos_store_id,manager_name, manager_region_name,
    area_city_name from cmdm.dim_pub_store_basic
    where ds = MAX_PT('cmdm.dim_pub_store_basic')
) b 
on a.store_name = b.store_name
where ds = MAX_PT('argo_2.src_argo_mid_store_df')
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
task1 as (
    select t1.task_code
    from argo_2.scm_stock_task_shop_new t1
    where pt = max_pt('argo_2.scm_stock_task_shop_new')
    and task_code_group in ('HDL0000000938','HDL0000000955')
    
)
,inventory as (  
    select shop_id,create_time, week,inventory_time
    from (
        select shop_id,date_format(create_time,'yyyymmdd') create_time,DAYOFWEEK(create_time) week,min(inventory_time) as inventory_time
        from udi.src_chain_scm_inventory_count_details_hh a
        where ds = max_pt('udi.src_chain_scm_inventory_count_details_hh')
        and date_format(create_time,'yyyymmdd') > '${today-7}'
        and (
            exists (
                select 1
                from task b
                where a.task_code = b.task_code
            )
            or 
            exists (
                select 1
                from task1 b
                where a.task_code = b.task_code
            )
        )
        group by shop_id,date_format(create_time,'yyyymmdd'),DAYOFWEEK(create_time)
    )
    where create_time >= to_char(date_sub(next_day(to_date('${today}','yyyymmdd'),'MO'),7),'yyyymmdd') and create_time <= '${today}'
),
scm_discard as (
    select t1.shop_id,t1.create_time,count(t2.material_code) discard_num
    from inventory t1
    left join (
        select shop_id,date_format(create_time,'yyyymmdd') create_time,material_code,discard_time
        from argo_2.src_argo_scm_discard_details_df
        where ds = max_pt('argo_2.src_argo_scm_discard_details_df') 
        and dr = 'N' and discard_status = '1' and date_format(create_time,'yyyymmdd') > '${today-7}'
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
        from argo_2.src_argo_scm_collect_details_df
        where ds = max_pt('argo_2.src_argo_scm_collect_details_df')
        and dr = 'N' and collect_process_status != '8' and date_format(create_time,'yyyymmdd') > '${today-7}'
    ) t2
    on t1.shop_id = t2.shop_id
    and t1.create_time = t2.create_time_d
    where unix_timestamp(t2.create_time)*1000 < inventory_time
    group by t1.shop_id,t1.create_time
),
mid_store as (
    select pos_store_id,a.store_name,mid_operation
    from argo_2.src_argo_mid_store_df a
    left join argo_2.ads_algo_gyl_base_organization_day_df b
    on a.store_name = b.store_name
    and b.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    where a.ds = max_pt('argo_2.src_argo_mid_store_df')
),
zql1 as (
    select a.pos_store_id,max(a.store_name) store_name,b.inventory_date,--if(c.parent_category_name in ('果蔬','保鲜'),'果蔬保鲜', c.parent_category_name) parent_category_name,
        sum(available_stock) available_stock,sum(change_amount) change_amount,
        if((1-sum(change_amount)/if(sum(available_stock) = 0,1,sum(available_stock))) <= 0 or (1-sum(change_amount)/if(sum(available_stock) = 0,1,sum(available_stock))) > 1,0,
        (1-sum(change_amount)/if(sum(available_stock) = 0,1,sum(available_stock)))) zql
    from mid_store a 
    inner join (
        select shop_id,shop_name,material_code,material_name,
            if(DATE_FORMAT(inventory_date,'hh') >= '21',to_char(date_add(inventory_date,1),'yyyymmdd'),DATE_FORMAT(inventory_date,'yyyymmdd')) inventory_date,
            available_stock,ABS(change_amount) change_amount,goods_name
        from udi.src_chain_scm_inventory_count_details_hh t1
        where ds = max_pt('udi.src_chain_scm_inventory_count_details_hh')
        and if(DATE_FORMAT(inventory_date,'hh') >= '21',to_char(date_add(inventory_date,1),'yyyymmdd'),DATE_FORMAT(inventory_date,'yyyymmdd')) > '${today-7}'
        and (count_type in ('3')
            or exists (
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
    where c.parent_category_name <> '杂货'
    group by a.pos_store_id,b.inventory_date--,if(c.parent_category_name in ('果蔬','保鲜'),'果蔬保鲜', c.parent_category_name)
    
),
zql2 as (
    select a.pos_store_id,a.store_name,b.inventory_date,1 as available_stock, 1 as change_amount,
        1 as zql
    from mid_store a
    inner join (
        select shop_id,shop_name,
            if(DATE_FORMAT(inventory_date,'hh') >= '21',to_char(date_add(inventory_date,1),'yyyymmdd'),DATE_FORMAT(inventory_date,'yyyymmdd')) inventory_date,
            count(1) in_num
        from udi.src_chain_scm_inventory_count_details_hh t1
        where ds = max_pt('udi.src_chain_scm_inventory_count_details_hh')
        and if(DATE_FORMAT(inventory_date,'hh') >= '21',to_char(date_add(inventory_date,1),'yyyymmdd'),DATE_FORMAT(inventory_date,'yyyymmdd')) > '${today-7}'
        and EXISTS (
            select 1
            from task1 b
            where t1.task_code = b.task_code
        )
        group by shop_id,shop_name,if(DATE_FORMAT(inventory_date,'hh') >= '21',to_char(date_add(inventory_date,1),'yyyymmdd'),DATE_FORMAT(inventory_date,'yyyymmdd'))
    ) b
    on a.pos_store_id = b.shop_id
),
zql as (
    select pos_store_id,store_name,inventory_date,available_stock,change_amount,zql
    from zql1
    union all
    select pos_store_id,store_name,inventory_date,available_stock,change_amount,zql
    from zql2
    where not EXISTS (
        select 1
        from zql1
        where zql1.pos_store_id = zql2.pos_store_id 
        and zql1.inventory_date = zql2.inventory_date
    )
),
result3 as (
    select mid_store.pos_store_id,mid_store.store_name,mid_store.create_time,scm_discard.discard_num,scm_collect.collect_num,zql.zql final_zql
    from (
        select pos_store_id,store_name,to_char(exploded_date,'yyyymmdd') create_time
        from mid_store
        LATERAL VIEW explode(
            sequence(
                to_date(to_char(date_sub(next_day(to_date('${today}','yyyymmdd'),'MO'),7),'yyyymmdd'), 'yyyymmdd'),
                to_date('${today}', 'yyyymmdd'),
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
),
result4 as (
    select pos_store_id,store_name,create_time,discard_num,collect_num,final_zql,LEAST(timeliness,30) timeliness_score,LEAST(zql,30) zql_score
    from (
        select pos_store_id,store_name,create_time,discard_num,collect_num,final_zql,
            sum(timeliness) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) timeliness,
            sum(zql) over(partition by pos_store_id order by create_time ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) zql
        from (
            select pos_store_id,store_name,create_time,discard_num,collect_num,final_zql,if((discard_num is null or discard_num = 0) and (collect_num is null or collect_num = 0),3,0) timeliness,
                if(final_zql is null or final_zql < 0.5,5,0) zql
            from result3
        )
    )
    order by pos_store_id,create_time
)

select *
from result4


,
ranked_result AS (
    SELECT 
        pos_store_id,
        create_time,
        timeliness_score,
        zql_score,
        ROW_NUMBER() OVER (PARTITION BY pos_store_id ORDER BY create_time DESC) AS rn
    FROM result4
)
,result5 as (
SELECT 
    pos_store_id,
    create_time AS latest_create_time,
    timeliness_score,
    zql_score
FROM ranked_result
WHERE rn = 1
)
,score as (
SELECT 
    a.store_name,
    a.pos_store_id,
    a.manager_name,
    manager_region_name,
    area_city_name,
    a.busi_date,
    nvl(b.result1_score,0) as result_score,  --扣分
    nvl(c.result2_score,0) as datareal_score,
    d.timeliness_score,
    d.zql_score
FROM all_store a
LEFT JOIN (select shop_name,max(accumulated_deduction) as result1_score from result1 group by shop_name) b 
on a.store_name = b.shop_name
LEFT JOIN (select shop_name,max(accumulated_deduction) as result2_score from result2 group by shop_name) c
on a.store_name = c.shop_name
LEFT JOIN result5 d 
on a.pos_store_id = d.pos_store_id
)

select busi_date,store_name,manager_name,manager_region_name,area_city_name,take_score,true_score,total_score,
case when total_score>= 90 then '绿灯'
    when total_score>=75  then '黄灯'
    else '红灯'
    end as light_flag
from (
select store_name ,
        manager_name ,
        manager_region_name,
        area_city_name,
        busi_date,
        70 - result_score - datareal_score - timeliness_score take_score,
        30 - zql_score true_score,
        100 - result_score - datareal_score - timeliness_score - zql_score total_score
from score
)

;