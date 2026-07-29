with dc_ftl as (
    select 
    store_name,sum(pre_store_num)/avg(real_tabs_num) as dc_ftl
    from alg_prd.dwd_put_in_foundation_di 
    where 
     ds >= '20241102'
    and ds<='20241108'
    and store_name in ('南京十七店','南京二十六店')
    GROUP BY store_name
)
select * from dc_ftl;

with dc_ftl as (
    select 
    store_name,sum(pre_store_num)/avg(real_tabs_num) as dc_ftl
    from alg_prd.dwd_put_in_foundation_di 
    where 
     ds >= '20241109'
    and ds<='20241115'
    and store_name in ('南京十七店','南京二十六店')
    GROUP BY store_name
)
select * from dc_ftl;

with dc_ftl as (
    select 
    store_name,sum(pre_store_num)/avg(real_tabs_num) as dc_ftl
    from alg_prd.dwd_put_in_foundation_di 
    where 
    time in (11,12,13,18,19,20)
    and         ds >= '20241102'
    and ds<='20241108'
    and store_name in ('南京十七店','南京二十六店')
    GROUP BY store_name
)
select * from dc_ftl;

with dc_ftl as (
    select 
    store_name,sum(pre_store_num)/avg(real_tabs_num) as dc_ftl
    from alg_prd.dwd_put_in_foundation_di 
    where 
    time in (11,12,13,18,19,20)
    and          ds >= '20241109'
    and ds<='20241115'
    and store_name in ('南京十七店','南京二十六店')
    GROUP BY store_name
)
select * from dc_ftl;


with dc_ftl as (
    select 
    store_name,sum(pre_store_num)/avg(real_tabs_num) as dc_ftl
    from alg_prd.dwd_put_in_foundation_di 
    where 
    time not in (11,12,13,18,19,20)
    and          ds >= '20241102'
    and ds<='20241108'
    and store_name in ('南京十七店','南京二十六店')
    GROUP BY store_name
)
select * from dc_ftl;

with dc_ftl as (
    select 
    store_name,sum(pre_store_num)/avg(real_tabs_num) as dc_ftl
    from alg_prd.dwd_put_in_foundation_di 
    where 
    time not in (11,12,13,18,19,20)
    and         ds >= '20241109'
    and ds<='20241115'
    and store_name in ('南京十七店','南京二十六店')
    GROUP BY store_name
)
select * from dc_ftl;