--odps sql 
--********************************************************************--
--create time:2025-10-23 11:25:58
--********************************************************************--

WITH 
material as(
    select pos_store_id,store_name as shop_name,material_code,material_name,store_code,customer_code
    from argo_2.dwd_jxc_store_material_base_df
    where ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
    GROUP BY pos_store_id,store_name,material_code,material_name,store_code,customer_code
)

,average_daily_num as (
    SELECT a.shop_id,
    a.shop_name,
    a.material_code,
    a.set_low_goods_arrived,
    a.one_low_goods_arrived,
    a.set_tall_goods_arrived,
    a.one_tall_goods_arrived,
    b.store_code 
    from argo_2.dws_chain_scm_material_wlj_dwl_df a
    left join material b
    on a.shop_id=b.pos_store_id
    and a.material_code=b.material_code
where ds=MAX_PT('argo_2.dws_chain_scm_material_wlj_dwl_df')
)
,date_type as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as date_key
        ,date_attribute as day_type
    from argo_2.ads_alg_ieos_marketing_calendar_df
    where ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
)

INSERT OVERWRITE TABLE argo_2.ads_frozen_reference_order_df PARTITION (hs = '${todayhh}')  
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),0,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = ${today} 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-2,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-2,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-3,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-3,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-4,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-4,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-5,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-5,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-6,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-6,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-7,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-7,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-9,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-9,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-10,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-10,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-11,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-11,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-12,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-12,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-13,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-13,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-14,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-14,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-16,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-16,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-17,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-17,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-18,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-18,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-19,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-19,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-20,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-20,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),2,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),2,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),3,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),3,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),4,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),4,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),5,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),5,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),6,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),6,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),7,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),7,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),8,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),8,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),9,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),9,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL

select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),10,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),10,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),11,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),11,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),12,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),12,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code
UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),13,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),13,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),14,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),14,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),15,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),15,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code

UNION ALL
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),16,'dd'),'yyyymmdd') as date1
        ,case 
            when (
                select day_type from date_type 
            where date_key = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),16,'dd'),'yyyymmdd') 
            )=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_one_refer_order              
from material a
left join average_daily_num b
on a.store_code=b.store_code
and a.material_code=b.material_code
;

