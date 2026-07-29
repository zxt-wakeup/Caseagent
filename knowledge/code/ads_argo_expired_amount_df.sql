--@exclude_input=argo_2.src_feishu_store_material_manage_df
--odps sql 
--********************************************************************--
--创建时间:2026-04-01 15:04:42
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with params as (
    select
        to_date('${today}', 'yyyymmdd') as today_dt,
        datediff(
            to_date('${today}', 'yyyymmdd'),
            to_date('19700105', 'yyyymmdd'),
            'dd'
        ) as diff_days
),

date_range as (
    select
        start_ds,
        end_ds,
        concat(substr(start_ds, 1, 4), '-', substr(start_ds, 5, 2), '-', substr(start_ds, 7, 2)) as start_date,
        concat(substr(end_ds, 1, 4), '-', substr(end_ds, 5, 2), '-', substr(end_ds, 7, 2)) as end_date
    from (
        select
            case
                when diff_days - floor(diff_days / 7) * 7 = 0
                    then to_char(dateadd(today_dt, -7, 'dd'), 'yyyymmdd')
                else to_char(
                    dateadd(
                        today_dt,
                        0 - cast(diff_days - floor(diff_days / 7) * 7 as bigint),
                        'dd'
                    ),
                    'yyyymmdd'
                )
            end as start_ds,
            to_char(dateadd(today_dt, -1, 'dd'), 'yyyymmdd') as end_ds
        from params
    ) t
),

table1 as (
    select
        store_name,
        substr(create_time, 1, 10) as create_time,
        problem_type,
        material_code,
        material_name,
        expire_material_amount
    from argo_2.src_feishu_store_material_manage_df
    where ds = max_pt('argo_2.src_feishu_store_material_manage_df')
      and problem_type = '过期'
),

take_date as (
    select
        store_name,
        substr(take_date, 1, 10) as take_date
    from argo_2.src_feishu_argo_mid_store_df
    where ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
      and take_date is not null
),

result1 as (
    select
        a.store_name,
        a.create_time,
        b.take_date,
        a.problem_type,
        a.material_code,
        a.material_name,
        a.expire_material_amount
    from table1 a
    left join take_date b
        on a.store_name = b.store_name
    where b.take_date is not null
      and a.create_time >= b.take_date
      and a.create_time >= (select start_date from date_range)
      and a.create_time <= (select end_date from date_range)
),

money as (
    select
        sum(expire_material_amount) as all_amount
    from result1
),

store_days as (
    select /*+ mapjoin(d) */
        t.store_name,
        t.take_date,
        case
            when t.take_date < d.start_date then datediff(d.end_date, d.start_date) + 1
            when t.take_date between d.start_date and d.end_date
                then datediff(d.end_date, t.take_date) + 1
            else 0
        end as valid_days
    from take_date t
    join date_range d
        on t.store_name = t.store_name
),

final as (
    select 
        (select all_amount from money) as money,
        (select count(distinct store_name) from store_days) as total_store_cnt,
        (select sum(valid_days) from store_days) as total_days
)

insert overwrite table argo_2.ads_argo_expired_amount_df partition(ds='${bizdate}')
select
    money,
    total_store_cnt,
    total_days,
    money / nullif(total_days, 0) as avg_money
from final;



--  CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_expired_amount_df(
-- 	money DOUBLE COMMENT '总金额',
--     total_store_cnt BIGINT COMMENT '门店总数',
--     total_days BIGINT COMMENT '总天数',
-- 	avg_money DOUBLE COMMENT '天均过期金额'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='指标计算中台门店表_过期金额');


