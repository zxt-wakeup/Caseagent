--odps sql 
--********************************************************************--
--创建时间:2026-03-31 14:18:00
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
)

,

no_mid_turn as (
    select /*+ mapjoin(d) */
        store_name,
        shop_id,
        a.material_code,
        parent_category_name,
        inventory,
        reduce_sale_out
    from argo_2.dwd_algo_seal_stock_all_index_df a
    join date_range d
        on a.ds >= d.start_ds
       and a.ds <= d.end_ds
    where reduce_sale_out <> 0
      and is_recommend = 1
      and store_name not in (
          select store_name
          from argo_2.src_feishu_argo_mid_store_df
          where ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
            and flag = '是'
      )
      and not exists (
          select 1
          from argo_2.src_scm_material_configuration_item_df as xlt
          where xlt.ds = max_pt('argo_2.src_scm_material_configuration_item_df')
            and a.material_code = xlt.material_code
            and xlt.dr = 'N'
            and xlt.config_type = 'LABEL'
            and xlt.config_value = 'WASTAGE'
      )
)
,

mid_turn as (
    select /*+ mapjoin(d) */
        store_name,
        shop_id,
        a.material_code,
        parent_category_name,
        inventory,
        reduce_sale_out
    from argo_2.dwd_algo_seal_stock_all_index_df a
    join date_range d
        on a.ds >= d.start_ds
       and a.ds <= d.end_ds
    where reduce_sale_out <> 0
      and is_recommend = 1
      and store_name <> '深圳三十七店'
      and material_code <> '4064474'
      and store_name in (
          select store_name
          from argo_2.src_feishu_argo_mid_store_df
          where ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
            and flag = '是'
      )
      and not exists (
          select 1
          from argo_2.src_scm_material_configuration_item_df as xlt
          where xlt.ds = max_pt('argo_2.src_scm_material_configuration_item_df')
            and a.material_code = xlt.material_code
            and xlt.dr = 'N'
            and xlt.config_type = 'LABEL'
            and xlt.config_value = 'WASTAGE'
      )
)

insert overwrite table argo_2.ads_argo_turnove_days_df partition(ds='${bizdate}')
select
    (
        select sum(inventory) / nullif(sum(reduce_sale_out), 0)
        from no_mid_turn
    ) as 非中台门店周转天数,

    (
        select sum(inventory) / nullif(sum(reduce_sale_out), 0)
        from mid_turn
    ) as 中台门店周转天数;



--     CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_turnove_days_df(
-- 	no_mid_turn_days DOUBLE COMMENT '非中台门店沽清',
-- 	 mid_turn_days DOUBLE COMMENT '非中台门店售卖'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='指标计算中台门店表_周转天数');

