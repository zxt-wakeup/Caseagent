--@exclude_input=argo_2.dwd_seal_stock_extract_check_df_transfer
--odps sql 
--********************************************************************--
--创建时间:2026-02-26 10:20:06
--创建者:骆云鹏-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

WITH store_map AS (
    -- ads_algo_gyl_base_organization_day_df是全量表
    SELECT DISTINCT
        pos_store_id AS shop_id,
        customer_code
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND nation_name IN ('中国大陆', '中国')
      AND store_name NOT IN ('嗨捞火锅北京一店', '嗨捞火锅北京二店')
),

date_information AS (
    SELECT
        calc_date,
        MAX(is_weekend) AS is_weekend,
        MAX(is_holiday) AS is_holiday,
        MAX(is_date_attribute) AS is_date_attribute
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS calc_date,
            IF(week_day IN ('星期六', '星期日'), 1, 0) AS is_weekend,
            IF(NVL(festival_holiday, '') != '', 1, 0) AS is_holiday,
            IF(date_attribute IN ('1'), 1, 0) AS is_date_attribute
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds >= '${start_date}'
          AND ds <= '${end_date}'
          AND TO_CHAR(use_date, 'yyyymmdd') >= '${start_date}'
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${end_date}'
    ) t
    GROUP BY calc_date
),

main_data AS (
    SELECT
        -- 样本主键
        SUBSTR(ds, 1, 8) AS calc_date,
        store_code,
        shop_id,
        city_name,
        area,
        data_id,  -- 全局唯一主键

        -- 商品维度
        parent_category_id,
        category_id,
        material_code,
        spec_proportion,
        material_base_unit_code,
        material_base_unit_name,
	
        -- 时效/日期基础
        CAST(NVL(leading_time, 1) AS INT) AS leading_time,  -- 备货时间
        CAST(NVL(day_diff, 1) AS INT) AS day_diff,  -- 非日配备货天数
        CAST(sales_days AS BIGINT) AS sales_days,

        -- 状态/场景
        inventory_level,
        is_order_day,
        is_short_sku,
        is_thaw_time,

        -- 历史需求
        sell_num,
        sell_num_avg_today,
        sell_num_avg_tomorrow,
        sell_num_avg_after_tomorrow,
        sell_num_avg_yesterday,
        real_qty_last5,
        open_num_last7,
        strategy_his_sales,

        -- baseline / 预测
        recommendnum,
        forecast_today,
        forecast_tomorrow,
        forecast_after_tomorrow,
        forecast_yesterday,
        foc_rate,

        -- 库存 / 在途
        real_inventory,
        surplus_available_stock,
        safe_inventory,
        theory_stock,
        min_target_inventory,
        max_target_inventory,
        trans_inventory_today,
        trans_inventory_tomorrow,
        future_onthewaynum,
        onthewaynum,

        -- 约束 / 近因 / 保鲜
        recent_order_forbid_date_cnt,
        last14_arrived,
        safe_day,
        turnover_day,
        expiration_date,
        days_since_inventory,
        days_since_opengoods,
        min_quantity,
        max_qty,
        wastage,

        -- 版本号
        version

    FROM argo_2.ads_algo_material_recommend_check_df
    -- WHERE ds >= '${start_date}11'
    --   AND ds <= '${end_date}11'
    --   AND SUBSTR(ds, 9, 2) = '11'
    WHERE ds >= '${start_date}10'
      AND ds <= '${end_date}10'
      AND SUBSTR(ds, 9, 2) = '10'
      AND parent_category_name IN ('果蔬', '保鲜')
      AND NVL(is_distribute, '否') = '是'
      AND NVL(is_open_gyl, '否') = '是'  -- 选是
      -- AND NVL(is_sale, '是') = '是' -- 不准，不用了
),

main_dedup AS (
    SELECT
        data_id,
        calc_date,
        store_code,
        shop_id,
        city_name,
        area,
        parent_category_id,
        category_id,
        material_code,
        spec_proportion,
        material_base_unit_code,
        material_base_unit_name,
        leading_time,
        day_diff,
        sales_days,
        inventory_level,
        is_order_day,
        is_short_sku,
        is_thaw_time,
        sell_num,
        sell_num_avg_today,
        sell_num_avg_tomorrow,
        sell_num_avg_after_tomorrow,
        sell_num_avg_yesterday,
        real_qty_last5,
        open_num_last7,
        strategy_his_sales,
        recommendnum,
        forecast_today,
        forecast_tomorrow,
        forecast_after_tomorrow,
        forecast_yesterday,
        foc_rate,
        real_inventory,
        surplus_available_stock,
        safe_inventory,
        theory_stock,
        min_target_inventory,
        max_target_inventory,
        trans_inventory_today,
        trans_inventory_tomorrow,
        future_onthewaynum,
        onthewaynum,
        recent_order_forbid_date_cnt,
        last14_arrived,
        safe_day,
        turnover_day,
        expiration_date,
        days_since_inventory,
        days_since_opengoods,
        min_quantity,
        max_qty,
        wastage
    FROM (
        SELECT
            t.*,
            ROW_NUMBER() OVER (
                PARTITION BY t.calc_date, t.shop_id, t.material_code, t.store_code
                ORDER BY t.version DESC, t.data_id DESC
            ) AS rn
        FROM main_data t
    ) x
    WHERE x.rn = 1
),

recommend_by_yy AS (
    -- 运营推荐量
    SELECT
        b.shop_id,
        b.material_code,
        SUBSTR(a.ds, 1, 8) AS calc_date,
        SUM(NVL(a.recommend, 0) * NVL(b.spec_proportion, 1)) AS yy_recommend
    FROM (
        SELECT
            data_id,
            recommend,
            ds
        FROM argo_2.dwd_seal_stock_extract_check_df_transfer
        WHERE SUBSTR(ds, 1, 8) >= '${start_date}'
          AND SUBSTR(ds, 1, 8) <= '${end_date}'
          AND SUBSTR(ds, 9, 2) IN ('10', '17')
          AND check_status = '2'
          AND type IN ('experiment02', 'experiment01', 'cutorder', 'vegetable')
          AND status IN ('0', '3')
    ) a
    LEFT JOIN (
        SELECT DISTINCT
            data_id,
            shop_id,
            material_code,
            spec_proportion
        FROM argo_2.ads_algo_material_recommend_check_df
        WHERE SUBSTR(ds, 1, 8) >= '${start_date}'
          AND SUBSTR(ds, 1, 8) <= '${end_date}'
    ) b
        ON a.data_id = b.data_id
    GROUP BY
        b.shop_id,
        b.material_code,
        SUBSTR(a.ds, 1, 8)
),

-- 头表去重：一个 order_code 保留一条（取窗口内最新 ds）
order_h_dedup AS (
    SELECT
        order_code,
        customer_code,
        TO_CHAR(create_time, 'yyyymmdd') AS order_data
    FROM (
        SELECT
            order_code,
            customer_code,
            create_time,
            ds,
            ROW_NUMBER() OVER (
                PARTITION BY order_code
                ORDER BY ds DESC
            ) AS rn
        FROM udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE ds >= '${start_date}'
          AND ds <= '${end_date}'
          AND hh = '23'
          AND order_status IN ('finish', 'process')
    ) t
    WHERE t.rn = 1
),

-- 明细去重：同一订单同一商品同一单位保留一条（取窗口内最新 ds）
order_i_dedup AS (
    SELECT
        order_code,
        sap_product_code,
        NVL(real_ship_num, order_num) AS actual_order_num,
        unit_no
    FROM (
        SELECT
            order_code,
            sap_product_code,
            real_ship_num,
            order_num,
            unit_no,
            ds,
            ROW_NUMBER() OVER (
                PARTITION BY order_code, sap_product_code, unit_no
                ORDER BY ds DESC
            ) AS rn
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE ds >= '${start_date}'
          AND ds <= '${end_date}'
          AND hh = '23'
          AND item_status IN ('ready', 'delivery', 'init', 'receipt')
    ) t
    WHERE t.rn = 1
),

-- 单位换算去重（防止维表重复）
unit_conv_dedup AS (
    SELECT
        ds,
        material_code,
        material_unit_code,
        MAX(unit_molecule) AS unit_molecule,
        MAX(unit_denominator) AS unit_denominator
    FROM edw_prd.dws_itm_scm_material_unit_conversion_df
    WHERE ds >= '${start_date}'
      AND ds <= '${end_date}'
    GROUP BY
        ds, material_code, material_unit_code
),

real_order_label AS (
    SELECT
        h.customer_code,
        i.sap_product_code AS material_code,
        h.order_data,
        CAST(
            SUM(
                NVL(i.actual_order_num * c.unit_molecule / c.unit_denominator, 0)
            ) AS DOUBLE
        ) AS calc_date_real_order_label
    FROM order_h_dedup h
    INNER JOIN order_i_dedup i
        ON h.order_code = i.order_code
    INNER JOIN unit_conv_dedup c
        ON h.order_data = c.ds
       AND i.sap_product_code = c.material_code
       AND i.unit_no = c.material_unit_code
    GROUP BY
        h.customer_code,
        i.sap_product_code,
        h.order_data
)

INSERT OVERWRITE TABLE alg_prd.ads_algo_short_shelf_life_items_order_df PARTITION (ds='${bizdate}')

SELECT
    -- 主键
    m.calc_date,
    m.store_code,
    m.shop_id,
    m.data_id,
    m.material_code,

    -- 门店
    m.city_name,
    m.area,

    -- 商品
    m.parent_category_id,
    m.category_id,
    m.spec_proportion,

    -- 日期信息
    NVL(d.is_weekend, 0) AS is_weekend,
    NVL(d.is_holiday, 0) AS is_holiday,
    NVL(d.is_date_attribute, 0) AS is_date_attribute,

    -- 时效/日期
    m.leading_time,
    m.day_diff,
    m.sales_days,

    -- 状态/场景
    m.inventory_level,
    m.is_order_day,
    m.is_short_sku,
    m.is_thaw_time,

    -- 历史需求
    m.sell_num,
    m.sell_num_avg_today,
    m.sell_num_avg_tomorrow,
    m.sell_num_avg_after_tomorrow,
    m.sell_num_avg_yesterday,
    m.real_qty_last5,
    m.open_num_last7,
    m.strategy_his_sales,

    -- baseline / 推荐
    m.recommendnum,
    NVL(y.yy_recommend, 0) AS yy_recommend,
    m.forecast_today,
    m.forecast_tomorrow,
    m.forecast_after_tomorrow,
    m.forecast_yesterday,
    m.foc_rate,

    -- 库存 / 在途
    m.real_inventory,
    m.surplus_available_stock,
    m.safe_inventory,
    m.theory_stock,
    m.min_target_inventory,
    m.max_target_inventory,
    m.trans_inventory_today,
    m.trans_inventory_tomorrow,
    m.future_onthewaynum,
    m.onthewaynum,

    -- 风险衍生
    CASE
        WHEN m.real_inventory IS NULL
        OR m.surplus_available_stock IS NULL
        THEN 1
        ELSE 0
    END AS inventory_missing_flag,

    CASE
        WHEN m.real_inventory < 0 THEN 1
        WHEN m.surplus_available_stock < 0 THEN 1
        WHEN ABS(m.real_inventory - m.surplus_available_stock) > 1000 THEN 1
        WHEN GREATEST(ABS(NVL(m.real_inventory, 0)), ABS(NVL(m.surplus_available_stock, 0))) > 0
            AND ABS(NVL(m.real_inventory, 0) - NVL(m.surplus_available_stock, 0))
                / GREATEST(ABS(NVL(m.real_inventory, 0)), ABS(NVL(m.surplus_available_stock, 0))) > 0.5
        THEN 1
        ELSE 0
    END AS inventory_risk_flag,
    
    -- 供给类衍生
    NVL(m.real_inventory, 0)
      + NVL(m.onthewaynum, 0)
      + NVL(m.future_onthewaynum, 0)
      + NVL(m.trans_inventory_today, 0)
      + NVL(m.trans_inventory_tomorrow, 0) AS total_supply,
    NVL(m.real_inventory, 0) - NVL(m.safe_inventory, 0) AS inventory_gap_to_safe,
    NVL(m.real_inventory, 0) - NVL(m.min_target_inventory, 0) AS inventory_gap_to_min_target,
    
    -- 库存可售天数类衍生
    CASE
        WHEN NVL(m.sell_num_avg_today, 0) > 0
        THEN NVL(m.real_inventory, 0) / NVL(m.sell_num_avg_today, 0)
        ELSE NULL
    END AS inventory_days_by_avg_today,
    CASE
        WHEN NVL(m.strategy_his_sales, 0) > 0
        THEN NVL(m.real_inventory, 0) / NVL(m.strategy_his_sales, 0)
        ELSE NULL
    END AS inventory_days_by_strategy_sales,

    -- 约束 / 保鲜 / 近因
    m.recent_order_forbid_date_cnt,
    m.last14_arrived,
    m.safe_day,
    m.turnover_day,
    m.expiration_date,
    m.days_since_inventory,
    m.days_since_opengoods,
    m.min_quantity,
    m.max_qty,
    m.wastage,

    -- label
    NVL(o.calc_date_real_order_label, 0) AS calc_date_real_order_label,
    m.material_base_unit_code,
    m.material_base_unit_name

FROM main_dedup m
LEFT JOIN store_map s
    ON m.shop_id = s.shop_id
LEFT JOIN recommend_by_yy y
    ON m.calc_date = y.calc_date
   AND m.shop_id = y.shop_id
   AND m.material_code = y.material_code
LEFT JOIN real_order_label o
    ON m.calc_date = o.order_data
   AND s.customer_code = o.customer_code
   AND m.material_code = o.material_code
LEFT JOIN date_information d
    ON m.calc_date = d.calc_date
;