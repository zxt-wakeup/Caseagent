--odps sql 
--********************************************************************--
--创建时间:2025-12-23 13:43:37
--创建者:骆云鹏-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--


SELECT
  id,
  type,
  keyword,
  context,
  province,
  city,
  address,
  occurrence_date,
  shop_id,
  create_time,
  ds
 FROM alg_prd.ads_jxc_scm_shop_intelligence_df
 WHERE ds = '20260517' ;
 






WITH recommend_by_yy AS (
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
        WHERE SUBSTR(ds, 1, 8) >= '20260403'
          AND SUBSTR(ds, 1, 8) <= '20260420'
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
        WHERE SUBSTR(ds, 1, 8) >= '20260403'
          AND SUBSTR(ds, 1, 8) <= '20260420'
    ) b
        ON a.data_id = b.data_id
    GROUP BY
        b.shop_id,
        b.material_code,
        SUBSTR(a.ds, 1, 8)
)

SELECT
    SUBSTR(a.ds, 1, 8) AS calc_ds,
    a.material_code,
    a.material_name,

    ROUND(
        SUM(ABS(sso.calc_date_real_order_label - a.predict_order))
        / SUM(sso.calc_date_real_order_label), 4
    ) AS "预测综合偏差率",

    ROUND(
        SUM(CASE WHEN a.predict_order > sso.calc_date_real_order_label
                 THEN a.predict_order - sso.calc_date_real_order_label ELSE 0 END)
        / SUM(sso.calc_date_real_order_label), 4
    ) AS "预测正向偏差率",

    ROUND(
        SUM(CASE WHEN a.predict_order < sso.calc_date_real_order_label
                 THEN sso.calc_date_real_order_label - a.predict_order ELSE 0 END)
        / SUM(sso.calc_date_real_order_label), 4
    ) AS "预测负向偏差率",

    ROUND(
        SUM(
            IF(
                NVL(sso.calc_date_real_order_label, 0) > 0
                AND ABS(NVL(sso.calc_date_real_order_label, 0) - NVL(a.predict_order, 0)) > 5
                AND ABS(NVL(sso.calc_date_real_order_label, 0) - NVL(a.predict_order, 0))
                    / NVL(sso.calc_date_real_order_label, 0) > 0.2,
                1,
                0
            )
        ) / COUNT(1), 4
    ) AS "预测综合case率",

    ROUND(
        SUM(
            IF(
                a.predict_order IS NOT NULL
                AND NVL(sso.calc_date_real_order_label, 0) > 0
                AND a.predict_order - sso.calc_date_real_order_label > 5
                AND (a.predict_order - sso.calc_date_real_order_label)
                    / sso.calc_date_real_order_label > 0.2,
                1,
                0
            )
        ) / COUNT(1), 4
    ) AS "预测正向badcase率",

    ROUND(
        SUM(
            IF(
                a.predict_order IS NOT NULL
                AND NVL(sso.calc_date_real_order_label, 0) > 0
                AND sso.calc_date_real_order_label - a.predict_order > 5
                AND (sso.calc_date_real_order_label - a.predict_order)
                    / sso.calc_date_real_order_label > 0.2,
                1,
                0
            )
        ) / COUNT(1), 4
    ) AS "预测负向badcase率",

    ROUND(
        SUM(ABS(sso.calc_date_real_order_label - yy.yy_recommend))
        / SUM(sso.calc_date_real_order_label), 4
    ) AS "运营推荐综合偏差率",

    ROUND(
        SUM(
            CASE
                WHEN yy.yy_recommend > sso.calc_date_real_order_label
                THEN yy.yy_recommend - sso.calc_date_real_order_label
                ELSE 0
            END
        ) / SUM(sso.calc_date_real_order_label), 4
    ) AS "运营推荐正向偏差率",

    ROUND(
        SUM(
            CASE
                WHEN yy.yy_recommend < sso.calc_date_real_order_label
                THEN sso.calc_date_real_order_label - yy.yy_recommend
                ELSE 0
            END
        ) / SUM(sso.calc_date_real_order_label), 4
    ) AS "运营推荐负向偏差率",

    ROUND(
        SUM(
            IF(
                NVL(sso.calc_date_real_order_label, 0) > 0
                AND ABS(NVL(sso.calc_date_real_order_label, 0) - NVL(yy.yy_recommend, 0)) > 5
                AND ABS(NVL(sso.calc_date_real_order_label, 0) - NVL(yy.yy_recommend, 0))
                    / NVL(sso.calc_date_real_order_label, 0) > 0.2,
                1,
                0
            )
        ) / COUNT(1), 4
    ) AS "运营推荐综合case率",

    ROUND(
        SUM(
            IF(
                yy.yy_recommend IS NOT NULL
                AND NVL(sso.calc_date_real_order_label, 0) > 0
                AND yy.yy_recommend - sso.calc_date_real_order_label > 5
                AND (yy.yy_recommend - sso.calc_date_real_order_label)
                    / sso.calc_date_real_order_label > 0.2,
                1,
                0
            )
        ) / COUNT(1), 4
    ) AS "运营推荐正向badcase率",

    ROUND(
        SUM(
            IF(
                yy.yy_recommend IS NOT NULL
                AND NVL(sso.calc_date_real_order_label, 0) > 0
                AND sso.calc_date_real_order_label - yy.yy_recommend > 5
                AND (sso.calc_date_real_order_label - yy.yy_recommend)
                    / sso.calc_date_real_order_label > 0.2,
                1,
                0
            )
        ) / COUNT(1), 4
    ) AS "运营推荐负向badcase率"

FROM argo_2.ads_algo_material_recommend_check_df a
INNER JOIN argo_2.ads_algo_short_shelf_items_order_df sso
    ON a.store_code = sso.store_code
   AND a.shop_id = sso.shop_id
   AND a.parent_category_id = sso.parent_category_id
   AND a.material_code = sso.material_code
   AND sso.ds = CONCAT(
       REPLACE(
           CAST(DATE_SUB(TO_DATE(SUBSTR(a.ds, 1, 8), 'yyyymmdd'), 1) AS STRING),
           '-',
           ''
       ),
       '10'
   )
LEFT JOIN recommend_by_yy yy
    ON a.shop_id = yy.shop_id
   AND a.material_code = yy.material_code
   AND SUBSTR(a.ds, 1, 8) = yy.calc_date

WHERE a.ds >= '2026040311'
  AND a.ds <= '2026042011'
  AND SUBSTR(a.ds, 9, 2) = '11'
  AND yy.yy_recommend IS NOT NULL  
  AND sso.calc_date_real_order_label IS NOT NULL
  AND a.predict_order IS NOT NULL
GROUP BY 
	SUBSTR(a.ds, 1, 8),
	a.material_code,
	a.material_name
;


SELECT
  store_code,
  store_name,
  platform_id,
  platform_name,
  title,
  event_id,
  event_type,
  show_time,
  venue_capa,
  ticket_num,
  extra,
  venue_name,
  venue_addr,
  venue_province,
  venue_city,
  poi_id,
  actors,
  show_status,
  distance_km,
  ds
 FROM alg_prd.ods_algo_intelligence_characteristics_df
 WHERE  ds = MAX_PT('alg_prd.ods_algo_intelligence_characteristics_df')
    AND event_type LIKE '%演唱%';

SELECT
*
 FROM alg_prd.ods_algo_showinfo_df
 WHERE ds = MAX_PT('alg_prd.ods_algo_showinfo_df')
 ;

SELECT
  platform_id,
  platform_name,
  title,
  event_id,
  show_time,
  event_type,
  venue_name,
  venue_province,
  venue_city,
  venue_addr,
  venue_capa,
  ticket_num,
  extra,
  ds
 FROM alg_prd.ods_algo_showinfo_new_df
 WHERE ds >= '20260301'
 AND ds <='20260331'
 AND event_type LIKE '%演唱%'
 ;




SET odps.sql.type.system.odps2 = true;

CREATE TABLE IF NOT EXISTS dwd_short_items_order_forecast_model_di(
	calc_date  STRING COMMENT '计算日',
	store_code STRING COMMENT '门店编码',
	shop_id STRING COMMENT 'pos门店id(主键)',
	material_code STRING COMMENT '物料编码',
	model_recommend_qty DOUBLE COMMENT '模型预测订货量',
	material_base_unit_code STRING COMMENT '基本单位编码',
	material_base_unit_name STRING COMMENT '基本单位',
  	p_nonzero DOUBLE COMMENT '一阶段当天订货概率',
	mu_positive DOUBLE COMMENT '二阶段预计订货量',  
    yy_recommend DOUBLE COMMENT '运营推荐订货量'
) 
PARTITIONED BY (ds STRING)
STORED AS ALIORC 
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='短保品订货预测模型');





SET odps.sql.type.system.odps2 = true;

CREATE TABLE IF NOT EXISTS ads_algo_short_shelf_life_items_order_df (
    calc_date STRING COMMENT '计算日',
    store_code STRING COMMENT '门店编码',
    shop_id STRING COMMENT 'pos门店id',
    data_id STRING COMMENT '唯一主键',
    material_code STRING COMMENT '物料编码',

    city_name STRING COMMENT '城市',
    area STRING COMMENT '仓信息',

    parent_category_id STRING COMMENT '一级分类编码',
    category_id STRING COMMENT '二级分类编码',
    spec_proportion STRING COMMENT '开货规格',

    is_weekend STRING COMMENT '是否周末(周末1，非周末0)',
    is_holiday STRING COMMENT '是否节假日(节假日1，非节假日0)',
    is_date_attribute STRING COMMENT '是否高峰(高峰1，低峰0)',

    leading_time STRING COMMENT '备货周期',
    day_diff STRING COMMENT '非日配备货天数',
    sales_days STRING COMMENT '售卖天数',

    inventory_level STRING COMMENT '库存水位线',
    is_order_day STRING COMMENT '今日是否开货',
    is_short_sku DOUBLE COMMENT '是否短保品',
    is_thaw_time STRING COMMENT '是否解冻品',

    sell_num DOUBLE COMMENT 'T&T+1理论出库数量',
    sell_num_avg_today DOUBLE COMMENT 'T日高低峰参考均销量',
    sell_num_avg_tomorrow DOUBLE COMMENT 'T+1日高低峰参考均销量',
    sell_num_avg_after_tomorrow DOUBLE COMMENT 'T+2日高低峰参考均销量',
    sell_num_avg_yesterday DOUBLE COMMENT 'T-1日高低峰参考均销量',
    real_qty_last5 BIGINT COMMENT 'T-5日实际营业桌数',
    open_num_last7 DOUBLE COMMENT 'T-7日实际开货数量',
    strategy_his_sales STRING COMMENT '策略昨日销量',

    recommendnum DOUBLE COMMENT 'T日推荐开货数量',
    yy_recommend DOUBLE COMMENT '运营推荐订货量',
    forecast_today DOUBLE COMMENT '算法今日预测',
    forecast_tomorrow DOUBLE COMMENT '算法明日预测',
    forecast_after_tomorrow DOUBLE COMMENT '算法后日预测',
    forecast_yesterday DOUBLE COMMENT '算法昨日预测',
    foc_rate DOUBLE COMMENT '未来销量波动情况',

    real_inventory DOUBLE COMMENT '真实库存',
    surplus_available_stock DOUBLE COMMENT '计算时库存',
    safe_inventory DOUBLE COMMENT '安全库存',
    theory_stock DOUBLE COMMENT '计算日理论库存',
    min_target_inventory DOUBLE COMMENT '最小目标库存',
    max_target_inventory DOUBLE COMMENT '最大目标库存',
    trans_inventory_today DOUBLE COMMENT '今日在途',
    trans_inventory_tomorrow DOUBLE COMMENT '今日已开',
    future_onthewaynum DOUBLE COMMENT '未来在途',
    onthewaynum STRING COMMENT '非日配目标库存(基本单位)',

    inventory_missing_flag STRING COMMENT '数据缺失标识',
    inventory_risk_flag STRING COMMENT '数据异常标识',

    total_supply DOUBLE COMMENT '总供给量',
    inventory_gap_to_safe DOUBLE COMMENT '距离安全库存差值',
    inventory_gap_to_min_target DOUBLE COMMENT '距离最小目标库存',
    inventory_days_by_avg_today DOUBLE COMMENT '按今日均销量能卖几天',
    inventory_days_by_strategy_sales DOUBLE COMMENT '按策略销量能卖几天',

    recent_order_forbid_date_cnt DOUBLE COMMENT '备货天数',
    last14_arrived STRING COMMENT '过去14天到货',
    safe_day INT COMMENT '安全天数',
    turnover_day DOUBLE COMMENT '理论周转天数(理论期初/高低峰销量)',
    expiration_date DOUBLE COMMENT '保质期',
    days_since_inventory DOUBLE COMMENT '最近盘点距开货日天数',
    days_since_opengoods DOUBLE COMMENT '物料加入智能开货天数',
    min_quantity DOUBLE COMMENT '最小起订量',
    max_qty DOUBLE COMMENT '近30天最大日出库',
    wastage STRING COMMENT '是否小料台物料',

    calc_date_real_order_label DOUBLE COMMENT '实际下单量(label)',
    material_base_unit_code STRING COMMENT '基本单位编码',
    material_base_unit_name STRING COMMENT '基本单位'
)
PARTITIONED BY (ds STRING)
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='短保品订货量预测数据');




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
        sales_days,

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
    WHERE ds >= '${start_date}11'
      AND ds <= '${end_date}11'
      AND SUBSTR(ds, 9, 2) = '11'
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
    m.material_base_unit_code,
    m.material_base_unit_name,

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
    NVL(o.calc_date_real_order_label, 0) AS calc_date_real_order_label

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

LIMIT 1000
;













set odps.sql.type.system.odps2 = true;
WITH table1 AS (
	SELECT 
		a.data_id AS 数据ID,
		a.adb_time AS 数据日期,
		a.busi_date AS 营业日期,
		b.delivery_dept_name AS 对应外送部门名称,
		NVL(c.ts_store_name, b.store_name) AS 门店名称_合并,
		b.type AS 业务类型,
		b.store_type AS 门店属性,
		NVL(c.ts_store_code, b.ts_store_code) AS 堂食门店编码,
		a.kry_store_id AS 客如云门店ID,
		a.source_name AS 订单来源,
		a.time_region AS 归属时段,
		a.time_region_name AS 归属时段名称,
		a.pay_mode AS 支付方式,
		a.deliver_type AS 就餐类型,
		a.order_channel AS 订单渠道,
		a.deliver_free /100 AS 配送费,
		a.shop_actual_amount /100 AS 商户实收,
		a.cust_actual_pay /100 AS 顾客实付,
		a.origin_amount /100 AS 账单原始金额,
		a.privileges_total /100 AS 优惠金额直取,
		a.privileges_amount /100 AS 优惠金额求和,
		a.shop_privilege_amount /100 AS 商户优惠金额,
		a.service_privilege_amount /100 AS 平台优惠金额,
		a.service_charge /100 AS 服务费,
		a.kry_amount_tax /100 AS 客如云收入金额含税,
		a.kry_amount /100 AS 客如云收入金额不含税,
		a.trade_num AS 订单数
    FROM uds.ads_trd_krywm_store_bill_sum_di a
    LEFT JOIN (
		SELECT t.*
        FROM (
			SELECT *,
			row_number() OVER ( partition by plat_code ) AS rn
            FROM uds.ads_feishu_manual_pub_store_map_info_df ) t
            WHERE t.rn = 1 ) b
    ON a.kry_store_id = b.plat_code
	LEFT JOIN (
		SELECT 
			kry_id ,
			kry_name ,
			ts_store_code ,
			ts_store_name ,
			REPLACE(start_date,'-','') AS start_date,
			REPLACE(end_date,'-','') AS end_date,
			'day' AS join_on
		FROM udi.ods_feishu_manual_zjz_join_ts_df
		WHERE ds = MAX_PT('udi.ods_feishu_manual_zjz_join_ts_df') ) c
			ON a.kry_store_id = c.kry_id
		WHERE a.adb_time= '20260203'
			  AND a.ds >= '20260203' 
), 
table2 AS (
	SELECT 
		数据日期 AS data_time,
		营业日期 AS busi_date,
		对应外送部门名称 AS wm_store_name,
		门店名称_合并 AS store_name,
		堂食门店编码 AS store_code,
		业务类型 AS busi_type,
		客如云收入金额含税 AS income_tax,
		订单数 AS order_num,
		订单来源 AS order_source,
		订单渠道 AS order_channel
	FROM table1 
),
-- 不同业务下的收入和单量 
table3 AS (
	SELECT 
		data_time,
		wm_store_name,
		store_name,
		store_code,
		busi_type,
		order_source,
		order_channel,
		sum(income_tax) AS income_tax,
		sum(order_num) AS order_num
	FROM table2
	GROUP BY  
		data_time, wm_store_name, store_name, store_code, busi_type, order_source, order_channel
), 
table4 AS(
SELECT 
	a.data_time,
	a.wm_store_name,
	a.store_name,
	a.store_code,
	a.busi_type,
	a.order_channel,
	a.income_tax,
	a.order_num
FROM table3 a
)

SELECT
	a.data_time,  -- 业务时间
	a.wm_store_name,  -- 外卖门店
	--COALESCE(a.store_name, b.store_name) AS store_name,  -- 门店
	COALESCE(a.store_code, b.store_code) AS store_code,   -- 门店编码
	a.busi_type,  -- 业务类型
	c.wk,   --星期
	c.province,  -- 省
	c.city,  -- 城市
	MAX(b.start_date) AS start_date,  -- 开始营业时间
	MAX(b.end_date) AS end_date,  -- 结束营业时间
	AVG(
		(unix_timestamp(b.end_date, 'HH:mm') - unix_timestamp(b.start_date, 'HH:mm') + 
		CASE WHEN b.end_date <= b.start_date THEN 86400 ELSE 0 END) / 3600 
	) AS bus_dur_hours, --营业时长
	SUM(a.order_num) AS order_count,  --订单量
	a.ds  --时间分区
FROM table4 a
LEFT JOIN (
	SELECT  
		DISTINCT store_code,
		store_name,
		SUBSTRING(bus_open_date,1,5) AS start_date,
		SUBSTRING(bus_open_date,7,5) AS end_date,
		bus_open_date
	FROM cmdm.dim_pub_store_basic 
	WHERE ds BETWEEN '20260117' AND '20260130'
		  AND store_code is not null
) b ON a.store_code = b.store_code
LEFT JOIN (
	SELECT  
		DISTINCT store_code,
        day_of_week AS wk,
		pro_id AS province,
		area_city_id AS city,
        ds
	FROM alg_prd.ods_takeaway_forecast_dish_fix_di
    WHERE ds BETWEEN '20260117' AND '20260130'
		  AND store_code is not null
) c ON a.store_code = c.store_code
    AND a.ds =c.ds
WHERE 
	a.store_code IS NOT NULL
    AND a.ds = a.data_time
	--AND a.store_name IS NOT NULL
	AND (c.city IS NOT NULL OR c.province IS NOT NULL)
	AND (b.start_date IS NOT NULL OR b.end_date IS NOT NULL)
	AND (a.wm_store_name LIKE '%北京%'
        OR a.wm_store_name LIKE '%上海%'
        OR a.wm_store_name LIKE '%天津%'
        OR a.wm_store_name LIKE '%重庆%')
GROUP BY 
	a.data_time,
	a.wm_store_name, 
	--COALESCE(a.store_name, b.store_name),
	COALESCE(a.store_code, b.store_code),
	a.busi_type, 
	a.ds,
	c.wk,
	c.province,
	c.city
ORDER BY a.wm_store_name;

SET odps.sql.hive.compatible=true;

SELECT
	a.data_time,  -- 业务时间
	a.wm_store_name,  -- 外卖门店
	--COALESCE(a.store_name, b.store_name) AS store_name,  -- 门店
	COALESCE(a.store_code, b.store_code) AS store_code,   -- 门店编码
	a.busi_type,  -- 业务类型
	c.wk, 
	c.province,  -- 省
	c.city,  -- 城市
	MAX(b.start_date) AS start_date,  -- 开始营业时间
	MAX(b.end_date) AS end_date,  -- 结束营业时间
	AVG(
		(unix_timestamp(b.end_date, 'HH:mm') - unix_timestamp(b.start_date, 'HH:mm') + 
		CASE WHEN b.end_date <= b.start_date THEN 86400 ELSE 0 END) / 3600 
	) AS bus_dur_hours, --营业时长
	SUM(a.order_num) AS order_count,  --订单量
	a.ds  --时间分区
FROM alg_prd.ads_trd_krywm_store_bill_df a
LEFT JOIN (
	SELECT  
		DISTINCT store_code,
		store_name,
		SUBSTRING(bus_open_date,1,5) AS start_date,
		SUBSTRING(bus_open_date,7,5) AS end_date,
		bus_open_date
	FROM cmdm.dim_pub_store_basic 
	WHERE ds BETWEEN '20260131' AND '20260201'
		  AND store_code is not null
) b ON a.store_code = b.store_code
LEFT JOIN (
	SELECT  
		DISTINCT store_code,
        day_of_week AS wk,
		pro_id AS province,
		area_city_id AS city,
        ds
	FROM alg_prd.ods_takeaway_forecast_dish_fix_di
    WHERE ds BETWEEN '20260131' AND '20260201'
		  AND store_code is not null
) c ON a.store_code = c.store_code
    AND a.ds =c.ds
WHERE 
	a.ds BETWEEN '20260131' AND '20260201'
	AND a.store_code IS NOT NULL
    AND a.ds = a.data_time
	AND (c.city IS NOT NULL OR c.province IS NOT NULL)
	AND (b.start_date IS NOT NULL OR b.end_date IS NOT NULL)
	AND (a.wm_store_name LIKE '%北京%'
        OR a.wm_store_name LIKE '%上海%'
        OR a.wm_store_name LIKE '%天津%'
        OR a.wm_store_name LIKE '%重庆%')
GROUP BY 
	a.data_time,
	a.wm_store_name, 
	--COALESCE(a.store_name, b.store_name),
	COALESCE(a.store_code, b.store_code),
	a.busi_type, 
	a.ds,
	c.wk,
	c.province,
	c.city
ORDER BY a.wm_store_name;


set odps.sql.type.system.odps2 = true;
WITH table1 AS (
	SELECT 
		a.data_id AS 数据ID,
		a.adb_time AS 数据日期,
		a.busi_date AS 营业日期,
		b.delivery_dept_name AS 对应外送部门名称,
		NVL(c.ts_store_name, b.store_name) AS 门店名称_合并,
		b.type AS 业务类型,
		b.store_type AS 门店属性,
		NVL(c.ts_store_code, b.ts_store_code) AS 堂食门店编码,
		a.kry_store_id AS 客如云门店ID,
		a.source_name AS 订单来源,
		a.time_region AS 归属时段,
		a.time_region_name AS 归属时段名称,
		a.pay_mode AS 支付方式,
		a.deliver_type AS 就餐类型,
		a.order_channel AS 订单渠道,
		a.deliver_free /100 AS 配送费,
		a.shop_actual_amount /100 AS 商户实收,
		a.cust_actual_pay /100 AS 顾客实付,
		a.origin_amount /100 AS 账单原始金额,
		a.privileges_total /100 AS 优惠金额直取,
		a.privileges_amount /100 AS 优惠金额求和,
		a.shop_privilege_amount /100 AS 商户优惠金额,
		a.service_privilege_amount /100 AS 平台优惠金额,
		a.service_charge /100 AS 服务费,
		a.kry_amount_tax /100 AS 客如云收入金额含税,
		a.kry_amount /100 AS 客如云收入金额不含税,
		a.trade_num AS 订单数
    FROM uds.ads_trd_krywm_store_bill_sum_di a
    LEFT JOIN (
		SELECT t.*
        FROM (
			SELECT *,
			row_number() OVER ( partition by plat_code ) AS rn
            FROM uds.ads_feishu_manual_pub_store_map_info_df ) t
            WHERE t.rn = 1 ) b
    ON a.kry_store_id = b.plat_code
	LEFT JOIN (
		SELECT 
			kry_id ,
			kry_name ,
			ts_store_code ,
			ts_store_name ,
			REPLACE(start_date,'-','') AS start_date,
			REPLACE(end_date,'-','') AS end_date,
			'day' AS join_on
		FROM udi.ods_feishu_manual_zjz_join_ts_df
		WHERE ds = MAX_PT('udi.ods_feishu_manual_zjz_join_ts_df') ) c
			ON a.kry_store_id = c.kry_id
		WHERE a.adb_time>= '20251229'
				AND a.ds >= '20251229' 
), 
table2 AS (
	SELECT 
		数据日期 AS data_time,
		营业日期 AS busi_date,
		对应外送部门名称 AS wm_store_name,
		门店名称_合并 AS store_name,
		堂食门店编码 AS store_code,
		业务类型 AS busi_type,
		客如云收入金额含税 AS income_tax,
		订单数 AS order_num,
		订单来源 AS order_source,
		订单渠道 AS order_channel
	FROM table1 
),
-- 不同业务下的收入和单量 
table3 AS (
	SELECT 
		data_time,
		wm_store_name,
		store_name,
		store_code,
		busi_type,
		sum(income_tax) AS income_tax,
		sum(order_num) AS order_num
	FROM table2
	GROUP BY  
		data_time, wm_store_name, store_name, store_code, busi_type 
) 

SELECT 
	a.date_time,
    a.wm_store_name,
	a.store_name,
	a.store_code,
	a.busi_type,
	a.income_tax,
	a.order_num,
    a.ds
FROM table3 a 
WHERE
    a.wm_store_name LIKE "%北京%";

SELECT
  data_time,
  wm_store_name,
  store_name,
  store_code,
  busi_type,
  income_tax,
  order_num,
  income_tax_all,
  order_num_all,
  ds
 FROM alg_prd.ads_trd_krywm_store_bill_df
 WHERE ds = '20260128' ;

select distinct
    store_id  --门店ID
    ,concat(
        case when cast(substr(time_morning,4,2) as bigint)<10
                    then concat(substr(time_morning,1,2) ,':00')
            when cast(substr(time_morning,4,2) as bigint)>50
                    then concat(lpad(cast(substr(time_morning,1,2) as bigint)+1,2,'0'),':00')
            else 
                    substr(time_morning,1,5)    
        end   --开始时间
        ,'~'
        ,case when substr(time_night_end,1,2)='00'
                    then '24:00'
            when cast(substr(time_night_end,4,2) as bigint)<10
                    then concat(substr(time_night_end,1,2) ,':00')
            when cast(substr(time_night_end,4,2) as bigint)>50
                    then concat(lpad(cast(substr(time_night_end,1,2) as bigint)+1,2,'0'),':00') 
            else 
                    substr(time_night_end,1,5) 
        end  --结束时间
    ) as bus_open_date --营业时间
from udi.ods_tydc_store_table_market_cfg_df  
where ds='20260128';

SELECT  DISTINCT store_code
        ,store_name
        ,pos_store_id AS shop_id
        ,bus_open_date
        ,manager_region_name
FROM    cmdm.dim_pub_store_basic a
WHERE   ds = '20260128';




SET odps.sql.hive.compatible=true;

WITH
member_history_consume AS (
    SELECT
        mbr_id,
        COUNT(1) AS consume_order_num, 
        MAX(ds) AS last_consume_time 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE
        --ds >= 0
		ds >= DATE_FORMAT(DATEADD(TO_DATE('20251130', 'yyyyMMdd'), -365, 'dd'), 'yyyyMMdd')
        AND ds < '20251201'  -- 截止到活动开始前一天
        AND mbr_id IS NOT NULL
        AND mbr_id != ''
        AND mbr_id != 'None'
    GROUP BY mbr_id 
),
-- 召回分析：活动期间消费的会员
post_campaign_consume AS (
    SELECT
        mbr_id,
        MIN(ds) AS first_recall_time,    -- 首次召回消费时间
        COUNT(1) AS recall_consume_order_num 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE
        ds >= '20251201'
        AND ds <= '20251207'
        AND mbr_id IS NOT NULL
        AND mbr_id != ''
        AND mbr_id != 'None'
    GROUP BY mbr_id 
),
table1 AS (
    SELECT 
        a.mbr_id,
        -- 消费频次分层（基于历史消费）
        CASE
            WHEN COALESCE(mhc.consume_order_num, 0) > 4 THEN '4单以上会员'
            WHEN COALESCE(mhc.consume_order_num, 0) = 4 THEN '4单会员'
            WHEN COALESCE(mhc.consume_order_num, 0) = 3 THEN '3单会员'
            WHEN COALESCE(mhc.consume_order_num, 0) = 2 THEN '2单会员'
            WHEN COALESCE(mhc.consume_order_num, 0) = 1 THEN '1单会员'
            ELSE '0单会员'
        END AS value_layer,
		ROUND(DATEDIFF(
				TO_DATE(pcc.first_recall_time, 'yyyymmdd'),  -- 首次召回消费时间
				TO_DATE(mhc.last_consume_time, 'yyyymmdd'),  -- 历史最近消费时间
				'dd'), 2
		) AS silence_days_before_recall,
        
        -- 是否召回（活动期间有消费）
        CASE 
            WHEN pcc.mbr_id IS NOT NULL THEN 1 
            ELSE 0 
        END AS is_recalled
    FROM cmdm.dim_mbr_basic AS a
    LEFT JOIN member_history_consume AS mhc
        ON a.mbr_id = mhc.mbr_id
    LEFT JOIN post_campaign_consume AS pcc
        ON a.mbr_id = pcc.mbr_id
    WHERE 
        a.ds = '20251207'
        AND a.mbr_id IS NOT NULL
        AND a.mbr_id != ''
        AND a.mbr_id != 'None'
		AND (TO_DATE(a.reg_time) >= DATEADD(TO_DATE('20251130', 'yyyyMMdd'), -365, 'dd')
        AND TO_DATE(a.reg_time) <= TO_DATE('20251130', 'yyyyMMdd'))
)

SELECT 
    a.value_layer AS 消费频次分层,
    SUM(IF(silence_days_before_recall < 30, 1, 0)) AS 30天内沉默人数,
    SUM(IF(silence_days_before_recall >= 30 AND silence_days_before_recall < 90, 1, 0)) AS 30_90天沉默人数,
    SUM(IF(silence_days_before_recall >= 90 AND silence_days_before_recall < 180, 1, 0)) AS 90_180天沉默人数,
    SUM(IF(silence_days_before_recall >= 180 AND silence_days_before_recall < 365, 1, 0)) AS 180_365天沉默人数,
    SUM(IF(silence_days_before_recall >= 365 AND silence_days_before_recall < 730, 1, 0)) AS 365_730天沉默人数,
    SUM(IF(silence_days_before_recall >= 730 , 1, 0)) AS 730天以上,
    ROUND(SUM(IF(silence_days_before_recall < 30, 1, 0)) * 100.0 / COUNT(1), 4) AS 30天内沉默占比,
    ROUND(SUM(IF(silence_days_before_recall >= 30 AND silence_days_before_recall < 90, 1, 0)) * 100.0 / COUNT(1), 4) AS 30_90天沉默占比,
    ROUND(SUM(IF(silence_days_before_recall >= 90 AND silence_days_before_recall < 180, 1, 0)) * 100.0 / COUNT(1), 4) AS 90_180天沉默占比,
    ROUND(SUM(IF(silence_days_before_recall >= 180 AND silence_days_before_recall < 365, 1, 0)) * 100.0 / COUNT(1), 4) AS 180_365天沉默占比,
    ROUND(SUM(IF(silence_days_before_recall >= 365 AND silence_days_before_recall < 730, 1, 0)) * 100.0 / COUNT(1), 4) AS 365_730天沉默占比,
    ROUND(SUM(IF(silence_days_before_recall >= 730 , 1, 0)) * 100.0 / COUNT(1), 4) AS 730天以上沉默占比,
    COUNT(1) AS 召回会员数量,
	(SELECT COUNT(DISTINCT mbr_id) FROM table1) AS 总体会员数量
    
FROM table1 AS a
WHERE a.mbr_id IS NOT NULL
    AND is_recalled = 1  -- 仅分析召回会员
GROUP BY a.value_layer
ORDER BY 
    CASE a.value_layer
        WHEN '0单会员' THEN 1
        WHEN '1单会员' THEN 2
        WHEN '2单会员' THEN 3
        WHEN '3单会员' THEN 4
        WHEN '4单会员' THEN 5
        WHEN '4单以上会员' THEN 6
    END;


SET odps.sql.hive.compatible=true;
WITH 
historical_buyers AS (
    SELECT DISTINCT
        mbr_id
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE
		ds >= '20251101'
        AND ds <= '20251130'
        AND mbr_id IS NOT NULL 
		AND mbr_id != '' 
		AND mbr_id != 'None'
),
recalled_members AS (
    SELECT
        mbr_id,
        MIN(ds) AS first_recall_time -- 首次召回消费时间
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE
        ds >= '20251201' 
		AND ds <= '20251207' -- 活动期间
        AND mbr_id IS NOT NULL 
		AND mbr_id != '' 
		AND mbr_id != 'None'
    GROUP BY mbr_id 
),
table1 AS (
    SELECT 
        a.mbr_id,
        DATEDIFF(TO_DATE(rm.first_recall_time, 'yyyymmdd'), a.reg_time,'dd') AS silence_days_before_recall,
        -- 是否在活动期间被召回
        CASE 
            WHEN rm.mbr_id IS NOT NULL THEN 1 
            ELSE 0 
        END AS is_recalled
    FROM 
        cmdm.dim_mbr_basic AS a
    LEFT JOIN 
        recalled_members AS rm ON a.mbr_id = rm.mbr_id
    LEFT JOIN
        historical_buyers AS hb ON a.mbr_id = hb.mbr_id
    WHERE 
        a.ds = '20251207' -- 使用活动结束后的最新会员快照
        AND a.mbr_id IS NOT NULL 
		AND a.mbr_id != '' 
		AND a.mbr_id != 'None'
        AND hb.mbr_id IS NULL 
		AND TO_CHAR(TO_DATE(reg_time), 'yyyyMM') = '202511'
)
SELECT 
    SUM(IF(silence_days_before_recall < 7, 1, 0)) AS 7天内沉默人数,
    SUM(IF(silence_days_before_recall >= 7 AND silence_days_before_recall < 14, 1, 0)) AS 7_14天沉默人数,
    SUM(IF(silence_days_before_recall >= 14 AND silence_days_before_recall <= 30, 1, 0)) AS 14_30天沉默人数,
    SUM(IF(silence_days_before_recall > 30, 1, 0)) AS 30天沉默人数,
    COUNT(1) AS 本批次召回会员数量,
    (SELECT COUNT(DISTINCT mbr_id) FROM table1 WHERE is_recalled = 1) AS 总召回会员数量
    
FROM table1 AS a
WHERE 
    a.mbr_id IS NOT NULL
    AND a.is_recalled = 1; -- 仅分析在活动期间被成功召回的会员


SET odps.sql.hive.compatible=true;

WITH 
member_history_consume AS (
    SELECT
        mbr_id,
        COUNT(1) AS consume_order_num, 
        MAX(ds) AS last_consume_time 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE
		ds >= '20251101'
        AND ds <= '20251130'
        AND mbr_id IS NOT NULL
        AND mbr_id != ''
        AND mbr_id != 'None'
    GROUP BY mbr_id 
),
-- 召回分析：活动期间消费的会员
post_campaign_consume AS (
    SELECT
        mbr_id,
        MIN(ds) AS first_recall_time,    -- 首次召回消费时间
        COUNT(1) AS recall_consume_order_num 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE
        ds >= '20251201'
        AND ds <= '20251207'
        AND mbr_id IS NOT NULL
        AND mbr_id != ''
        AND mbr_id != 'None'
    GROUP BY mbr_id 
),
table1 AS (
    SELECT 
        a.mbr_id,
        -- 消费频次分层（基于历史消费）
        CASE
            WHEN COALESCE(mhc.consume_order_num, 0) > 4 THEN '4单以上会员'
            WHEN (COALESCE(mhc.consume_order_num, 0) >= 2 AND COALESCE(mhc.consume_order_num, 0) <= 4) THEN '2~4单会员'
            WHEN COALESCE(mhc.consume_order_num, 0) = 1 THEN '1单会员'
            ELSE '0单会员'
        END AS value_layer,
		ROUND(DATEDIFF(
			TO_DATE(pcc.first_recall_time, 'yyyymmdd'),  -- 首次召回消费时间
			TO_DATE(mhc.last_consume_time, 'yyyymmdd'),  -- 历史最近消费时间
			'dd'), 2
		) AS silence_days_before_recall,
        
        -- 是否召回（活动期间有消费）
        CASE 
            WHEN pcc.mbr_id IS NOT NULL THEN 1 
            ELSE 0 
        END AS is_recalled
    FROM cmdm.dim_mbr_basic AS a
    LEFT JOIN member_history_consume AS mhc
        ON a.mbr_id = mhc.mbr_id
    LEFT JOIN post_campaign_consume AS pcc
        ON a.mbr_id = pcc.mbr_id
    WHERE 
        a.ds = '20251207'
        AND a.mbr_id IS NOT NULL
        AND a.mbr_id != ''
        AND a.mbr_id != 'None'
		AND TO_CHAR(TO_DATE(reg_time), 'yyyyMM') = '202511'
)

SELECT 
    a.value_layer AS 消费频次分层,
    SUM(IF(silence_days_before_recall < 7, 1, 0)) AS 7天内沉默人数,
    SUM(IF(silence_days_before_recall >= 7 AND silence_days_before_recall < 14, 1, 0)) AS 7_14天沉默人数,
    SUM(IF(silence_days_before_recall >= 14 AND silence_days_before_recall <= 30, 1, 0)) AS 14_30天沉默人数,
    COUNT(1) AS 召回会员数量,
	(SELECT COUNT(DISTINCT mbr_id) FROM table1) AS 总体会员数量
    
FROM table1 AS a
WHERE a.mbr_id IS NOT NULL
    AND is_recalled = 1  -- 仅分析召回会员
GROUP BY a.value_layer
ORDER BY 
    CASE a.value_layer
        WHEN '0单会员' THEN 1
        WHEN '1单会员' THEN 2
        WHEN '2-4单会员' THEN 3
        WHEN '4单以上会员' THEN 4
    END;
	








-- SELECT 
--     SUM(IF(sex_name='男',1,0)) AS male_count,
--     SUM(IF(sex_name='女',1,0)) AS female_count,
--     SUM(IF(sex_name='未知',1,0)) AS unknown_count,
--     SUM(IF(sex=0,1,0)) AS female_count2,
--     SUM(IF(sex=1,1,0)) AS male_count2,
--     SUM(IF(sex=2,1,0)) AS unknown_count2,
--     male_count2
-- FROM(
--     SELECT
--     company_member_id,
--     member_id,
--     member_name,
--     member_status,
--     company_id,
--     company_name,
--     shop_name,
--     lunar_birthday,
--     birthday,
--     create_time,
--     mobile,
--     sex,
--     sex_name,
--     mbr_id,
--     mbr_level_code,
--     mbr_level_name,
--     reg_time,
--     account_type_id,
--     account_type_name,
--     ds
--     FROM cmdm.dim_new_biz_mbr_basic_df
--     WHERE ds = '20251222' 
-- )
-- LIMIT 100



