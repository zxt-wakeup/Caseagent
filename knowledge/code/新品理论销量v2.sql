--odps sql 
--********************************************************************--
--创建时间:2025-08-11 16:56:17
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.type.system.odps2 = true;
--读取最近15天，每天早上八点门店菜品上架数据，筛选门店上架、审核通过的数据
with new_dish_time as (
    select dish_updown_type,
        updown_time, 
    store_code,store_name,
    dish_code,dish_name,
    material_code,ds
    from alg_prd.ads_open_dish_off_di
where ds >TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and ds < '${todayhh}'

AND dish_updown_type='门店上架'
and replace(substr(ds,9,10),'','')='08'
--and process_type = '审核通过'
and parent_category_name <> '酒水'
and REPLACE(SUBSTR(updown_time,1,10),'-','') < '${today}'
)
, new_dish as -- 按时间倒序编号，取最新的门店上架记录
(SELECT 
    dish_updown_type,
    updown_time,
    store_code,
    store_name,
    dish_code,
    dish_name,
    material_code,
    ds
FROM (
    SELECT 
        *,
        ROW_NUMBER() OVER (
            PARTITION BY store_code, dish_code 
            ORDER BY updown_time DESC
        ) AS rn  -- 按时间倒序编号，取最新记录
    FROM 
        new_dish_time
) ranked
WHERE 
    rn = 1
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

,--实际桌数数据
real_table as (
    select store_code,sum(real_qty) as real_qty,ds from alg_prd.ads_forecast_table_evaluation_di
where ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and ds<='${bizdate}'
and model = 'final'
GROUP BY store_code,ds

)
----营销日历
,peak_dates as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date
        ,date_attribute 
    from alg_prd.ads_alg_ieos_marketing_calendar_df
    where ds='${today}'
)
--沽清数据,取每天在8点到22点沽清，且取消时间-创建时间大于1小时的沽清
,guqing as
(select *
--adb_time,id,store_name,dish_code,create_time,cancle_time,store_code
,(unix_timestamp(cancle_time) - unix_timestamp(create_time)) as all_day_guqing_time
from uds.ads_itm_sell_out_increase_di
where ds = '${today-1}'--MAX_PT('uds.ads_itm_sell_out_increase_di')
and  HOUR(create_time) <= 22
AND  HOUR(create_time) > 8
AND (unix_timestamp(cancle_time) - unix_timestamp(create_time)) > 1800
)

----上架以来每一天的售卖和沽清，全量需要计算理论销量的新品数据
,result_old as (
        SELECT 
        dish_updown_type,
        updown_time,
        store_code,
        store_name,
        dish_code,
        dish_name,
        material_code,
        ds,
        dish_unicode,
        sale_quantity,
        real_table,
        sale_date,
        dish_id,
        standard_name,
        unit,
        date_attribute,
        create_time,
        cancle_time,
        all_day_guqing_time,
        today_8am,
        next_day_8am
    FROM (
    select a.dish_updown_type,
    a.updown_time,
    a.store_code,
    a.store_name,
    a.dish_code,
    a.dish_name,
    a.material_code,
    a.ds,
    b.dish_unicode,
    b.sale_quantity,
    --b.shop_table_num,
    e.real_qty as real_table,
    b.sale_date,
    b.dish_id,
    b.standard_name,
    b.unit,
    c.date_attribute,
    d.create_time,
    d.cancle_time,
    d.all_day_guqing_time,
    CONCAT(TO_CHAR((TO_DATE(b.sale_date, 'yyyyMMdd')), 'yyyy-MM-dd'), ' 08:00:00') AS today_8am,
    CONCAT(TO_CHAR(DATE_ADD(TO_DATE(b.sale_date, 'yyyyMMdd'), 1), 'yyyy-MM-dd'), ' 08:00:00') AS next_day_8am,
        COUNT(d.create_time) OVER (
                PARTITION BY a.store_code, b.dish_unicode, b.sale_date
            ) AS guqing_count
from new_dish a 
left join sale_num b
on a.store_code = b.store_code
and a.dish_code = b.dish_code
left join peak_dates c
on b.sale_date = c.use_date
left join guqing d
on a.store_name = d.store_name
and a.dish_code = d.dish_code
and b.sale_date = d.adb_time
left join real_table e 
on a.store_code = e.store_code 
and b.sale_date =e.ds
where b.sale_date > REPLACE(SUBSTR(a.updown_time,1,10),'-','')
--and HOUR(d.create_time) > 12
  ) t
    WHERE 
        -- 过滤掉沽清记录数超过2条的组合
        guqing_count <= 1
GROUP BY        
       dish_updown_type,
        updown_time,
        store_code,
        store_name,
        dish_code,
        dish_name,
        material_code,
        ds,
        dish_unicode,
        sale_quantity,
        real_table,
        sale_date,
        dish_id,
        standard_name,
        unit,
        date_attribute,
        create_time,
        cancle_time,
        all_day_guqing_time,
        today_8am,
        next_day_8am

)

,result as (
SELECT 
    ANY_VALUE(dish_updown_type) AS dish_updown_type,
    ANY_VALUE(updown_time) AS updown_time,
    store_code,
    ANY_VALUE(store_name) AS store_name,
    ANY_VALUE(dish_code) AS dish_code,
    ANY_VALUE(dish_name) AS dish_name,
    ANY_VALUE(material_code) AS material_code,
    ANY_VALUE(ds) AS ds,
    dish_unicode,
    ANY_VALUE(sale_quantity) AS sale_quantity,
    ANY_VALUE(real_table) AS real_table,
    sale_date,
    ANY_VALUE(dish_id) AS dish_id,
    ANY_VALUE(standard_name) AS standard_name,
    ANY_VALUE(unit) AS unit,
    ANY_VALUE(date_attribute) AS date_attribute,
    MIN(create_time) AS create_time,  -- 取最小创建时间
    MAX(cancle_time) AS cancle_time,  -- 取最大取消时间
    ANY_VALUE(all_day_guqing_time) AS all_day_guqing_time,
    ANY_VALUE(today_8am) AS today_8am,
    ANY_VALUE(next_day_8am) AS next_day_8am
FROM result_old
GROUP BY store_code, dish_unicode, sale_date
)

,result1 as (
        select a.dish_updown_type,
    a.updown_time,
    a.store_code,
    a.store_name,
    a.dish_code,
    a.dish_name,
    a.material_code,
    a.ds,
    b.dish_unicode,
    b.sale_quantity,
    --b.shop_table_num,
    e.real_qty as real_table,
    b.sale_date,
    b.dish_id,
    b.standard_name,
    b.unit,
    c.date_attribute,
    d.create_time,
    d.cancle_time,
    d.all_day_guqing_time
from new_dish a 
left join sale_num b
on a.store_code = b.store_code
and a.dish_code = b.dish_code
--and a.standard_name = b.standard_name
AND b.sale_date = REPLACE(SUBSTR(a.updown_time,1,10),'-','')
left join peak_dates c
on b.sale_date = c.use_date
left join guqing d
on a.store_name = d.store_name
and a.dish_code = d.dish_code
and b.sale_date = d.adb_time
left join real_table e 
on a.store_code = e.store_code 
and b.sale_date =e.ds
--where b.sale_date >= REPLACE(SUBSTR(a.updown_time,1,10),'-','')
) 

--筛选正常上架的店菜品-销售日期和销售数据:  当天11:00之前上架，且当日无沽清
,normal_listing as(
select *, sale_quantity AS theory_sale_num from result1
where HOUR(updown_time)  >= 8
and hour(updown_time) <= 11
and create_time is null

)

-- 计算关键时间点和时长
,time_calculations AS (
    SELECT 
        *,
        -- 将字符串转换为时间戳
        TO_TIMESTAMP(updown_time, 'yyyy-MM-dd HH:mm:ss') AS ts_updown,
        TO_TIMESTAMP(create_time, 'yyyy-MM-dd HH:mm:ss') AS ts_create,
        -- 构造高峰时段边界
        TO_TIMESTAMP(CONCAT(SUBSTR(updown_time, 1, 10), ' 11:00:00'), 'yyyy-MM-dd HH:mm:ss') AS peak1_start,
        TO_TIMESTAMP(CONCAT(SUBSTR(updown_time, 1, 10), ' 14:00:00'), 'yyyy-MM-dd HH:mm:ss') AS peak1_end,
        TO_TIMESTAMP(CONCAT(SUBSTR(updown_time, 1, 10), ' 16:00:00'), 'yyyy-MM-dd HH:mm:ss') AS peak2_start,
        TO_TIMESTAMP(CONCAT(SUBSTR(updown_time, 1, 10), ' 22:00:00'), 'yyyy-MM-dd HH:mm:ss') AS peak2_end
        -- 沽清时间若为空则用22:00作为截止点
       --ifnull(create_time, DATE_FORMAT(updown_time, '%Y-%m-%d 22:00:00')) AS effective_end_time
    FROM result1
),
-- 计算高峰时段售卖时长
peak_duration AS (
    SELECT 
        *,
        -- 计算第一段高峰时长 (11:00-14:00)
        GREATEST(0, 
            (UNIX_TIMESTAMP(LEAST(COALESCE(ts_create, peak2_end), peak1_end)) -
            UNIX_TIMESTAMP(GREATEST(ts_updown, peak1_start))
        ) / 3600.0 ) AS duration1,
        -- 计算第二段高峰时长 (16:00-22:00)
        GREATEST(0, 
            (UNIX_TIMESTAMP(LEAST(COALESCE(ts_create, peak2_end), peak2_end)) -
            UNIX_TIMESTAMP(GREATEST(ts_updown, peak2_start))
        ) / 3600.0 ) AS duration2
    FROM time_calculations
),
-- 合并总高峰时长和实际时长
final_calcs AS (
    SELECT 
        *,
        duration1 + duration2 AS total_peak_hours,
        -- 仅当沽清时计算实际时长
        CASE WHEN ts_create IS NOT NULL 
             THEN (UNIX_TIMESTAMP(ts_create) - UNIX_TIMESTAMP(ts_updown)) / 3600.0 
             ELSE NULL 
        END AS actual_hours
    FROM peak_duration
)

-- 上架当天，实际售卖小于6h或高峰售卖小于3h，这种数据在后续计算中被过滤
,delete_day as ( 
SELECT *
FROM final_calcs
WHERE 
    -- 条件1: 实际时长 < 6小时
    (actual_hours < 6)
    OR
    -- 条件2: 高峰时段时长 < 3小时
    (total_peak_hours < 3)
    OR 
    -- 条件3: 未沽清但高峰时段时长 < 3小时
    (create_time IS NULL AND total_peak_hours < 3)
)

---- 筛选数据（过滤在delete_day中的数据，即上架时间不足的首个上架日）
,first_day_data as (
    select dish_updown_type,
    updown_time,
    store_code,
    store_name,
    dish_code,
    dish_name,
    material_code,
    ds,
    dish_unicode,
    sale_quantity,
    --shop_table_num,
    real_table,
    sale_date,
    dish_id,
    standard_name,
    unit,
    date_attribute,
    create_time,
    cancle_time,
    all_day_guqing_time,
    CONCAT(TO_CHAR(DATE_ADD(TO_DATE(a.sale_date, 'yyyyMMdd'), 1), 'yyyy-MM-dd'), ' 08:00:00') AS next_day_8am
    from result1 a
where NOT EXISTS (
    SELECT 1 from delete_day b
    where a.store_code = b.store_code
    and a.dish_code = b.dish_code
    and a.sale_date = b.sale_date
)
GROUP BY  dish_updown_type,updown_time,store_code,store_name,dish_code,dish_name,
    material_code,ds,dish_unicode,sale_quantity,sale_date,dish_id,real_table,
    standard_name,unit,date_attribute,create_time,cancle_time,all_day_guqing_time 
)

-- 最近十五天，菜品销售详细时间
,dish_sale_time as (
   select store_code,dish_unicode,dish_code,dish_name,open_time,real_qty,ds
   from  alg_prd.ads_jxc_dish_sale_details_di
   where ds>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
   and REPLACE(SUBSTR(open_time,1,10),'-','') = ds
    --and store_code = '113350'
   --and dish_code = '09030516'
)
----桌数详细开台时间
,table_details as (
    select store_code,open_time,busi_table_cou
    from edw_prd.dwd_trd_pos_bill_di
    where --ds = MAX_PT('edw_prd.dwd_trd_pos_bill_di')
    ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
    and ds<='${bizdate}'
    and pay_status = 2
    -- and ds='20250525'
    GROUP BY store_code,open_time,busi_table_cou
    
    -- and ds in ('20250601','20250602')
)
,--上架首日的分段开台计数
first_day_tablesum as (
    SELECT 
    fdd.*,
    COALESCE(SUM(CASE 
        WHEN fdd.create_time IS NOT NULL 
            AND fdd.cancle_time IS NOT NULL
            AND td.open_time >= fdd.updown_time
            AND td.open_time <= fdd.create_time
        THEN busi_table_cou ELSE 0 END), 0) AS range1_count,
    
    COALESCE(SUM(CASE 
        WHEN fdd.create_time IS NOT NULL 
            AND fdd.cancle_time IS NOT NULL
            AND td.open_time >= fdd.cancle_time
            AND td.open_time <= fdd.next_day_8am
        THEN busi_table_cou ELSE 0 END), 0) AS range2_count,
    
    COALESCE(SUM(CASE 
        WHEN (fdd.create_time IS NULL OR fdd.cancle_time IS NULL)
            AND td.open_time >= fdd.updown_time
            AND td.open_time <= fdd.next_day_8am
        THEN busi_table_cou ELSE 0 END), 0) AS total_count
FROM first_day_data fdd
LEFT JOIN table_details td
    ON fdd.store_code = td.store_code
    -- 预过滤：只关联可能相关的数据
    AND td.open_time >= fdd.updown_time
    AND td.open_time <= fdd.next_day_8am
GROUP BY 
    fdd.dish_updown_type,
    fdd.updown_time,
    fdd.store_code,
    fdd.store_name,
    fdd.dish_code,
    fdd.dish_name,
    fdd.material_code,
    fdd.ds,
    fdd.dish_unicode,
    fdd.sale_quantity,
    --fdd.shop_table_num,
    fdd.real_table,
    fdd.sale_date,
    fdd.dish_id,
    fdd.standard_name,
    fdd.unit,
    fdd.date_attribute,
    fdd.create_time,
    fdd.cancle_time,
    fdd.all_day_guqing_time,
    fdd.next_day_8am
)

 -- 上架首日的销量数据还原
,first_theory_sale_num AS (
    SELECT 
        dish_updown_type,
        updown_time,
        store_code,
        store_name,
        dish_code,
        dish_name,
        material_code,
        ds,
        dish_unicode,
        sale_quantity,
        --shop_table_num,
        real_table,
        sale_date,
        dish_id,
        standard_name,
        unit,
        date_attribute,
        create_time,
        cancle_time,
        all_day_guqing_time,
        range1_count,
        range2_count,
        total_count,
        (range1_count + range2_count + total_count) as total_table,
        -- 计算理论销售量
        CASE 
            WHEN (range1_count + range2_count + total_count) > 0 
                THEN ceil(sale_quantity * real_table / (range1_count + range2_count + total_count))
            ELSE sale_quantity  -- 避免除以零
        END AS theory_sale_num
    FROM first_day_tablesum
    WHERE sale_date IS NOT NULL
)
-- 有沽清的开台计数
,guqing_first_day_tablesum as (
    SELECT 
    r.*,
    COALESCE(SUM(CASE 
        WHEN r.create_time IS NOT NULL 
            AND r.cancle_time IS NOT NULL
            AND td.open_time >= r.today_8am
            AND td.open_time <= r.create_time
        THEN busi_table_cou ELSE 0 END), 0) AS range1_count,
    
    COALESCE(SUM(CASE 
        WHEN r.create_time IS NOT NULL 
            AND r.cancle_time IS NOT NULL
            AND td.open_time >= r.cancle_time
            AND td.open_time <= r.next_day_8am
        THEN busi_table_cou ELSE 0 END), 0) AS range2_count,
    
    COALESCE(SUM(CASE 
        WHEN (r.create_time IS NULL OR r.cancle_time IS NULL)
            AND td.open_time >= r.today_8am
            AND td.open_time <= r.next_day_8am
        THEN busi_table_cou ELSE 0 END), 0) AS total_count
FROM result r
LEFT JOIN (
    SELECT 
        store_code,
        open_time,
        MAX(busi_table_cou) AS busi_table_cou  
    FROM table_details
    GROUP BY store_code, open_time
) td ON r.store_code = td.store_code
    AND td.open_time >= r.today_8am  
    AND td.open_time <= r.next_day_8am
GROUP BY     r.dish_updown_type,
    r.updown_time,
    r.store_code,
    r.store_name,
    r.dish_code,
    r.dish_name,
    r.material_code,
    r.ds,
    r.dish_unicode,
    r.sale_quantity,
    --r.shop_table_num,
    r.real_table,
    r.sale_date,
    r.dish_id,
    r.standard_name,
    r.unit,
    r.date_attribute,
    r.create_time,
    r.cancle_time,
    r.all_day_guqing_time,
    r.today_8am,
    r.next_day_8am
)


 -- 上架非首日的销量数据还原
,other_theory_sale_num AS (
    SELECT 
        *,
        (range1_count + range2_count + total_count) as total_table,
        -- 计算当天理论销售量
        CASE 
            when (range1_count<10 and range1_count> 0) or ( range2_count<10 and range2_count> 0 ) then sale_quantity
            WHEN (range1_count + range2_count + total_count) > 0 
                THEN ceil(sale_quantity * real_table / (range1_count + range2_count + total_count))
            ELSE sale_quantity  -- 避免除以零
        END AS theory_sale_num
    FROM guqing_first_day_tablesum
    WHERE sale_date IS NOT NULL 
)



-- 拼接上架首日和非首日还原后到销量数据
,union_data as (
    SELECT 
        dish_updown_type,
        updown_time,
        store_code,
        store_name,
        dish_code,
        dish_name,
        material_code,
        ds,
        dish_unicode,
        sale_quantity,
        real_table,
        sale_date,
        dish_id,
        standard_name,
        unit,
        date_attribute,
        create_time,
        cancle_time,
        f.range1_count,
        f.range2_count,
        f.total_count,
        f.total_table,
        theory_sale_num
        from first_theory_sale_num f
        union all 
        select 
        dish_updown_type,
        updown_time,
        store_code,
        store_name,
        dish_code,
        dish_name,
        material_code,
        ds,
        dish_unicode,
        sale_quantity,
        real_table,
        sale_date,
        dish_id,
        standard_name,
        unit,
        date_attribute,
        create_time,
        cancle_time,
        o.range1_count,
        o.range2_count,
        o.total_count,
        o.total_table,
        theory_sale_num
        from other_theory_sale_num o
)

,no_guqing_table1 as (
     select a.store_code,a.shop_name,a.dish_code,a.dish_unicode,
a.standard_name,b.material_code,a.sale_quantity,a.shop_table_num,a.sale_date
 from sale_num a

 left join union_data b
 on a.store_code = b.store_code
 and a.dish_unicode = b.dish_unicode
 where not EXISTS (
     select 1 from union_data b
     where a.store_code = b.store_code
     and a.dish_unicode = b.dish_unicode
     and a.sale_date=b.sale_date
 )
 GROUP BY  a.store_code,a.shop_name,a.dish_code,a.dish_unicode,
a.standard_name,b.material_code,a.sale_quantity,a.shop_table_num,a.sale_date
 )
,no_guqing_table as (
select a.store_code,a.shop_name,a.dish_code,a.dish_unicode,
a.standard_name,a.material_code,a.sale_quantity,a.shop_table_num,a.sale_date
 from no_guqing_table1 a
     where EXISTS  (
     select 1
     from new_dish_time b
     where a.store_code = b.store_code
     and a.dish_code = b.dish_code
 )
) 

,t1 as (
select store_code,store_name,dish_code,dish_unicode,standard_name,material_code,theory_sale_num,real_table,sale_date
 from union_data
 union all 
 select store_code,shop_name,dish_code,dish_unicode,standard_name,material_code,sale_quantity,shop_table_num,sale_date
 from no_guqing_table 
)

,store AS 
(
SELECT 
        a.store_code,a.store_name,a.pos_store_id,
        NVL(s.sap_new_code,a.sap_store_id) AS sap_store_id
        ,code AS customer_code
        ,a.city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
           ON s.lose_date IS NULL
          AND a.store_code = s.store_old_code
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b 
    ON NVL(s.sap_new_code,a.sap_store_id) = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,peak_table_num as (
    select REPLACE(SUBSTR(a.use_date, 1, 10), '-', '') as use_date,
            shop_id,b.store_code,low_tables,high_tables,calculate_tables,p.date_attribute
    from alg_prd.ods_alg_ieos_marketing_calendar_item_df a
    left join store b
    on a.shop_id =b.pos_store_id
    left join peak_dates p 
on REPLACE(SUBSTR(a.use_date, 1, 10), '-', '') = p.use_date
    where ds = '${today}' --MAX_PT('alg_prd.ods_alg_ieos_marketing_calendar_item_df')
    and REPLACE(SUBSTR(a.use_date, 1, 10), '-', '') >= '${today}'
    and REPLACE(SUBSTR(a.use_date, 1, 10), '-', '') <= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),15,'dd'),'yyyymmdd')
    and calculate_tables is not null
    GROUP BY REPLACE(SUBSTR(a.use_date, 1, 10), '-', ''),shop_id,b.store_code,low_tables,high_tables,calculate_tables,p.date_attribute

)

,table1 as (
    select store_code,store_name,dish_code,standard_name,dish_unicode
,material_code,real_table,theory_sale_num,sale_date,p.date_attribute
from t1 a 
left join peak_dates p 
on a.sale_date = p.use_date
where sale_date <'${today}'
)
,table2 as 
(select store_code,store_name,dish_code,standard_name,dish_unicode,material_code,date_attribute
,SUM(theory_sale_num) AS total_sale_num,SUM(real_table) AS total_tables
from table1
GROUP BY store_code,store_name,dish_code,standard_name,dish_unicode,material_code,date_attribute
)

--计算点击率
,table3 AS (
    SELECT 
        t2.store_code,
        t2.store_name,
        t2.dish_code,
        t2.standard_name,
        t2.dish_unicode,
        t2.material_code,
        MAX(CASE WHEN t2.date_attribute = 2 THEN total_sale_num / total_tables END) AS high_click,
        MAX(CASE WHEN t2.date_attribute = 1 THEN total_sale_num / total_tables END) AS low_click,
        MAX(b.low_tables) AS low_tables,
        MAX(b.high_tables) AS high_tables
    FROM table2 t2 
    LEFT JOIN (
        SELECT store_code, low_tables, high_tables
        FROM peak_table_num 
        WHERE use_date = '${today}'
    ) b ON t2.store_code = b.store_code
    GROUP BY 
        t2.store_code,
        t2.store_name,
        t2.dish_code,
        t2.standard_name,
        t2.dish_unicode,
        t2.material_code
)
,table4 as (
SELECT 
    store_code,
    store_name,
    dish_code,
    standard_name,
    dish_unicode,
    material_code,
    low_tables,
    high_tables,
    CASE 
        WHEN high_click IS NOT NULL THEN high_click
        ELSE low_click * high_tables / NULLIF(low_tables, 0)  -- Prevent division by zero
    END AS high_click,
    -- Final low_click: Use original if available, otherwise estimate from high_click
    CASE 
        WHEN low_click IS NOT NULL THEN low_click
        ELSE high_click * low_tables / NULLIF(high_tables, 0)  -- Prevent division by zero
    END AS low_click
FROM table3

)
,table5 as (
select     
    t4.store_code,
    store_name,
    dish_code,
    standard_name,
    dish_unicode,
    material_code,
    t4.low_tables,
    t4.high_tables, 
    high_click,
    low_click,
    p.use_date,
    p.date_attribute,
    p.calculate_tables
    from table4 t4
    left join peak_table_num p 
    on t4.store_code = p.store_code
)
--INSERT OVERWRITE TABLE alg_prd.ads_algo_newdish_theory_sales_v2 PARTITION (ds = '${today}')

select    
    store_code,
    store_name,
    dish_code,
    standard_name,
    dish_unicode,
    low_tables,
    high_tables, 
    low_click,
    high_click,
    use_date,
    date_attribute,
    calculate_tables,
    case 
        when date_attribute = 1 then ceil(calculate_tables*high_click)
        else ceil(calculate_tables*low_click)
    end as dish_fore_num
    from table5
;


-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_newdish_theory_sales_v2(
-- 	store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 dish_code STRING COMMENT '菜品编码',
-- 	 dish_name STRING COMMENT '菜品名称',
-- 	 dish_unicode STRING COMMENT '菜品短编码',
--      low_tables STRING COMMENT '低峰均桌',
--      high_tables STRING COMMENT '高峰均桌',
--      low_click DOUBLE COMMENT '低峰点击率',
--      high_click DOUBLE COMMENT '高峰点击率',
-- 	 forecast_date STRING COMMENT '计算日期',
-- 	 date_attribute STRING COMMENT '日期属性',
--      calculate_tables DOUBLE COMMENT '预测桌数',
-- 	 dish_fore_num DOUBLE COMMENT '当天理论销量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='新品理论销量');


-- SELECT
--   store_code,
--   store_name,
--   dish_code,
--   dish_name,
--   dish_unicode,
--   forecast_date,
--   date_attribute,
--   high_peak,
--   low_peak,
--   dish_peak_value,
--   ds
--  FROM alg_prd.ads_algo_newdish_theory_sales_ds
--  WHERE ds = '2025081010'
--    and store_code = '100668'
--   and dish_code = '90003508';;


--  select * FROM alg_prd_dev.ads_algo_newdish_theory_sales_v2 
--   WHERE ds = '20250811'
--   and store_code = '100668'
--   and dish_code = '90003508';