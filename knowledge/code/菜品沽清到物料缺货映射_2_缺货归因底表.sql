WITH 
store_org_raw AS (
    SELECT DISTINCT
        customer_code,
        pos_store_id,
        store_code,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
)

-- 1. 物料归因范围、case集
,material_sellout_raw AS (
    SELECT *
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY
                    store_code,
                    dish_code,
                    material_code,
                    reason_level_2
                ORDER BY adb_time DESC
            ) AS rn
        FROM argo_2_dev.wenxiu_sellout_attribution_case
        WHERE ds = '${bizdate}'
          AND adb_time = '${bizdate}'
          and order_issue_flag = 1   --- 只归因订货问题
    ) t
    WHERE rn = 1
)

,badcase AS (
    select adb_time
        , a.store_code
        , b.pos_store_id
        , b.customer_code
        , b.store_name
        , dish_code
        , dish_name
        , is_dish_sale
        , dish_sellout_numerator
        , material_group_sellout_numerator
        , material_group_id
        , sellout_dish
        , material_sellout_numerator 
        , replace_sellout_numerator
        , create_time
        , cancle_time
        , material_code
        , reason_level_2 
        , order_issue_flag
    from material_sellout_raw a 
    left join store_org_raw b 
    on a.store_code = b.store_code
)


,badcase_key AS (
    SELECT  DISTINCT
            pos_store_id
            ,customer_code
            ,material_code
    FROM    badcase 
)


-- 2. 匹配信息
--- 可售卖菜品对应的物料和门店
,dish_status AS (
    SELECT distinct material_code, pos_store_id 
    from argo_2.dwd_dish_status_df 
    WHERE   ds = '${bizdate}'
    and is_sale = 'Y'
    and is_delete = 'N'
)

--- 门店物料开货配置
,open_goods_shop_material AS (
    SELECT  DISTINCT
            a.pos_store_id
            ,a.material_code
            ,1 AS open_goods
            ,SUBSTR(a.ds,1,8) AS config_date
    FROM    argo_2.dwd_jxc_store_material_base_df a
    INNER JOIN badcase_key bk
    ON      a.pos_store_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    WHERE   a.ds = CONCAT('${bizdate}', '11')
)


--- 订货日
,real_order_head AS (
    SELECT  a.order_code
            ,a.customer_code
            ,TO_CHAR(a.create_time,'yyyymmdd') AS order_date
            ,a.ds
            ,a.delivery_date
    FROM    udi.ods_supc_gyl_t_hi_order_hh_df a
    INNER JOIN (
                SELECT DISTINCT customer_code
                FROM badcase_key
            ) bk
    ON      a.customer_code = bk.customer_code
    WHERE   a.ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
            AND TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
    AND     a.hh = '23'
    AND     a.order_status IN ('finish','process')
    AND     TO_CHAR(a.create_time, 'yyyymmdd') < '${bizdate}'
)

,real_order_item AS (
    SELECT  b.order_code
            ,b.sap_product_code
            ,b.line_no
            ,b.gaia_product_code
            ,b.order_num AS org_order_num
            ,NVL(b.real_ship_num,b.order_num) AS real_ship_num
            ,b.unit_no
            ,b.ds
    FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df b
    INNER JOIN (
                SELECT DISTINCT material_code
                FROM badcase_key
            ) bk
    ON      b.sap_product_code = bk.material_code
    WHERE   b.ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
            AND TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
    AND     b.hh = '23'
    AND     b.item_status IN ('ready','delivery','init','receipt')
)

,real_order_raw AS (
    SELECT  a.customer_code
            ,b.sap_product_code
            ,b.line_no
            ,b.gaia_product_code
            ,a.order_date
            ,a.ds
            ,b.org_order_num
            ,b.real_ship_num
            ,b.unit_no
            ,a.order_code
            ,a.delivery_date
    FROM    real_order_head a
    INNER JOIN real_order_item b
    ON      a.order_code = b.order_code
    AND     a.ds = b.ds
    INNER JOIN badcase_key bk
    ON      a.customer_code = bk.customer_code
    AND     b.sap_product_code = bk.material_code
)

,real_order_raw_dedup AS (
    SELECT  customer_code
            ,sap_product_code
            ,line_no
            ,gaia_product_code
            ,order_date
            ,ds
            ,org_order_num
            ,real_ship_num
            ,unit_no
            ,order_code
            ,delivery_date
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY order_code, sap_product_code, line_no, gaia_product_code
                            ORDER BY ds DESC
                        ) AS rn
                FROM    real_order_raw a
            ) t
    WHERE   rn = 1
)

,last_order_range AS (
    SELECT  MIN(order_date) AS min_order_dt
            ,MAX(order_date) AS max_order_dt
    FROM    real_order_raw_dedup
)

,receive_key AS (
    SELECT  DISTINCT
            order_code
            ,sap_product_code
            ,gaia_product_code
            ,NVL(line_no, '') AS line_no_key
    FROM    real_order_raw_dedup
)

-- 收货单明细表：用于判断订单项是否已签收
,receive_detail AS (
    SELECT  r.open_bill_id
            ,r.receiving_status
            ,r.receive_time
            ,r.material_id
            ,r.line_no
            ,r.open_bill_status
            ,r.sku_id
            ,r.consignment_order_item_status
            ,r.submit_receive_time
            ,r.ds
            ,r.receive_num
    FROM    udi.ods_chain_scm_receive_bill_detail_used_inventory_hf r
    INNER JOIN receive_key k
    ON      r.open_bill_id = k.order_code
    AND     r.material_id = k.sap_product_code
    AND     r.sku_id = k.gaia_product_code
    AND     (NVL(r.line_no, '') = k.line_no_key OR NVL(r.line_no, '') = '')
    WHERE   r.ds >= GREATEST((SELECT min_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today_real}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
    AND     r.ds <= GREATEST((SELECT max_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today_real}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
    AND     r.hh = 23
    AND     ((REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') >= (SELECT min_order_dt FROM last_order_range)
                AND REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') <= '${bizdate}')
            OR r.receive_time IS NULL)
    AND     ((NVL(r.open_bill_status, '') NOT IN ('cancel', 'reject')
            AND NVL(r.consignment_order_item_status, '') NOT IN ('CANCEL'))
            OR r.open_bill_id IS NULL)
)

,receive_detail_dedup AS (
    SELECT  open_bill_id
            ,receiving_status
            ,receive_time
            ,material_id
            ,line_no
            ,open_bill_status
            ,sku_id
            ,consignment_order_item_status
            ,submit_receive_time
            ,ds
            ,receive_num
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY open_bill_id, material_id, sku_id, NVL(line_no, '')
                            ORDER BY ds DESC
                                    ,submit_receive_time DESC
                                    ,receive_time DESC
                        ) AS rn
                FROM    receive_detail a
            ) t
    WHERE   rn = 1
)

,real_order_receive_raw AS (
    SELECT  a.customer_code
            ,a.sap_product_code
            ,a.order_code
            ,a.line_no
            ,a.gaia_product_code
            ,a.order_date
            ,a.org_order_num
            ,a.real_ship_num
            ,b.receive_num
            ,b.receiving_status
            ,b.receive_time
            ,b.open_bill_status
            ,b.consignment_order_item_status
            ,b.submit_receive_time
            ,a.unit_no
            ,REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') AS delivery_date
            ,REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '') AS receive_date
            ,NVL(REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', ''), REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '')) AS est_receive_dt
    FROM    real_order_raw_dedup a
    LEFT JOIN receive_detail_dedup b
    ON      a.order_code = b.open_bill_id
    AND     a.sap_product_code = b.material_id
    AND     a.gaia_product_code = b.sku_id
    AND     (b.line_no = a.line_no OR b.line_no IS NULL OR b.line_no = '' OR b.line_no = '\\N')
)

,real_order_receive AS (
    SELECT  a.customer_code
            ,a.sap_product_code
            ,a.line_no
            ,a.gaia_product_code
            ,a.order_date
            ,a.est_receive_dt
            ,CAST(SUM(NVL(a.org_order_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS org_order_qty
            ,CAST(SUM(NVL(a.real_ship_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS real_order_qty
            ,CAST(SUM(NVL(a.receive_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS received_qty_until_bizdate
    FROM    real_order_receive_raw a
    INNER JOIN (
                SELECT  material_code
                        ,material_unit_code
                        ,unit_molecule
                        ,unit_denominator
                FROM    edw_prd.dws_itm_scm_material_unit_conversion_df
                WHERE   ds = '${bizdate}'
            ) c
    ON      a.sap_product_code = c.material_code
    AND     a.unit_no = c.material_unit_code
    GROUP BY a.customer_code
             ,a.sap_product_code
             ,a.line_no
             ,a.gaia_product_code
             ,a.order_date
             ,a.est_receive_dt
)

,realized_order_receive AS (
    SELECT  customer_code
            ,sap_product_code
            ,order_date
            ,est_receive_dt
            ,SUM(org_order_qty) AS org_order_qty
            ,SUM(real_order_qty) AS real_order_qty
            ,SUM(received_qty_until_bizdate) AS received_qty_until_bizdate
    FROM    real_order_receive
    WHERE   est_receive_dt <= '${bizdate}'
    GROUP BY customer_code
             ,sap_product_code
             ,order_date
             ,est_receive_dt
)

--- 最近一次开货
,last_order AS (
    SELECT  customer_code
            ,sap_product_code
            ,order_date
            ,MAX(est_receive_dt) AS est_receive_dt
            ,SUM(real_order_qty) AS real_order_qty
            ,SUM(org_order_qty) AS org_order_qty
            ,SUM(received_qty_until_bizdate) AS received_qty_until_bizdate
    FROM    realized_order_receive
    GROUP BY customer_code
             ,sap_product_code
             ,order_date
)

--- 最近算法推荐开货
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
            ,1 AS is_recommend
    FROM    argo_2.ads_algo_material_recommend_check_df a
    INNER JOIN badcase_key bk
    ON      a.shop_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    WHERE   SUBSTR(a.ds,1,8) >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd')
    AND     SUBSTR(a.ds,1,8) <= '${bizdate}'
    AND     SUBSTR(a.ds,9,2) = 11
)

,latest_recommend_order AS (
    SELECT  ds AS recommend_date
            ,store_code
            ,shop_id
            ,material_code
            ,recommendnum
            ,forecast
            ,forecast_after_tomorrow
            ,leading_time
            ,sale_start_dt
            ,sale_end_dt
            ,day_diff
            ,is_recommend
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY shop_id, material_code
                            ORDER BY ds DESC
                        ) AS rn
                FROM    recommend_order a
                WHERE   sale_start_dt <= '${bizdate}' --- 开货对应本次bp
                AND     sale_end_dt >= '${bizdate}' --- 开货对应本次bp
            ) t
    WHERE   rn = 1
)

-- 替换物料组
,replace_recommend AS (
    SELECT  
            -- lco.recommend_date,
            lco.shop_id
            ,c.material_group_id
            ,SUM(NVL(lco.recommendnum,0)) AS replace_recommendnum
            ,sum(NVL(lco.is_recommend,0)) AS replace_recommend_cnt
    FROM    latest_recommend_order lco
    INNER JOIN (SELECT DISTINCT material_code,material_group_id 
                FROM argo_2.src_jxc_scm_material_group_relation_df
                WHERE ds = CONCAT('${bizdate}', '11')
                AND dr = 'N'
                ) c
    ON      lco.material_code = c.material_code
    GROUP BY 
            -- lco.recommend_date,
             lco.shop_id
             ,c.material_group_id
)


--- 预测
,forecast AS (
    SELECT  recommend_date
            ,shop_id
            ,material_code
            ,SUM(CAST(NVL(SPLIT(forecast_item, ':')[1], '0') AS DOUBLE)) AS bp_forecast
    FROM    (
                SELECT  recommend_date
                        ,shop_id
                        ,material_code
                        ,sale_start_dt
                        ,sale_end_dt
                        ,forecast_item
                FROM    latest_recommend_order
                LATERAL VIEW explode(SPLIT(NVL(forecast, ''), ',')) exploded_table AS forecast_item
            ) t
    WHERE   SPLIT(forecast_item, ':')[0] >= sale_start_dt
    AND     SPLIT(forecast_item, ':')[0] <= sale_end_dt
    GROUP BY recommend_date
             ,shop_id
             ,material_code
)

--- bp库存变更汇总（bizdate前最早售卖日窗口）
,recommend_sale_range AS (
    SELECT  MIN(sale_start_dt) AS min_sale_start_dt
            ,MAX(sale_end_dt) AS max_sale_end_dt
    FROM    latest_recommend_order
)

,stock_change_raw AS (
    SELECT  shop_id
            ,material_code
            ,change_amount
            ,change_type
            ,material_unit_code
            ,change_time
    FROM    (
                SELECT  a.shop_id
                        ,a.material_code
                        ,a.change_amount
                        ,a.change_type
                        ,a.material_unit_code
                        ,a.change_time
                        ,ROW_NUMBER() OVER (
                            PARTITION BY a.id
                            ORDER BY a.etl_time DESC
                                    ,a.update_time DESC
                                    ,a.create_time DESC
                        ) AS rn
                FROM    udi.ods_chain_scm_material_change_record_df a
                INNER JOIN badcase_key bk
                ON      a.shop_id = bk.pos_store_id
                AND     a.material_code = bk.material_code
                WHERE   a.ds <= GREATEST((SELECT max_sale_end_dt FROM recommend_sale_range),TO_CHAR(DATEADD(TO_DATE('${today_real}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd'))
                AND     a.ds >= (SELECT min_sale_start_dt FROM recommend_sale_range)
                AND     a.change_type IN ('REDUCE_SALE', 'ADD_ORDER_GOODS')
                AND     REPLACE(SUBSTR(a.change_time, 1, 10), '-', '') >= (SELECT min_sale_start_dt FROM recommend_sale_range)
                AND     REPLACE(SUBSTR(a.change_time, 1, 10), '-', '') <= (SELECT max_sale_end_dt FROM recommend_sale_range)
            ) t
    WHERE   rn = 1
)

,stock_change AS (
    SELECT  a.shop_id
            ,a.material_code
            ,a.change_amount * c.unit_molecule / c.unit_denominator AS change_amount
            ,a.change_type
            ,a.change_time
    FROM    stock_change_raw a
    LEFT JOIN (
                SELECT  material_base_unit_code
                        ,material_unit_code
                        ,material_code
                        ,unit_denominator
                        ,unit_molecule
                FROM    argo_2.dwd_jxc_scm_material_unit_base_df
                WHERE   ds = '${bizdate}'
            ) c
    ON      a.material_code = c.material_code
    AND     a.material_unit_code = c.material_unit_code
)

,daily_sales_base AS (
    SELECT  shop_id
            ,material_code
            ,bday
            ,-1 * SUM(change_amount) AS sales_amount
    FROM    (
                SELECT  shop_id
                        ,material_code
                        ,CASE
                            WHEN CAST(SUBSTR(change_time, 12, 2) AS BIGINT) < 8
                                THEN TO_CHAR(DATEADD(TO_DATE(SUBSTR(change_time, 1, 10), 'yyyy-mm-dd'), -1, 'dd'), 'yyyymmdd')
                            ELSE REPLACE(SUBSTR(change_time, 1, 10), '-', '')
                        END AS bday
                        ,change_amount
                FROM    stock_change
                WHERE   change_type = 'REDUCE_SALE'
            ) t
    GROUP BY shop_id
             ,material_code
             ,bday
)

,bp_sales AS (
    SELECT  a.shop_id
            ,a.material_code
            ,a.sale_start_dt AS start_dt
            ,a.sale_end_dt AS end_dt
            ,a.day_diff
            ,NVL(SUM(b.sales_amount), 0) AS bp_sales
            ,a.recommend_date
    FROM    latest_recommend_order a
    LEFT JOIN daily_sales_base b
    ON      a.shop_id = b.shop_id
    AND     a.material_code = b.material_code
    AND     b.bday >= a.sale_start_dt
    AND     b.bday <= a.sale_end_dt
    GROUP BY a.shop_id
             ,a.material_code
             ,a.sale_start_dt
             ,a.sale_end_dt
             ,a.day_diff
             ,a.recommend_date
)

--- 没有数据使用历史存表补值
, daily_sales_base_save as (
    select a.pos_store_id
        , a.material_code
        , a.ds as bday 
        , max(a.sales_amount) as sales_amount
        , max(a.material_group_sales_amount) as sales_amount_group
    from argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df a 
    INNER JOIN badcase_key bk
    ON      a.pos_store_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    where   a.ds <= GREATEST((SELECT max_sale_end_dt 
                            FROM recommend_sale_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd'))
    AND     a.ds >= (SELECT min_sale_start_dt FROM recommend_sale_range)
    group by a.pos_store_id, a.material_code, a.ds 
)

, bp_sale_save AS (
    SELECT  a.shop_id
            ,a.material_code
            ,a.sale_start_dt AS start_dt
            ,a.sale_end_dt AS end_dt
            -- ,a.day_diff
            ,NVL(sum(b.sales_amount), 0) AS bp_sales_save
            ,NVL(sum(b.sales_amount_group), 0) AS bp_sales_group
            ,a.recommend_date
    FROM    latest_recommend_order a
    LEFT JOIN daily_sales_base_save b
    ON      a.shop_id = b.pos_store_id
    AND     a.material_code = b.material_code
    AND     b.bday >= a.sale_start_dt
    AND     b.bday <= a.sale_end_dt
    GROUP BY a.shop_id
             ,a.material_code
             ,a.sale_start_dt
             ,a.sale_end_dt
            --  ,a.day_diff
             ,a.recommend_date
)

-- 单日销量
,daily_sales_sum AS (
    SELECT  pos_store_id
            ,material_code
            ,bday
            ,SUM(nvl(sales_amount,0)) as sales_amount
            ,SUM(nvl(sales_amount_group,0)) as sales_amount_group
    FROM    daily_sales_base_save
    GROUP BY pos_store_id
             ,material_code
             ,bday
)

-- 期初库存
, begin_stock as (
    select a.pos_store_id
        , a.material_code
        , max(a.material_group_begin_available_stock) as begin_available_stock_group
        , max(a.begin_available_stock) as begin_available_stock
    from argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df a 
    INNER JOIN badcase_key bk
    ON      a.pos_store_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    where a.ds = '${bizdate}'
    group by a.pos_store_id, a.material_code
)

------------------

,combine_result AS (
    SELECT  a.*
            ,CAST(NVL(d.leading_time, 1) AS BIGINT) as leading_time
            ,b.open_goods
            ,d.recommendnum
            ,d.forecast_after_tomorrow
            ,d.day_diff AS bp
            ,d.sale_start_dt
            ,d.sale_end_dt
            ,d.recommend_date
            ,c.order_date
            ,c.est_receive_dt
            ,c.real_order_qty
            ,c.org_order_qty
            ,c.received_qty_until_bizdate
            ,e.bp_forecast
            ,f.start_dt
            ,f.end_dt
            ,f.day_diff AS daydiff
            ,h.begin_available_stock
            ,h.begin_available_stock_group
            ,j.sales_amount 
            ,j.sales_amount_group
            ,f.bp_sales
            ,i.bp_sales_save 
            ,i.bp_sales_group 
            ,NVL(g.replace_recommendnum,0) AS replace_recommendnum
            ,NVL(g.replace_recommend_cnt,0) AS replace_recommend_cnt
    FROM    badcase a
    LEFT JOIN open_goods_shop_material b
    ON      a.pos_store_id = b.pos_store_id
    AND     a.material_code = b.material_code
    LEFT JOIN latest_recommend_order d
    ON      a.pos_store_id = d.shop_id
    AND     a.material_code = d.material_code
    LEFT JOIN last_order c
    ON      a.customer_code = c.customer_code
    AND     a.material_code = c.sap_product_code
    AND     d.recommend_date = c.order_date
    LEFT JOIN forecast e
    ON      d.recommend_date = e.recommend_date
    AND     d.shop_id = e.shop_id
    AND     d.material_code = e.material_code
    LEFT JOIN bp_sales f
    ON      d.shop_id = f.shop_id
    AND     d.material_code = f.material_code
    AND     d.sale_start_dt = f.start_dt
    AND     d.sale_end_dt = f.end_dt
    LEFT JOIN bp_sale_save i 
    ON      d.shop_id = i.shop_id 
    AND     d.material_code = i.material_code
    AND     d.sale_start_dt = i.start_dt
    AND     d.sale_end_dt = i.end_dt   
    LEFT JOIN replace_recommend g
    ON      a.pos_store_id = g.shop_id
    AND     a.material_group_id = g.material_group_id
    -- AND     d.recommend_date = g.recommend_date
    LEFT JOIN begin_stock h 
    ON      a.pos_store_id = h.pos_store_id
    AND     a.material_code = h.material_code
    LEFT JOIN daily_sales_sum j 
    ON      a.pos_store_id = j.pos_store_id
    AND     a.material_code = j.material_code
    AND     a.adb_time = j.bday 
)

INSERT OVERWRITE TABLE argo_2_dev.wenxiu_sellout_attribute_base PARTITION(ds='${bizdate}')
select * from combine_result;
;



-- DROP TABLE argo_2_dev.wenxiu_sellout_attribute_base;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.wenxiu_sellout_attribute_base (
--     adb_time                            STRING COMMENT '沽清日期',
--     store_code                          STRING COMMENT '门店编码',
--     pos_store_id                        STRING COMMENT 'POS门店ID',
--     customer_code                       STRING COMMENT '客户编码',
--     store_name                          STRING COMMENT '门店名称',
--     dish_code                           STRING COMMENT '菜品编码',
--     dish_name                           STRING COMMENT '菜品名称',
--     is_dish_sale                        BIGINT COMMENT '是否在售菜品',
--     dish_sellout_numerator              DOUBLE COMMENT '菜品沽清分子',
--     material_group_sellout_numerator    DOUBLE COMMENT '物料组缺货分子',
--     material_group_id                   STRING COMMENT '物料集编码',
--     sellout_dish                        STRING COMMENT '缺货菜品',
--     material_sellout_numerator          DOUBLE COMMENT '物料缺货分子',
--     replace_sellout_numerator           DOUBLE COMMENT '替换物料组缺货分子',
--     create_time                         STRING COMMENT '创建时间',
--     cancle_time                         STRING COMMENT '取消时间',
--     material_code                       STRING COMMENT '物料编码',
--     reason_level_2                      STRING COMMENT '沽清二级原因',
--     order_issue_flag                    BIGINT COMMENT '开货问题标识',
--     leading_time                        BIGINT COMMENT '到货周期',
--     open_goods                          BIGINT COMMENT '门店物料开货配置标识',
--     recommendnum                        DOUBLE COMMENT '算法推荐开货量',
--     forecast_after_tomorrow             DOUBLE COMMENT '后天预测',
--     bp                                  STRING COMMENT '订货周期day_diff',
--     sale_start_dt                       STRING COMMENT '售卖开始日期',
--     sale_end_dt                         STRING COMMENT '售卖结束日期',
--     recommend_date                      STRING COMMENT '推荐日期',
--     order_date                          STRING COMMENT '订货日期',
--     est_receive_dt                      STRING COMMENT '预计到货日期',
--     real_order_qty                      DOUBLE COMMENT '实际开货量-基础单位',
--     org_order_qty                       DOUBLE COMMENT '原始下单量-基础单位',
--     received_qty_until_bizdate          DOUBLE COMMENT '截至业务日签收量-基础单位',
--     bp_forecast                         DOUBLE COMMENT 'BP窗口预测销量',
--     start_dt                            STRING COMMENT 'BP销量统计开始日',
--     end_dt                              STRING COMMENT 'BP销量统计结束日',
--     daydiff                             STRING COMMENT 'BP销量统计周期',
--     begin_available_stock               DOUBLE COMMENT '期初库存',
--     begin_available_stock_group         DOUBLE COMMENT '物料组期初库存',
--     sales_amount                        DOUBLE COMMENT '单日实际销量',
--     sales_amount_group                  DOUBLE COMMENT '物料组单日实际销量',
--     bp_sales                            DOUBLE COMMENT 'BP窗口实际销量',
--     bp_sales_save                       DOUBLE COMMENT '历史存表BP窗口实际销量',
--     bp_sales_group                      DOUBLE COMMENT '物料组BP窗口实际销量',
--     replace_recommendnum                DOUBLE COMMENT '替换物料集推荐开货量合计',
--     replace_recommend_cnt               DOUBLE COMMENT '替换物料集推荐物料数'
-- )
-- COMMENT '菜品沽清到物料缺货归因底表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- )
-- LIFECYCLE 60;



-- select * from argo_2_dev.wenxiu_sellout_attribute_base
-- where ds = '${bizdate}'



-- with dish_sellout_reason_classify_adj as (
--         select adb_time
--         , pos_store_id
--         , dish_code
--         , create_time
--         , material_group_id
--         , nvl(material_group_id, material_code) as material_group_id_adj 
--         , material_code
--         , material_group_sellout_numerator
--         , order_issue_flag
--     from argo_2_dev.wenxiu_sellout_attribute_base
--     where ds = '${bizdate}'
--     -- and order_issue_flag = 1   --- 与智能开货有关的物料
-- )
    

-- , group_statistics as (
--     select adb_time
--         , pos_store_id
--         -- , dish_code
--         -- , create_time
--         , max(material_group_id) as material_group_id
--         , material_group_id_adj
--         , count(distinct material_code) as material_cnt
--         , min(material_group_sellout_numerator) as material_group_sellout_numerator
--         , max(order_issue_flag) as order_issue_flag
--     from dish_sellout_reason_classify_adj
--     GROUP BY  adb_time
--         , pos_store_id
--         -- , dish_code
--         -- , create_time
--         , material_group_id_adj
-- )

-- SELECT count(1), sum(order_issue_flag)
-- FROM group_statistics;

-- select count(*) from argo_2_dev.wenxiu_sellout_attribute_base
-- where ds = '${bizdate}'