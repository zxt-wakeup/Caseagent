
--@exclude_input=alg_prd.dws_chain_scm_material_wlj_dwl_df
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2025-04-02 16:29:55
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH store AS 
(
    SELECT  pos_store_id
            ,store_code
            ,sap_store_id
            ,store_name
            ,code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,material AS 
(
    SELECT   a.pos_store_id
            ,a.shop_name
            ,a.material_code
            ,a.material_name
            ,b.store_code
            ,b.code as customer_code
    FROM    alg_prd.ads_openstore_material_df A
    left JOIN store b
    ON      a.pos_store_id = b.pos_store_id
    WHERE   ds = MAX_PT('alg_prd.ads_openstore_material_df') 
    GROUP BY a.pos_store_id,a.shop_name,a.material_code,a.material_name,b.store_code,b.code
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
    from alg_prd.dws_chain_scm_material_wlj_dwl_df a
    left join material b
    on a.shop_id=b.pos_store_id
    and a.material_code=b.material_code
where ds=MAX_PT('alg_prd.dws_chain_scm_material_wlj_dwl_df')
)
-- date_type1 as (
--     SELECT a.date_key,
--             a.month_of_year AS month,
--             a.day_of_week AS weekday,
--             CASE
--             WHEN a.is_holiday = 1 THEN
--             8
--             WHEN a.holiday_tag = '节前一天' OR
--                 a.other_holiday_tag = '节前一天' THEN
--             5
--             WHEN a.is_weekend = 1 AND a.is_working_day = 1 THEN
--             0
--             WHEN a.is_weekend = 1 AND a.is_working_day = 0 THEN
--             a.day_of_week
--             WHEN a.is_weekend = 0 AND a.day_of_week = 5 THEN
--             a.day_of_week
--             ELSE
--             0
--             END AS day_type,
--             a.is_weekend,
--             a.is_holiday,
--             a.is_working_day,
--             a.holiday_tag
--     FROM alg_prd.dim_date a
--     )
,date_type as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as date_key
        ,date_attribute as day_type
    from alg_prd.ads_alg_ieos_marketing_calendar_df
    where ds=MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
)

INSERT OVERWRITE TABLE alg_prd.ads_material_cankao_order_df PARTITION (hs = '${todayhh}')  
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


