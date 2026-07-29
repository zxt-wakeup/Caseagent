--odps sql 
--********************************************************************--
--创建时间:2026-03-31 14:32:22
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（中台指标-退货率计算）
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
        case
            -- 周一：取上周一
            when diff_days - floor(diff_days / 7) * 7 = 0
                then to_char(dateadd(today_dt, -7, 'dd'), 'yyyymmdd')

            -- 非周一：取本周一
            else to_char(
                dateadd(
                    today_dt,
                    0 - cast(diff_days - floor(diff_days / 7) * 7 as bigint),
                    'dd'
                ),
                'yyyymmdd'
            )
        end as start_ds,

        -- 统一取昨天作为结束日期
        to_char(dateadd(today_dt, -1, 'dd'), 'yyyymmdd') as end_ds
    from params
),

mid_store as (
    select store_name
    from argo_2.src_feishu_argo_mid_store_df
    where ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
      and flag = '是'
    group by store_name
),

change_base as (
    select /*+ mapjoin(d) */
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.change_type,
        to_date(substr(a.change_time, 1, 10), 'yyyy-mm-dd') as change_date
    from udi.ods_chain_scm_material_change_record_df a
    join date_range d
        on replace(substr(a.change_time, 1, 10), '-', '') >= d.start_ds
       and replace(substr(a.change_time, 1, 10), '-', '') <= d.end_ds
    where a.ds = max_pt('udi.ods_chain_scm_material_change_record_df')
      and a.change_type in ('ADD_ORDER_GOODS', 'REDUCE_GOODS_REFUND')
),

count_result as (
    select
        sum(case when m.store_name is not null and c.change_type = 'ADD_ORDER_GOODS' then 1 else 0 end) as mid_order,
        sum(case when m.store_name is null and c.change_type = 'ADD_ORDER_GOODS' then 1 else 0 end) as no_mid_order,
        sum(case when m.store_name is not null and c.change_type = 'REDUCE_GOODS_REFUND' then 1 else 0 end) as mid_return,
        sum(case when m.store_name is null and c.change_type = 'REDUCE_GOODS_REFUND' then 1 else 0 end) as no_mid_return
    from change_base c
    left join mid_store m
        on c.shop_name = m.store_name
)

insert overwrite table argo_2.ads_argo_return_ratio_df partition(ds='${bizdate}')
select
    mid_return / nullif(mid_order, 0) as 中台门店退货率,
    no_mid_return / nullif(no_mid_order, 0) as 非中台门店退货率
from count_result;



-- select * from argo_2_dev.ads_argo_return_ratio_df
-- where ds = MAX_PT('argo_2.ads_argo_return_ratio_df')