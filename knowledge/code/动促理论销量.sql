--odps sql 
--********************************************************************--
--创建时间:2025-08-15 16:50:25
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH time_ranges AS (
  SELECT
    pos_store_id,
    store_code,
    store_name,
    REPLACE(SUBSTR(busi_date, 1, 10), '-', '') as busi_date,
    dish_code,
    dish_name,
    dish_unicode,
    task_name,
    task_start_time,
    task_end_time,
    -- 使用窗口函数检查时间重叠
    MAX(task_end_time) OVER (
      PARTITION BY store_code, dish_unicode, REPLACE(SUBSTR(busi_date, 1, 10), '-', '')
      ORDER BY task_start_time
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS max_end_time_so_far
  FROM edw_prd.dwd_trd_order_task_di
  WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
  AND ds<= '${today-1}'
     AND task_name = '门店动促销任务'
     and store_code is not null
),

grouped_records AS (
  SELECT
    pos_store_id,
    store_code,
    store_name,
    busi_date,
    dish_code,
    dish_name,
    dish_unicode,
    task_name,
    task_start_time,
    task_end_time,
    -- 生成分组标识：当当前开始时间大于之前的最大结束时间时，开始新的分组
    SUM(CASE WHEN task_start_time > max_end_time_so_far THEN 1 ELSE 0 END) OVER (
      PARTITION BY store_code, dish_unicode, busi_date
      ORDER BY task_start_time
    ) AS group_id
  FROM time_ranges
),
merged_records AS (
  SELECT
    store_code,
    dish_unicode,
    busi_date,
    group_id,
    MIN(pos_store_id) AS pos_store_id,
    MAX(store_name) AS store_name,
    MIN(dish_code) AS dish_code,
    MAX(dish_name) AS dish_name,
    MAX(task_name) AS task_name,
    MIN(task_start_time) AS task_start_time,
    MAX(task_end_time) AS task_end_time
  FROM grouped_records
  GROUP BY store_code, dish_unicode, busi_date, group_id
)

,table1 as (
SELECT
  pos_store_id,
  store_code,
  store_name,
  busi_date,
  dish_code,
  dish_name,
  dish_unicode,
  task_name,
  task_start_time,
  task_end_time
FROM merged_records
where store_code is not null
ORDER BY store_code, dish_unicode, busi_date, task_start_time
)

-- 菜品售卖情况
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
and a.ds <= '${today-1}'
--and a.dish_code = '09060100'

)
-- 在动促时间内的总桌数
,result as (
SELECT 
    t1.pos_store_id,
    t1.store_code,
    t1.store_name,
    t1.busi_date,
    t1.dish_code,
    t1.dish_name,
    t1.dish_unicode,
    t1.task_name,
    t1.task_start_time,
    t1.task_end_time,
    COUNT(DISTINCT d.pos_id) as cx_table_num
FROM table1 t1
JOIN dish_sale_details d
    ON t1.busi_date = d.busi_date
    AND t1.store_code = d.store_code
    --and t1.dish_unicode = d.dish_unicode
WHERE d.order_dish_time_ex BETWEEN t1.task_start_time AND t1.task_end_time
GROUP BY
    t1.pos_store_id,
    t1.store_code,
    t1.store_name,
    t1.busi_date,
    t1.dish_code,
    t1.dish_name,
    t1.dish_unicode,
    t1.task_name,
    t1.task_start_time,
    t1.task_end_time
)
-- 动促时段内的动促菜品售卖数量
,
result1 as (
SELECT 
    t1.pos_store_id,
    t1.store_code,
    t1.store_name,
    t1.busi_date,
    t1.dish_code,
    t1.dish_name,
    t1.dish_unicode,
    t1.task_name,
    t1.task_start_time,
    t1.task_end_time,
    COUNT(DISTINCT d.pos_id) as cx_dish_num
FROM table1 t1
JOIN dish_sale_details d
    ON t1.busi_date = d.busi_date
    AND t1.store_code = d.store_code
    and t1.dish_unicode = d.dish_unicode
WHERE d.order_dish_time_ex BETWEEN t1.task_start_time AND t1.task_end_time
GROUP BY
    t1.pos_store_id,
    t1.store_code,
    t1.store_name,
    t1.busi_date,
    t1.dish_code,
    t1.dish_name,
    t1.dish_unicode,
    t1.task_name,
    t1.task_start_time,
    t1.task_end_time
)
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
where a.ds = '${today-1}'--MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
and REPLACE(SUBSTR(busi_date,1,10),'-','')>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')

)

,real_table as (
select store_code,sum(real_qty) as real_qty,adb_time,ds from alg_prd.ads_forecast_table_evaluation_di
where ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')
and model = 'final'
and adb_time<='${today}'
GROUP BY store_code,adb_time,ds
)

,all_data as (
select     
    a.pos_store_id,
    a.store_code,
    a.store_name,
    a.busi_date,
    a.dish_code,
    a.dish_name,
    a.dish_unicode,
    a.task_name,
    a.task_start_time,
    a.task_end_time,
    a.cx_table_num, 
    b.cx_dish_num,
    c.sale_quantity,
    d.real_qty
    from result a 
    left join result1 b 
    on a.pos_store_id = b.pos_store_id
    and a.busi_date = b.busi_date
    and a.dish_unicode = b.dish_unicode
    left join dish_sale_data c 
    on a.pos_store_id = c.shop_id
    and a.busi_date = c.sale_date
    and a.dish_unicode = c.dish_unicode 
    left join real_table d 
    on a.store_code = d.store_code
    and a.busi_date = d.adb_time
    where cx_table_num > 10
    GROUP BY     a.pos_store_id,
    a.store_code,
    a.store_name,
    a.busi_date,
    a.dish_code,
    a.dish_name,
    a.dish_unicode,
    a.task_name,
    a.task_start_time,
    a.task_end_time,
    a.cx_table_num, 
    b.cx_dish_num,
    c.sale_quantity,
    d.real_qty
)
, table2 as (
select 
    pos_store_id,store_code,store_name,busi_date,dish_code,dish_name,
    dish_unicode,task_name,task_start_time,task_end_time,cx_table_num, cx_dish_num,sale_quantity,real_qty,
    round(NVL(cx_dish_num/cx_table_num,0),4) as cx_click,
    round(nvl((sale_quantity-cx_dish_num)/(real_qty-cx_table_num),0),4) as non_cx_click
    from all_data
)
,table3 as (
select     pos_store_id,store_code,store_name,busi_date,dish_code,dish_name,dish_unicode,
    task_name,task_start_time,task_end_time,cx_click,non_cx_click,cx_table_num, cx_dish_num,sale_quantity,real_qty,
    CASE 
        when cx_click/non_cx_click > 1.5 or abs(cx_click-non_cx_click) > 0.1 
        then 1 
        ELSE 0
    end as flag -- 1表示偏差大，0表示偏差小
from table2
)
-- 动促日期的理论销量还原
,day_sales as (
select pos_store_id,store_code,store_name,busi_date,dish_code,dish_name,dish_unicode,task_name,
    task_start_time,task_end_time,cx_click,non_cx_click,cx_table_num, cx_dish_num,sale_quantity,real_qty,
    case when flag = 1 then non_cx_click*real_qty
    else sale_quantity
    end as day_sales
from table3 
)
-- 有动促的店物料和销售日期
,cx as (
  SELECT
    pos_store_id,store_code,store_name,
    REPLACE(SUBSTR(busi_date, 1, 10), '-', '') as busi_date,dish_code,dish_name,dish_unicode
    from time_ranges
    GROUP BY     pos_store_id,store_code,store_name,
    REPLACE(SUBSTR(busi_date, 1, 10), '-', ''),dish_code,dish_name,dish_unicode
)
, allsales as (
select shop_id,store_code,shop_name,dish_name,dish_code,dish_unicode,
sale_quantity,shop_table_num,sale_date
from dish_sale_data a
where EXISTS (
    select 1 from cx
where a.shop_id = cx.pos_store_id
and a.dish_unicode = cx.dish_unicode
)
GROUP BY shop_id,store_code,shop_name,dish_name,dish_code,dish_unicode,
sale_quantity,shop_table_num,sale_date
)
---- 营销日历,1 高峰、2低峰
,peak_dates AS 
(
    SELECT  REPLACE(SUBSTR(use_date,1,10),'-','') AS use_date
            ,festival_holiday
            ,date_attribute
            ,festival_holiday_num
    FROM    alg_prd.ads_alg_ieos_marketing_calendar_df
    WHERE   ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
)
,combined_sales as (
SELECT 
    a.shop_id,
    a.store_code,
    a.shop_name,
    a.dish_name,
    a.dish_code,
    a.dish_unicode,
    COALESCE(ds.sale_quantity, a.sale_quantity) AS sale_quantity, -- 优先使用day_sales的sale_quantity
    a.shop_table_num,
    a.sale_date,
    p.date_attribute
FROM allsales a
LEFT JOIN day_sales ds 
    ON a.store_code = ds.store_code
    AND a.sale_date = ds.busi_date
    AND a.dish_unicode = ds.dish_unicode
left join peak_dates p 
on a.sale_date = p.use_date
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
    where ds = '${today}'
    and REPLACE(SUBSTR(a.use_date, 1, 10), '-', '') >= '${today}'
    and REPLACE(SUBSTR(a.use_date, 1, 10), '-', '') <= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),13,'dd'),'yyyymmdd')
    GROUP BY REPLACE(SUBSTR(a.use_date, 1, 10), '-', ''),shop_id,b.store_code,low_tables,high_tables,calculate_tables,p.date_attribute
)

,click as (
SELECT 
    store_code,
    shop_name,
    dish_code,
    dish_unicode,
    dish_name,
    -- 高峰点击率
    CASE 
        WHEN SUM(CASE WHEN date_attribute = 1 THEN shop_table_num ELSE 0 END) > 0 
        THEN CAST(SUM(CASE WHEN date_attribute = 1 THEN sale_quantity ELSE 0 END) AS DECIMAL(18,4)) 
             / SUM(CASE WHEN date_attribute = 1 THEN shop_table_num ELSE 0 END)
        ELSE 0 
    END AS high_click_rate,  -- 高峰点击率
    
    -- 低峰点击率
    CASE 
        WHEN SUM(CASE WHEN date_attribute = 2 THEN shop_table_num ELSE 0 END) > 0 
        THEN CAST(SUM(CASE WHEN date_attribute = 2 THEN sale_quantity ELSE 0 END) AS DECIMAL(18,4)) 
             / SUM(CASE WHEN date_attribute = 2 THEN shop_table_num ELSE 0 END)
        ELSE 0 
    END AS low_click_rate  -- 低峰点击率
    
FROM combined_sales
GROUP BY store_code, dish_unicode, dish_name,shop_name,dish_code
ORDER BY store_code, dish_unicode
)
,table4 as (
select     a.store_code,
    shop_name,
    dish_code,
    dish_unicode,
    dish_name,
    high_click_rate,
    low_click_rate,
    b.use_date,
    calculate_tables,
    date_attribute

    from click a 
    left join peak_table_num b
    on a.store_code = b.store_code
    -- left join peak_dates p 
    -- on b.use_date = p.use_date
)
INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_dongcu_theory_sales_df PARTITION (ds = '${today}')
select 
    store_code,
    shop_name,
    dish_code,
    dish_unicode,
    dish_name,
    cast(high_click_rate as DOUBLE ) as high_click_rate,
    cast(low_click_rate as DOUBLE ) as low_click_rate,
    use_date,
    calculate_tables,
    case 
        when date_attribute = 1 then ceil(high_click_rate*calculate_tables)
        else ceil(low_click_rate*calculate_tables)     
    end as fac_num
    from table4
; 


--  CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_dongcu_theory_sales_df(
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 dish_code STRING COMMENT '菜品编码',
-- 	 dish_unicode STRING COMMENT '菜品短编码',
--     dish_name STRING COMMENT '菜品名称',
-- 	 high_click_rate DOUBLE COMMENT '高峰理论销量',
-- 	 low_click_rate DOUBLE COMMENT '低峰理论销量',
-- 	 use_date STRING COMMENT '计算日期',
--      calculate_tables STRING COMMENT '预测桌数',
-- 	 fac_num double COMMENT '预测数量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='动促理论销量');

-- DROP TABLE alg_prd_dev.ads_algo_dongcu_theory_sales_df;