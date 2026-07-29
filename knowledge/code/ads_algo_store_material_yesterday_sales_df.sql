--odps sql 
--********************************************************************--
--创建时间:2025-09-03 17:05:51
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH openstore AS (
    SELECT
        pos_store_id,
        shop_name,
        material_code,
        material_name,
        parent_category_name
    FROM alg_prd.ads_openstore_material_df
    WHERE ds = '${todayhh}'
    GROUP BY        
        pos_store_id,
        shop_name,
        material_code,
        material_name,
        parent_category_name
)

,open3 AS (
    select a.shop_id,a.material_code,a.change_amount,a.busi_date
    from (
        SELECT
            shop_id,
            material_code,
            ROUND(ABS(NVL(change_amount, 0)), 2) AS change_amount,
            busi_date
        FROM
            alg_prd.dws_chain_scm_material_change_record_df a
        WHERE
            ds = MAX_PT('alg_prd.dws_chain_scm_material_change_record_df')
            AND change_type = 'REDUCE_SALE'
            and busi_date < '${today}'
            AND busi_date >= '${today_30}'
    ) a
    LEFT JOIN 
    (select * from 
        alg_prd.dws_chain_scm_material_change_stat_percentiles_df
        where ds=MAX_PT('alg_prd.dws_chain_scm_material_change_stat_percentiles_df')
         and category_name like '%酒%'
    ) e
    on a.shop_id = e.shop_id and a.material_code=e.material_code
    where e.material_code is NULL 
        OR ABS(NVL(change_amount,0))/e.sales_threshold_1 <=3 
        OR ABS(NVL(change_amount,0))<=e.sales_threshold_2
),
peak_dates AS (
    SELECT
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') AS use_date,
        date_attribute,festival_holiday
    FROM
        alg_prd.ads_alg_ieos_marketing_calendar_df
    WHERE
        ds = '${today}'
        and festival_holiday is null
),
-- 将open3与peak_dates关联，标记销售日期的属性
open3_with_attr AS (
    SELECT
        o3.shop_id,
        o3.material_code,
        o3.change_amount,
        o3.busi_date,
        pd.date_attribute
    FROM
        open3 o3
    LEFT JOIN
        peak_dates pd
    ON
        o3.busi_date = pd.use_date
),
-- 为每个门店和物料找到最近的高峰日销售记录
recent_peak AS (
    SELECT
        shop_id,
        material_code,
        change_amount AS peak_sales,
        busi_date AS peak_date
    FROM (
        SELECT
            shop_id,
            material_code,
            change_amount,
            busi_date,
            ROW_NUMBER() OVER (PARTITION BY shop_id, material_code ORDER BY busi_date DESC) AS rn
        FROM
            open3_with_attr
        WHERE
            date_attribute = 1  -- 高峰日
    ) t
    WHERE
        rn = 1
),
-- 为每个门店和物料找到最近的低峰日销售记录
recent_valley AS (
    SELECT
        shop_id,
        material_code,
        change_amount AS valley_sales,
        busi_date AS valley_date
    FROM (
        SELECT
            shop_id,
            material_code,
            change_amount,
            busi_date,
            ROW_NUMBER() OVER (PARTITION BY shop_id, material_code ORDER BY busi_date DESC) AS rn
        FROM
            open3_with_attr
        WHERE
            date_attribute = 2  -- 低峰日
    ) t
    WHERE
        rn = 1
)
,    sell1 as (
SELECT 
    shop_id,material_code,avg_hight_dailysales,avg_low_dailysales,'${today}' as order_date
FROM 
    alg_prd.ads_algo_material_avg_dailysales_df 
WHERE 
    ds = MAX_PT ('alg_prd.ads_algo_material_avg_dailysales_df')
)
,open1 AS 
    (SELECT 
        shop_id,material_code,ROUND(ABS(NVL(change_amount,0)),2) AS change_amount
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND busi_date = '${bizdate}'
    )
, yest_sales as (
-- 将主表与最近高峰和低峰销售记录连接
SELECT
    os.pos_store_id,
    os.shop_name,
    os.material_code,
    os.material_name,
    parent_category_name,
    nvl(rp.peak_sales,0) as high_hist_sales,
    rp.peak_date,
    nvl(rv.valley_sales,0) as low_hist_sales,
    rv.valley_date,
    -- 新增字段：取 peak_sales 和 valley_sales 的最大值
    GREATEST(
        COALESCE(rp.peak_sales, 0), 
        COALESCE(rv.valley_sales, 0)
    ) AS max_sales
FROM
    openstore os
LEFT JOIN
    recent_peak rp
ON
    os.pos_store_id = rp.shop_id
    AND os.material_code = rp.material_code
LEFT JOIN
    recent_valley rv
ON
    os.pos_store_id = rv.shop_id
    AND os.material_code = rv.material_code
GROUP BY     
    os.pos_store_id,
    os.shop_name,
    os.material_code,
    os.material_name,
    parent_category_name,
    rp.peak_sales,
    rp.peak_date,
    rv.valley_sales,
    rv.valley_date
)

INSERT OVERWRITE TABLE alg_prd.ads_algo_store_material_yesterday_sales_df PARTITION (ds = '${today}')

select pos_store_id,shop_name,a.material_code,material_name,parent_category_name,
high_hist_sales,low_hist_sales,max_sales,
nvl(avg_hight_dailysales,0) as avg_hight_dailysales,
nvl(avg_low_dailysales,0) as avg_low_dailysales,
nvl(c.change_amount,0) as yesterday_sales
from yest_sales a 
left join sell1 b 
on a.pos_store_id = b.shop_id 
and a.material_code = b.material_code
left join open1 as c 
on a.pos_store_id = c.shop_id 
and a.material_code = c.material_code
;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_store_material_yesterday_sales_df(
-- 	pos_store_id STRING COMMENT 'pos门店编码',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
--      parent_category_name STRING COMMENT '父项类别',
-- 	 high_hist_sales DOUBLE COMMENT '最近一个非节假日高峰销量',
-- 	 low_hist_sales STRING COMMENT '最近一个非节假日低峰销量',
-- 	 max_sales STRING COMMENT 'MAX(最近一个非节假日低峰销量,最近一个非节假日高峰销量)
-- ',
-- 	 avg_hight_dailysales DOUBLE COMMENT '高峰均销量',
-- 	 avg_low_dailysales DOUBLE COMMENT '低峰均销量',
--      yesterday_sales DOUBLE COMMENT '昨日销量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='策略昨日销量基础数据表');



WITH peak_dates AS (
    SELECT
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') AS use_date,
        date_attribute,
        festival_holiday
    FROM
        alg_prd.ads_alg_ieos_marketing_calendar_df
    WHERE
        ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
        AND REPLACE(SUBSTR(use_date, 1, 10), '-', '') <= '${today+29}'
        and REPLACE(SUBSTR(use_date, 1, 10), '-', '') >= '${today-1}'
)
,merge_date as (
    SELECT /*+ MAPJOIN(pd) */
    s.pos_store_id,
    s.shop_name,
    s.material_code,
    s.material_name,
    s.parent_category_name,
    nvl(s.high_hist_sales,0) as high_hist_sales,
    nvl(s.low_hist_sales,0) as low_hist_sales,
    nvl(s.max_sales,0) as max_sales,
    s.avg_hight_dailysales,
    s.avg_low_dailysales,
    nvl(s.yesterday_sales,0) as yesterday_sales,
    TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd') as yesterday,
    s.ds as order_date,
    pd.use_date,
    pd.festival_holiday,
    pd.date_attribute
FROM 
    alg_prd.ads_algo_store_material_yesterday_sales_df s
CROSS JOIN 
    peak_dates pd
WHERE 
    s.ds = '${today}'
    -- and shop_name = '杭州二十一店'
    -- and material_code = '4040470'
)
, calculated_sales as (
SELECT 
    pos_store_id,
    shop_name,
    material_code,
    material_name,
    parent_category_name,
    high_hist_sales,
    low_hist_sales,
    max_sales,
    avg_hight_dailysales,
    avg_low_dailysales,
    yesterday_sales,
    yesterday,
    p.date_attribute AS yes_date_attribute,
    p.festival_holiday AS yes_festival_holiday,
    order_date,
    a.use_date,
    a.festival_holiday,
    a.date_attribute,
    CASE 
        WHEN parent_category_name = '酒水' THEN yesterday_sales
        ELSE 
            CASE
                WHEN a.date_attribute = 2 AND p.date_attribute = 2 THEN low_hist_sales
                WHEN a.date_attribute = 1 AND p.date_attribute = 2 AND a.festival_holiday IS NULL THEN max_sales
                WHEN a.date_attribute = 1 AND p.date_attribute = 2 AND a.festival_holiday IS NOT NULL THEN high_hist_sales
                WHEN a.date_attribute = 2 AND p.date_attribute = 1 AND p.festival_holiday IS NULL THEN low_hist_sales
                WHEN a.date_attribute = 1 AND a.festival_holiday IS NULL AND p.date_attribute = 1 AND p.festival_holiday IS NULL THEN max_sales
                WHEN a.date_attribute = 1 AND a.festival_holiday IS NOT NULL AND p.date_attribute = 1 AND p.festival_holiday IS NULL THEN high_hist_sales
                WHEN a.date_attribute = 2 AND p.date_attribute = 1 AND p.festival_holiday IS NOT NULL THEN low_hist_sales
                WHEN a.date_attribute = 1 AND a.festival_holiday IS NOT NULL AND p.date_attribute = 1 AND p.festival_holiday IS NOT NULL THEN yesterday_sales
                WHEN a.date_attribute = 1 AND a.festival_holiday IS NULL AND p.date_attribute = 1 AND p.festival_holiday IS NOT NULL THEN max_sales
            END
    END AS calculated_sales
FROM merge_date a
LEFT JOIN peak_dates p ON a.yesterday = p.use_date
)

INSERT OVERWRITE TABLE alg_prd.ads_algo_store_material_strategy_his_sales_df PARTITION (ds = '${today}')
select pos_store_id,shop_name,material_code,material_name,parent_category_name,high_hist_sales,
    low_hist_sales,
    max_sales,
    avg_hight_dailysales,
    avg_low_dailysales,
    order_date,
    yesterday_sales,
to_json(map_agg(use_date,calculated_sales)) as strategy_his_sales
from calculated_sales
GROUP BY pos_store_id,shop_name,material_code,material_name,parent_category_name,order_date,yesterday_sales,high_hist_sales,
    low_hist_sales,
    max_sales,
    avg_hight_dailysales,
    avg_low_dailysales
    ;



--     CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_store_material_strategy_his_sales_df(
-- 	pos_store_id STRING COMMENT 'pos门店编码',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 parent_category_name STRING COMMENT '父项类别',
-- 	 high_hist_sales DOUBLE COMMENT '最近一个非节假日高峰销量',
-- 	 low_hist_sales STRING COMMENT '最近一个非节假日低峰销量',
-- 	 max_sales STRING COMMENT 'MAX(最近一个非节假日低峰销量,最近一个非节假日高峰销量)\n',
-- 	 avg_hight_dailysales DOUBLE COMMENT '高峰均销量',
-- 	 avg_low_dailysales DOUBLE COMMENT '低峰均销量',
--      order_date STRING COMMENT '订单日期',
-- 	 yesterday_sales DOUBLE COMMENT '昨日销量',
--      strategy_his_sales STRING COMMENT '历史销量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='策略昨日销量推送后端数据表');