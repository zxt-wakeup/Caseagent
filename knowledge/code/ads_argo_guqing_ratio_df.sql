--odps sql 
--********************************************************************--
--创建时间:2026-03-31 10:50:51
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
),

mid_store as (
    select store_name
    from argo_2.src_feishu_argo_mid_store_df
    where ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
      and flag = '是'
),

no_mid_gq as (
    select sum(cnt) as 非中台门店沽清
    from (
        select store_name, count(1) as cnt
        from (
            select store_name, dish_code, adb_time
            from uds.ads_itm_sell_out_increase_di
            where ds >= (select start_ds from date_range)
              and ds <= (select end_ds from date_range)
              and adb_time >= (select start_ds from date_range)
              and adb_time <= (select end_ds from date_range)
              and store_name not in (select store_name from mid_store)
            group by store_name, dish_code, adb_time
        )
        group by store_name
    )
),

tb as (
    select store_code, store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
      and store_name not in (select store_name from mid_store)
),

st as (
    select
        a.ds,
        a.store_name,
        a.dish_code,
        max(a.dish_name) as dish_name,
        max(a.dish_type_parent_name) as dish_type_parent_name,
        max(a.dish_type_children_name) as dish_type_children_name
    from cmdm.dim_itm_dish a
    join tb b
        on a.store_code = b.store_code
    where a.ds >= (select start_ds from date_range)
      and a.ds <= (select end_ds from date_range)
      and a.is_sale = 'Y'
      and a.is_delete = 'N'
    group by a.ds, a.store_name, a.dish_code
),

no_mid_sale as (
    select sum(dish_cnt) as 非中台门店售卖
    from (
        select
            ds,
            store_name,
            count(distinct dish_code) as dish_cnt
        from st
        group by ds, store_name
    )
),

no_mid_gq_ratio as (
    select
        (select 非中台门店沽清 from no_mid_gq) as 非中台门店沽清,
        (select 非中台门店售卖 from no_mid_sale) as 非中台门店售卖,
        case
            when (select 非中台门店售卖 from no_mid_sale) = 0 then 0
            else (select 非中台门店沽清 from no_mid_gq) * 1.0
               / (select 非中台门店售卖 from no_mid_sale)
        end as 非中台门店沽清率
),

mid_gq as (
    select sum(cnt) as 中台门店沽清
    from (
        select store_name, count(1) as cnt
        from (
            select store_name, dish_code, adb_time
            from uds.ads_itm_sell_out_increase_di
            where ds >= (select start_ds from date_range)
              and ds <= (select end_ds from date_range)
              and adb_time >= (select start_ds from date_range)
              and adb_time <= (select end_ds from date_range)
              and store_name in (select store_name from mid_store)
            group by store_name, dish_code, adb_time
        )
        group by store_name
    )
),

tb1 as (
    select store_code, store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
      and store_name in (select store_name from mid_store)
),

st1 as (
    select
        a.ds,
        a.store_name,
        a.dish_code,
        max(a.dish_name) as dish_name,
        max(a.dish_type_parent_name) as dish_type_parent_name,
        max(a.dish_type_children_name) as dish_type_children_name
    from cmdm.dim_itm_dish a
    join tb1 b
        on a.store_code = b.store_code
    where a.ds >= (select start_ds from date_range)
      and a.ds <= (select end_ds from date_range)
      and a.is_sale = 'Y'
      and a.is_delete = 'N'
    group by a.ds, a.store_name, a.dish_code
),

mid_sale as (
    select sum(dish_cnt) as 中台门店售卖
    from (
        select
            ds,
            store_name,
            count(distinct dish_code) as dish_cnt
        from st1
        group by ds, store_name
    )
),

mid_gq_ratio as (
    select
        (select 中台门店沽清 from mid_gq) as 中台门店沽清,
        (select 中台门店售卖 from mid_sale) as 中台门店售卖,
        case
            when (select 中台门店售卖 from mid_sale) = 0 then 0
            else (select 中台门店沽清 from mid_gq) * 1.0
               / (select 中台门店售卖 from mid_sale)
        end as 中台门店沽清率
)

insert overwrite table argo_2.ads_argo_guqing_ratio_df partition(ds='${bizdate}')
select
    (select 非中台门店沽清 from no_mid_gq_ratio) as 非中台门店沽清,
    (select 非中台门店售卖 from no_mid_gq_ratio) as 非中台门店售卖,
    (select 非中台门店沽清率 from no_mid_gq_ratio) as 非中台门店沽清率,
    (select 中台门店沽清 from mid_gq_ratio) as 中台门店沽清,
    (select 中台门店售卖 from mid_gq_ratio) as 中台门店售卖,
    (select 中台门店沽清率 from mid_gq_ratio) as 中台门店沽清率;

-- ;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_guqing_ratio_df(
-- 	no_mid_gq_num double COMMENT '非中台门店沽清',
-- 	 no_mid_sale_num double COMMENT '非中台门店售卖',
-- 	 no_mid_gq_ratio double COMMENT '非中台门店沽清率',
-- 	 mid_gq_num double COMMENT '中台门店沽清',
-- 	 mid_sale_num double COMMENT '中台门店售卖',
-- 	 mid_gq_ratio double COMMENT '中台门店沽清率'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='指标计算中台门店表_沽清率');


