set odps.sql.type.system.odps2 = true;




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
),

badcase_base AS (
    SELECT
        store_name,
        customer_code,
        pos_store_id,
        material_code,
        material_name,
        REPLACE(SUBSTR(adb_time, 1, 10), '-', '') AS sellout_dt
    FROM (
        SELECT DISTINCT
            a.adb_time,
            a.store_name,
            b.customer_code,
            b.pos_store_id,
            a.material_code,
            a.material_name
        FROM argo_2_dev.wenxiuzhang_wastage_case a
        INNER JOIN store_org_raw b
            ON a.store_name = b.store_name
    ) t
)

,badcase_key AS (
    SELECT DISTINCT
        customer_code,
        pos_store_id,
        material_code,
        sellout_dt
    FROM badcase_base
    where sellout_dt between '${start_dt}' and '${bizdate}' --badcase最晚日期是05-26
    -- where sellout_dt >= TO_CHAR(DATEADD(TO_DATE('20260526', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd')  --- 统计过去30天的缺货数据
)

,material_database AS (
    SELECT ds as adb_time, 
            store_code, 
            pos_store_id,
            customer_code
            , material_code
            , material_group_id 
            , sellout_numerator as material_sellout_numerator
            , CASE WHEN material_group_id is NULL THEN sellout_numerator ELSE replace_sellout_numerator END as replace_sellout_numerator --没有group_id的需要用sellout_numerator，否则用
            , sellout_dish
    FROM argo_2.dwd_jxc_store_material_data_base_df
    WHERE ds IN (
        SELECT DISTINCT sellout_dt
        FROM badcase_key
    )
      AND material_code IN (
        SELECT DISTINCT material_code
        FROM badcase_base
    )
      AND pos_store_id IN (
        SELECT DISTINCT pos_store_id
        FROM badcase_base
    )
)

,badcase as (
    select a.customer_code,
            a.pos_store_id,
            c.store_name,
            a.material_code,
            a.sellout_dt
            , b.material_group_id 
            , b.material_sellout_numerator
            , b.replace_sellout_numerator --没有group_id的需要用sellout_numerator
            , b.sellout_dish
    from badcase_key a 
    left join material_database b 
    on a.sellout_dt = b.adb_time 
    and a.material_code = b.material_code 
    and a.pos_store_id = b.pos_store_id
    left join store_org_raw c
    ON a.customer_code = c.customer_code
    and a.pos_store_id = c.pos_store_id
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
    WHERE   a.ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${start_dt}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
            AND TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
    AND     a.hh = '23'
    AND     a.order_status IN ('finish','process')
    AND     TO_CHAR(a.create_time, 'yyyymmdd') < '${bizdate}'
    AND     TO_CHAR(a.create_time,'yyyymmdd') > TO_CHAR(DATEADD(TO_DATE('${start_dt}', 'yyyymmdd'), -11, 'dd'), 'yyyymmdd')
    AND     REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${start_dt}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd') and '${bizdate}' 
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
    WHERE   b.ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${start_dt}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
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
            ,bk.sellout_dt
    FROM    argo_2.ads_algo_material_recommend_check_df a
    INNER JOIN badcase_key bk
    ON      a.shop_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    WHERE   SUBSTR(a.ds,1,8) >= TO_CHAR(DATEADD(TO_DATE('${start_dt}','yyyymmdd'),-11,'dd'),'yyyymmdd')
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
                -- WHERE   sale_start_dt <= '${bizdate}' --- 开货对应本次bp
                -- AND     sale_end_dt >= '${bizdate}' --- 开货对应本次bp
                WHERE   sellout_dt between sale_start_dt and sale_end_dt --- 缺货对应本次bp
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
    AND     b.bday between a.sale_start_dt and a.sale_end_dt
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
                            FROM recommend_sale_range),TO_CHAR(DATEADD(TO_DATE('${today_real}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd'))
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
    AND     a.sellout_dt = j.bday 
)


INSERT OVERWRITE TABLE argo_2_dev.wenxiuzhang_wastage_sellout PARTITION(ds='${bizdate}')
SELECT  CAST(customer_code AS STRING) AS customer_code
        ,CAST(pos_store_id AS STRING) AS pos_store_id
        ,CAST(store_name AS STRING) AS store_name
        ,CAST(material_code AS STRING) AS material_code
        ,CAST(sellout_dt AS STRING) AS sellout_dt
        ,CAST(material_group_id AS STRING) AS material_group_id
        ,CAST(material_sellout_numerator AS BIGINT) AS material_sellout_numerator
        ,CAST(replace_sellout_numerator AS BIGINT) AS replace_sellout_numerator
        ,CAST(sellout_dish AS STRING) AS sellout_dish
        ,CAST(leading_time AS BIGINT) AS leading_time
        ,CAST(open_goods AS BIGINT) AS open_goods
        ,CAST(recommendnum AS DOUBLE) AS recommendnum
        ,CAST(forecast_after_tomorrow AS STRING) AS forecast_after_tomorrow
        ,CAST(bp AS STRING) AS bp
        ,CAST(sale_start_dt AS STRING) AS sale_start_dt
        ,CAST(sale_end_dt AS STRING) AS sale_end_dt
        ,CAST(recommend_date AS STRING) AS recommend_date
        ,CAST(order_date AS STRING) AS order_date
        ,CAST(est_receive_dt AS STRING) AS est_receive_dt
        ,CAST(real_order_qty AS DOUBLE) AS real_order_qty
        ,CAST(org_order_qty AS DOUBLE) AS org_order_qty
        ,CAST(received_qty_until_bizdate AS DOUBLE) AS received_qty_until_bizdate
        ,CAST(bp_forecast AS DOUBLE) AS bp_forecast
        ,CAST(start_dt AS STRING) AS start_dt
        ,CAST(end_dt AS STRING) AS end_dt
        ,CAST(daydiff AS STRING) AS daydiff
        ,CAST(begin_available_stock AS DOUBLE) AS begin_available_stock
        ,CAST(begin_available_stock_group AS DOUBLE) AS begin_available_stock_group
        ,CAST(sales_amount AS DOUBLE) AS sales_amount
        ,CAST(sales_amount_group AS DOUBLE) AS sales_amount_group
        ,CAST(bp_sales AS DOUBLE) AS bp_sales
        ,CAST(bp_sales_save AS DOUBLE) AS bp_sales_save
        ,CAST(bp_sales_group AS DOUBLE) AS bp_sales_group
        ,CAST(replace_recommendnum AS DOUBLE) AS replace_recommendnum
        ,CAST(replace_recommend_cnt AS BIGINT) AS replace_recommend_cnt
FROM    combine_result
;


-- CREATE TABLE IF NOT EXISTS argo_2_dev.wenxiuzhang_wastage_sellout (
--     customer_code                  STRING COMMENT '客户编码',
--     pos_store_id                   STRING COMMENT 'POS门店ID',
--     store_name                     STRING COMMENT '门店名称',
--     material_code                  STRING COMMENT '物料编码',
--     sellout_dt                     STRING COMMENT '缺货日期',
--     material_group_id              STRING COMMENT '替换物料组ID',
--     material_sellout_numerator     BIGINT COMMENT '物料缺货分子',
--     replace_sellout_numerator      BIGINT COMMENT '替换物料缺货分子',
--     sellout_dish                   STRING COMMENT '缺货菜品',
--     leading_time                   BIGINT COMMENT '到货周期',
--     open_goods                     BIGINT COMMENT '是否开货',
--     recommendnum                   DOUBLE COMMENT '推荐开货数量',
--     forecast_after_tomorrow        STRING COMMENT '后日预测',
--     bp                             STRING COMMENT '订货周期',
--     sale_start_dt                  STRING COMMENT '售卖开始日期',
--     sale_end_dt                    STRING COMMENT '售卖结束日期',
--     recommend_date                 STRING COMMENT '推荐日期',
--     order_date                     STRING COMMENT '订货日期',
--     est_receive_dt                 STRING COMMENT '预计到货日期',
--     real_order_qty                 DOUBLE COMMENT '实际发货数量',
--     org_order_qty                  DOUBLE COMMENT '原始订货数量',
--     received_qty_until_bizdate     DOUBLE COMMENT '截至业务日期已收货数量',
--     bp_forecast                    DOUBLE COMMENT 'BP周期预测',
--     start_dt                       STRING COMMENT 'BP销售开始日期',
--     end_dt                         STRING COMMENT 'BP销售结束日期',
--     daydiff                        STRING COMMENT 'BP销售周期',
--     begin_available_stock          DOUBLE COMMENT '期初可用库存',
--     begin_available_stock_group    DOUBLE COMMENT '替换物料组期初可用库存',
--     sales_amount                   DOUBLE COMMENT '销售出库数量',
--     sales_amount_group             DOUBLE COMMENT '替换物料组销售出库数量',
--     bp_sales                       DOUBLE COMMENT 'BP周期销售出库数量',
--     bp_sales_save                  DOUBLE COMMENT '历史存表BP周期销售出库数量',
--     bp_sales_group                 DOUBLE COMMENT '替换物料组BP周期销售出库数量',
--     replace_recommendnum           DOUBLE COMMENT '替换物料组推荐开货数量',
--     replace_recommend_cnt          BIGINT COMMENT '替换物料组推荐物料数'
-- )
-- COMMENT '消耗品二次补货归因底表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- )
-- LIFECYCLE 60;

;
select * from argo_2_dev.wenxiuzhang_wastage_sellout
where ds = MAX_PT('argo_2_dev.wenxiuzhang_wastage_sellout')