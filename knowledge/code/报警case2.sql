--odps sql 
--********************************************************************--
--创建时间:2025-09-17 15:45:50
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH 
------损耗率
loss AS (SELECT dish_code,material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = 20260331
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY dish_code,material_code)

------优先级
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds =20260401
)
------非锅底类菜品
,tb_fgd AS (SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (
                        SELECT pos_store_id,store_code,dish_code,bom_relate_id
                        FROM alg_prd.dwd_bom_relate_view_df
                        where ds = 2026040117
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = 20260331 AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                -- AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1)
SELECT * from tb_fgd where store_code ='102365'

;
SELECT 
                        a.store_code,tb2.material_code,tb2.material_name,a.dish_code,a.dish_unicode
                    FROM
                    ( SELECT store_code,dish_unicode,dish_code
                    FROM cmdm.dim_itm_dish  AS a
                    WHERE ds = 20260331
                      AND is_sale = 'Y'
                      AND is_delete = 'N'
                    GROUP BY store_code,dish_unicode,dish_code) AS a
            LEFT JOIN tb_fgd AS tb2 
             ON a.dish_unicode = tb2.dish_unicode
            AND a.store_code = tb2.store_code
            LEFT JOIN loss
             ON loss.dish_code = a.dish_code
            AND loss.material_code = tb2.material_code
            --JOIN udi.ods_supply_scm_material_unit_conversion_view_df AS c --基本单位
            -- JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位
            -- ON tb2.material_code = c.material_code
            -- AND tb2.stock_unit_code = c.material_unit_code
            -- AND c.ds = 20260331
            where a.store_code = '102365'

;
---  数据
drop table if EXISTS uat.ai_sale_linshi_2026;
create table uat.ai_sale_linshi_2026  LIFECYCLE 3 as
WITH jq AS (
    SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS adb_time
    FROM alg_prd.ads_alg_ieos_marketing_calendar_df
    WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
      AND (
            (date_attribute = '1' AND rest_day_status = '2')
            OR NVL(REPLACE(festival_holiday,'\N',''),'') <> ''
          )
),

dish_dim AS (
    SELECT
        mdm_dish_id,
        dish_code,
        standard_id,
        standard_name,
        dish_unicode,
        store_name,
        CASE
            WHEN store_name RLIKE '香港|澳门' THEN 0
            WHEN store_name RLIKE '台湾' THEN 5
            ELSE consumption_rate
        END AS consumption_rate,
        ds
    FROM cmdm.dim_itm_dish
    WHERE SUBSTR(ds,1,6) = SUBSTR('${bizdate}',1,6)
),

base_data AS (
    SELECT
        a.pos_store_id,
        a.store_code,
        replace(a.busi_date,'-','') as busi_date,
        c.dish_code,
        c.dish_unicode,
        cast(SUBSTR(a.order_dish_time_ex,12,2) as int) AS hh,
        NVL(a.quantity,1) AS sale_cnt
    FROM edw_prd.dwd_trd_order_di AS a
    LEFT JOIN dish_dim c
        ON a.dish_connect_stan_id = c.mdm_dish_id
       AND a.ds = c.ds
    WHERE a.ds > '20260321'
      AND (a.is_combo_detail IS NULL OR a.is_combo_detail = 'N')
      AND a.dish_type IN ('1', '3', '4')
      AND a.order_dish_time_ex IS NOT NULL
      AND c.dish_unicode IS NOT NULL
),
hour_agg AS (
    SELECT
        pos_store_id,
        store_code,
        busi_date,
        CASE
            WHEN busi_date NOT IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'), 1, 'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 1
            WHEN busi_date NOT IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'), 1, 'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 2
            WHEN busi_date IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'), 1, 'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 3
            WHEN busi_date IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'), 1, 'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 4
            ELSE NULL
        END AS date_type,
        dish_unicode,
        hh,
        SUM(sale_cnt) AS hour_sale_cnt
    FROM base_data
    GROUP BY
        pos_store_id,
        store_code,
        busi_date,
        CASE
            WHEN busi_date NOT IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'), 1, 'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 1
            WHEN busi_date NOT IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'), 1, 'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 2
            WHEN busi_date IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'), 1, 'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 3
            WHEN busi_date IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'), 1, 'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 4
            ELSE NULL
        END,
        dish_unicode,
        hh
)

SELECT
    pos_store_id,
    store_code,
    busi_date,
    date_type,
    dish_unicode,
    hh,
    hour_sale_cnt,
    SUM(hour_sale_cnt) OVER (
        PARTITION BY pos_store_id, store_code, busi_date, date_type, dish_unicode
    ) AS day_sale_cnt,
    CASE
        WHEN SUM(hour_sale_cnt) OVER (
            PARTITION BY pos_store_id, store_code, busi_date, date_type, dish_unicode
        ) > 0
        THEN hour_sale_cnt * 1.0
             / SUM(hour_sale_cnt) OVER (
                 PARTITION BY pos_store_id, store_code, busi_date, date_type, dish_unicode
             )
        ELSE 0
    END AS hour_sale_ratio
FROM hour_agg
ORDER BY
    store_code,
    busi_date,
    dish_unicode,
    hh
;



--- 
select * from uat.ai_sale_linshi_2026 
ORDER BY store_code,dish_unicode,busi_date,hh;

--
drop table if exists uat.ai_sale_linshi_2026_1;
create table uat.ai_sale_linshi_2026_1  LIFECYCLE 3 as
WITH jq AS (
    SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS adb_time
    FROM alg_prd.ads_alg_ieos_marketing_calendar_df
    WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
      AND (
            (date_attribute = '1' AND rest_day_status = '2')
            OR NVL(REPLACE(festival_holiday,'\N',''),'') <> ''
          )
),

dish_dim AS (
    SELECT
        mdm_dish_id,
        dish_code,
        standard_id,
        standard_name,
        dish_unicode,
        store_name,
        CASE
            WHEN store_name RLIKE '香港|澳门' THEN 0
            WHEN store_name RLIKE '台湾' THEN 5
            ELSE consumption_rate
        END AS consumption_rate,
        ds,
        dish_type_parent_code,
        dish_type_parent_name,
        dish_type_children_code,
        dish_type_children_name
    FROM cmdm.dim_itm_dish
    WHERE ds = ${bizdate} and  is_sale = 'Y'
    AND is_delete = 'N'
),
dish_imf AS (
    SELECT
        dish_unicode,
        dish_type_parent_code,
        dish_type_parent_name,
        dish_type_children_code,
        dish_type_children_name
    FROM cmdm.dim_itm_dish
    WHERE ds = ${bizdate} and  is_sale = 'Y'
    AND is_delete = 'N' 
    GROUP BY    dish_unicode,
                dish_type_parent_code,
                dish_type_parent_name,
                dish_type_children_code,
                dish_type_children_name
),
base_data AS (
    SELECT
        a.pos_store_id,
        a.store_code,
        REPLACE(a.busi_date,'-','') AS busi_date,
        c.dish_code,
        c.dish_unicode,
        CAST(SUBSTR(a.order_dish_time_ex,12,2) AS INT) AS hh,
        NVL(a.quantity,1) AS sale_cnt
    FROM edw_prd.dwd_trd_order_di AS a
    LEFT JOIN dish_dim c
        ON a.dish_connect_stan_id = c.mdm_dish_id
       AND a.ds = c.ds
    WHERE a.ds = ${bizdate}
      AND (a.is_combo_detail IS NULL OR a.is_combo_detail = 'N')
      AND a.dish_type IN ('1', '3', '4')
      AND a.order_dish_time_ex IS NOT NULL
      AND c.dish_unicode IS NOT NULL
),

hour_agg AS (
    SELECT
        pos_store_id,
        store_code,
        busi_date,
        CASE
            WHEN busi_date NOT IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 1
            WHEN busi_date NOT IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 2
            WHEN busi_date IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 3
            WHEN busi_date IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 4
            ELSE NULL
        END AS date_type,
        dish_unicode,
        hh,
        SUM(sale_cnt) AS hour_sale_cnt
    FROM base_data
    GROUP BY
        pos_store_id,
        store_code,
        busi_date,
        CASE
            WHEN busi_date NOT IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 1
            WHEN busi_date NOT IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 2
            WHEN busi_date IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
            THEN 3
            WHEN busi_date IN (SELECT adb_time FROM jq)
             AND TO_CHAR(DATEADD(TO_DATE(busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
            THEN 4
            ELSE NULL
        END,
        dish_unicode,
        hh
),

hour_dim AS (
    SELECT 0 AS hh, '1' AS tag UNION ALL
    SELECT 1 AS hh, '1' AS tag UNION ALL
    SELECT 2 AS hh, '1' AS tag UNION ALL
    SELECT 3 AS hh, '1' AS tag UNION ALL
    SELECT 4 AS hh, '1' AS tag UNION ALL
    SELECT 5 AS hh, '1' AS tag UNION ALL
    SELECT 6 AS hh, '1' AS tag UNION ALL
    SELECT 7 AS hh, '1' AS tag UNION ALL
    SELECT 8 AS hh, '1' AS tag UNION ALL
    SELECT 9 AS hh, '1' AS tag UNION ALL
    SELECT 10 AS hh, '1' AS tag UNION ALL
    SELECT 11 AS hh, '1' AS tag UNION ALL
    SELECT 12 AS hh, '1' AS tag UNION ALL
    SELECT 13 AS hh, '1' AS tag UNION ALL
    SELECT 14 AS hh, '1' AS tag UNION ALL
    SELECT 15 AS hh, '1' AS tag UNION ALL
    SELECT 16 AS hh, '1' AS tag UNION ALL
    SELECT 17 AS hh, '1' AS tag UNION ALL
    SELECT 18 AS hh, '1' AS tag UNION ALL
    SELECT 19 AS hh, '1' AS tag UNION ALL
    SELECT 20 AS hh, '1' AS tag UNION ALL
    SELECT 21 AS hh, '1' AS tag UNION ALL
    SELECT 22 AS hh, '1' AS tag UNION ALL
    SELECT 23 AS hh, '1' AS tag
),

base_key AS (
    SELECT DISTINCT
        pos_store_id,
        store_code,
        busi_date,
        date_type,
        dish_unicode,
        '1' AS tag
    FROM hour_agg
),

full_hour_data AS (
    SELECT
        k.pos_store_id,
        k.store_code,
        k.busi_date,
        k.date_type,
        k.dish_unicode,
        h.hh,
        NVL(a.hour_sale_cnt, 0) AS hour_sale_cnt
    FROM base_key k
    JOIN hour_dim h
      ON k.tag = h.tag
    LEFT JOIN hour_agg a
      ON k.pos_store_id = a.pos_store_id
     AND k.store_code = a.store_code
     AND k.busi_date = a.busi_date
     AND k.date_type = a.date_type
     AND k.dish_unicode = a.dish_unicode
     AND h.hh = a.hh
)

SELECT
    pos_store_id,
    store_code,
    busi_date,
    replace(cast(date_sub(to_date(busi_date, 'yyyymmdd'), -7) as string), '-', '') as forecast_date,
    date_type,
    a.dish_unicode,
    hh,
    hour_sale_cnt,
    SUM(hour_sale_cnt) OVER (
        PARTITION BY pos_store_id, store_code, busi_date, date_type, a.dish_unicode
    ) AS day_sale_cnt,
    CASE
        WHEN SUM(hour_sale_cnt) OVER (
            PARTITION BY pos_store_id, store_code, busi_date, date_type, a.dish_unicode
        ) > 0
        THEN hour_sale_cnt * 1.0
             / SUM(hour_sale_cnt) OVER (
                 PARTITION BY pos_store_id, store_code, busi_date, date_type, a.dish_unicode
             )
        ELSE 0
    END AS hour_sale_ratio,
           dish_type_parent_code,
        dish_type_parent_name,
        dish_type_children_code,
        dish_type_children_name
FROM full_hour_data a 
left join dish_imf b
on a.dish_unicode = b.dish_unicode
ORDER BY
    store_code,
    busi_date,
    a.dish_unicode,
    hh,
    dish_type_parent_code,
    dish_type_parent_name,
    dish_type_children_code,
    dish_type_children_name
;

---
