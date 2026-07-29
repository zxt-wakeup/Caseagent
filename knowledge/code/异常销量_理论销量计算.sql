--odps sql 
--********************************************************************--
--创建时间:2025-06-08 14:55:48
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- 最近一个月门店实际售卖桌数   
with real_table as (
select store_code,sum(real_qty) as real_qty,adb_time,ds from alg_prd.ads_forecast_table_evaluation_di
where ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')
and model = 'final'
and adb_time<'${today}'
GROUP BY store_code,adb_time,ds
)
--营销日历过滤节假日数据
,peak_dates as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date
        ,date_attribute 
        ,festival_holiday
    from alg_prd.ads_alg_ieos_marketing_calendar_df
    where ds=MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
    and festival_holiday is null
)
--实际售卖桌数关联营销日历--剔除节假日
,non_peak_data as (select store_code,real_qty,adb_time
from real_table
where EXISTS  (
    select 1
    from peak_dates
    where use_date = adb_time
)
)
,high_date as (
    select store_code,real_qty,adb_time,b.date_attribute from  non_peak_data a
left join peak_dates b
on a.adb_time = b.use_date
where b.date_attribute = 1
)
,low_date as (
    select store_code,real_qty,adb_time,b.date_attribute from  non_peak_data a
left join peak_dates b
on a.adb_time = b.use_date
where b.date_attribute = 2
)

--高峰日期销售桌数排序，取桌数的上下10-90分位数的数据
,high_ranked_data AS (
    SELECT 
        store_code,
        real_qty,
        adb_time,
        ROW_NUMBER() OVER (PARTITION BY store_code ORDER BY real_qty) AS rn,
        COUNT(*) OVER (PARTITION BY store_code) AS total
    FROM high_date
)

,high_store_percentiles AS (
    SELECT 
        store_code,
        MAX(CASE WHEN rn = CEIL(total * 0.10) THEN real_qty END) AS p10,
        MAX(CASE WHEN rn = CEIL(total * 0.90) THEN real_qty END) AS p90
    FROM high_ranked_data
    GROUP BY store_code,total
    HAVING total >= 5
)
-- 剔除上下90、10分位异常天数桌数后的数据
,high_sale_table as (
    SELECT 
    p.store_code,
    p.real_qty,
    p.adb_time
FROM high_date p
JOIN high_store_percentiles s ON p.store_code = s.store_code
WHERE p.real_qty >= s.p10 AND p.real_qty <= s.p90
and real_qty<>0
)
-- select * from high_date
-- where store_code = '105542';
--低峰日期销售桌数排序，取桌数的上下10-90分位数的数据作为有效店-天-实际桌数数据
,low_ranked_data AS (
    SELECT 
        store_code,
        real_qty,
        adb_time,
        ROW_NUMBER() OVER (PARTITION BY store_code ORDER BY real_qty) AS rn,
        COUNT(*) OVER (PARTITION BY store_code) AS total
    FROM low_date
)

,low_store_percentiles AS (
    SELECT 
        store_code,
        MAX(CASE WHEN rn = CEIL(total * 0.10) THEN real_qty END) AS p10,
        MAX(CASE WHEN rn = CEIL(total * 0.90) THEN real_qty END) AS p90
    FROM low_ranked_data
    GROUP BY store_code,total
    HAVING total >= 5
)

,low_sale_table as (
    SELECT 
    p.store_code,
    p.real_qty,
    p.adb_time
FROM low_date p
JOIN low_store_percentiles s ON p.store_code = s.store_code
WHERE p.real_qty >= s.p10 AND p.real_qty <= s.p90
and real_qty<>0
)

--菜品售卖总数
,dish_sale_data as (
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
where a.ds = MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
and REPLACE(SUBSTR(busi_date,1,10),'-','')>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')
)
-- 最近30天店-订单-菜品售卖明细,关联菜品维度表，取出dish_unicode,取出菜品短编码
,dish_sale_details as (
    select pos_id,a.dish_name,dish_unit,order_dish_time_ex,dish_status,
        a.dish_id,quantity,REPLACE(SUBSTR(busi_date,1,10),'-','') as busi_date,a.dish_connect_stan_id,
        a.store_code,a.store_name,a.pos_store_id,a.dish_code,b.dish_unicode,b.standard_name
         from edw_prd.dwd_trd_order_di a
          left join (
     select * --dish_id,dish_unicode
     from cmdm.dim_itm_dish
     where ds=max_pt('cmdm.dim_itm_dish')
     --AND dish_name like '%捞派鸭肠%'
     ) b
     on a.dish_id = b.dish_id
     and a.dish_connect_stan_id = b.mdm_dish_id
     and a.store_code = b.store_code
where a.ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')

)

--计算剔除节假日，在10-90分位的销售日期-门店-桌数中的数据
,high_filtered_data AS (
    SELECT 
        d.pos_id,
        d.busi_date,
        d.store_code,
        d.dish_unicode,
        d.standard_name,
        d.order_dish_time_ex
    FROM dish_sale_details d
    WHERE EXISTS (
        SELECT 1
        FROM high_sale_table s
        WHERE d.store_code = s.store_code
          AND d.busi_date = s.adb_time  -- 确保日期格式一致（都是yyyymmdd）
    )
)

-- 计算高峰日期，菜品对应的订单实际桌数，相同pos_ID算一桌
,high_dish_table_num as (SELECT 
    busi_date,
    store_code,
    dish_unicode,
    standard_name,
    COUNT(DISTINCT pos_id) AS order_count
FROM high_filtered_data
GROUP BY busi_date, store_code, dish_unicode,standard_name
)

,high_OrderDishSummary as (
    SELECT 
    pos_id,
    busi_date,
    store_code,
    dish_unicode,
    standard_name,
    SUM(quantity) AS total_quantity,  -- 相同订单相同菜品的总份数
    ANY_VALUE(dish_name) AS dish_name,  -- 菜品名称（同分组内相同）
    ANY_VALUE(dish_unit) AS dish_unit,  -- 菜品单位（同分组内相同）
    ANY_VALUE(dish_id) AS dish_id,      -- 菜品ID（同分组内相同）
    ANY_VALUE(store_name) AS store_name,  -- 门店名称（同分组内相同）
    ANY_VALUE(pos_store_id) AS pos_store_id,  -- POS门店ID（同分组内相同）
    ANY_VALUE(dish_code) AS dish_code  -- 菜品编码（同分组内相同）
FROM dish_sale_details d
    WHERE EXISTS (
        SELECT 1
        FROM high_sale_table s
        WHERE d.store_code = s.store_code
          AND d.busi_date = s.adb_time  -- 确保日期格式一致（都是yyyymmdd）
    )
GROUP BY 
    pos_id,      -- 订单ID
    busi_date,    -- 营业日期
    store_code,   -- 门店编码
    dish_unicode,standard_name  -- 菜品唯一标识
    
)
--对销售数量降序排列
,high_RankedOrders AS (
    SELECT 
        *,
        -- 按日期+门店+菜品分组，按销售份数降序排名
        ROW_NUMBER() OVER (
            PARTITION BY busi_date, store_code, dish_unicode 
            ORDER BY total_quantity DESC
        ) AS rn,
        -- 计算每组总订单数
        COUNT(*) OVER (
            PARTITION BY busi_date, store_code, dish_unicode
        ) AS total_orders
    FROM high_OrderDishSummary
    where dish_unicode is not null 
)

--降序排列后筛选10%之后的数据
,high_p90_date as (
    SELECT 
    pos_id,
    busi_date,
    store_code,
    dish_unicode,
    standard_name,
    total_quantity,
    dish_name,
    dish_unit,
    dish_id,
    store_name,
    pos_store_id,
    dish_code
FROM high_RankedOrders
-- 筛选排名前10%的订单 (向上取整确保至少包含1个订单)
WHERE rn >= CEIL(total_orders * 0.1)
)

,high_average as (
    SELECT 
    busi_date,
    store_code,
    dish_unicode,
    standard_name,
    -- 使用MAX/ANY_VALUE获取分组内相同的维度值
    ANY_VALUE(dish_name) AS dish_name,  -- 或用 MAX(dish_name)
    ANY_VALUE(store_name) AS store_name,
    ANY_VALUE(pos_store_id) AS pos_store_id,
    -- 核心计算：总和与平均值
    AVG(total_quantity) AS total_quantity_avg
FROM high_p90_date
GROUP BY busi_date, store_code, dish_unicode,standard_name
)
--剔除异常销量后的平均销量。*剔除异常销量前的点餐桌数，还原当天理论销量数据
,high_theory_sale_sum as (
    select a.busi_date,a.store_code,a.dish_unicode,a.standard_name,a.dish_name,a.store_name,a.pos_store_id,
    b.order_count, a.total_quantity_avg*b.order_count as theory_sale_sum
from high_average a
left join high_dish_table_num b
on a.busi_date = b.busi_date 
and a.store_code = b.store_code
and a.dish_unicode = b.dish_unicode
-- where a.store_name = '成都四店'
-- and a.dish_unicode = '1001500'
)
--对历史同门店、菜品全部销量求和，关联门店历史总桌数数据，计算历史总点击率
,high_history_data as (
    SELECT 
    a.store_code,
    dish_unicode,
    standard_name,
    -- 保留维度信息
    MAX(dish_name) AS dish_name,
    MAX(store_name) AS store_name,
    MAX(pos_store_id) AS pos_store_id,
    -- 核心聚合计算
    SUM(theory_sale_sum) AS total_theory_sale_sum,
    b.history_all_tables
FROM high_theory_sale_sum a
left join 
 (
     select store_code,sum(real_qty) as history_all_tables
from high_sale_table 
--where store_code='105542'
group by store_code
) b
on a.store_code = b.store_code
GROUP BY a.store_code, dish_unicode,b.history_all_tables,standard_name
)

,high_click as (
    select a.store_code,
    a.store_name,
    a.dish_unicode,
    a.dish_name,
    a.standard_name,
    a.pos_store_id,
    total_theory_sale_sum as high_total_theory_sale_sum,
    history_all_tables as high_history_all_tables,
    total_theory_sale_sum/history_all_tables as history_high_click
from high_history_data a
)





--计算剔除节假日，在10-90分位的销售日期-门店-桌数中的数据
,low_filtered_data AS (
    SELECT 
        d.pos_id,
        d.busi_date,
        d.store_code,
        d.dish_unicode,
        d.standard_name,
        d.order_dish_time_ex
    FROM dish_sale_details d
    WHERE EXISTS (
        SELECT 1
        FROM low_sale_table s
        WHERE d.store_code = s.store_code
          AND d.busi_date = s.adb_time  -- 确保日期格式一致（都是yyyymmdd）
    )
)

-- 计算高峰日期，菜品对应的订单实际桌数，相同pos_ID算一桌
,low_dish_table_num as (SELECT 
    busi_date,
    store_code,
    dish_unicode,
    standard_name,
    COUNT(DISTINCT pos_id) AS order_count
FROM low_filtered_data
GROUP BY busi_date, store_code, dish_unicode,standard_name
)

,low_OrderDishSummary as (
    SELECT 
    pos_id,
    busi_date,
    store_code,
    dish_unicode,
    standard_name,
    SUM(quantity) AS total_quantity,  -- 相同订单相同菜品的总份数
    ANY_VALUE(dish_name) AS dish_name,  -- 菜品名称（同分组内相同）
    ANY_VALUE(dish_unit) AS dish_unit,  -- 菜品单位（同分组内相同）
    ANY_VALUE(dish_id) AS dish_id,      -- 菜品ID（同分组内相同）
    ANY_VALUE(store_name) AS store_name,  -- 门店名称（同分组内相同）
    ANY_VALUE(pos_store_id) AS pos_store_id,  -- POS门店ID（同分组内相同）
    ANY_VALUE(dish_code) AS dish_code  -- 菜品编码（同分组内相同）
FROM dish_sale_details d
    WHERE EXISTS (
        SELECT 1
        FROM low_sale_table s
        WHERE d.store_code = s.store_code
          AND d.busi_date = s.adb_time  -- 确保日期格式一致（都是yyyymmdd）
    )
GROUP BY 
    pos_id,      -- 订单ID
    busi_date,    -- 营业日期
    store_code,   -- 门店编码
    dish_unicode,standard_name  -- 菜品唯一标识
    
)
--对销售数量降序排列
,low_RankedOrders AS (
    SELECT 
        *,
        -- 按日期+门店+菜品分组，按销售份数降序排名
        ROW_NUMBER() OVER (
            PARTITION BY busi_date, store_code, dish_unicode 
            ORDER BY total_quantity DESC
        ) AS rn,
        -- 计算每组总订单数
        COUNT(*) OVER (
            PARTITION BY busi_date, store_code, dish_unicode
        ) AS total_orders
    FROM low_OrderDishSummary
    where dish_unicode is not null 
)

--降序排列后筛选10%之后的数据
,low_p90_date as (
    SELECT 
    pos_id,
    busi_date,
    store_code,
    dish_unicode,
    standard_name,
    total_quantity,
    dish_name,
    dish_unit,
    dish_id,
    store_name,
    pos_store_id,
    dish_code
FROM low_RankedOrders
-- 筛选排名前10%的订单 (向上取整确保至少包含1个订单)
WHERE rn >= CEIL(total_orders * 0.1)
)

,low_average as (
    SELECT 
    busi_date,
    store_code,
    dish_unicode,
    standard_name,
    -- 使用MAX/ANY_VALUE获取分组内相同的维度值
    ANY_VALUE(dish_name) AS dish_name,  -- 或用 MAX(dish_name)
    ANY_VALUE(store_name) AS store_name,
    ANY_VALUE(pos_store_id) AS pos_store_id,
    -- 核心计算：总和与平均值
    AVG(total_quantity) AS total_quantity_avg
FROM low_p90_date
GROUP BY busi_date, store_code, dish_unicode,standard_name
)
--剔除异常销量后的平均销量。*剔除异常销量前的点餐桌数，还原当天理论销量数据
,low_theory_sale_sum as (
    select a.busi_date,a.store_code,a.dish_unicode,a.standard_name,a.dish_name,a.store_name,a.pos_store_id,
    b.order_count, a.total_quantity_avg*b.order_count as theory_sale_sum
from low_average a
left join low_dish_table_num b
on a.busi_date = b.busi_date 
and a.store_code = b.store_code
and a.dish_unicode = b.dish_unicode
-- where a.store_name = '成都四店'
-- and a.dish_unicode = '1001500'
)
--对历史同门店、菜品全部销量求和，关联门店历史总桌数数据，计算历史总点击率
,low_history_data as (
    SELECT 
    a.store_code,
    dish_unicode,
    standard_name,
    -- 保留维度信息
    MAX(dish_name) AS dish_name,
    MAX(store_name) AS store_name,
    MAX(pos_store_id) AS pos_store_id,
    -- 核心聚合计算
    SUM(theory_sale_sum) AS total_theory_sale_sum,
    b.history_all_tables
FROM low_theory_sale_sum a
left join 
 (
     select store_code,sum(real_qty) as history_all_tables
from low_sale_table 
--where store_code='105542'
group by store_code
) b
on a.store_code = b.store_code
GROUP BY a.store_code, dish_unicode,b.history_all_tables,standard_name
)

,low_click as (
    select a.store_code,
    a.store_name,
    a.dish_unicode,
    a.dish_name,
    a.standard_name,
    a.pos_store_id,
    total_theory_sale_sum as low_total_theory_sale_sum,
    history_all_tables as low_history_all_tables,
    total_theory_sale_sum/history_all_tables as history_low_click
from low_history_data a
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
    select REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date,
            shop_id,b.store_code,low_tables,high_tables
    from alg_prd.ods_alg_ieos_marketing_calendar_item_df a
    left join store b
    on a.shop_id =b.pos_store_id
    where ds = MAX_PT('alg_prd.ods_alg_ieos_marketing_calendar_item_df')
    and REPLACE(SUBSTR(use_date, 1, 10), '-', '') >= '${today}'
    GROUP BY REPLACE(SUBSTR(use_date, 1, 10), '-', ''),shop_id,b.store_code,low_tables,high_tables
)

,peak_dates1 as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date
        ,date_attribute 
    from alg_prd.ads_alg_ieos_marketing_calendar_df
    where ds=MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
    and REPLACE(SUBSTR(use_date, 1, 10), '-', '')>='${today}'
    and REPLACE(SUBSTR(use_date, 1, 10), '-', '')<TO_CHAR(DATE_ADD(TO_DATE('${today}', 'yyyyMMdd'), 14), 'yyyyMMdd')
)
,store_dish as (
    select store_code,
    store_name,
    dish_unicode,
    dish_name,
    standard_name
    from (
select     store_code,
    store_name,
    dish_unicode,
    dish_name,
    standard_name
    FROM high_click
    union all 
    select 
    store_code,
    store_name,
    dish_unicode,
    dish_name,
    standard_name
    FROM low_click
    ) a
    --where store_name = '北京新四店'
    where EXISTS (
        select 1
        from peak_table_num b
        where a.store_code = b.store_code
    )
GROUP BY store_code,
    store_name,
    dish_unicode,
    dish_name,
    standard_name
)
,final_data as (
    SELECT 
    /*+ MAPJOIN(b) */ -- 添加MAPJOIN提示，将小表加载到内存
    a.store_code,
    a.store_name,
    a.dish_name,
    a.dish_unicode,
    a.standard_name,
    b.use_date AS forecast_date,
    b.date_attribute,
    e.high_tables,
    e.low_tables,
    nvl(c.history_high_click,0) as history_high_click,
    nvl(d.history_low_click,0) as history_low_click,
    CASE 
        WHEN b.date_attribute = 1 THEN c.history_high_click
        WHEN b.date_attribute = 2 THEN d.history_low_click
        ELSE COALESCE(c.history_high_click, d.history_low_click, 0)
    END AS hist_click,
    case 
        when b.date_attribute = 1 then ceil(nvl(c.history_high_click,0)*e.high_tables)
        when b.date_attribute = 2 then ceil(nvl(d.history_low_click,0)*e.low_tables)
    end as theory_sales
FROM store_dish a
JOIN peak_dates1 b -- 使用普通JOIN代替CROSS JOIN
left join high_click c
ON a.store_code = c.store_code
AND a.dish_unicode = c.dish_unicode
AND a.standard_name = c.standard_name
left join low_click d
ON a.store_code = d.store_code
AND a.dish_unicode = d.dish_unicode
AND a.standard_name = d.standard_name
left join peak_table_num e 
on a.store_code = e.store_code
and b.use_date = e.use_date
)

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_dish_abnormal_theory_sales_df PARTITION (ds = '${todayhh}')
select    
    store_code,
    store_name,
    dish_name,
    dish_unicode,
    standard_name,
    forecast_date,
    date_attribute,
    high_tables,
    low_tables,
    history_high_click,
    history_low_click,
    theory_sales
from final_data

    ;



-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_dish_abnormal_theory_sales_df_wxy(
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 dish_name STRING COMMENT '菜品名称',
-- 	 dish_unicode STRING COMMENT '菜品短编码',
--     standard_name STRING COMMENT '菜品规格',
-- 	 forecast_date STRING COMMENT '预测日期',
--      date_attribute STRING COMMENT '日期属性',
-- 	 high_tables DOUBLE COMMENT '高峰预测桌数',
-- 	 low_tables DOUBLE COMMENT '低峰预测桌数',
--      	 history_high_click DOUBLE COMMENT '历史高峰点击率',
-- 	 history_low_click DOUBLE COMMENT '历史低峰点击率',
-- 	 theory_sales DOUBLE COMMENT '预测日期理论销量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='剔除异常场景理论销量');