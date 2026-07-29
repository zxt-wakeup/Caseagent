--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-05-07 14:42:06
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- CREATE TABLE IF NOT EXISTS uat.dwd_dish_hour_forecast_monitor_df_linshi LIFECYCLE 3 as 
-- CREATE TABLE IF NOT EXISTS argo_2.dwd_dish_hour_forecast_monitor_df(
--     city_name STRING COMMENT '城市名称',
--     pos_store_id STRING COMMENT '门店ID',
--     store_code STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
--     busi_date STRING COMMENT '业务日期',
--     forecast_date STRING COMMENT '预测日期',
--     date_type INT COMMENT '日期类型',
--     dish_unicode STRING COMMENT '菜品唯一编码',
--     dish_code STRING COMMENT '菜品编码',
--     dish_name STRING COMMENT '菜品名称',
--     standard_name STRING COMMENT '规格名称',
--     standard_code STRING COMMENT '规格编码',
--     hh INT COMMENT '小时',
--     hh_str STRING COMMENT '小时字符串显示，如09点-10点',
--     hour_sale_cnt BIGINT COMMENT '小时销售数量',
--     hour_real_qty BIGINT COMMENT '小时实际销售数量',
--     day_sale_cnt BIGINT COMMENT '日销售数量',
--     day_real_qty BIGINT COMMENT '日实际销售数量',
--     hour_sale_ratio DOUBLE COMMENT '小时销售占比',
--     dish_type_parent_code STRING COMMENT '父类菜品类型编码',
--     dish_type_parent_name STRING COMMENT '父类菜品类型名称',
--     dish_type_children_code STRING COMMENT '子类菜品类型编码',
--     dish_type_children_name STRING COMMENT '子类菜品类型名称',
--     hour_forecast_qty_raw DOUBLE COMMENT '小时预测数量（原始）',
--     history_hour_sale_cnt BIGINT COMMENT '历史小时销售数量',
--     history_day_sale_cnt BIGINT COMMENT '历史日销售数量',
--     ratio_source STRING COMMENT '占比来源',
--     category_name STRING COMMENT '菜品分类名称'
-- )
-- PARTITIONED BY (ds STRING COMMENT '分区日期')
-- STORED AS aliorc
-- TBLPROPERTIES ('comment'='小时监控表');
INSERT OVERWRITE TABLE argo_2.dwd_dish_hour_forecast_monitor_df PARTITION (ds = ${bizdate})
WITH pg AS 
(
    SELECT  t_parent.dish_code AS act_dish_code
            ,t_parent.dish_name AS act_dish_name
            ,t_child.dish_connect_stan_id
            ,t_child.store_code
            ,t_child.ds
            ,t_child.hh
            ,t_child.saleQuantity - t_child.retreatQuantity - t_child.freeQuantity - t_child.giftQuantity AS real_qty --实收数量
    FROM    (
                SELECT  order_dish_id -- parent_id
                        ,dish_code -- 菜品编码
                        ,MAX(dish_name) AS dish_name -- 菜品名称
                        ,ds
                FROM    edw_prd.dwd_trd_order_di
                WHERE   ds = '${bizdate}'
                AND     dish_type = '4' --AND ds <= '20230831'
                --AND store_code = '100644'
                AND     pos_id IN (
                            SELECT  pos_id
                            FROM    edw_prd.dwd_trd_pos_bill_di
                            WHERE   ds = '${bizdate}'
                            AND     pay_status = '2'
                        ) 
                GROUP BY order_dish_id
                         ,dish_code
                         ,ds
            ) AS t_parent
    INNER JOIN  (
                    SELECT  a.parent_id -- 父类id
                            ,a.dish_connect_stan_id
                            ,a.store_code
                            ,a.ds
                            ,CAST(SUBSTR(a.order_dish_time_ex,12,2) AS INT) AS hh
                            ,SUM(quantity) AS saleQuantity
                            ,SUM(IF(dish_abnormal_status = 'retreat',quantity,0)) AS retreatQuantity
                            ,SUM(IF(dish_abnormal_status = 'freeCharge',quantity,0)) AS freeQuantity
                            ,SUM(IF(dish_abnormal_status = 'gift',quantity,0)) AS giftQuantity
                    FROM    edw_prd.dwd_trd_order_di AS a
                    WHERE   a.ds = '${bizdate}'
                    AND     a.dish_type = '1'
                    AND     a.parent_id IS NOT NULL -- 只要套餐明细菜品
                    GROUP BY a.parent_id -- 父类id
                             ,a.dish_connect_stan_id
                             ,a.store_code
                             ,a.ds
                             ,CAST(SUBSTR(a.order_dish_time_ex,12,2) AS INT)
                    UNION
                    SELECT  a.parent_id -- 父类id
                            ,b.dish_connect_stan_id
                            ,b.store_code
                            ,b.ds
                            ,CAST(SUBSTR(a.order_dish_time_ex,12,2) AS INT) AS hh
                            ,SUM(b.quantity) AS saleQuantity
                            ,SUM(IF(b.dish_abnormal_status = 'retreat',b.quantity,0)) AS retreatQuantity
                            ,SUM(IF(b.dish_abnormal_status = 'freeCharge',b.quantity,0)) AS freeQuantity
                            ,SUM(IF(b.dish_abnormal_status = 'gift',b.quantity,0)) AS giftQuantity
                    FROM    edw_prd.dwd_trd_order_di AS a
                    LEFT JOIN edw_prd.dwd_trd_order_di AS b
                    ON      a.order_dish_id = b.parent_id
                    AND     a.store_code = b.store_code
                    AND     b.ds = '${bizdate}'
                    AND     b.parent_id IS NOT NULL -- 只要套餐明细菜品
                    AND     b.dish_type = '3'
                    WHERE   a.ds = '${bizdate}'
                    AND     a.parent_id IS NOT NULL -- 只要套餐明细菜品
                    AND     a.dish_type = '2' --AND a.order_dish_id = '5C03FABB68464F9C020040FF18BC0000'
                    --AND a.store_code = '108200'
                    GROUP BY b.parent_id -- 父类id
                             ,a.parent_id -- 父类id
                             ,b.dish_connect_stan_id
                             ,b.store_code
                             ,b.ds
                             ,CAST(SUBSTR(a.order_dish_time_ex,12,2) AS INT)
                ) t_child
    ON      t_parent.order_dish_id = t_child.parent_id
    AND     t_parent.ds = t_child.ds
)
,package_dish AS 
(
    -- 套餐菜品实际销量
    SELECT  a.pos_store_id --门店编码
            ,a.ds AS adb_time --业务日期
            ,b.hh
            ,a.dish_unicode --菜品唯一编码
            ,SUM(NVL(b.real_qty,0)) AS real_qty --实际销量
    FROM    (
                SELECT  store_code
                        ,mdm_dish_id
                        ,dish_code
                        ,dish_unicode
                        ,dish_name
                        ,dish_type_children_code
                        ,dish_type_children_name
                        ,ds
                        ,pos_store_id
                FROM    cmdm.dim_itm_dish
                WHERE                   --is_delete = 'N'
                --AND is_sale = 'Y'
store_code IS NOT NULL --AND store_code = '100644'
                AND     ds = '${bizdate}'
            ) a
    JOIN    (
                SELECT  act_dish_code
                        ,act_dish_name
                        ,dish_connect_stan_id
                        ,ds
                        ,hh
                        ,SUM(real_qty) AS real_qty --实收数量FROM 
                FROM    pg
                WHERE   ds = '${bizdate}'
                GROUP BY act_dish_code
                         ,act_dish_name
                         ,dish_connect_stan_id
                         ,ds
                         ,hh
            ) b
    ON      a.ds = b.ds
    AND     a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.pos_store_id
             ,a.ds
             ,b.hh
             ,a.dish_unicode
)
,dish_dim AS 
(
    SELECT  mdm_dish_id
            ,dish_code
            ,standard_id
            ,standard_name
            ,dish_unicode
            ,store_name
            ,CASE   WHEN store_name RLIKE '香港|澳门' THEN 0
                    WHEN store_name RLIKE '台湾' THEN 5
                    ELSE consumption_rate
            END AS consumption_rate
            ,ds
            ,dish_type_parent_code
            ,dish_type_parent_name
            ,dish_type_children_code
            ,dish_type_children_name
    FROM    cmdm.dim_itm_dish
    WHERE   ds = ${bizdate}
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
)
,dish_imf AS 
(
    SELECT  pos_store_id
            ,dish_unicode
            ,MAX(dish_type_parent_code) AS dish_type_parent_code
            ,MAX(dish_type_parent_name) AS dish_type_parent_name
            ,MAX(dish_type_children_code) AS dish_type_children_code
            ,MAX(dish_type_children_name) AS dish_type_children_name
            ,MAX(dish_code) AS dish_code
            ,MAX(dish_name) AS dish_name
            ,MAX(standard_name) AS standard_name
            ,MAX(standard_code) AS standard_code
    FROM    cmdm.dim_itm_dish
    WHERE   ds = ${bizdate}
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
    AND     dish_unicode IS NOT NULL
    GROUP BY pos_store_id
             ,dish_unicode
)
,base_data AS 
(
    SELECT  a.pos_store_id
            ,a.store_code
            ,REPLACE(a.busi_date,'-','') AS busi_date
            ,c.dish_code
            ,c.dish_unicode
            ,CAST(SUBSTR(a.order_dish_time_ex,12,2) AS INT) AS hh
            ,NVL(a.quantity,1) AS sale_cnt
    FROM    edw_prd.dwd_trd_order_di AS a
    LEFT JOIN dish_dim c
    ON      a.dish_connect_stan_id = c.mdm_dish_id
    WHERE   a.ds = ${bizdate}
    AND     (
                a.is_combo_detail IS NULL
                OR      a.is_combo_detail = 'N'
    )
    AND     a.dish_type IN ('1','3','4')
    AND     a.order_dish_time_ex IS NOT NULL
    AND     c.dish_unicode IS NOT NULL
)
,base_data_aggregate AS 
(
    SELECT  pos_store_id
            ,busi_date
            ,hh
            ,dish_unicode
            ,SUM(sale_cnt) AS sale_cnt
    FROM    base_data
    GROUP BY pos_store_id
             ,busi_date
             ,hh
             ,dish_unicode
)
,forecast_union AS 
(
    SELECT  pos_store_id
            ,busi_date
            ,hh
            ,dish_unicode
            ,sale_cnt AS real_qty
    FROM    base_data_aggregate
    UNION ALL
    SELECT  pos_store_id
            ,adb_time AS busi_date
            ,hh
            ,dish_unicode
            ,real_qty
    FROM    package_dish
)
,forecast_union_sum AS 
(
    SELECT  pos_store_id
            ,busi_date
            ,hh
            ,dish_unicode
            ,SUM(real_qty) AS real_qty
    FROM    forecast_union
    GROUP BY pos_store_id
             ,busi_date
             ,hh
             ,dish_unicode
)
,forecast_union_sum_day AS 
(
    SELECT  pos_store_id
            ,busi_date
            ,dish_unicode
            ,SUM(real_qty) AS real_qty
    FROM    forecast_union
    GROUP BY pos_store_id
             ,busi_date
             ,dish_unicode
)SELECT  b.city_name
        ,a.pos_store_id
        ,store_code
        ,b.store_name
        ,a.busi_date
        ,forecast_date
        ,date_type
        ,a.dish_unicode
        ,c.dish_code
        ,c.dish_name
        ,c.standard_name
        ,c.standard_code
        ,a.hh
        ,CASE   WHEN a.hh = 23 THEN CONCAT(LPAD(a.hh,2,'0'),'点-24点')
                ELSE CONCAT(LPAD(a.hh,2,'0'),'点-',LPAD(a.hh + 1,2,'0'),'点')
        END hh_str
        ,hour_sale_cnt
        ,NVL(d.real_qty,0) AS hour_real_qty
        ,day_sale_cnt
        ,NVL(h.real_qty,0) AS day_real_qty
        ,hour_sale_ratio
        ,a.dish_type_parent_code
        ,a.dish_type_parent_name
        ,a.dish_type_children_code
        ,a.dish_type_children_name
        ,hour_forecast_qty_raw
        ,history_hour_sale_cnt
        ,history_day_sale_cnt
        ,ratio_source
        ,category_name
FROM    argo_2.dwd_dish_hour_forecast_df a
LEFT JOIN   (
                SELECT  pos_store_id
                        ,city_name
                        ,store_name
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = '${bizdate}08'
            ) b
ON      a.pos_store_id = b.pos_store_id
LEFT JOIN dish_imf c
ON      a.dish_unicode = c.dish_unicode
AND     a.pos_store_id = c.pos_store_id
LEFT JOIN forecast_union_sum d
ON      d.dish_unicode = a.dish_unicode
AND     a.pos_store_id = d.pos_store_id
AND     a.forecast_date = d.busi_date
AND     a.hh = d.hh
LEFT JOIN forecast_union_sum_day h
ON      h.dish_unicode = a.dish_unicode
AND     h.pos_store_id = a.pos_store_id
AND     a.forecast_date = h.busi_date
WHERE   ds = ${bizdate_2}
AND     a.pos_store_id IS NOT NULL
;

--  ----
--  SELECT
--   pos_store_id,
--   forecast_date,
--   dish_unicode,
--    hh,COUNT(1)
--  FROM argo_2.dwd_dish_hour_forecast_monitor_df
--  WHERE ds = '20260506' and store_name='北京八十三店'
-- GROUP BY   pos_store_id,
--   forecast_date,
--   dish_unicode,
--    hh
--  HAVING COUNT(1)>1;
--  ---
--  SELECT
--   city_name                        AS `城市`,
--   a.store_code                       AS `门店编码`,
--   store_name                       AS `门店名称`,
--   busi_date                        AS `日期`,
--   hh_str                           AS `小时时段`,
--   category_name                    AS `菜品分类`,
--   dish_code                     AS `菜品长编码`,
--   a.dish_unicode                        AS `菜品短编码`,
--   dish_name                        AS `菜品名称`,
--   standard_name                    AS `菜品规格`,
--   a.hour_sale_cnt            AS `菜品小时预测备货量（5.8算法模型）`,
--   hour_real_qty                    AS `菜品小时实际销售量`,
--   b.hour_sale_cnt as `后天预测量`,
--   store_code
-- FROM argo_2.dwd_dish_hour_forecast_monitor_df a
-- left join ( SELECT pos_store_id,dish_unicode,hh,hour_sale_cnt from argo_2.dwd_dish_hour_forecast_df where ds =${bizdate} and forecast_date = ${tommorrow}) b 
-- on a.pos_store_id = b.pos_store_id and a.dish_unicode = b.dish_unicode and a.hh = b.hh 
-- WHERE a.ds = '${bizdate}' and store_name in ('北京八十三店')
-- AND a.dish_code  is not NULL 
-- ORDER BY store_name,a.dish_unicode,forecast_date,a.hh;
-- --
-- SELECT * from 
--  argo_2.dwd_dish_hour_forecast_monitor_df
--  where category_name='成品菜' and ds='20260507'
--  ;
--  ---
--  SELECT * from 
-- argo_2.dwd_dish_hour_forecast_df a 
-- where ds =${bizdate} and store_code;
-- ---
--  SELECT
--   pos_store_id,
--   forecast_date,
--   dish_unicode,
--    day_sale_cnt,
--    day_real_qty,
--    dish_name
--  FROM argo_2.dwd_dish_hour_forecast_monitor_df
--  WHERE ds = '20260507' and store_name='北京八十三店'
--  GROUP BY   pos_store_id,
--   forecast_date,
--   dish_unicode,
--    day_sale_cnt,
--    day_real_qty,dish_name;
-- ---- 
WITH table1 AS 
(
    SELECT  ds
            ,pos_store_id
            ,forecast_date
            ,dish_unicode
            ,day_sale_cnt
            ,day_real_qty
            ,dish_name
    FROM    argo_2.dwd_dish_hour_forecast_monitor_df
    WHERE   ds >= '20260501'
    AND     store_name = '北京八十三店'
    AND     category_name IN ('河鲜海鲜类','毛肚类','牛肉类','猪产品','丸滑鱼糜类','禽蛋类','羊肉类','组合','叶菜类','根茎类','豆制品','菌类','组合类','粉面类','笋类','海菜类','套餐') --  and day_real_qty>0 
    --  and dish_name not like "%九宫格%"
    GROUP BY pos_store_id
             ,forecast_date
             ,dish_unicode
             ,day_sale_cnt
             ,day_real_qty
             ,dish_name
             ,ds
)
SELECT  ds
        ,SUM(abs(day_sale_cnt - day_real_qty)) / SUM(day_real_qty)
FROM    table1
GROUP BY ds
;
-- ---
-- with dish_dim AS (
--     SELECT
--         mdm_dish_id,
--         dish_code,
--         standard_id,
--         standard_name,
--         dish_unicode,
--         store_name,
--         CASE
--             WHEN store_name RLIKE '香港|澳门' THEN 0
--             WHEN store_name RLIKE '台湾' THEN 5
--             ELSE consumption_rate
--         END AS consumption_rate,
--         ds,
--         dish_type_parent_code,
--         dish_type_parent_name,
--         dish_type_children_code,
--         dish_type_children_name
--     FROM cmdm.dim_itm_dish
--     WHERE ds = ${bizdate} and  is_sale = 'Y' and store_name='北京八十三店'
--     AND is_delete = 'N')
--     SELECT
--         a.pos_store_id,
--         a.store_code,
--         REPLACE(a.busi_date,'-','') AS busi_date,
--         c.dish_code,
--         c.dish_unicode,
--         CAST(SUBSTR(a.order_dish_time_ex,12,2) AS INT) AS hh,
--         NVL(a.quantity,1) AS sale_cnt
--     FROM edw_prd.dwd_trd_order_di AS a 
--     LEFT JOIN dish_dim c
--         ON a.dish_connect_stan_id = c.mdm_dish_id
--     WHERE a.ds  > ${bizdate} and a.store_name = '北京八十三店' and c.dish_unicode = '33063'
--       AND (a.is_combo_detail IS NULL OR a.is_combo_detail = 'N')
--       AND a.dish_type IN ('1', '3', '4')
--       AND a.order_dish_time_ex IS NOT NULL
--       AND c.dish_unicode IS NOT NULL;
-- ---
--  SELECT  *
--     FROM    alg_prd.dws_forecast_dish_sale_result_di
--     WHERE   ds = ${bizdate} and store_code='115126' and dish_unicode like '%1014021%'
--     AND     forecast_date = ${tomorrow};
-- ----
-- SELECT *  FROM alg_prd.dwd_pg_regularly_task_di
-- where ds>20260401 and dish_unicode='1014021' and store_code='115126';
-- ---
-- ----
-- SELECT *  FROM alg_prd.dwd_pg_regularly_task_di
-- where ds>20260401 and package_dish_code='1000000828' and store_code='115126';