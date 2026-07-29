--odps sql 
--********************************************************************--
--创建时间:2026-06-05 13:58:12
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


select
  adb_time,
  data_time,
  stand_store_id,
  store_name,
  prov_name,
  city_name2,
  buss_status_descr,
  store_owner,
  dish_name,
  dish_code,
  dish_type_name1,
  dish_type_name2,
  create_time,
  cancle_time,
  employ_id,
  employ_name,
  store_code

from uds.ads_itm_sell_out_increase_di
where ds >= 20260529
     and store_name = '北京四十五店' --in ('北京二十二店','北京一百店','北京新八十六店','北京新四十三店')
      and dish_type_name1 = '鲜切牛肉'
      and  replace(substr(create_time, 1, 10), '-', '') >= 20260529 
      AND  store_name  in (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是'
and city = '北京')

GROUP BY   adb_time,
  data_time,
  stand_store_id,
  store_name,
  prov_name,
  city_name2,
  buss_status_descr,
  store_owner,
  dish_name,
  dish_code,
  dish_type_name1,
  dish_type_name2,
  create_time,
  cancle_time,
  employ_id,
  employ_name,
  store_code

;






with hour_dim as (
    select '00' as create_hh union all
    select '01' union all
    select '02' union all
    select '03' union all
    select '04' union all
    select '05' union all
    select '06' union all
    select '07' union all
    select '08' union all
    select '09' union all
    select '10' union all
    select '11' union all
    select '12' union all
    select '13' union all
    select '14' union all
    select '15' union all
    select '16' union all
    select '17' union all
    select '18' union all
    select '19' union all
    select '20' union all
    select '21' union all
    select '22' union all
    select '23'
),

base_data as (
    select
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
    from uds.ads_itm_sell_out_increase_di
    where ds >= 20260529
      and dish_type_name1 = '鲜切牛肉'
      and replace(substr(create_time, 1, 10), '-', '') >= 20260529
      and store_name in ('北京二十二店','北京一百店','北京新四十三店')
    group by
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
),

hh_cnt as (
    select
        lpad(substr(create_time, 12, 2), 2, '0') as create_hh,
        count(1) as cnt
    from base_data
    group by
        lpad(substr(create_time, 12, 2), 2, '0')
),

hh_full as (
    select
        h.create_hh,
        coalesce(c.cnt, 0) as cnt
    from hour_dim h
    left join hh_cnt c
        on h.create_hh = c.create_hh
),

hh_calc as (
    select
        create_hh,
        cnt,
        sum(cnt) over (
            order by create_hh
            rows between unbounded preceding and current row
        ) as cum_cnt,
        sum(cnt) over () as total_cnt
    from hh_full
)

select
    create_hh,
    cnt as data_cnt,
    cum_cnt,
    round(cum_cnt / total_cnt, 2) as cum_ratio_pct
from hh_calc
order by create_hh;









    select
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
    from uds.ads_itm_sell_out_increase_di
    where ds >= 20260529
      and dish_type_name1 = '鲜切牛肉'
      and replace(substr(create_time, 1, 10), '-', '') >= 20260529
      and store_name in  ('北京二十二店','北京一百店','北京新八十六店','北京新四十三店')
    group by
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
        ;



            and store_name  in (
        select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是'
    )
    and store_name not in  ('北京二十二店','北京一百店','北京新八十六店','北京新四十三店')

;


with base_data as (
    select
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
    from uds.ads_itm_sell_out_increase_di
    where ds >= 20260529
      and dish_type_name1 = '鲜切牛肉'
      and replace(substr(create_time, 1, 10), '-', '') >= 20260529
    group by
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
),

mid_store as (
    select store_name
    from argo_2.src_feishu_argo_mid_store_df
    where ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
      and flag = '是'
      and city = '北京'
),

tagged_data as (
    select
        case
            when b.store_name in ('北京二十二店','北京一百店','北京新八十六店','北京新四十三店')
                then '中台四家试点门店'
            when m.store_name is not null
             and b.store_name not in ('北京二十二店','北京一百店','北京新八十六店','北京新四十三店')
                then '中台非试点门店'
            else null
        end as store_scope,
        b.*
    from base_data b
    left join mid_store m
        on b.store_name = m.store_name
    where b.store_name in ('北京二十二店','北京一百店','北京新八十六店','北京新四十三店')
       or m.store_name is not null
)

select
    store_scope,
    count(1) as total_cnt,

    sum(
        case
            when substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
             and substr(create_time, 12, 8) >= '08:00:00'
             and substr(create_time, 12, 8) <  '14:00:00'
             and substr(cancle_time, 12, 8) >= '08:00:00'
             and substr(cancle_time, 12, 8) <  '14:00:00'
            then 1 else 0
        end
    ) as cnt_08_14,

    sum(
        case
            when substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
             and substr(create_time, 12, 8) >= '17:00:00'
             and substr(create_time, 12, 8) <  '23:00:00'
             and substr(cancle_time, 12, 8) >= '17:00:00'
             and substr(cancle_time, 12, 8) <  '23:00:00'
            then 1 else 0
        end
    ) as cnt_17_23

from tagged_data
where store_scope is not null
group by store_scope
order by store_scope;






with base_data as (
    select
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
    from uds.ads_itm_sell_out_increase_di
    where ds >= 20260529
      and dish_type_name1 = '鲜切牛肉'
      and replace(substr(create_time, 1, 10), '-', '') >= 20260529
      and store_name in ('北京二十二店','北京一百店','北京新四十三店')
    group by
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
)
-- where (substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
--              and substr(create_time, 12, 8) >= '08:00:00'
--              and substr(create_time, 12, 8) <  '14:00:00'
--              and substr(cancle_time, 12, 8) >= '08:00:00'
--              and substr(cancle_time, 12, 8) <  '14:00:00')
--              OR 
--              (substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
--              and substr(create_time, 12, 8) >= '17:00:00'
--              and substr(create_time, 12, 8) <  '23:00:00'
--              and substr(cancle_time, 12, 8) >= '17:00:00'
--              and substr(cancle_time, 12, 8) <  '23:00:00')
--              ;


,

mid_store as (
    select store_name
    from argo_2.src_feishu_argo_mid_store_df
    where ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
      and flag = '是'
      and city = '北京'
      and store_name <> '北京新八十六店'
),

tagged_data as (
    select
        case
            when b.store_name in ('北京二十二店','北京一百店','北京新四十三店')
                then '中台四家试点门店'
            when m.store_name is not null
             and b.store_name not in ('北京二十二店','北京一百店','北京新四十三店')
                then '中台非试点门店'
            else null
        end as store_scope,
        b.*
    from base_data b
    left join mid_store m
        on b.store_name = m.store_name
    where b.store_name in ('北京二十二店','北京一百店','北京新四十三店')
       or m.store_name is not null
)

select
    store_scope,
    count(1) as total_cnt,

    sum(
        case
            when substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
             and substr(create_time, 12, 8) >= '08:00:00'
             and substr(create_time, 12, 8) <  '14:00:00'
             and substr(cancle_time, 12, 8) >= '08:00:00'
             and substr(cancle_time, 12, 8) <  '14:00:00'
            then 1 else 0
        end
    ) as cnt_08_14,

    sum(
        case
            when substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
             and substr(create_time, 12, 8) >= '17:00:00'
             and substr(create_time, 12, 8) <  '23:00:00'
             and substr(cancle_time, 12, 8) >= '17:00:00'
             and substr(cancle_time, 12, 8) <  '23:00:00'
            then 1 else 0
        end
    ) as cnt_17_23

from tagged_data
where store_scope is not null
group by store_scope
order by store_scope;









with hour_dim as (
    select '00' as create_hh union all
    select '01' union all
    select '02' union all
    select '03' union all
    select '04' union all
    select '05' union all
    select '06' union all
    select '07' union all
    select '08' union all
    select '09' union all
    select '10' union all
    select '11' union all
    select '12' union all
    select '13' union all
    select '14' union all
    select '15' union all
    select '16' union all
    select '17' union all
    select '18' union all
    select '19' union all
    select '20' union all
    select '21' union all
    select '22' union all
    select '23'
),

base_data as (
    select
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
    from uds.ads_itm_sell_out_increase_di
    where ds >= 20260513
      and dish_type_name1 = '鲜切牛肉'
      and replace(substr(create_time, 1, 10), '-', '') >= 20260513
      and store_name in ('北京二十二店','北京一百店','北京新四十三店')
    group by
        adb_time,
        data_time,
        stand_store_id,
        store_name,
        prov_name,
        city_name2,
        buss_status_descr,
        store_owner,
        dish_name,
        dish_code,
        dish_type_name1,
        dish_type_name2,
        create_time,
        cancle_time,
        employ_id,
        employ_name,
        store_code
),

clean_data as (
    select *
    from base_data
    where case
        when substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
         and substr(create_time, 12, 8) >= '08:00:00'
         and substr(create_time, 12, 8) <  '14:00:00'
         and substr(cancle_time, 12, 8) >= '08:00:00'
         and substr(cancle_time, 12, 8) <  '14:00:00'
        then 1

        when substr(create_time, 1, 10) = substr(cancle_time, 1, 10)
         and substr(create_time, 12, 8) >= '17:00:00'
         and substr(create_time, 12, 8) <  '23:00:00'
         and substr(cancle_time, 12, 8) >= '17:00:00'
         and substr(cancle_time, 12, 8) <  '23:00:00'
        then 1

        else 0
    end = 0
)

,

hh_cnt as (
    select
        lpad(substr(create_time, 12, 2), 2, '0') as create_hh,
        count(1) as cnt
    from clean_data
    group by
        lpad(substr(create_time, 12, 2), 2, '0')
),

hh_full as (
    select
        h.create_hh,
        coalesce(c.cnt, 0) as cnt
    from hour_dim h
    left join hh_cnt c
        on h.create_hh = c.create_hh
),

hh_calc as (
    select
        create_hh,
        cnt,
        sum(cnt) over (
            order by create_hh
            rows between unbounded preceding and current row
        ) as cum_cnt,
        sum(cnt) over () as total_cnt
    from hh_full
)

select
    create_hh,
    cnt as data_cnt,
    cum_cnt,
    round(cum_cnt * 1.0 / total_cnt, 2) as cum_ratio_pct
from hh_calc
order by create_hh;








