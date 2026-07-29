--@exclude_input=argo_2.src_yc_shop_hf
--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di
--@exclude_input=cmdm.dim_date_ya
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=argo_2.dwd_forecast_dish_sale_ratio_basedata_df
--@exclude_input=argo_2.dwd_dish_level_ABC_df
--odps sql 
--********************************************************************--
--create time:2025-10-20 10:31:12
--********************************************************************--
--暂时不输出
create table if not EXISTS argo_2.dwd_dish_new_final_df(
    pos_store_id STRING COMMENT 'pos门店id',
    store_code STRING COMMENT '门店编码',
    dish_type_children_code STRING COMMENT '菜品分类',
    dish_code STRING COMMENT '菜品编码',
    dish_unicode STRING COMMENT '菜品唯一编码',
    forecast_date STRING COMMENT '预测日期',
    forecast_qty STRING COMMENT '预测销量',
    calc_log STRING COMMENT '预测销量',
    `version` STRING COMMENT '版本号'
)
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='新品预测店品表');


CREATE TABLE IF NOT EXISTS argo_2.dwd_forecast_dish_sale_model_df(
    pos_store_id STRING COMMENT 'pos门店id',
	store_code STRING COMMENT '门店编码',
	 dish_unicode STRING COMMENT '菜品唯一编码',
	 forecast_date STRING COMMENT '预测日期',
	 forecast_qty STRING COMMENT '预测销量',
	 calc_log STRING COMMENT '预测销量',
	 `version` STRING COMMENT '版本号'
) 
PARTITIONED BY (ds STRING,
	 `source` STRING COMMENT '类型：hw/lgbm等') 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品销量预测模型表');


WITH t_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),1,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),1,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'工作日' AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),2,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),2,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'工作日' AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),3,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),3,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'工作日' AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),4,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),4,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'工作日' AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),5,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),5,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'工作日' AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),6,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),6,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'周末'   AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),7,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),7,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'周末'   AS lx UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),8,'dd'),'yyyymmdd') AS forecast_date,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(${bizdate},'yyyymmdd'),8,'dd'),'yyyymmdd'),'yyyymmdd')) AS wk,'1' AS flog,'周末'   AS lx
),
tb AS (
    SELECT pos_store_id,
        dish_type_children_code,
        SUM(sale_quantity) / COUNT(1) / 7 AS qty
    FROM argo_2.dwd_dish_level_ABC_df
    WHERE ws = MAX_PT('argo_2.dwd_dish_level_ABC_df')
    AND is_abc = 'B'
    GROUP BY pos_store_id, dish_type_children_code
),
details AS (
    SELECT t.*,
         ROW_NUMBER() OVER(PARTITION BY t.pos_store_id, t.dish_unicode ORDER BY t.ds) AS rn
    FROM (
        SELECT a.pos_store_id,a.store_code,
            a.area_city_id AS city_id,
            a.dish_unicode,
            c.category_id AS dish_type_children_code,
            c.category_name AS dish_type_children_name,
            a.ds,
            d.day_of_week AS weekday,
            CASE
            WHEN d.is_working_day = 1 THEN
            '工作日'
            WHEN d.is_working_day = 0 AND d.is_holiday = 0 THEN
            '周末'
            ELSE
            '周末'
            END AS day_type,
            a.sale_quantity,
            COUNT(1) OVER(PARTITION BY a.pos_store_id, a.dish_unicode) AS sale_days
        FROM (
            select *
            from argo_2.dwd_forecast_dish_sale_ratio_basedata_df
            where ds >= TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 34), 'yyyymmdd')
                AND ds <= '${bizdate}'
        ) a
        LEFT JOIN cmdm.dim_itm_dish b
        ON b.ds = a.ds
            AND b.pos_store_id = a.pos_store_id
            AND b.dish_unicode = a.dish_unicode
            AND b.is_delete = 'N'
            AND b.is_sale = 'Y'
        LEFT JOIN argo_2.dwd_dish_basck_classify_df c
        ON c.ds = '${bizdate}'
            AND b.pos_store_id = c.pos_store_id
            AND b.dish_code = c.dish_code
        LEFT JOIN cmdm.dim_date_ya d
        ON TO_CHAR(d.date_time, 'yyyymmdd') = a.ds 
    ) t
    WHERE t.sale_days < 35
),
hist_sales AS (
    SELECT a.pos_store_id,
         a.dish_unicode,
         a.day_type,
         AVG(a.sale_quantity) AS mean_sales
    FROM details a
   WHERE a.ds >= TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 14), 'yyyymmdd')
   GROUP BY a.pos_store_id,a.dish_unicode, a.day_type
),
store_dish_type_sales AS (
    SELECT a.pos_store_id,
         a.dish_type_children_code,
         a.day_type,
         AVG(a.sale_quantity) AS mean_sales
    FROM details a
    WHERE a.rn <= 14
    GROUP BY a.pos_store_id,a.dish_type_children_code, a.day_type
),
city_dish_type_sales AS
 (SELECT a.city_id,
         a.dish_type_children_code,
         a.day_type,
         AVG(a.sale_quantity) AS mean_sales
    FROM details a
   WHERE a.rn <= 14
   GROUP BY a.city_id, a.dish_type_children_code, a.day_type),
new_old_store as (
    select store_code,store_old_code,pos_store_id
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
),
--回抽新品列表
hc AS (
    select 
        COALESCE(t2.store_code,t3.store_code) as store_code,
        COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id,
        dish_code,dish_unicode,re_dish_unicode,dish_type_children_code,qty_a,qty_b,qty_c,
        standard_name,yy_abc,abs_buffer,area_city_id,abc_qty,flog
    from 
    (
        SELECT a.store_code,
            a.dish_code,
            a.dish_unicode,
            a.re_dish_unicode,
            a.dish_type_children_code,
            a.qty_a,
            a.qty_b,
            a.qty_c,
            a.standard_name,
            a.yy_abc,
            a.abs_buffer,
            a.area_city_id,
            DECODE(a.yy_abc, 'A', a.qty_a, 'B', a.qty_b, 'C', a.qty_c) *
            NVL(a.abs_buffer, 1) AS abc_qty,
            '1' AS flog
        FROM argo_2.src_feishu_dwd_dish_new_df a
        WHERE a.ds = MAX_PT('argo_2.src_feishu_dwd_dish_new_df')
    ) t1
    left join new_old_store t2
    on t1.store_code = t2.store_code
    left join new_old_store t3
    on t1.store_code = t3.store_old_code
),
----1---历史有过销量的新品数据---------------------
--------历史18个月新品销量数据-店维度--------------
qty_18_st_old AS (
    SELECT a.pos_store_id,
        a.store_code,
        a.adb_time,
        WEEKDAY(TO_DATE(a.adb_time, 'yyyymmdd')) AS wk,
        hc.dish_code,
        hc.dish_unicode,
        hc.area_city_id,
        hc.dish_type_children_code,
        a.real_qty
    FROM (
        select COALESCE(t2.store_code,t3.store_code) as store_code,
            COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id,
            adb_time,real_qty,dish_unicode
        from (
            select store_code,adb_time,real_qty,dish_unicode
            from alg_prd.ads_forecast_dish_sale_evaluation_di
            where ds >= '${bizdate_540}'
                AND real_qty > 0
                AND model = 'final'
        ) t1
        left join new_old_store t2
        on t1.store_code = t2.store_code
        left join new_old_store t3
        on t1.store_code = t3.store_old_code
    ) a
    JOIN hc
    ON a.pos_store_id = hc.pos_store_id
        AND a.dish_unicode = hc.dish_unicode
    
),
qty_18_st AS (
    SELECT pos_store_id,
       dish_type_children_code,
       dish_code,
       dish_unicode,
       SUM(real_qty) / COUNT(1) AS qty_wk,
       1 AS fl
    FROM qty_18_st_old
    GROUP BY pos_store_id, dish_code, dish_unicode, dish_type_children_code
),
-------历史18个月新品销量数据 城市维度
qty_18_ct_old AS (
    SELECT a.pos_store_id,
        a.adb_time,
        WEEKDAY(TO_DATE(a.adb_time, 'yyyymmdd')) AS wk,
        a.dish_code,
        a.dish_unicode,
        b.city_code as area_city_id,
        a.real_qty
    FROM (
        select COALESCE(t2.store_code,t3.store_code) as store_code,
            COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id,
            adb_time,dish_code,dish_unicode,real_qty
        from (
            select store_code,adb_time,dish_code,dish_unicode,real_qty
            from alg_prd.ads_forecast_dish_sale_evaluation_di
            where ds >= '${bizdate_540}'
                AND ds <= '${bizdate_14}'
                AND model = 'final'
                AND real_qty > 0
        ) t1
        left join new_old_store t2
        on t1.store_code = t2.store_code
        left join new_old_store t3
        on t1.store_code = t3.store_old_code
    ) AS a
    JOIN argo_2.src_yc_shop_hf AS b
    ON a.pos_store_id = b.pos_id
        AND b.ds = MAX_PT('argo_2.src_yc_shop_hf')
    WHERE 
         EXISTS (SELECT 1
                FROM hc
                WHERE a.dish_unicode = hc.dish_unicode
                AND b.city_code = hc.area_city_id)
        
),
qty_18_ct_new AS (
    SELECT area_city_id, dish_unicode, SUM(real_qty) / COUNT(1) AS qty_wk
    FROM qty_18_ct_old
    GROUP BY area_city_id, dish_unicode
),
qty_18_ct AS (
    SELECT hc.pos_store_id,
        hc.dish_type_children_code,
        hc.dish_code,
        hc.dish_unicode,
        qty_wk,
        2 fl
    FROM hc
    JOIN qty_18_ct_new AS b
    ON hc.area_city_id = b.area_city_id
        AND hc.dish_unicode = b.dish_unicode
),
ls_hb AS (
    SELECT pos_store_id,
       dish_type_children_code,
       dish_code,
       dish_unicode,
       qty_wk,
       fl,
       row_number() OVER(PARTITION BY pos_store_id, dish_unicode ORDER BY fl ASC) AS rn
    FROM (
        SELECT pos_store_id,
               dish_type_children_code,
               dish_code,
               dish_unicode,
               qty_wk,
               fl
        FROM qty_18_st
        UNION
        SELECT pos_store_id,
               dish_type_children_code,
               dish_code,
               dish_unicode,
               qty_wk,
               fl
          FROM qty_18_ct
    )
),
history_rew AS (
    SELECT pos_store_id,
        dish_type_children_code,
        dish_code,
        dish_unicode,
        qty_wk,
        fl
    FROM ls_hb
    WHERE rn = 1
),
------------------------------------
-------2-------------纯新品--------------------
--替换物料
th_dish AS (
    SELECT a.pos_store_id,
        hc.dish_code,
        hc.dish_type_children_code,
        hc.dish_unicode,
        a.dish_unicode AS re_dish_unicode,
        a.forecast_qty,
        a.ds,
        '新品预测' AS calc_log,
        'dish_new_v2' AS version,
        2 AS desc_l
    FROM (
        select COALESCE(t2.store_code,t3.store_code) as store_code,
            COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id,
            dish_unicode,forecast_qty,ds
        from 
        (
            select store_code,dish_unicode,forecast_qty,ds
            from alg_prd.ads_forecast_dish_sale_evaluation_di
            WHERE ds > '${bizdate}'
                AND model = 'final'
        ) t1
        left join new_old_store t2
        on t1.store_code = t2.store_code
        left join new_old_store t3
        on t1.store_code = t3.store_old_code
    ) AS a
    INNER JOIN hc
    ON a.pos_store_id = hc.pos_store_id
        AND a.dish_unicode = hc.re_dish_unicode   
),
--昨日销量
zr_qty AS (
    SELECT pos_store_id, dish_unicode, sale_quantity, ds
    FROM argo_2.dwd_forecast_dish_sale_ratio_basedata_df --原始13类菜品
    WHERE ds = '${bizdate}'
    UNION
    SELECT pos_store_id, 'pg_' || dish_unicode, SUM(real_qty) AS real_qty, ds
    FROM argo_2.dwd_forecast_dish_package_new_df --活动套餐预测全部菜品
    WHERE ds = '${bizdate}'
    AND type = 'details'
    GROUP BY pos_store_id, dish_unicode, ds
    UNION
    SELECT pos_store_id, dish_unicode, sale_quantity, ds
    FROM argo_2.dwd_forecast_dish_sale_pocket_basedata_df --兜底全部菜品
    WHERE ds = '${bizdate}'
),
--新品昨日销量
zr_qty_new AS (
    SELECT a.pos_store_id,
        a.dish_unicode,
        a.sale_quantity,
        a.ds,
        WEEKDAY(TO_DATE(a.ds, 'yyyymmdd')) AS wk
    FROM zr_qty AS a
    JOIN hc
    ON a.pos_store_id = hc.pos_store_id
        AND a.dish_unicode = hc.dish_unicode
),
----------------------------------------------------------------------------
----运营替换ABC品
new_1 AS (
    SELECT a.pos_store_id,
        a.store_code,
        a.dish_code,
        a.dish_unicode,
        a.dish_type_children_code,
        CASE
            WHEN b.mean_sales IS NULL THEN
            c.mean_sales
            ELSE
            b.mean_sales * 0.6 + c.mean_sales * 0.4
        END AS qty,
        '新品预测' AS calc_log,
        'dish_new_v2' AS version,
        '1' AS flog,
        CASE
            WHEN b.mean_sales IS NULL THEN
            2
            ELSE
            1
        END AS fl
    FROM (
        select COALESCE(t2.store_code,t3.store_code) as store_code,
            COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id,
            dish_code,dish_unicode,dish_type_children_code
        from (
            select *
            from alg_prd.dwd_dish_new_df
            WHERE ds = '${bizdate}'
        ) t1
        left join new_old_store t2
        on t1.store_code = t2.store_code
        left join new_old_store t3
        on t1.store_code = t3.store_old_code
    ) a
    LEFT JOIN hc
        ON a.pos_store_id = hc.pos_store_id
    AND a.dish_unicode = hc.dish_unicode
    JOIN tb
        ON a.pos_store_id = tb.pos_store_id
    AND a.dish_type_children_code = tb.dish_type_children_code
    LEFT JOIN hist_sales b
        ON b.pos_store_id = a.pos_store_id
    AND b.dish_unicode = a.dish_unicode
    LEFT JOIN store_dish_type_sales c
        ON c.pos_store_id = a.pos_store_id
    AND c.dish_type_children_code = a.dish_type_children_code
    LEFT JOIN city_dish_type_sales d
        ON d.city_id = hc.area_city_id
    AND d.dish_type_children_code = a.dish_type_children_code
    
),
-----------------------------
----运营替换ABC品和历史销量平滑
abc_hist AS (
        SELECT a.pos_store_id
              ,a.dish_code
              ,a.dish_unicode
              ,a.dish_type_children_code
              ,IF(history_rew.qty_wk > 0,((history_rew.qty_wk*4)+a.qty)/5,a.qty) AS qty
              ,a.calc_log
              ,a.version
              ,a.flog
              ,1 AS fl
        FROM new_1 AS a
        JOIN history_rew
               ON a.pos_store_id = history_rew.pos_store_id
              AND a.dish_unicode = history_rew.dish_unicode
)
,hist_yh AS (
        SELECT pos_store_id
            ,dish_code
            ,dish_unicode
            ,dish_type_children_code
            ,qty
            ,calc_log || nvl(fl,'无') || '(1为历史有销量，2为纯新品)' AS calc_log
            ,version
            ,flog
            ,fl
        FROM (SELECT pos_store_id
                    ,dish_code
                    ,dish_unicode
                    ,dish_type_children_code
                    ,qty
                    ,calc_log
                    ,version
                    ,flog
                    ,fl
                    ,row_number() OVER (PARTITION BY pos_store_id, dish_unicode ORDER BY fl ASC) AS rn
                FROM (SELECT pos_store_id
                            ,dish_code
                            ,dish_unicode
                            ,dish_type_children_code
                            ,qty
                            ,calc_log
                            ,version
                            ,flog
                            ,fl
                        FROM abc_hist
                        UNION ALL
                        SELECT pos_store_id
                            ,dish_code
                            ,dish_unicode
                            ,dish_type_children_code
                            ,qty
                            ,calc_log
                            ,version
                            ,flog
                            ,fl
                        FROM new_1)
                )
            WHERE rn = 1
)
----2.有昨日销量平滑
,new_2 AS (
        SELECT a.pos_store_id
              ,a.dish_code
              ,a.dish_unicode
              ,IF(zr_qty_new.sale_quantity > 0,((zr_qty_new.sale_quantity*4)+a.qty)/5,a.qty) AS qty
              ,a.calc_log
              ,a.version
              ,a.flog
              ,a.dish_type_children_code
              ,zr_qty_new.wk
        FROM hist_yh AS a
        LEFT JOIN zr_qty_new
               ON a.pos_store_id = zr_qty_new.pos_store_id
              AND a.dish_unicode = zr_qty_new.dish_unicode
)
----增加未来7天预测
,new_2_7 AS (
        SELECT a.pos_store_id
            ,a.dish_code
            ,a.dish_unicode
            ,CASE 
                WHEN a.wk IN ('0','1','2','3') AND t_date.wk IN ('0','1','2','3') THEN a.qty
                WHEN a.wk IN ('0','1','2','3') AND t_date.wk IN ('4','5','6') THEN a.qty*1.2
                WHEN a.wk IN ('4','5','6') AND t_date.wk IN ('0','1','2','3') THEN a.qty*0.7
                WHEN a.wk IN ('4','5','6') AND t_date.wk IN ('4','5','6') THEN a.qty
                WHEN a.wk IS NULL AND t_date.wk IN ('0','1','2','3') THEN a.qty*0.7
                WHEN a.wk IS NULL AND t_date.wk IN ('4','5','6') THEN a.qty*1.2
                ELSE a.qty
            END qty
            ,a.calc_log
            ,a.version
            ,t_date.forecast_date
            ,a.dish_type_children_code
            --,a.wk
            --,t_date.wk
            ,1 AS desc_l
        FROM new_2 AS a
        JOIN t_date
        ON a.flog = t_date.flog
)
----3.平滑后与替代菜品合并
,new_z AS (
        SELECT pos_store_id
              ,dish_type_children_code
              ,dish_code
              ,dish_unicode
              ,forecast_date
              ,forecast_qty
              ,calc_log
              ,version
              ,row_number() OVER (PARTITION BY pos_store_id, forecast_date,dish_unicode ORDER BY desc_l DESC) AS rn
              ,desc_l
        FROM (SELECT pos_store_id
                ,dish_type_children_code
                ,dish_code
                ,dish_unicode
                ,ds AS forecast_date
                ,forecast_qty
                ,calc_log
                ,version
                ,desc_l
            FROM th_dish
            UNION 
            SELECT pos_store_id
                ,dish_type_children_code
                ,dish_code
                ,dish_unicode
                ,forecast_date
                ,qty AS forecast_qty
                ,calc_log
                ,version
                ,desc_l
            FROM new_2_7)
)
,final_data as (
    SELECT 
        a.pos_store_id,
        a.dish_type_children_code,
        a.dish_code,
        a.dish_unicode,
        a.forecast_date,
        a.forecast_qty,
        IF(hc.re_dish_unicode IS NOT NULL,
        '新品预测3(1为历史有销量，2为纯新品，3为有对标品)',
        a.calc_log) AS calc_log,
        a.version
    FROM new_z AS a
    LEFT JOIN hc
        ON a.pos_store_id = hc.pos_store_id
        AND a.dish_unicode = hc.re_dish_unicode
    LEFT ANTI JOIN alg_prd.ods_algo_dish_new_is_regard_di c
        ON c.ds = MAX_PT('alg_prd.ods_algo_dish_new_is_regard_di')
        AND c.is_regard = '不关注'
        AND a.dish_code = c.dish_code
    LEFT ANTI JOIN (
        select COALESCE(t2.store_code,t3.store_code) as store_code,
            COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id,
            dish_unicode
        from (
            select *
            from argo_2.src_feishu_dwd_dish_new_df
            where ds = MAX_PT('argo_2.src_feishu_dwd_dish_new_df')
                AND yxj = '不关注'
                AND dish_code <> '90002923'
        ) t1
        left join new_old_store t2
        on t1.store_code = t2.store_code
        left join new_old_store t3
        on t1.store_code = t3.store_old_code
    ) d
    ON  a.pos_store_id = d.pos_store_id
        AND a.dish_unicode = d.dish_unicode
    WHERE rn = 1
)





INSERT OVERWRITE TABLE argo_2.dwd_dish_new_final_df PARTITION(ds = '${bizdate}')
select 
    t1.pos_store_id,
    t2.store_code,
    dish_type_children_code,
    dish_code,
    dish_unicode,
    forecast_date,
    forecast_qty,
    calc_log,
    version
from final_data t1
left join new_old_store t2
on t1.pos_store_id = t2.pos_store_id
;





INSERT OVERWRITE TABLE argo_2.dwd_forecast_dish_sale_model_df PARTITION(ds = '${bizdate}', source = 'dish_new_v2')
  SELECT 
        pos_store_id,
        store_code,
         dish_unicode,
         forecast_date,
         forecast_qty,
         calc_log,
         version
    FROM argo_2.dwd_dish_new_final_df
   WHERE ds = '${bizdate}';
