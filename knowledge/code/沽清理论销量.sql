--odps sql 
--********************************************************************--
--创建时间:2025-09-10 14:35:51
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


set odps.sql.hive.compatible=true;
with guqing as
(select adb_time,store_code,store_name,dish_code,dish_name,create_time,cancle_time
,(unix_timestamp(cancle_time) - unix_timestamp(create_time)) as all_day_guqing_time
from uds.ads_itm_sell_out_increase_di
where ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
AND (unix_timestamp(cancle_time) - unix_timestamp(create_time)) > 1200
GROUP BY adb_time,store_code,store_name,dish_code,dish_name,create_time,cancle_time
,(unix_timestamp(cancle_time) - unix_timestamp(create_time))
)

,daily_guqing AS (
    SELECT DISTINCT
        adb_time,
        store_code,
        dish_code
    FROM guqing
)
, everyday_guqing as (
SELECT 
    dg.store_code,
    info.store_name,
    dg.dish_code,
    info.dish_name,
    COUNT(*) as days_count
FROM daily_guqing dg
JOIN (
    SELECT DISTINCT store_code, store_name, dish_code, dish_name
    FROM guqing
) info ON dg.store_code = info.store_code AND dg.dish_code = info.dish_code
GROUP BY 
    dg.store_code,
    info.store_name,
    dg.dish_code,
    info.dish_name
HAVING COUNT(*) >= 8
ORDER BY days_count DESC
)
,--实际桌数数据
real_table as (
    select store_code,sum(real_qty) as real_qty,ds from alg_prd.ads_forecast_table_evaluation_di
where ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and ds<='${bizdate}'
and model = 'final'
GROUP BY store_code,ds,data_time
)
----桌数详细开台时间
,table_details as (
    select store_code,open_time,busi_table_cou
    from edw_prd.dwd_trd_pos_bill_di
    where --ds = MAX_PT('edw_prd.dwd_trd_pos_bill_di')
    ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
    and ds<='${bizdate}'
    and pay_status = 2
    GROUP BY store_code,open_time,busi_table_cou
)
,sale_num as ( --店菜品的近15天销售明细数据
select a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','') as sale_date
from udi.ods_pos_rep_dish_sale_shop_df a
JOIN cmdm.dim_pub_store_basic AS st 
  ON a.shop_id = st.pos_store_id
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 left join (
     select * --dish_id,dish_unicode
     from cmdm.dim_itm_dish
     where ds=max_pt('cmdm.dim_itm_dish')
     ) b
     on a.dish_id = b.dish_id
     and a.standard_name =b.standard_name
where a.ds = '${bizdate}'
and REPLACE(SUBSTR(busi_date,1,10),'-','')>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
)
--过滤过去15天，有八天及以上都沽清的店菜，统计高峰沽清时段和低峰沽清时段
,table1 as (
SELECT
    adb_time,
    store_code,
    store_name,
    dish_code,
    dish_name,
    create_time,
    cancle_time,
    -- 计算高峰时长（秒）
    (
        -- 计算第一个高峰时段(11:00-14:00)的交集
        GREATEST(0, 
            LEAST(UNIX_TIMESTAMP(cancle_time), UNIX_TIMESTAMP(DATE(create_time)) + 14*3600) - 
            GREATEST(UNIX_TIMESTAMP(create_time), UNIX_TIMESTAMP(DATE(create_time)) + 11*3600)
        ) +
        -- 计算第二个高峰时段(16:00-22:00)的交集
        GREATEST(0, 
            LEAST(UNIX_TIMESTAMP(cancle_time), UNIX_TIMESTAMP(DATE(create_time)) + 22*3600) - 
            GREATEST(UNIX_TIMESTAMP(create_time), UNIX_TIMESTAMP(DATE(create_time)) + 16*3600)
        )
    ) AS peak_seconds,
    -- 计算总时长减去高峰时长得到低峰时长
    (UNIX_TIMESTAMP(cancle_time) - UNIX_TIMESTAMP(create_time)) - 
    (
        GREATEST(0, 
            LEAST(UNIX_TIMESTAMP(cancle_time), UNIX_TIMESTAMP(DATE(create_time)) + 14*3600) - 
            GREATEST(UNIX_TIMESTAMP(create_time), UNIX_TIMESTAMP(DATE(create_time)) + 11*3600)
        ) +
        GREATEST(0, 
            LEAST(UNIX_TIMESTAMP(cancle_time), UNIX_TIMESTAMP(DATE(create_time)) + 22*3600) - 
            GREATEST(UNIX_TIMESTAMP(create_time), UNIX_TIMESTAMP(DATE(create_time)) + 16*3600)
        )
    ) AS off_peak_seconds
FROM guqing g
WHERE NOT EXISTS (
    SELECT 1
    FROM everyday_guqing e 
    WHERE g.store_code = e.store_code
    AND g.dish_code = e.dish_code
)
AND g.store_code IS NOT NULL
)

,
table2 as (
    select adb_time,t1.store_code,store_name,dish_code,dish_name,create_time,cancle_time,peak_seconds,off_peak_seconds,sum(busi_table_cou) as guqing_table
    from table1 t1 
    left join table_details td 
    where t1.store_code = td.store_code 
    and t1.create_time <= td.open_time 
    and t1.cancle_time >= td.open_time
    GROUP BY adb_time, t1.store_code,store_name,dish_code,dish_name,create_time,cancle_time,peak_seconds,off_peak_seconds
) 
,table3 as (
    select adb_time,store_code,store_name,dish_code,dish_name,sum(peak_seconds) as peak_seconds,
    sum(off_peak_seconds) as off_peak_seconds,sum(guqing_table) as guqing_table
    from table2
    group by adb_time,store_code,store_name,dish_code,dish_name
)
,table4 as (
select adb_time,t3.store_code,store_name,dish_code,
    dish_name,peak_seconds,off_peak_seconds,peak_seconds+off_peak_seconds as total_guqing,
    guqing_table,rt.real_qty as real_table from table3 t3 left join real_table rt 
on t3.store_code = rt.store_code 
and t3.adb_time = rt.ds)
-- 筛选沽清时间：总时长大于2h或高峰期大于1h --关联菜品实际销量数据
,table5 as (
select adb_time,t4.store_code,store_name,t4.dish_code,sn.dish_unicode,t4.dish_name,
peak_seconds,off_peak_seconds,total_guqing,guqing_table,real_table,sale_quantity,standard_name
from table4 t4 
left join sale_num sn
on t4.store_code = sn.store_code
and t4.dish_code = sn.dish_code
and t4.adb_time = sn.sale_date
where total_guqing > 2700
or peak_seconds > 3600
GROUP BY adb_time,t4.store_code,store_name,t4.dish_code,sn.dish_unicode,t4.dish_name,
peak_seconds,off_peak_seconds,total_guqing,guqing_table,real_table,sale_quantity,standard_name
)
--销量数据还原（有效沽清的销售数据还原）
,table6 as (
select adb_time,store_code,store_name,dish_code,dish_unicode,dish_name
,guqing_table,real_table,sale_quantity,standard_name,ceil((sale_quantity/(real_table-guqing_table))*real_table) as real_sales  from table5
where dish_unicode is not null)
--有沽清的销售数据还原后，关联没有沽清的日期的销售数据，生成最近15天全量的销售数据
,table7 as (
select adb_time,store_code,store_name,dish_code,dish_unicode,dish_name
,real_table,standard_name,real_sales from table6
union all 
select sale_date,store_code,shop_name,dish_code,dish_unicode,dish_name
,shop_table_num,standard_name,sale_quantity
from sale_num s
where not EXISTS (select 1 from table6 t6
where t6.store_code = s.store_code
and t6.dish_code = s.dish_code
and t6.adb_time = s.sale_date
)
)
select *
;




