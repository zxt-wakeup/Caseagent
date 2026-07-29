WITH store_org_raw AS (
    SELECT DISTINCT
        customer_code,
        pos_store_id,
        store_code,
        store_name,
        prov_name,
        city_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
)
 
-- 菜品转物料
,dish_status AS (
    select distinct 
            dish_unicode
            , a.pos_store_id 
            , b.store_name
            , material_code
            , a.store_code 
            , b.customer_code
    from    argo_2.dwd_dish_status_df a
    left join store_org_raw b 
    on        a.store_code = b.store_code
    and       a.pos_store_id = b.pos_store_id 
    WHERE     ds = MAX_PT('argo_2.dwd_dish_status_df')
    AND       dish_unicode <> '0000000000'
    AND       is_sale = 'Y' and is_delete='N'
)

-- 近30天的动促
,dish_sale_task_raw as (
    select busi_date
            ,store_code
            ,store_name
            ,dish_id
            ,dish_name
            ,standard_name
            ,dish_code
            ,dish_unicode
            ,dish_price
            ,dish_type
            ,task_id
            ,task_price 
            ,task_receive_time
            ,task_name
            ,discount_price
            ,inventory
            ,sale_quantity as task_sales_quantity
            ,nvl(sale_quantity * dish_price,0) as dish_money_total
            ,nvl(sale_quantity * task_price,0) as task_money_total
            , nvl((dish_price - task_price) * sale_quantity,0) as task_sale_money
            -- ,ori_sale_money
            -- ,real_dish_quantity
            -- ,complete_quantity
            -- ,adjust_reason
            ,type
            ,ds
    from edw_prd.dwt_trd_dish_sale_task_shop_di
    where ds between '20260629' and '20260705'
    and busi_date = ds
    and dr = 'N'
    -- and sale_quantity > 0 
    and store_code is not null  -- 没有store_code需要确认一下什么原因？
    and task_price is not null
)

-- 短保品
,safe_day_info AS (
    SELECT
        CAST(CAST(matnr AS BIGINT) AS STRING) AS material_code,
        MIN(mhdhb) AS safe_day,
        MAX(CASE WHEN mhdhb <= 5 AND mhdhb > 0 THEN 1 ELSE 0 END) AS short_flag
    FROM udi.src_chain_mara_df
    WHERE ds = MAX_PT('udi.src_chain_mara_df')
      AND lvorm <> 'X'
	    GROUP BY CAST(CAST(matnr AS BIGINT) AS STRING)
)

,material_information AS (
    SELECT  material_code
            ,material_name
    FROM    (
                SELECT  material_code
                        ,material_name
                        ,ROW_NUMBER() OVER (
                            PARTITION BY material_code
                            ORDER BY material_name
                        ) AS rn
                FROM    argo_2.dwd_jxc_material_grading_df
                WHERE   ds = '${bizdate}'
            ) t
    WHERE   rn = 1
)

,task_material_base AS (
    SELECT
        a.*,
        b.pos_store_id,
        b.customer_code,
        b.material_code,
        d.material_name,
        c.safe_day,
        c.short_flag
    FROM dish_sale_task_raw a
    LEFT JOIN dish_status b
    ON a.store_code = b.store_code
    AND a.dish_unicode = b.dish_unicode
    LEFT JOIN safe_day_info c
    ON b.material_code = c.material_code
    LEFT JOIN material_information d
    ON b.material_code = d.material_code
)

,badcase_key AS (
    SELECT  DISTINCT
            customer_code
            ,pos_store_id
            ,store_code
            ,material_code
    FROM    task_material_base
    WHERE   material_code IS NOT NULL
)

-- 智能开货覆盖
,shop_material_cover_base as (
select a.store_code
        ,b.material_code
        ,1 as is_cover
from store_org_raw a
inner join (
    select distinct pos_store_id, material_code 
    from argo_2.dwd_jxc_scm_store_material_order_freq_hf
    where ds = CONCAT('${bizdate}', '11')
) b 
on a.pos_store_id = b.pos_store_id )


-- 30天有开货
,recommend_order AS (
    SELECT  DISTINCT
            SUBSTR(a.ds,1,8) AS ds
            ,a.store_code
            ,a.shop_id
            ,a.material_code
            ,a.recommendnum
            ,a.forecast
            ,a.forecast_after_tomorrow
            ,NVL(a.leading_time,1) AS leading_time
            ,TO_CHAR(DATEADD(TO_DATE(SUBSTR(a.ds,1,8),'yyyymmdd'), CAST(NVL(a.leading_time,1) AS INT) + 1, 'dd'), 'yyyymmdd') AS sale_start_dt
            ,TO_CHAR(DATEADD(TO_DATE(SUBSTR(a.ds,1,8),'yyyymmdd'), CAST(NVL(a.leading_time,1) AS INT) + CAST(NVL(a.day_diff,1) AS INT), 'dd'), 'yyyymmdd') AS sale_end_dt
            ,a.surplus_available_stock
            ,a.theory_stock
            ,a.trans_inventory_today
            ,a.trans_inventory_all_real
            ,a.open_num_low
            ,a.open_num_high
            ,IF(a.is_distribute = '是', 1, 0) AS is_distribute_flag
            ,IF(a.is_open_gyl = '是', 1, 0) AS open_gyl_flag
            ,IF(a.wastage = '是', 1, 0) AS wastage_material_flag
            ,NVL(a.day_diff, '1') AS day_diff
            ,IF(NVL(a.day_diff, '1') = '1', 1, 0) AS daily_material_flag
            ,IF(a.status = 0 OR a.status = 3, 1, 0) AS is_status
            -- ,1 AS is_recommend
	    FROM    argo_2.ads_algo_material_recommend_check_df a  -- 从2025-11-20有数
    INNER JOIN badcase_key b
    ON      a.shop_id = b.pos_store_id
    AND     a.material_code = b.material_code
    WHERE   SUBSTR(a.ds,1,8) >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd'),'yyyymmdd')
    AND     SUBSTR(a.ds,1,8) <= '${bizdate}'
    AND     SUBSTR(a.ds,9,2) = '11'
    AND     a.is_order_day = '是'
)

,recommendnum_30_material AS (
	    SELECT  shop_id
	            ,material_code
	            ,sum(recommendnum) AS recommendnum_30
	            ,count(distinct ds) AS recommend_cnt_30
	    FROM    recommend_order
		    GROUP BY shop_id, material_code
)

,task_material AS (
    SELECT  a.*
            ,NVL(b.is_cover, 0) AS is_cover
            ,NVL(c.recommend_cnt_30, 0) AS recommend_cnt_30
            ,CASE
                WHEN NVL(b.is_cover, 0) = 0
                    OR NVL(c.recommend_cnt_30, 0) = 0
                THEN 1
                ELSE 0
             END AS not_open
    FROM    task_material_base a
    LEFT JOIN shop_material_cover_base b
    ON      a.store_code = b.store_code
    AND     a.material_code = b.material_code
    LEFT JOIN recommendnum_30_material c
    ON      a.pos_store_id = c.shop_id
    AND     a.material_code = c.material_code
)

,res_all as (
    SELECT  a.busi_date
            ,a.store_code
            ,a.store_name
            ,a.task_id
            ,a.dish_name
            ,a.dish_code
            ,a.dish_unicode
            ,a.standard_name
            ,MAX(a.dish_price) AS dish_price
            ,MAX(a.task_price) AS task_price
            ,MAX(a.task_sales_quantity) AS sale_quantity
            ,MAX(CASE WHEN a.short_flag = 1 THEN 1 ELSE 0 END) AS has_short
            ,NVL((MAX(a.dish_price) - MAX(a.task_price)) * MAX(a.task_sales_quantity), 0) AS task_discount_money
            ,NVL(MAX(a.task_price) * MAX(a.task_sales_quantity), 0) AS task_total_money
            ,MAX(a.is_cover) AS is_cover
            ,MAX(a.recommend_cnt_30) AS recommend_cnt_30
            ,MIN(a.not_open) AS not_open
            ,CONCAT_WS('，', COLLECT_SET(CASE WHEN a.short_flag = 1 THEN a.material_code ELSE NULL END)) AS `短保material_code`
            ,CONCAT_WS('，', COLLECT_SET(CASE WHEN a.short_flag = 1 THEN a.material_name ELSE NULL END)) AS `短保material_name`
            ,CONCAT_WS('，', COLLECT_SET(a.material_code)) AS material_code_all
            ,CONCAT_WS('，', COLLECT_SET(a.material_name)) AS material_name_all
    FROM    task_material a
    GROUP BY a.busi_date
            ,a.store_code
            ,a.store_name
            ,a.task_id
            ,a.dish_name
            ,a.dish_code
            ,a.dish_unicode
            ,a.standard_name
)





-- SELECT  has_short as 是否短保品
--         ,SUM(task_discount_money) AS 动促优惠金额
--         ,SUM(task_total_money) AS 动促销售总金额
-- FROM    res_all
-- GROUP BY has_short



-- SELECT  busi_date as `动促日期`
--         ,store_code
--         ,store_name
--         ,task_id
--         ,dish_code
--         ,dish_unicode
--         ,standard_name
--         ,dish_price AS `菜品价格`
--         ,task_price AS `动促价格`
--         ,sale_quantity AS `动促销量`
--         ,has_short AS `是否含短保品`
--         ,task_discount_money AS `动促优惠额`
--         ,task_total_money AS `动促总金额`
--         ,`短保material_code`
--         ,`短保material_name` AS `短保品物料`
--         ,material_code_all
--         ,material_name_all AS `全部物料`
-- FROM    res_all
-- WHERE   busi_date IN ('20260629','20260630','20260701','20260702')
-- AND     has_short = 1
-- ;

-- SELECT  busi_date as `动促日期`
--         ,store_code
--         ,store_name
--         ,task_id
--         ,dish_code
--         ,dish_unicode
--         ,standard_name
--         ,dish_price AS `菜品价格`
--         ,task_price AS `动促价格`
--         ,sale_quantity AS `动促销量`
--         ,has_short AS `是否含短保品`
--         ,task_discount_money AS `动促优惠额`
--         ,task_total_money AS `动促总金额`
--         ,`短保material_code`
--         ,`短保material_name` AS `短保品物料`
--         ,material_code_all
--         ,material_name_all AS `全部物料`
-- FROM    res_all
-- WHERE   busi_date IN ('20260703','20260704','20260705')
-- AND     has_short = 1

-- SELECT  dish_name 
--         ,has_short AS `是否含短保品`
--         ,max(短保material_name) as `短保品物料`
--         ,SUM(task_discount_money) AS `动促优惠额`
--         ,SUM(task_total_money) AS `动促总金额`
-- FROM    res_all
-- GROUP BY dish_name
--         ,has_short
-- order by `动促总金额` desc 

SELECT  has_short
        ,not_open
        ,SUM(task_discount_money) AS task_discount_money
        ,SUM(task_total_money) AS task_total_money
FROM    res_all
GROUP BY has_short
        ,not_open
