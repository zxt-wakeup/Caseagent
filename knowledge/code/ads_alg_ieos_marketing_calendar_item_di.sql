--@exclude_input=uds.ads_trd_second_brand_bus_report_di
--@exclude_input=argo_2.src_ieos_marketing_calendar_df
--@exclude_input=edw_prd.dwd_trd_pos_bill_di
--odps sql 
--********************************************************************--
--create time:2025-09-25 10:15:09
--********************************************************************--
with real_table1 as (
SELECT 
    store_code
    ,store_name
    ,REPLACE(SUBSTR(busi_date, 1, 10), '-', '') as busi_date
    ,SUM(qty) AS real_qty
FROM (
    SELECT 
        nvl(b.store_code,a.store_code) as store_code
        ,nvl(b.store_name,a.store_name) as store_name
        ,busi_date
        ,NVL(busi_table_cou,0) AS qty
        ,a.ds
    FROM edw_prd.dwd_trd_pos_bill_di a
    left join (   
                select * from argo_2.ads_algo_gyl_base_organization_day_df
                where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                ) b
                on a.store_code = b.store_old_code
    WHERE a.ds>=TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 42),
                                 'yyyymmdd')
    AND a.ds<=TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 1),
                                 'yyyymmdd')
    and a.pay_status=2  
    )
GROUP BY 
    store_code
    ,store_name
    ,REPLACE(SUBSTR(busi_date, 1, 10), '-', '')
)

-- 焰请门店实际桌数
,real_table2 as (
    select busi_date,b.ps_code as store_code,a.shop_name,sum(table_num_in) as real_qty from uds.ads_trd_second_brand_bus_report_di a 
    left join argo_2.src_yc_shop_hf b 
    on a.shop_id = b.third_party_shop
where  a.ds>=TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 42),
                                 'yyyymmdd')
    AND a.ds<=TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 1),
                                 'yyyymmdd')
and brand_name = '焰请烤肉'
AND b.ds = MAX_PT('argo_2.src_yc_shop_hf')
GROUP BY busi_date,b.ps_code,a.shop_name
)
,real_table as (
select store_code,store_name,busi_date,real_qty from real_table1
union all 
select store_code,shop_name,busi_date,real_qty from real_table2
)
,details AS
 (SELECT a.store_code,
         a.busi_date,
         b.week_day,
         b.use_date,
         b.date_attribute,
         a.real_qty AS table_num,
         ROW_NUMBER() OVER(PARTITION BY a.store_code, b.week_day ORDER BY b.use_date DESC) AS rn
    FROM real_table a 
    INNER JOIN (
        SELECT TO_CHAR(use_date,'yyyymmdd') use_date,week_day,date_attribute,sales_blacklist
        FROM argo_2.src_ieos_marketing_calendar_df
        WHERE ds = '${today}' AND nvl(sales_blacklist,0)=0 
      ) b
      ON b.use_date = a.busi_date
)

-- 火锅店+烤肉店 高峰桌数、低峰桌数
,basetable AS
 (SELECT a.store_code,
         CAST(ROUND(SUM(IF(a.date_attribute=2, a.table_num, 0)) /
                  SUM(IF(a.date_attribute=2, 1, 0)),0) AS INT) AS table_num_min
         ,CAST(ROUND(SUM(IF(a.date_attribute=1, a.table_num, 0)) /
                  SUM(IF(a.date_attribute=1, 1, 0)),0) AS INT) AS table_num_max
    FROM details a
   WHERE a.rn <= 2
   GROUP BY a.store_code
)

,
t1 AS
 (SELECT a.store_code,
         a.ds,
         a.forecast_qty,
         use_date,
         week_day,
         date_attribute,
         festival_holiday,
         c.store_name ,
         c.pos_store_id ,
         c.nation_name,
         c.city_code,
         c.city_name,
         c.city_level,
         c.prov_name as pro_name,
         c.prov_code as pro_id,
         c.yc_brand_name,
         c.yc_brand_code,
         c.manager_region_name dept,
         c.area
    FROM (SELECT nvl(d.store_code,a.store_code) as store_code,
                 a.ds,
                 SUM(a.forecast_qty) AS forecast_qty
            FROM alg_prd.ads_forecast_table_evaluation_di a

             left join (   
                select * from argo_2.ads_algo_gyl_base_organization_day_df
                where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                ) d 
                on a.store_code = d.store_old_code
            WHERE a.ds >= '${today}'
            AND a.model = 'final' and forecast_qty>0 
            GROUP BY nvl(d.store_code, a.store_code), a.ds
            union all 
            select store_code,forecast_date,sum(forecast_qty) as forecast_qty
            from argo_2.dwd_algo_table_forecast_day_di
            where ds = MAX_PT('argo_2.dwd_algo_table_forecast_day_di')
            group by store_code,forecast_date
           ) a
    LEFT JOIN (
        SELECT TO_CHAR(use_date, 'yyyymmdd') use_date
            ,week_day,date_attribute
            ,festival_holiday
        FROM argo_2.src_ieos_marketing_calendar_df
        WHERE ds = '${today}') b
      ON b.use_date = a.ds
    LEFT JOIN (
        select * from argo_2.ads_algo_gyl_base_organization_day_df
        where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    ) c 
    ON a.store_code = c.store_code 
    -- LEFT JOIN 
    -- (
    --     SELECT shop_id,area FROM 
    --     udi.ods_chain_scm_white_shop_list_receive_df
    --     WHERE ds=MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
    -- ) d ON c.pos_store_id = d.shop_id
)

,category as (
    SELECT '115' as category_id,'火锅底料' as category_name,1 flg
    UNION 
    SELECT '111' as category_id,'常温' as category_name,1 flg
    UNION 
    SELECT '112' as category_id,'果蔬' as category_name,1 flg
    UNION 
    SELECT '110' as category_id,'保鲜' as category_name,1 flg
    UNION 
    SELECT 'C25A97FCD00000008E0000000035700A' as category_id,'酒水' as category_name,1 flg
    UNION 
    SELECT '113' as category_id,'冷冻' as category_name,1 flg
    UNION
    SELECT '114' as category_id,'杂货' as category_name,1 flg
    UNION
    SELECT '116' as category_id,'手作饮品类' as category_name,1 flg
    UNION
    SELECT '118' as category_id,'员工餐' as category_name,1 flg
    UNION
    SELECT '124' as category_id,'粮油干货' as category_name,1 flg
    UNION
    SELECT '125' as category_id,'日常杂货' as category_name,1 flg
    UNION
    SELECT 'C25A97FCD40000008E00000000357005' as category_id,'其他' as category_name,1 flg
),
base_category as (
    SELECT b.*,a.category_id,a.category_name from category a
    LEFT JOIN (select store_code,
         ds,
         forecast_qty,
         use_date,
         week_day,
         date_attribute,
         festival_holiday,
         store_name ,
        city_code,
        city_name,
        city_level,
        dept,
        area,
         pos_store_id ,
         nation_name,
         pro_name ,
         yc_brand_name,
         yc_brand_code,
         1 flg from t1) b ON a.flg=b.flg
),
base AS
 (SELECT 
    DATE(TO_DATE(a.ds, 'yyyymmdd')) AS use_date,
    a.pos_store_id,
    a.store_code,
    store_name,
    city_code,
    city_name,
    city_level,
    dept,
    area,
    yc_brand_name,
    yc_brand_code,
    CAST(b.table_num_min AS INT) low_tables,
    CAST(b.table_num_max AS INT) high_tables,
    CAST(a.forecast_qty AS INT) calculate_tables,
    category_id,
    category_name,
    case when nvl(a.festival_holiday,'')<>'' then forecast_qty/b.table_num_max
        else 1 end festival_holiday_num,
    NULL operation_num,
    NULL create_time,
    NULL create_name,
    NULL update_time,
    NULL update_name
    FROM base_category a
    LEFT JOIN basetable b
     ON b.store_code = a.store_code
)
,today_data AS (
    SELECT 
        use_date,
        base.pos_store_id,
        base.store_code,
        base.store_name,
        city_code,
        city_name,
        city_level,
        dept,
        area,
        yc_brand_name,
        yc_brand_code,
        low_tables,
        high_tables,
        calculate_tables,
        category_id,
        category_name,
        festival_holiday_num,
        NULL operation_num,
        NULL create_time,
        NULL create_name,
        NULL update_time,
        NULL update_name
    FROM base
    INNER JOIN 
    (
        select pos_store_id,store_name from argo_2.ads_algo_gyl_base_organization_day_df
        WHERE ds=MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
        GROUP BY pos_store_id,store_name
    )openstore ON base.pos_store_id = openstore.pos_store_id
    GROUP BY use_date,
         base.pos_store_id,
         base.store_code,
         base.store_name,
        city_code,
        city_name,
        city_level,
        dept,
        area,
         low_tables,
         high_tables,
         calculate_tables,
         category_id,
         category_name,
         festival_holiday_num,
        yc_brand_name,
        yc_brand_code
)

,future_data AS (
    SELECT 
        a.use_date,
        pos_store_id,
        store_code,
        store_name,
        city_code,
        city_name,
        city_level,
        dept,
        area,
        yc_brand_name,
        yc_brand_code,
        null low_tables,
        null high_tables,
        null calculate_tables,
        category_id,
        category_name,
        1.0 festival_holiday_num,
        NULL operation_num,
        NULL create_time,
        NULL create_name,
        NULL update_time,
        NULL update_name
    FROM (
        SELECT use_date,1 as flg FROM argo_2.src_ieos_marketing_calendar_df
        WHERE ds = '${today}' and TO_CHAR(use_date,'yyyymmdd')>'${today}'
    )a 
    LEFT JOIN (
        SELECT *,1 as flg
        FROM today_data
        WHERE TO_CHAR(use_date,'yyyymmdd') ='${today}'
    )b ON a.flg = b.flg
)
INSERT OVERWRITE TABLE argo_2.ads_alg_ieos_marketing_calendar_item_di PARTITION (ds = '${today}')
select * from 

(SELECT 
        use_date,
        pos_store_id,
        store_code,
        store_name,
        city_code,
        city_name,
        nvl(city_level,'暂无') as city_level,
        nvl(dept,'未关联到') as dept,
        area,
        yc_brand_name,
        yc_brand_code,
        low_tables,
        high_tables,
        calculate_tables,
        category_id,
        category_name,
        festival_holiday_num,
        operation_num,
        create_time,
        create_name,
        update_time,
        update_name
FROM 
today_data
UNION
SELECT  use_date,
        pos_store_id,
        store_code,
        store_name,
        city_code,
        city_name,
        nvl(city_level,'暂无') as city_level,
        nvl(dept,'未关联到') as dept,
        area,
        yc_brand_name,
        yc_brand_code,
        low_tables,
        high_tables,
        calculate_tables,
        category_id,
        category_name,
        festival_holiday_num,
        operation_num,
        create_time,
        create_name,
        update_time,
        update_name FROM future_data a 
LEFT ANTI JOIN today_data b ON a.use_date = b.use_date
)

;



INSERT OVERWRITE TABLE argo_2.ads_alg_ieos_marketing_calendar_df PARTITION(ds = '${today}')
SELECT 
    a.use_date,
    a.week_day,
    a.festival_holiday,
    a.date_attribute,
    a.rest_day_status,
    a.sales_blacklist, 
    case when nvl(a.festival_holiday,'')<>'' and b.table_num_max_ratio is not null and yc_brand_code ='111' then b.table_num_max_ratio
        when nvl(a.festival_holiday,'')<>'' and b.table_num_max_ratio is null and yc_brand_code ='111' then a.festival_holiday_num
    else 1 end as festival_holiday_brand1,
    case when nvl(a.festival_holiday,'')<>'' and b.table_num_max_ratio is not null and yc_brand_code ='315' then b.table_num_max_ratio
        when nvl(a.festival_holiday,'')<>'' and b.table_num_max_ratio is null and yc_brand_code ='315' then a.festival_holiday_num
    else 1 end as festival_holiday_brand2,
    a.create_name,
    a.create_time,
    a.update_name,
    GETDATE() update_time,
    if(nvl(a.festival_holiday,'')<>'' and b.table_num_max_ratio>0,1,push_status) as push_status
FROM 
argo_2.src_ieos_marketing_calendar_df a
LEFT JOIN 
(   select
    use_date,yc_brand_code,SUM(calculate_tables)/SUM(high_tables) table_num_max_ratio
    from (
        select * from argo_2.ads_alg_ieos_marketing_calendar_item_di
        where ds='${today}' and category_id='110' and yc_brand_code = '111' ) a
    GROUP BY use_date,yc_brand_code
) b ON a.use_date=b.use_date
WHERE a.ds='${today}'

;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_alg_ieos_marketing_calendar_df(
-- 	use_date DATE COMMENT '使用日期',
-- 	 week_day STRING COMMENT '星期',
-- 	 festival_holiday STRING COMMENT '节假日',
-- 	 date_attribute INT COMMENT '日期属性,1:高峰,2:低峰',
-- 	 rest_day_status INT COMMENT '休息日,1:上班日,2:调休日',
-- 	 sales_blacklist INT COMMENT '销售黑名单1:是,0:否',
-- 	 festival_holiday_brand1 DECIMAL(38,18) COMMENT '主品牌节假日系数(算法推送)',
--      festival_holiday_brand2 DECIMAL(38,18) COMMENT '主品牌节假日系数(算法推送)',
-- 	 create_name STRING COMMENT '创建人',
-- 	 create_time DATETIME COMMENT '创建时间',
-- 	 update_name STRING COMMENT '更新人',
-- 	 update_time DATETIME COMMENT '更新时间',
-- 	 push_status INT COMMENT '推送状态'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='核查营销日历 ads');
-- DROP TABLE argo_2_dev.ads_algo_ieos_marketing_calendar_item_di;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_alg_ieos_marketing_calendar_item_di(
-- 	use_date DATE COMMENT '使用日期',
-- 	 pos_store_id STRING COMMENT '门店id',
--      store_code STRING COMMENT '门店code',
-- 	 store_name STRING COMMENT '门店名称',
--      city_code STRING COMMENT '城市code',
-- 	 city_name STRING COMMENT '城市名称',
--      city_level STRING COMMENT '城市级别',
--      dept STRING COMMENT '大区经理',
--      area STRING COMMENT '区域',
--     yc_brand_name STRING COMMENT '品牌名称',
--     yc_brand_code STRING COMMENT '品牌code',
-- 	 low_tables INT COMMENT '低峰桌数(算法推送)',
-- 	 high_tables INT COMMENT '高峰桌数(算法推送)',
-- 	 calculate_tables INT COMMENT '预测桌数(算法推送)',
-- 	 category_id STRING COMMENT '分类id',
-- 	 category_name STRING COMMENT '分类名称',
-- 	 festival_holiday_num DOUBLE COMMENT '节假日系数(算法推送)',
-- 	 operation_num DOUBLE COMMENT '运营系数',
-- 	 create_time DATETIME COMMENT '创建时间',
-- 	 create_name STRING COMMENT '创建人',
-- 	 update_time DATETIME COMMENT '更新时间',
-- 	 update_name STRING COMMENT '更新人'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='核查营销日历明细');
