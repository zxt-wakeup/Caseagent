--odps sql 
--********************************************************************--
--创建时间:2026-04-23 09:58:25
--创建者:骆云鹏-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

-- CREATE TABLE IF NOT EXISTS ads_mutton_order_plan_di (
--     store_code                  STRING COMMENT '门店编码',
--     store_name                  STRING COMMENT '门店名称',
--     pos_store_id                STRING COMMENT 'POS门店编码',
--     customer_code               STRING COMMENT '客户编码',
--     biz_date                    STRING COMMENT '订货日期',
--     material_code               STRING COMMENT '物料编码',
--     material_name               STRING COMMENT '物料名称',
--     source_code                 STRING COMMENT '供应链商品编码',
--     forecast_qty_raw            DOUBLE COMMENT '贡献到该物料的原始菜品预测份数',
--     forecast_qty_corr           DOUBLE COMMENT '贡献到该物料的沽清修正后菜品预测份数',
--     raw_demand_kg               DOUBLE COMMENT '原始预测换算后的物料需求kg',
--     corr_demand_kg              DOUBLE COMMENT '沽清修正后物料需求kg',
--     total_cap_kg                DOUBLE COMMENT '原始物料级上限kg',
--     total_corr_cap_kg           DOUBLE COMMENT '沽清修正后物料级上限kg',
--     final_order_kg              DOUBLE COMMENT '最终订货量(基本单位kg)',
--     final_order_open_unit       DOUBLE COMMENT '最终订货量(开货单位)',
--     sellout_factor              DOUBLE COMMENT '沽清修正倍数',
--     sellout_risk_score          DOUBLE COMMENT '沽清风险系数',
--     peak_day_type               STRING COMMENT '高低峰类型',
--     material_base_unit_code     STRING COMMENT '基本单位编码',
--     material_base_unit_name     STRING COMMENT '基本单位名称',
--     order_unit_code             STRING COMMENT '开货单位编码',
--     order_unit_name             STRING COMMENT '开货单位名称',
--     rule_version                STRING COMMENT '规则版本',
--     etl_time                    DATETIME COMMENT '数据时间'
-- )
-- PARTITIONED BY (
--     ds STRING
-- )
-- STORED AS ALIORC
-- TBLPROPERTIES (
--     'columnar.nested.type'='true',
--     'comment'='鲜切羊肉订货方案表'
-- );

INSERT OVERWRITE TABLE argo_2.ads_mutton_order_plan_di PARTITION (ds='${bizdate}')

WITH mutton_target_material AS (
    -- 只维护目标羊肉物料，菜品关系与单份重量均从 BOM 反推/命中
    SELECT '4060700' AS material_code
    UNION ALL SELECT '4060701'
    UNION ALL SELECT '4060697'
    UNION ALL SELECT '4060703'
    UNION ALL SELECT '4053292'
    UNION ALL SELECT '4053294'
    UNION ALL SELECT '4053298'
    UNION ALL SELECT '4053299'
    UNION ALL SELECT '4053297'
),
org_mapping AS (
    -- 门店编码映射：统一补充 pos_store_id，同时给 BOM 区域匹配提供 city_id
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name,
        customer_code,
        CAST(NVL(city_code, 1) AS STRING) AS city_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),
mutton_target_dish_from_material AS (
    -- 通过 BOM 规格表反推：目标羊肉物料会被哪些菜品使用，用bm.dish_unicode 精确落到菜品规格
    SELECT DISTINCT
        d.dish_code,
        bm.dish_unicode,
        d.dish_name,
        bm.material_code
    FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df bm
    JOIN udi.src_aidish_pro_bom_area_df ba
      ON bm.bom_relate_id_b = ba.bom_relate_id
    JOIN cmdm.dim_itm_dish d
      ON bm.dish_unicode = d.dish_unicode
     AND ba.dish_code = d.dish_code
     AND d.ds = MAX_PT('cmdm.dim_itm_dish')
    WHERE bm.ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
      AND ba.ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
      AND ba.change_status = '1'
      AND ba.channel_code IN ('SFWM', 'POS', '315')
      AND ba.dr = 'N'
      AND bm.material_code IN (SELECT material_code FROM mutton_target_material)
      AND bm.dish_unicode IS NOT NULL
      AND NVL(d.dish_name, '') NOT LIKE '%测试%'
),
rule_active AS (
    -- 候选菜品规则：只承担“目标物料反推出来的菜品清单”作用，不提前铺门店 BOM
    SELECT DISTINCT
        dish_code,
        dish_unicode,
        dish_name,
        material_code,
        'v5_mutton_material_driven_bom_candidate' AS rule_version
    FROM mutton_target_dish_from_material
),
target_material AS (
    SELECT DISTINCT material_code
    FROM mutton_target_material
),
target_dish_rule AS (
    -- 菜品级去重规则。后续预测、订单、沽清修正都必须保持菜品粒度，不能提前展开到物料粒度。
    SELECT DISTINCT
        dish_code,
        dish_unicode,
        dish_name
    FROM rule_active
),
special_store AS (
	-- 天津两家店先补充，后续调整
    SELECT DISTINCT
        pos_store_id
    FROM org_mapping
    WHERE pos_store_id IN ('4E54261701A7D4D8000163E32A492006', '64605FEE4467D175000163E32A49206C')

),
store_material AS (
    SELECT
        pos_store_id,
        store_code,
        store_name,
        customer_code,
        material_code,
        material_name
    FROM (
        SELECT
            pos_store_id,
            store_code,
            store_name,
            customer_code,
            material_code,
            material_name,
            ROW_NUMBER() OVER (
                PARTITION BY pos_store_id, material_code
                ORDER BY store_code, customer_code
            ) AS rn
        FROM argo_2.dwd_jxc_store_material_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
          AND pos_store_id IS NOT NULL
          AND material_code IS NOT NULL
          AND material_code IN (SELECT material_code FROM target_material)
    ) t
    WHERE rn = 1
),
forecast_dish AS (
    -- 未来 8 天菜品预测
    SELECT
        COALESCE(a.store_code, '__UNKNOWN__') AS store_code,
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        a.dish_unicode,
        a.ds AS biz_date,
        SUM(CAST(a.forecast_qty AS DOUBLE)) AS forecast_qty
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di a
    LEFT JOIN org_mapping m1
      ON a.store_code = m1.store_code
    LEFT JOIN org_mapping m2
      ON a.store_code = m2.store_old_code
    WHERE a.model = 'final'
      AND a.ds > '${bizdate}'
      AND a.ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
      AND NVL(a.forecast_qty, 0) >= 0
    GROUP BY
        COALESCE(a.store_code, '__UNKNOWN__'),
        NVL(m1.pos_store_id, m2.pos_store_id),
        a.dish_unicode,
        a.ds
),
dish_sale_status AS (
    -- 门店菜品在售状态过滤,按 pos_store_id + dish_unicode 去重，避免一米长盘因为多物料被重复放大。
    SELECT DISTINCT
        store_code,
        pos_store_id,
        dish_unicode
    FROM (
        SELECT
            store_code,
            pos_store_id,
            dish_unicode,
            ROW_NUMBER() OVER (
                PARTITION BY pos_store_id, dish_unicode
                ORDER BY ds DESC
            ) AS rn,
            is_sale,
            is_delete
        FROM argo_2.dwd_dish_status_df
        WHERE ds = MAX_PT('argo_2.dwd_dish_status_df')
          AND material_code IN (SELECT material_code FROM target_material)
    ) t
    WHERE rn = 1
      AND is_sale = 'Y'
      AND is_delete = 'N'
),
forecast_dish_valid AS (
    -- 只保留当前门店仍在售的鲜切羊肉相关菜品预测
    SELECT
        f.pos_store_id,
        f.store_code,
        f.dish_unicode,
        f.biz_date,
        f.forecast_qty
    FROM forecast_dish f
    JOIN dish_sale_status s
      ON f.pos_store_id = s.pos_store_id
     AND f.dish_unicode = s.dish_unicode
),
dish_dim_history AS (
    -- 订单事实的最小菜品粒度映射：使用 dish_connect_stan_id -> mdm_dish_id 唯一落到 dish_unicode
    SELECT
        mdm_dish_id,
        dish_code,
        dish_unicode,
        ds
    FROM cmdm.dim_itm_dish
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days} - 1, 'dd'), 'yyyymmdd')
      AND ds <= '${bizdate}'
      AND dish_unicode IS NOT NULL
),
calendar_day_type_hist AS (
    SELECT
        biz_date,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS day_type
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            festival_holiday,
            date_attribute,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days}, 'dd'), 'yyyymmdd')
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${bizdate}'
    ) t
    WHERE rn = 1
),
calendar_weekday_hist AS (
    SELECT
        biz_date,
        week_day
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            week_day,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -27, 'dd'), 'yyyymmdd')
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${bizdate}'
    ) t
    WHERE rn = 1
),
calendar_day_type_future AS (
    SELECT
        biz_date,
        week_day,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS day_type,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN '高峰日'
            ELSE '低峰日'
        END AS peak_day_type,
        CASE
            WHEN NVL(festival_holiday, '') <> '' THEN 'holiday'
            WHEN date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS demand_day_level
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            festival_holiday,
            date_attribute,
            week_day,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') > '${bizdate}'
          AND TO_CHAR(use_date, 'yyyymmdd') <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
    ) t
    WHERE rn = 1
),
date_peak_type AS (
    SELECT DISTINCT
        biz_date,
        peak_day_type,
        demand_day_level
    FROM calendar_day_type_future
),
mutton_recent_sale_weekday_whitelist AS (
    -- 羊肉门店菜品近期真实售卖白名单，粒度：门店 + 菜品 + week_day，避免系统在售但门店近期实际没卖的菜品进入订货计算
    SELECT
        b.pos_store_id,
        b.dish_unicode,
        c.week_day,
        COUNT(DISTINCT CASE WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0 THEN b.ds ELSE NULL END) AS sale_days,
        SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) AS recent_sale_qty
    FROM argo_2.dwd_forecast_dish_basedata_df b
    JOIN calendar_weekday_hist c
      ON b.ds = c.biz_date
    JOIN target_dish_rule r
      ON b.dish_unicode = r.dish_unicode
    WHERE b.ds <= '${bizdate}'
      AND b.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -27, 'dd'), 'yyyymmdd')
      AND b.dish_unicode IS NOT NULL
    GROUP BY b.pos_store_id, b.dish_unicode, c.week_day
    HAVING COUNT(DISTINCT CASE WHEN CAST(NVL(b.sale_quantity, 0) AS DOUBLE) > 0 THEN b.ds ELSE NULL END) >= 2
       AND SUM(CAST(NVL(b.sale_quantity, 0) AS DOUBLE)) >= 2
),
forecast_dish_valid_sale AS (
    -- 只保留未来对应 week_day 在最近 28 天真实售卖过的羊肉菜品预测
    SELECT
        f.pos_store_id,
        f.store_code,
        f.dish_unicode,
        f.biz_date,
        f.forecast_qty
    FROM forecast_dish_valid f
    LEFT JOIN calendar_day_type_future c
      ON f.biz_date = c.biz_date
    JOIN mutton_recent_sale_weekday_whitelist h
      ON f.pos_store_id = h.pos_store_id
     AND f.dish_unicode = h.dish_unicode
     AND c.week_day = h.week_day
),
target_dish AS (
    -- 本次羊肉订货涉及的目标菜品，保持菜品粒度，不展开物料，这里已经经过“系统在售 + 近期真实售卖”双重过滤
    SELECT DISTINCT
        f.pos_store_id,
        f.store_code,
        r.dish_code,
        f.dish_unicode
    FROM forecast_dish_valid_sale f
    JOIN target_dish_rule r
      ON f.dish_unicode = r.dish_unicode
),
forecast_day_type AS (
    SELECT DISTINCT
        f.store_code,
        f.pos_store_id,
        f.dish_unicode,
        f.biz_date,
        c.week_day,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM forecast_dish_valid_sale f
    LEFT JOIN calendar_day_type_future c
      ON f.biz_date = c.biz_date
),
sellout_event_raw AS (
    -- 沽清事件原始窗口
    -- 规则：
    -- 1. 业务日仍按 08:00 到次日 08:00：DATEADD(create_time, -8, 'hh')
    -- 2. 实际自然时钟 22:00（含）以后允许沽清，不纳入损失修正
    -- 3. 22:00 前创建但取消超过 22:00 的，窗口截断到实际 21:59
    -- 4. 业务日时间轴：实际 08:00 = 0，实际 22:00 = 840
    SELECT
        x.store_code,
        x.pos_store_id,
        x.dish_unicode,
        x.biz_date,

	CASE
	-- 实际自然时钟 22:00~次日07:59 创建的沽清，不参与修正
	  WHEN x.create_actual_min >= 22 * 60
	    OR x.create_actual_min < 8 * 60
	  THEN NULL
	  ELSE x.create_biz_min
	END AS sellout_start_min,

	CASE
		-- 实际自然时钟 22:00~次日07:59 创建的沽清，不参与修正
		WHEN x.create_actual_min >= 22 * 60
		  OR x.create_actual_min < 8 * 60
		THEN NULL

		-- 未取消，默认持续到实际 21:59
		WHEN x.cancle_time IS NULL THEN 14 * 60 - 1

		-- 取消跨业务日，截断到实际 21:59
		WHEN x.cancel_biz_date > x.biz_date THEN 14 * 60 - 1

		-- 取消时间在实际22:00~次日07:59，截断到实际21:59
		WHEN x.cancel_actual_min >= 22 * 60
		  OR x.cancel_actual_min < 8 * 60
		THEN 14 * 60 - 1

		-- 否则使用取消时间对应的业务日分钟
		ELSE x.cancel_biz_min
	END AS sellout_end_min

    FROM (
        SELECT
            s.store_code,
            NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
            t.dish_unicode,
            s.create_time,
            s.cancle_time,

            -- 业务日：08:00 到次日 08:00
            TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd') AS biz_date,

            -- 实际自然时钟分钟：用于判断实际 22:00 后允许沽清
            CAST(SUBSTR(CAST(s.create_time AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(s.create_time AS STRING), 15, 2) AS BIGINT) AS create_actual_min,

            CASE
                WHEN s.cancle_time IS NOT NULL THEN
                    CAST(SUBSTR(CAST(s.cancle_time AS STRING), 12, 2) AS BIGINT) * 60
                    + CAST(SUBSTR(CAST(s.cancle_time AS STRING), 15, 2) AS BIGINT)
                ELSE NULL
            END AS cancel_actual_min,

            -- 业务日分钟：实际 08:00 = 0。实际 22:00 = 840
            CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
            + CAST(SUBSTR(CAST(DATEADD(s.create_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT) AS create_biz_min,

            CASE
                WHEN s.cancle_time IS NOT NULL THEN
                    TO_CHAR(DATEADD(s.cancle_time, -8, 'hh'), 'yyyymmdd')
                ELSE NULL
            END AS cancel_biz_date,

            CASE
                WHEN s.cancle_time IS NOT NULL THEN
                    CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 12, 2) AS BIGINT) * 60
                    + CAST(SUBSTR(CAST(DATEADD(s.cancle_time, -8, 'hh') AS STRING), 15, 2) AS BIGINT)
                ELSE NULL
            END AS cancel_biz_min

        FROM uds.ads_itm_sell_out_increase_di s

        LEFT JOIN org_mapping m1
          ON s.store_code = m1.store_code

        LEFT JOIN org_mapping m2
          ON s.store_code = m2.store_old_code

        JOIN target_dish t
          ON NVL(m1.pos_store_id, m2.pos_store_id) = t.pos_store_id
         AND s.dish_code = t.dish_code

        WHERE s.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days} - 1, 'dd'), 'yyyymmdd')
          AND s.ds <= '${bizdate}'
          AND s.create_time IS NOT NULL

          AND TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd')
              >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days}, 'dd'), 'yyyymmdd')

          AND TO_CHAR(DATEADD(s.create_time, -8, 'hh'), 'yyyymmdd')
              <= '${bizdate}'
    ) x
),
sellout_event_valid AS (
    SELECT
        store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        sellout_start_min,
        sellout_end_min
    FROM sellout_event_raw
    WHERE sellout_start_min IS NOT NULL
      AND sellout_end_min IS NOT NULL
      AND sellout_start_min <= sellout_end_min

      -- 过滤短暂沽清/误操作噪音：有效窗口至少 30 分钟
      AND sellout_end_min - sellout_start_min + 1 >= 30
),
sellout_event_tagged AS (
    SELECT
        e.store_code,
        e.pos_store_id,
        e.dish_unicode,
        e.biz_date,
        e.sellout_start_min,
        e.sellout_end_min,
        MAX(e.sellout_end_min) OVER (
            PARTITION BY e.pos_store_id, e.dish_unicode, e.biz_date
            ORDER BY e.sellout_start_min, e.sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING
        ) AS prev_max_end_min
    FROM sellout_event_valid e
),
sellout_event_grouped AS (
    SELECT
        store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        sellout_start_min,
        sellout_end_min,
        SUM(
            CASE
                WHEN prev_max_end_min IS NULL THEN 1
                WHEN sellout_start_min <= prev_max_end_min + 1 THEN 0
                ELSE 1
            END
        ) OVER (
            PARTITION BY pos_store_id, dish_unicode, biz_date
            ORDER BY sellout_start_min, sellout_end_min
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS grp_id
    FROM sellout_event_tagged
),
sellout_window AS (
    -- 合并同一天内、同门店、同菜品重叠或相邻的多段沽清窗口，避免重复计算损失
    SELECT
        MAX(store_code) AS store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        MIN(sellout_start_min) AS sellout_start_min,
        MAX(sellout_end_min) AS sellout_end_min
    FROM sellout_event_grouped
    GROUP BY
        pos_store_id,
        dish_unicode,
        biz_date,
        grp_id
),
sellout_day_flag AS (
    SELECT DISTINCT store_code, pos_store_id, dish_unicode, biz_date, 1 AS is_sellout
    FROM sellout_window
),
actual_hourly_sale AS (
    -- 历史小时销量
    SELECT
        o.store_code,
        o.pos_store_id,
        d.dish_unicode,
        TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd') AS biz_date,
        CAST(SUBSTR(CAST(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh') AS STRING), 12, 2) AS BIGINT) AS hour_of_day,
        SUM(CAST(NVL(o.quantity, 0) AS DOUBLE)) AS observed_hourly_qty
    FROM edw_prd.dwd_trd_order_di o
    JOIN dish_dim_history d
      ON o.dish_connect_stan_id = d.mdm_dish_id
     AND o.ds = d.ds
    JOIN target_dish t
      ON o.pos_store_id = t.pos_store_id
     AND d.dish_unicode = t.dish_unicode
    WHERE o.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days} - 1, 'dd'), 'yyyymmdd')
      AND o.ds <= '${bizdate}'
      AND TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), ${history_offset_days}, 'dd'), 'yyyymmdd')
      AND TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd') <= '${bizdate}'
    GROUP BY
        o.store_code,
        o.pos_store_id,
        d.dish_unicode,
        TO_CHAR(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh'), 'yyyymmdd'),
        CAST(SUBSTR(CAST(DATEADD(FROM_UNIXTIME(CAST(o.order_dish_time / 1000 AS BIGINT)), -8, 'hh') AS STRING), 12, 2) AS BIGINT)
),
actual_hourly_tagged AS (
    SELECT
        a.*,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM actual_hourly_sale a
    LEFT JOIN calendar_day_type_hist c
      ON a.biz_date = c.biz_date
),
actual_daily_tagged AS (
    SELECT
        store_code,
        pos_store_id,
        dish_unicode,
        biz_date,
        day_type,
        SUM(observed_hourly_qty) AS observed_qty
    FROM actual_hourly_tagged
    GROUP BY store_code, pos_store_id, dish_unicode, biz_date, day_type
),
actual_hourly_non_sellout AS (
    -- 剔除沽清窗口内小时，用非沽清小时构建 baseline
    SELECT
        a.store_code,
        a.pos_store_id,
        a.dish_unicode,
        a.biz_date,
        a.hour_of_day,
        a.day_type,
        a.observed_hourly_qty
    FROM actual_hourly_tagged a
    WHERE NOT EXISTS (
        SELECT 1
        FROM sellout_window s
        WHERE s.pos_store_id = a.pos_store_id
          AND s.dish_unicode = a.dish_unicode
          AND s.biz_date = a.biz_date
          AND LEAST(s.sellout_end_min, a.hour_of_day * 60 + 59)
              >= GREATEST(s.sellout_start_min, a.hour_of_day * 60)
    )
),
baseline_store_offset_days AS (
    -- 卖出小时均值：仅基于历史上真实卖出的非沽清小时构建 baseline
    SELECT
        store_code,
        pos_store_id,
        dish_unicode,
        day_type,
        hour_of_day,
        COUNT(DISTINCT biz_date) AS sample_days,
        AVG(observed_hourly_qty) AS baseline_hourly_qty
    FROM actual_hourly_non_sellout
    GROUP BY store_code, pos_store_id, dish_unicode, day_type, hour_of_day
),
sellout_window_tagged AS (
    SELECT
        s.*,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM sellout_window s
    LEFT JOIN calendar_day_type_hist c
      ON s.biz_date = c.biz_date
),
sellout_daily_loss AS (
    -- 估算沽清区间损失销量
    SELECT
        s.store_code,
        s.pos_store_id,
        s.dish_unicode,
        s.biz_date,
        s.day_type,
        SUM(
            CASE
                WHEN NVL(b.sample_days, 0) >= 5
                 AND LEAST(s.sellout_end_min, b.hour_of_day * 60 + 59)
                     >= GREATEST(s.sellout_start_min, b.hour_of_day * 60)
                THEN NVL(b.baseline_hourly_qty, 0)
                     * (
                         LEAST(s.sellout_end_min, b.hour_of_day * 60 + 59)
                         - GREATEST(s.sellout_start_min, b.hour_of_day * 60)
                         + 1
                       ) / 60.0
                ELSE 0
            END
        ) AS lost_qty_raw
    FROM sellout_window_tagged s
    LEFT JOIN baseline_store_offset_days b
      ON s.pos_store_id = b.pos_store_id
     AND s.dish_unicode = b.dish_unicode
     AND s.day_type = b.day_type
    GROUP BY s.store_code, s.pos_store_id, s.dish_unicode, s.biz_date, s.day_type
),
daily_obs_lost AS (
    -- 当日估算少卖量最高不超过实际观察销量的60%，对全天沽清但实际销量为 0 的菜品，不承担少卖损失，仅作为 sellout 标记
    SELECT
        COALESCE(a.store_code, l.store_code) AS store_code,
        COALESCE(a.pos_store_id, l.pos_store_id) AS pos_store_id,
        COALESCE(a.dish_unicode, l.dish_unicode) AS dish_unicode,
        COALESCE(a.biz_date, l.biz_date) AS biz_date,
        COALESCE(a.day_type, l.day_type) AS day_type,
        NVL(a.observed_qty, 0) AS observed_qty,
        CASE
            WHEN NVL(l.lost_qty_raw, 0) > NVL(a.observed_qty, 0) * 0.6 THEN NVL(a.observed_qty, 0) * 0.6
            ELSE NVL(l.lost_qty_raw, 0)
        END AS lost_qty_capped,
        NVL(s.is_sellout, CASE WHEN l.biz_date IS NOT NULL THEN 1 ELSE 0 END) AS is_sellout
    FROM actual_daily_tagged a
    FULL OUTER JOIN sellout_daily_loss l
      ON a.pos_store_id = l.pos_store_id
     AND a.dish_unicode = l.dish_unicode
     AND a.biz_date = l.biz_date
     AND a.day_type = l.day_type
    LEFT JOIN sellout_day_flag s
      ON COALESCE(a.pos_store_id, l.pos_store_id) = s.pos_store_id
     AND COALESCE(a.dish_unicode, l.dish_unicode) = s.dish_unicode
     AND COALESCE(a.biz_date, l.biz_date) = s.biz_date
),
dish_correction_factor AS (
    -- 考虑售罄损失之后，真实需求相对实际销量的放大倍数
    SELECT
        store_code,
        pos_store_id,
        dish_unicode,
        day_type,
        COUNT(DISTINCT biz_date) AS sample_days,
        COUNT(DISTINCT CASE WHEN is_sellout = 1 THEN biz_date ELSE NULL END) AS sellout_days,
        SUM(observed_qty) AS observed_qty_sum,
        SUM(lost_qty_capped) AS lost_qty_sum,
        CASE
            WHEN SUM(observed_qty) <= 0 THEN 1.0
            ELSE (SUM(observed_qty) + SUM(lost_qty_capped)) / SUM(observed_qty)
        END AS factor_raw,
        CASE
            WHEN COUNT(DISTINCT biz_date) < 7 THEN 0.0
            WHEN COUNT(DISTINCT CASE WHEN is_sellout = 1 THEN biz_date ELSE NULL END) * 1.0 / COUNT(DISTINCT biz_date) < 0.10 THEN 0.0
            ELSE LEAST(
                1.0,
                COUNT(DISTINCT CASE WHEN is_sellout = 1 THEN biz_date ELSE NULL END) * 1.0 / COUNT(DISTINCT biz_date)
            )
        END AS sellout_risk_score
    FROM daily_obs_lost
    GROUP BY store_code, pos_store_id, dish_unicode, day_type
),
forecast_dish_corr AS (
    SELECT
        f.store_code,
        f.pos_store_id,
        f.biz_date,
        f.dish_unicode,
        fd.week_day,
        f.forecast_qty AS forecast_qty_raw,
        CASE
            WHEN c.sample_days < 7 THEN 1.0
            WHEN c.factor_raw < 1.0 THEN 1.0
            WHEN c.factor_raw > 1.35 THEN 1.35
            ELSE NVL(c.factor_raw, 1.0)
        END AS sellout_factor,
        NVL(c.sellout_risk_score, 0.0) AS sellout_risk_score,
        ROUND(
            f.forecast_qty
            * (
                1 + NVL(c.sellout_risk_score, 0.0)
                * (
                    CASE
                        WHEN c.sample_days < 7 THEN 1.0
                        WHEN c.factor_raw < 1.0 THEN 1.0
                        WHEN c.factor_raw > 1.35 THEN 1.35
                        ELSE NVL(c.factor_raw, 1.0)
                    END - 1
                )
            )
        , 6) AS forecast_qty_corr,
        ROUND(
            f.forecast_qty
            * (
                1 + NVL(c.sellout_risk_score, 0.0)
                * (
                    CASE
                        WHEN c.sample_days < 7 THEN 1.0
                        WHEN c.factor_raw < 1.0 THEN 1.0
                        WHEN c.factor_raw > 1.35 THEN 1.35
                        ELSE NVL(c.factor_raw, 1.0)
                    END - 1
                )
            )
            - f.forecast_qty
        , 6) AS sellout_uplift_qty
    FROM forecast_dish_valid_sale f
    LEFT JOIN forecast_day_type fd
      ON f.pos_store_id = fd.pos_store_id
     AND f.dish_unicode = fd.dish_unicode
     AND f.biz_date = fd.biz_date
    LEFT JOIN dish_correction_factor c
      ON f.pos_store_id = c.pos_store_id
     AND f.dish_unicode = c.dish_unicode
     AND COALESCE(fd.day_type, 'normal') = c.day_type
),
forecast_dish_corr_with_dim AS (
    -- 用已经通过“预测 + 在售 + 近期售卖 + 沽清修正”的门店菜品作为BOM命中驱动
    SELECT
        f.store_code,
        f.pos_store_id,
        f.biz_date,
        r.dish_code,
        f.dish_unicode,
        r.dish_name,
        o.store_old_code,
        o.store_name,
        o.customer_code,
        o.city_id,
        f.week_day,
        f.forecast_qty_raw,
        f.sellout_factor,
        f.sellout_risk_score,
        f.forecast_qty_corr,
        f.sellout_uplift_qty
    FROM forecast_dish_corr f
    JOIN target_dish_rule r
      ON f.dish_unicode = r.dish_unicode
    LEFT JOIN org_mapping o
      ON f.pos_store_id = o.pos_store_id
),
mutton_bom_area_base AS (
    -- 只保留候选羊肉菜品对应的有效 BOM 区域规则
    SELECT
        area_code,
        area_name,
        bom_relate_id,
        dish_code,
        area_type,
        bom_type,
        bom_sort
    FROM udi.src_aidish_pro_bom_area_df
    WHERE ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
      AND change_status = '1'
      AND channel_code IN ('SFWM', 'POS', '315')
      AND dr = 'N'
      AND dish_code IN (
          SELECT DISTINCT dish_code
          FROM target_dish_rule
      )
),
mutton_bom_hit_candidate AS (
    -- 门店级 BOM：area_type = 3，使用dish_code + pos_store_id匹配
    SELECT
        f.pos_store_id,
        f.store_code,
        f.store_old_code,
        f.store_name,
        f.customer_code,
        f.city_id,
        f.biz_date,
        f.dish_code,
        f.dish_unicode,
        f.dish_name,
        a.bom_relate_id,
        a.area_code,
        a.area_name,
        a.area_type,
        a.bom_type,
        a.bom_sort
    FROM forecast_dish_corr_with_dim f
    JOIN mutton_bom_area_base a
      ON f.dish_code = a.dish_code
     AND f.pos_store_id = a.area_code
    WHERE a.area_type = 3
    UNION ALL
    -- 城市级 BOM：area_type = 2，使用 dish_code + city_id 匹配
    SELECT
        f.pos_store_id,
        f.store_code,
        f.store_old_code,
        f.store_name,
        f.customer_code,
        f.city_id,
        f.biz_date,
        f.dish_code,
        f.dish_unicode,
        f.dish_name,
        a.bom_relate_id,
        a.area_code,
        a.area_name,
        a.area_type,
        a.bom_type,
        a.bom_sort
    FROM forecast_dish_corr_with_dim f
    JOIN mutton_bom_area_base a
      ON f.dish_code = a.dish_code
     AND f.city_id = a.area_code
    WHERE a.area_type = 2
    UNION ALL
    -- 全国级 BOM：area_type = 1，仅使用 dish_code 匹配
    SELECT
        f.pos_store_id,
        f.store_code,
        f.store_old_code,
        f.store_name,
        f.customer_code,
        f.city_id,
        f.biz_date,
        f.dish_code,
        f.dish_unicode,
        f.dish_name,
        a.bom_relate_id,
        a.area_code,
        a.area_name,
        a.area_type,
        a.bom_type,
        a.bom_sort
    FROM forecast_dish_corr_with_dim f
    JOIN mutton_bom_area_base a
      ON f.dish_code = a.dish_code
    WHERE a.area_type = 1
),
mutton_bom_hit_final AS (
    -- 同一门店、日期、dish_unicode 如果同时命中门店级/城市级/全国级，优先取 area_type 最大的规则
    SELECT
        pos_store_id,
        store_code,
        store_old_code,
        store_name,
        customer_code,
        city_id,
        biz_date,
        dish_code,
        dish_unicode,
        dish_name,
        bom_relate_id,
        area_code,
        area_name,
        area_type,
        bom_type,
        bom_sort
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY pos_store_id, biz_date, dish_code, dish_unicode
                ORDER BY area_type DESC, bom_sort DESC, bom_relate_id DESC
            ) AS rn
        FROM mutton_bom_hit_candidate
    ) t
    WHERE rn = 1
),
forecast_dish_bom_material_rule AS (
    -- 最终用于展开物料的门店菜品 BOM 规则：从命中的 bom_relate_id + dish_unicode 中取目标羊肉物料和 stock_usage
    SELECT
        pos_store_id,
        store_code,
        biz_date,
        dish_code,
        dish_unicode,
        dish_name,
        material_code,
        material_name,
        CAST(serving_weight_kg AS DOUBLE) AS serving_weight_kg,
        CAST(0.1 AS DOUBLE) AS loss_rate,
        bom_relate_id,
        area_type,
        bom_sort,
        'v5_mutton_material_driven_bom_weight_forecast_scope' AS rule_version
    FROM (
        SELECT
            f.pos_store_id,
            f.store_code,
            f.biz_date,
            f.dish_code,
            f.dish_unicode,
            f.dish_name,
            bm.material_code,
            bm.material_name_b AS material_name,
            CASE
                WHEN CAST(bm.stock_usage AS DOUBLE) > 0
                 AND CAST(bm.stock_usage AS DOUBLE) < 10
                THEN CAST(bm.stock_usage AS DOUBLE)

                WHEN CAST(bm.stock_usage AS DOUBLE) >= 10
                THEN CAST(bm.stock_usage AS DOUBLE) / 1000.0

                ELSE NULL
            END AS serving_weight_kg,
            f.bom_relate_id,
            f.area_type,
            f.bom_sort,
            ROW_NUMBER() OVER (
                PARTITION BY
                    f.pos_store_id,
                    f.biz_date,
                    f.dish_unicode,
                    bm.material_code
                ORDER BY
                    CAST(bm.stock_usage AS DOUBLE) DESC,
                    f.area_type DESC,
                    f.bom_sort DESC,
                    f.bom_relate_id DESC
            ) AS rn
        FROM mutton_bom_hit_final f
        JOIN udi.src_pos_pro_bom_material_pro_bom_stock_consume_df bm
          ON f.bom_relate_id = bm.bom_relate_id_b
         AND f.dish_unicode = bm.dish_unicode
        WHERE bm.ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
          AND bm.material_code IN (SELECT material_code FROM mutton_target_material)
          AND CAST(bm.stock_usage AS DOUBLE) > 0
    ) t
    WHERE rn = 1
      AND serving_weight_kg > 0
),
mutton_material_demand_raw AS (
    -- 在菜品级沽清修正完成后，再基于“当前预测门店菜品命中的 BOM”展开到物料粒度
    SELECT
        f.store_code,
        f.pos_store_id,
        f.biz_date,
        r.dish_code,
        f.dish_unicode,
        r.dish_name,
        r.material_code,
        r.material_name,
        r.serving_weight_kg,
        r.loss_rate,
        f.forecast_qty_raw,
        f.forecast_qty_corr,
        f.sellout_factor,
        f.sellout_risk_score,
        f.sellout_uplift_qty,
        ROUND(f.forecast_qty_raw * r.serving_weight_kg / (1 - r.loss_rate), 6) AS raw_demand_kg,
        ROUND(f.forecast_qty_corr * r.serving_weight_kg / (1 - r.loss_rate), 6) AS corr_demand_kg,
        r.rule_version
    FROM forecast_dish_corr f
    JOIN forecast_dish_bom_material_rule r
      ON f.pos_store_id = r.pos_store_id
     AND f.biz_date = r.biz_date
     AND f.dish_unicode = r.dish_unicode
),
mutton_material_agg AS (
    -- 按门店 + 日期 + 羊肉物料编码汇总
    SELECT
        store_code,
        pos_store_id,
        biz_date,
        material_code,
        material_name,
        MAX(rule_version) AS rule_version,
        MAX(loss_rate) AS loss_rate,
        SUM(forecast_qty_raw) AS forecast_qty_raw,
        SUM(forecast_qty_corr) AS forecast_qty_corr,
        SUM(sellout_uplift_qty) AS sellout_uplift_qty,
        SUM(raw_demand_kg) AS raw_demand_kg,
        SUM(corr_demand_kg) AS corr_demand_kg,
        ROUND(
            CASE
                WHEN SUM(forecast_qty_raw) <= 0 THEN 1.0
                WHEN SUM(forecast_qty_corr) / SUM(forecast_qty_raw) > 1.0
                THEN SUM(forecast_qty_corr) / SUM(forecast_qty_raw)
                ELSE 1.0
            END
        , 6) AS sellout_factor,
        ROUND(AVG(sellout_risk_score), 6) AS sellout_risk_score
    FROM mutton_material_demand_raw
    GROUP BY store_code, pos_store_id, biz_date, material_code, material_name
),
mutton_total_cap AS (
    -- 羊肉物料级 total_cap_kg,粒度：门店 + 日期 + 物料编码
    SELECT
        pos_store_id,
        biz_date,
        material_code,
        MAX(material_base_unit_code) AS material_base_unit_code,
        SUM(CAST(forecast_qty AS DOUBLE)) AS total_cap_kg
    FROM argo_2.dwd_forecast_dish_sale_data_df
    WHERE ds = '${bizdate}'
      AND `type` = 'dish'
      AND material_code IN (SELECT material_code FROM target_material)
      AND biz_date > '${bizdate}'
      AND biz_date <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'dd'), 'yyyymmdd')
    GROUP BY pos_store_id, biz_date, material_code
),
rule_dish_mutton_weight AS (
    -- 门店-菜品-羊肉物料单份消耗：从未来预测范围已经命中的有效 BOM 中去重，供历史动促销量换算使用
    SELECT
        pos_store_id,
        dish_code,
        dish_unicode,
        material_code,
        MAX(serving_weight_kg) AS serving_weight_kg,
        MAX(loss_rate) AS loss_rate
    FROM forecast_dish_bom_material_rule
    GROUP BY
        pos_store_id,
        dish_code,
        dish_unicode,
        material_code
),
dynamic_promo_dish_daily_raw AS (
    -- 动促菜品日销量：先聚合到门店-业务日-菜品，避免同一菜品多条任务记录造成重复
    SELECT
        NVL(m1.pos_store_id, m2.pos_store_id) AS pos_store_id,
        w.dish_code,
        w.dish_unicode,
        a.busi_date AS biz_date,
        SUM(CAST(NVL(a.sale_quantity, 0) AS DOUBLE)) AS dynamic_promo_sale_qty
    FROM edw_prd.dwt_trd_dish_sale_task_shop_di a
    LEFT JOIN org_mapping m1
      ON CAST(a.store_code AS STRING) = m1.store_code
    LEFT JOIN org_mapping m2
      ON CAST(a.store_code AS STRING) = m2.store_old_code
    JOIN (
        SELECT DISTINCT
            pos_store_id,
            dish_code,
            dish_unicode
        FROM rule_dish_mutton_weight
    ) w
      ON NVL(m1.pos_store_id, m2.pos_store_id) = w.pos_store_id
     AND CAST(a.dish_code AS STRING) = CAST(w.dish_code AS STRING)
    WHERE a.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -50, 'dd'), 'yyyymmdd')
      AND a.ds < '${bizdate}'
      AND a.busi_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -50, 'dd'), 'yyyymmdd')
      AND a.busi_date < '${bizdate}'
      AND NVL(a.sale_quantity, 0) > 0
      AND NVL(CAST(a.is_ontask AS STRING), '0') IN ('1', '是', 'Y', 'YES', 'TRUE', 'true')
    GROUP BY
        NVL(m1.pos_store_id, m2.pos_store_id),
        w.dish_code,
        w.dish_unicode,
        a.busi_date
),
dynamic_promo_mutton_material_daily AS (
    -- 动促菜品销量按 BOM 换算为具体羊肉物料消耗公斤数；损耗口径与预测需求保持一致
    SELECT
        p.pos_store_id,
        p.biz_date,
        w.material_code,
        SUM(
            p.dynamic_promo_sale_qty
            * NVL(w.serving_weight_kg, 0)
            / GREATEST(1.0 - NVL(w.loss_rate, 0), 0.01)
        ) AS dynamic_promo_mutton_kg
    FROM dynamic_promo_dish_daily_raw p
    JOIN rule_dish_mutton_weight w
      ON p.pos_store_id = w.pos_store_id
     AND p.dish_code = w.dish_code
     AND p.dish_unicode = w.dish_unicode
    GROUP BY
        p.pos_store_id,
        p.biz_date,
        w.material_code
),
dynamic_promo_mutton_tagged_7d AS (
    -- 近7天动促羊肉消耗按高低峰打标
    SELECT
        p.pos_store_id,
        p.material_code,
        p.biz_date,
        p.dynamic_promo_mutton_kg,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM dynamic_promo_mutton_material_daily p
    LEFT JOIN calendar_day_type_hist c
      ON p.biz_date = c.biz_date
    WHERE p.biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND p.biz_date < '${bizdate}'
),
dynamic_promo_mutton_bias_7d AS (
    -- 物料级动促累计量和持续天数；动促占库存流水比例在总量校准层计算
    SELECT
        pos_store_id,
        material_code,
        SUM(CASE WHEN day_type = 'peak' THEN dynamic_promo_mutton_kg ELSE 0 END) AS high_peak_dynamic_promo_mutton_kg_7d,
        SUM(CASE WHEN day_type = 'normal' THEN dynamic_promo_mutton_kg ELSE 0 END) AS low_peak_dynamic_promo_mutton_kg_7d,
        COUNT(DISTINCT CASE WHEN day_type = 'peak' AND dynamic_promo_mutton_kg > 0 THEN biz_date END) AS high_peak_dynamic_promo_days_7d,
        COUNT(DISTINCT CASE WHEN day_type = 'normal' AND dynamic_promo_mutton_kg > 0 THEN biz_date END) AS low_peak_dynamic_promo_days_7d
    FROM dynamic_promo_mutton_tagged_7d
    GROUP BY
        pos_store_id,
        material_code
),
calendar_day_type_hist_50d AS (
    -- 近50天历史日期类型：用于库存流水中位数/最大值锚点
    SELECT
        biz_date,
        CASE
            WHEN NVL(festival_holiday, '') <> '' OR date_attribute IN ('1') THEN 'peak'
            ELSE 'normal'
        END AS day_type
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS biz_date,
            festival_holiday,
            date_attribute,
            ROW_NUMBER() OVER (
                PARTITION BY TO_CHAR(use_date, 'yyyymmdd')
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
          AND TO_CHAR(use_date, 'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -50, 'dd'), 'yyyymmdd')
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${bizdate}'
    ) t
    WHERE rn = 1
),
inventory_flow_sales_raw_50d AS (
    -- 近50天库存流水销售出库明细，用物料流水直接构建羊肉物料级历史锚点
    SELECT
        a.shop_id AS pos_store_id,
        a.shop_name AS store_name,
        a.material_code,
        IF(
            CAST(SUBSTR(CAST(a.change_time AS STRING), 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')
        ) AS biz_date,
        NVL(a.change_amount, 0) AS change_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
      AND a.change_type = 'REDUCE_SALE'
      AND a.material_code IN (SELECT material_code FROM target_material)
),
inventory_flow_sales_50d AS (
    SELECT
        pos_store_id,
        MAX(store_name) AS store_name,
        material_code,
        biz_date,
        ABS(ROUND(SUM(change_amount), 2)) AS inventory_flow_sale_kg
    FROM inventory_flow_sales_raw_50d
    WHERE biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -50, 'dd'), 'yyyymmdd')
      AND biz_date < '${bizdate}'
    GROUP BY
        pos_store_id,
        material_code,
        biz_date
),
inventory_flow_sales_tagged_50d AS (
    SELECT
        s.pos_store_id,
        s.store_name,
        s.material_code,
        s.biz_date,
        s.inventory_flow_sale_kg,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM inventory_flow_sales_50d s
    LEFT JOIN calendar_day_type_hist_50d c
      ON s.biz_date = c.biz_date
    WHERE s.inventory_flow_sale_kg > 0
),
inventory_flow_robust_stat_50d AS (
    -- 近50天库存流水中位数/最大值：用于最终历史动态上限
    SELECT
        pos_store_id,
        MAX(store_name) AS store_name,
        material_code,
        COUNT(DISTINCT CASE WHEN day_type = 'peak' THEN biz_date END) AS high_peak_50d_sample_days,
        COUNT(DISTINCT CASE WHEN day_type = 'normal' THEN biz_date END) AS low_peak_50d_sample_days,
        PERCENTILE_APPROX(
            CASE WHEN day_type = 'peak' THEN inventory_flow_sale_kg END,
            0.5
        ) AS high_peak_inventory_flow_median_50d_kg,
        MAX(
            CASE WHEN day_type = 'peak' THEN inventory_flow_sale_kg END
        ) AS high_peak_inventory_flow_max_50d_kg,
        PERCENTILE_APPROX(
            CASE WHEN day_type = 'normal' THEN inventory_flow_sale_kg END,
            0.5
        ) AS low_peak_inventory_flow_median_50d_kg,
        MAX(
            CASE WHEN day_type = 'normal' THEN inventory_flow_sale_kg END
        ) AS low_peak_inventory_flow_max_50d_kg
    FROM inventory_flow_sales_tagged_50d
    GROUP BY
        pos_store_id,
        material_code
),
hist_total_cap AS (
    -- 历史预测总量：历史 ds 预测 ds+2 的 biz_date，用于和历史库存流水销售出库口径对齐
    SELECT
        pos_store_id,
        biz_date,
        material_code,
        SUM(CAST(forecast_qty AS DOUBLE)) AS hist_total_cap_kg
    FROM argo_2.dwd_forecast_dish_sale_data_df
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -16, 'dd'), 'yyyymmdd')
      AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd')
      AND `type` = 'dish'
      AND material_code IN (SELECT material_code FROM target_material)
      AND biz_date = TO_CHAR(DATEADD(TO_DATE(ds, 'yyyymmdd'), 2, 'dd'), 'yyyymmdd')
      AND biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -14, 'dd'), 'yyyymmdd')
      AND biz_date < '${bizdate}'
    GROUP BY
        pos_store_id,
        biz_date,
        material_code
),
inventory_flow_hist_base AS (
    -- 近14天库存流水销售出库与历史预测总量对齐，计算物料级偏差因子
    SELECT
        s.pos_store_id,
        s.material_code,
        s.biz_date,
        s.inventory_flow_sale_kg AS stock_flow_sale_kg,
        h.hist_total_cap_kg,
        COALESCE(c.day_type, 'normal') AS day_type
    FROM inventory_flow_sales_50d s
    LEFT JOIN hist_total_cap h
      ON s.pos_store_id = h.pos_store_id
     AND s.material_code = h.material_code
     AND s.biz_date = h.biz_date
    LEFT JOIN calendar_day_type_hist c
      ON s.biz_date = c.biz_date
    WHERE s.biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -14, 'dd'), 'yyyymmdd')
      AND s.biz_date < '${bizdate}'
      AND s.inventory_flow_sale_kg > 0
      AND NVL(h.hist_total_cap_kg, 0) > 0
),
inventory_flow_bias_avg AS (
    -- 近14天库存流水用于偏差因子和均值；近50天库存流水用于稳健中位数/最大值
    SELECT
        a.pos_store_id,
        a.material_code,
        a.high_peak_bias_factor_raw,
        a.low_peak_bias_factor_raw,
        a.high_peak_stock_flow_avg_kg,
        CASE
            WHEN NVL(r.high_peak_50d_sample_days, 0) >= 8 THEN r.high_peak_inventory_flow_median_50d_kg
            ELSE a.high_peak_stock_flow_median_14d_kg
        END AS high_peak_stock_flow_median_kg,
        CASE
            WHEN NVL(r.high_peak_50d_sample_days, 0) >= 8 THEN r.high_peak_inventory_flow_max_50d_kg
            ELSE a.high_peak_stock_flow_max_14d_kg
        END AS high_peak_stock_flow_max_kg,

        a.low_peak_stock_flow_avg_kg,
        CASE
            WHEN NVL(r.low_peak_50d_sample_days, 0) >= 15 THEN r.low_peak_inventory_flow_median_50d_kg
            ELSE a.low_peak_stock_flow_median_14d_kg
        END AS low_peak_stock_flow_median_kg,
        CASE
            WHEN NVL(r.low_peak_50d_sample_days, 0) >= 15 THEN r.low_peak_inventory_flow_max_50d_kg
            ELSE a.low_peak_stock_flow_max_14d_kg
        END AS low_peak_stock_flow_max_kg,

        a.high_peak_sample_days,
        a.low_peak_sample_days,
        NVL(r.high_peak_50d_sample_days, 0) AS high_peak_50d_sample_days,
        NVL(r.low_peak_50d_sample_days, 0) AS low_peak_50d_sample_days,

        a.high_peak_stock_flow_sum_kg,
        a.high_peak_hist_pred_sum_kg,
        a.low_peak_stock_flow_sum_kg,
        a.low_peak_hist_pred_sum_kg
    FROM (
        SELECT
            pos_store_id,
            material_code,

            CASE
                WHEN SUM(CASE WHEN day_type = 'peak' THEN hist_total_cap_kg ELSE 0 END) = 0 THEN NULL
                ELSE SUM(CASE WHEN day_type = 'peak' THEN stock_flow_sale_kg ELSE 0 END)
                     / SUM(CASE WHEN day_type = 'peak' THEN hist_total_cap_kg ELSE 0 END)
            END AS high_peak_bias_factor_raw,

            CASE
                WHEN SUM(CASE WHEN day_type = 'normal' THEN hist_total_cap_kg ELSE 0 END) = 0 THEN NULL
                ELSE SUM(CASE WHEN day_type = 'normal' THEN stock_flow_sale_kg ELSE 0 END)
                     / SUM(CASE WHEN day_type = 'normal' THEN hist_total_cap_kg ELSE 0 END)
            END AS low_peak_bias_factor_raw,

            AVG(CASE WHEN day_type = 'peak' THEN stock_flow_sale_kg END) AS high_peak_stock_flow_avg_kg,
            PERCENTILE_APPROX(CASE WHEN day_type = 'peak' THEN stock_flow_sale_kg END, 0.5) AS high_peak_stock_flow_median_14d_kg,
            MAX(CASE WHEN day_type = 'peak' THEN stock_flow_sale_kg END) AS high_peak_stock_flow_max_14d_kg,

            AVG(CASE WHEN day_type = 'normal' THEN stock_flow_sale_kg END) AS low_peak_stock_flow_avg_kg,
            PERCENTILE_APPROX(CASE WHEN day_type = 'normal' THEN stock_flow_sale_kg END, 0.5) AS low_peak_stock_flow_median_14d_kg,
            MAX(CASE WHEN day_type = 'normal' THEN stock_flow_sale_kg END) AS low_peak_stock_flow_max_14d_kg,

            COUNT(DISTINCT CASE WHEN day_type = 'peak' THEN biz_date END) AS high_peak_sample_days,
            COUNT(DISTINCT CASE WHEN day_type = 'normal' THEN biz_date END) AS low_peak_sample_days,

            SUM(CASE WHEN day_type = 'peak' THEN stock_flow_sale_kg ELSE 0 END) AS high_peak_stock_flow_sum_kg,
            SUM(CASE WHEN day_type = 'peak' THEN hist_total_cap_kg ELSE 0 END) AS high_peak_hist_pred_sum_kg,
            SUM(CASE WHEN day_type = 'normal' THEN stock_flow_sale_kg ELSE 0 END) AS low_peak_stock_flow_sum_kg,
            SUM(CASE WHEN day_type = 'normal' THEN hist_total_cap_kg ELSE 0 END) AS low_peak_hist_pred_sum_kg
        FROM inventory_flow_hist_base
        GROUP BY
            pos_store_id,
            material_code
    ) a
    LEFT JOIN inventory_flow_robust_stat_50d r
      ON a.pos_store_id = r.pos_store_id
     AND a.material_code = r.material_code
),
recent_inventory_flow_trend AS (
    -- 近7天同峰型库存流水销售出库趋势
    SELECT
        s.pos_store_id,
        s.material_code,

        AVG(CASE WHEN COALESCE(c.day_type, 'normal') = 'peak'
                 THEN s.inventory_flow_sale_kg END) AS recent_7d_high_peak_stock_flow_avg_kg,

        AVG(CASE WHEN COALESCE(c.day_type, 'normal') = 'normal'
                 THEN s.inventory_flow_sale_kg END) AS recent_7d_low_peak_stock_flow_avg_kg,

        COUNT(DISTINCT CASE WHEN COALESCE(c.day_type, 'normal') = 'peak'
                            THEN s.biz_date END) AS recent_7d_high_peak_sale_days,

        COUNT(DISTINCT CASE WHEN COALESCE(c.day_type, 'normal') = 'normal'
                            THEN s.biz_date END) AS recent_7d_low_peak_sale_days
    FROM inventory_flow_sales_50d s
    LEFT JOIN calendar_day_type_hist c
      ON s.biz_date = c.biz_date
    WHERE s.biz_date >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
      AND s.biz_date < '${bizdate}'
      AND s.inventory_flow_sale_kg > 0
    GROUP BY
        s.pos_store_id,
        s.material_code
),
total_cap_calibration_raw AS (
    -- 羊肉物料级总量校准基础：库存流水偏差因子 + 近7天趋势 + 未来峰型
    SELECT
        c.pos_store_id,
        c.biz_date,
        c.material_code,
        c.material_base_unit_code,
        c.total_cap_kg,

        b.high_peak_bias_factor_raw,
        b.low_peak_bias_factor_raw,

        b.high_peak_stock_flow_avg_kg,
        b.high_peak_stock_flow_median_kg,
        b.high_peak_stock_flow_max_kg,
        b.low_peak_stock_flow_avg_kg,
        b.low_peak_stock_flow_median_kg,
        b.low_peak_stock_flow_max_kg,

        b.high_peak_sample_days,
        b.low_peak_sample_days,
        b.high_peak_50d_sample_days,
        b.low_peak_50d_sample_days,

        b.high_peak_stock_flow_sum_kg,
        b.high_peak_hist_pred_sum_kg,
        b.low_peak_stock_flow_sum_kg,
        b.low_peak_hist_pred_sum_kg,

        rt.recent_7d_high_peak_stock_flow_avg_kg,
        rt.recent_7d_low_peak_stock_flow_avg_kg,
        rt.recent_7d_high_peak_sale_days,
        rt.recent_7d_low_peak_sale_days,

        NVL(pm.high_peak_dynamic_promo_mutton_kg_7d, 0) AS high_peak_dynamic_promo_mutton_kg_7d,
        NVL(pm.low_peak_dynamic_promo_mutton_kg_7d, 0) AS low_peak_dynamic_promo_mutton_kg_7d,
        NVL(pm.high_peak_dynamic_promo_days_7d, 0) AS high_peak_dynamic_promo_days_7d,
        NVL(pm.low_peak_dynamic_promo_days_7d, 0) AS low_peak_dynamic_promo_days_7d,
        CASE
            WHEN NVL(rt.recent_7d_high_peak_stock_flow_avg_kg, 0)
                 * NVL(rt.recent_7d_high_peak_sale_days, 0) <= 0
            THEN 0
            ELSE LEAST(
                1.0,
                NVL(pm.high_peak_dynamic_promo_mutton_kg_7d, 0)
                / (
                    rt.recent_7d_high_peak_stock_flow_avg_kg
                    * rt.recent_7d_high_peak_sale_days
                )
            )
        END AS high_peak_dynamic_promo_ratio_7d,
        CASE
            WHEN NVL(rt.recent_7d_low_peak_stock_flow_avg_kg, 0)
                 * NVL(rt.recent_7d_low_peak_sale_days, 0) <= 0
            THEN 0
            ELSE LEAST(
                1.0,
                NVL(pm.low_peak_dynamic_promo_mutton_kg_7d, 0)
                / (
                    rt.recent_7d_low_peak_stock_flow_avg_kg
                    * rt.recent_7d_low_peak_sale_days
                )
            )
        END AS low_peak_dynamic_promo_ratio_7d,

        COALESCE(p.day_type, 'normal') AS day_type,
        COALESCE(p.peak_day_type, '低峰日') AS peak_day_type,
        COALESCE(p.demand_day_level, 'normal') AS demand_day_level,
        CASE
            WHEN NVL(c.total_cap_kg, 0) <= 0 THEN NULL

            WHEN COALESCE(p.day_type, 'normal') = 'peak'
             AND NVL(b.high_peak_sample_days, 0) >= 2
             AND NVL(b.high_peak_hist_pred_sum_kg, 0) >= 1
             AND NVL(b.high_peak_stock_flow_sum_kg, 0) > 0
            THEN b.high_peak_bias_factor_raw

            WHEN COALESCE(p.day_type, 'normal') = 'normal'
             AND NVL(b.low_peak_sample_days, 0) >= 3
             AND NVL(b.low_peak_hist_pred_sum_kg, 0) >= 1
             AND NVL(b.low_peak_stock_flow_sum_kg, 0) > 0
            THEN b.low_peak_bias_factor_raw

            ELSE NULL
        END AS stock_flow_factor_raw,
        CASE
            WHEN NVL(c.total_cap_kg, 0) <= 0 THEN NULL

            WHEN COALESCE(p.day_type, 'normal') = 'peak'
             AND NVL(b.high_peak_sample_days, 0) >= 2
             AND NVL(b.high_peak_stock_flow_avg_kg, 0) > 0
            THEN b.high_peak_stock_flow_avg_kg

            WHEN COALESCE(p.day_type, 'normal') = 'normal'
             AND NVL(b.low_peak_sample_days, 0) >= 3
             AND NVL(b.low_peak_stock_flow_avg_kg, 0) > 0
            THEN b.low_peak_stock_flow_avg_kg

            ELSE NULL
        END AS stock_flow_stat_ref_kg,
        CASE
            WHEN COALESCE(p.day_type, 'normal') = 'peak'
             AND NVL(rt.recent_7d_high_peak_sale_days, 0) >= 2
             AND NVL(rt.recent_7d_high_peak_stock_flow_avg_kg, 0)
                 >= NVL(b.high_peak_stock_flow_avg_kg, 0) * 1.10
            THEN 1

            WHEN COALESCE(p.day_type, 'normal') = 'normal'
             AND NVL(rt.recent_7d_low_peak_sale_days, 0) >= 3
             AND NVL(rt.recent_7d_low_peak_stock_flow_avg_kg, 0)
                 >= NVL(b.low_peak_stock_flow_avg_kg, 0) * 1.10
            THEN 1

            ELSE 0
        END AS is_recent_trend_up
    FROM mutton_total_cap c
    LEFT JOIN inventory_flow_bias_avg b
      ON c.pos_store_id = b.pos_store_id
     AND c.material_code = b.material_code
    LEFT JOIN recent_inventory_flow_trend rt
      ON c.pos_store_id = rt.pos_store_id
     AND c.material_code = rt.material_code
    LEFT JOIN dynamic_promo_mutton_bias_7d pm
      ON c.pos_store_id = pm.pos_store_id
     AND c.material_code = pm.material_code
    LEFT JOIN calendar_day_type_future p
      ON c.biz_date = p.biz_date
),
total_cap_calibration AS (
    SELECT
        pos_store_id,
        biz_date,
        material_code,
        material_base_unit_code,
        total_cap_kg,

        day_type,
        peak_day_type,
        demand_day_level,

        high_peak_bias_factor_raw,
        low_peak_bias_factor_raw,

        high_peak_stock_flow_avg_kg,
        high_peak_stock_flow_median_kg,
        high_peak_stock_flow_max_kg,
        low_peak_stock_flow_avg_kg,
        low_peak_stock_flow_median_kg,
        low_peak_stock_flow_max_kg,

        high_peak_sample_days,
        low_peak_sample_days,
        high_peak_50d_sample_days,
        low_peak_50d_sample_days,

        high_peak_stock_flow_sum_kg,
        high_peak_hist_pred_sum_kg,
        low_peak_stock_flow_sum_kg,
        low_peak_hist_pred_sum_kg,

        recent_7d_high_peak_stock_flow_avg_kg,
        recent_7d_low_peak_stock_flow_avg_kg,
        recent_7d_high_peak_sale_days,
        recent_7d_low_peak_sale_days,
        high_peak_dynamic_promo_mutton_kg_7d,
        low_peak_dynamic_promo_mutton_kg_7d,
        high_peak_dynamic_promo_days_7d,
        low_peak_dynamic_promo_days_7d,
        high_peak_dynamic_promo_ratio_7d,
        low_peak_dynamic_promo_ratio_7d,
        is_recent_trend_up,

        stock_flow_factor_raw,
        stock_flow_stat_ref_kg,

        CASE
            WHEN stock_flow_factor_raw IS NULL THEN 1.0
            WHEN stock_flow_factor_raw < 0.8 THEN 0.8
            WHEN stock_flow_factor_raw > 1.2 THEN 1.2
            ELSE stock_flow_factor_raw
        END AS stock_flow_factor,

        CASE
            -- 节假日暂不做动促负反馈修正
            WHEN demand_day_level = 'holiday' THEN 1.0

            -- 高低峰均要求同峰型近7天至少2个动促日，避免偶发活动触发
            WHEN demand_day_level = 'peak'
             AND NVL(high_peak_dynamic_promo_days_7d, 0) < 2
            THEN 1.0
            WHEN demand_day_level = 'normal'
             AND NVL(low_peak_dynamic_promo_days_7d, 0) < 2
            THEN 1.0

            WHEN demand_day_level = 'peak' THEN
                CASE
                    WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.05 THEN 1.00
                    WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.10 THEN 0.95
                    WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.20 THEN 0.90
                    -- 高峰对20%以上动促保持谨慎，最低只压到0.90；
                    -- 超过30%且持续至少3天时才进入0.85强反馈档
                    WHEN NVL(high_peak_dynamic_promo_ratio_7d, 0) <= 0.30 THEN 0.90
                    WHEN NVL(high_peak_dynamic_promo_days_7d, 0) >= 3 THEN 0.85
                    ELSE 0.90
                END

            ELSE
                CASE
                    WHEN NVL(low_peak_dynamic_promo_ratio_7d, 0) <= 0.05 THEN 1.00
                    WHEN NVL(low_peak_dynamic_promo_ratio_7d, 0) <= 0.10 THEN 0.95
                    WHEN NVL(low_peak_dynamic_promo_ratio_7d, 0) <= 0.20 THEN 0.90
                    WHEN NVL(low_peak_dynamic_promo_ratio_7d, 0) <= 0.30 THEN 0.85
                    WHEN NVL(low_peak_dynamic_promo_days_7d, 0) >= 3 THEN 0.80
                    ELSE 0.85
                END
        END AS dynamic_promo_factor,

        -- 本版低峰回到 new 口径：只保留下限兜底，不再设置低峰上限；高峰用历史稳健上下限夹逼
        CASE
            WHEN demand_day_level = 'holiday' THEN 0.90
            WHEN demand_day_level = 'peak' THEN 0.90
            ELSE 0.90
        END AS total_lower_factor,

        CASE
            WHEN demand_day_level = 'holiday' THEN 1.40
            WHEN demand_day_level = 'peak' THEN 1.10
            ELSE NULL
        END AS total_upper_factor,

        -- 历史动态上限：高峰不使用历史最大值，避免单日异常大值把上限撑高
        CASE
            WHEN demand_day_level = 'holiday'
            THEN GREATEST(
                NVL(high_peak_stock_flow_median_kg, 0) * 1.30,
                NVL(high_peak_stock_flow_avg_kg, 0) * 1.15,
                NVL(recent_7d_high_peak_stock_flow_avg_kg, 0) * 1.05
            )

            WHEN demand_day_level = 'peak'
            THEN GREATEST(
                NVL(high_peak_stock_flow_median_kg, 0) * 1.20,
                NVL(high_peak_stock_flow_avg_kg, 0) * 1.10,
                NVL(recent_7d_high_peak_stock_flow_avg_kg, 0) * 1.05
            )

            ELSE GREATEST(
                NVL(low_peak_stock_flow_median_kg, 0) * 1.10,
                NVL(recent_7d_low_peak_stock_flow_avg_kg, 0) * 1.05
            )
        END AS hist_dynamic_upper_kg
    FROM total_cap_calibration_raw
),
mutton_total_cap_calibrated AS (
    -- 羊肉物料级修正总量：低峰：最终下限兜底，不做上限。高峰：预测为基础，用历史中位数、近14天均值、近7天均值构造上下限夹逼；不使用历史最大值。节假日：本轮暂不单独调整，继续使用沽清后预测
    SELECT
        c.pos_store_id,
        c.biz_date,
        c.material_code,
        c.material_base_unit_code,
        c.total_cap_kg,

        NVL(a.sellout_factor, 1.0) AS sellout_factor_for_total,
        NVL(a.sellout_risk_score, 0.0) AS sellout_risk_score,

        COALESCE(sf.demand_day_level, 'normal') AS demand_day_level,
        NVL(sf.total_lower_factor, 0.9) AS total_lower_factor,
        NVL(sf.total_upper_factor, 1.1) AS total_upper_factor,
        NVL(sf.hist_dynamic_upper_kg, 0) AS hist_dynamic_upper_kg,
        NVL(sf.stock_flow_factor, 1.0) AS stock_flow_factor,
        NVL(sf.stock_flow_stat_ref_kg, 0) AS stock_flow_stat_ref_kg,
        NVL(sf.is_recent_trend_up, 0) AS is_recent_trend_up,
        NVL(sf.dynamic_promo_factor, 1.0) AS dynamic_promo_factor,
        CASE
            WHEN COALESCE(sf.demand_day_level, 'normal') = 'holiday' THEN 0.0
            WHEN COALESCE(sf.demand_day_level, 'normal') = 'peak'
            THEN NVL(sf.high_peak_dynamic_promo_ratio_7d, 0)
            ELSE NVL(sf.low_peak_dynamic_promo_ratio_7d, 0)
        END AS dynamic_promo_ratio_7d,
        CASE
            WHEN COALESCE(sf.demand_day_level, 'normal') = 'holiday' THEN 0
            WHEN COALESCE(sf.demand_day_level, 'normal') = 'peak'
            THEN NVL(sf.high_peak_dynamic_promo_days_7d, 0)
            ELSE NVL(sf.low_peak_dynamic_promo_days_7d, 0)
        END AS dynamic_promo_days_7d,

        ROUND(
            CASE
                WHEN NVL(c.total_cap_kg, 0) <= 0 THEN 0

                -- 节假日：暂不调整，只保留沽清修正后的预测
                WHEN COALESCE(sf.demand_day_level, 'normal') = 'holiday' THEN
                    NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0)

                -- 高峰：预测为基础，用历史稳健上下限做夹逼；
                -- 上调看历史高参考，下调看历史中位数，避免十一店、十九店被 avg/recent7 托住
                WHEN COALESCE(sf.demand_day_level, 'normal') = 'peak' THEN
                    (
                    CASE
                        -- 高峰样本不足时，不强行套历史护栏，直接沿用 new 口径
                        WHEN NVL(sf.high_peak_sample_days, 0) < 2
                        OR NVL(sf.high_peak_stock_flow_avg_kg, 0) <= 0
                        THEN
                            NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0)

                        ELSE
                            LEAST(
                                -- 高峰最终上限：用历史承接能力控制，不用 total_cap_kg 做主上限
                                GREATEST(
                                    NVL(sf.high_peak_stock_flow_median_kg, 0) * 1.25,
                                    NVL(sf.high_peak_stock_flow_avg_kg, 0) * 1.15,
                                    NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0) * 1.10,
                                    NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0) * 1.05
                                ),

                                GREATEST(
                                    -- 高峰最低不低于 base 的 80%，避免被历史低值压得太狠
                                    NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0) * 0.80,

                                    -- base 根据历史预测差距做双向分层调整：
                                    -- 上调时用历史高参考，保证九十二店这类预测偏低门店能抬起来；
                                    -- 下调时用历史中位数；如果中位数为空/为0，则兜底使用高峰均值。
                                    NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0)
                                    +
                                    (
                                        CASE
                                            -- 历史明显高于预测：上调用高参考值
                                            WHEN GREATEST(
                                                    NVL(sf.high_peak_stock_flow_median_kg, 0),
                                                    NVL(sf.high_peak_stock_flow_avg_kg, 0),
                                                    NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0)
                                                )
                                                / GREATEST(
                                                    NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                    0.1
                                                ) >= 1.05
                                            THEN GREATEST(
                                                    NVL(sf.high_peak_stock_flow_median_kg, 0),
                                                    NVL(sf.high_peak_stock_flow_avg_kg, 0),
                                                    NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0)
                                                )

                                            -- 历史不高于预测：下调用高峰历史中位数作为稳健锚点；
                                            -- 如果中位数缺失，则使用高峰均值兜底，避免直接压到0
                                            ELSE
                                                CASE
                                                    WHEN NVL(sf.high_peak_stock_flow_median_kg, 0) > 0
                                                    THEN sf.high_peak_stock_flow_median_kg
                                                    ELSE sf.high_peak_stock_flow_avg_kg
                                                END
                                        END
                                        - NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0)
                                    )
                                    *
                                    CASE
                                        -- 上调档位：仍用历史高参考判断
                                        WHEN GREATEST(
                                                NVL(sf.high_peak_stock_flow_median_kg, 0),
                                                NVL(sf.high_peak_stock_flow_avg_kg, 0),
                                                NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0)
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 1.40
                                        THEN 0.40

                                        WHEN GREATEST(
                                                NVL(sf.high_peak_stock_flow_median_kg, 0),
                                                NVL(sf.high_peak_stock_flow_avg_kg, 0),
                                                NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0)
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 1.20
                                        THEN 0.30

                                        WHEN GREATEST(
                                                NVL(sf.high_peak_stock_flow_median_kg, 0),
                                                NVL(sf.high_peak_stock_flow_avg_kg, 0),
                                                NVL(sf.recent_7d_high_peak_stock_flow_avg_kg, 0)
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 1.05
                                        THEN 0.10

                                        -- 下调档位：改用中位数 / base 判断；
                                        -- 如果中位数缺失，则用高峰均值兜底
                                        WHEN (
                                                CASE
                                                    WHEN NVL(sf.high_peak_stock_flow_median_kg, 0) > 0
                                                    THEN sf.high_peak_stock_flow_median_kg
                                                    ELSE sf.high_peak_stock_flow_avg_kg
                                                END
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 0.95
                                        THEN 0.00

                                        WHEN (
                                                CASE
                                                    WHEN NVL(sf.high_peak_stock_flow_median_kg, 0) > 0
                                                    THEN sf.high_peak_stock_flow_median_kg
                                                    ELSE sf.high_peak_stock_flow_avg_kg
                                                END
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 0.85
                                        THEN 0.20

                                        WHEN (
                                                CASE
                                                    WHEN NVL(sf.high_peak_stock_flow_median_kg, 0) > 0
                                                    THEN sf.high_peak_stock_flow_median_kg
                                                    ELSE sf.high_peak_stock_flow_avg_kg
                                                END
                                            )
                                            / GREATEST(
                                                NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0),
                                                0.1
                                            ) >= 0.70
                                        THEN 0.40

                                        -- 历史中位数明显低于预测：明显回落，但受 base * 0.80 保护
                                        ELSE 0.60
                                    END
                                )
                            )
                    END
                    ) * NVL(sf.dynamic_promo_factor, 1.0)

                -- 低峰：回到 new 口径，不再使用 60/40 融合
                ELSE
                    NVL(c.total_cap_kg, 0)
                    * NVL(a.sellout_factor, 1.0)
                    * NVL(sf.dynamic_promo_factor, 1.0)
            END
        , 6) AS total_corr_cap_kg_raw
    FROM mutton_total_cap c
    LEFT JOIN mutton_material_agg a
      ON c.pos_store_id = a.pos_store_id
     AND c.biz_date = a.biz_date
     AND c.material_code = a.material_code
    LEFT JOIN total_cap_calibration sf
      ON c.pos_store_id = sf.pos_store_id
     AND c.biz_date = sf.biz_date
     AND c.material_code = sf.material_code
),
mutton_total_cap_calibrated_final AS (
    -- 最终限幅：低峰只保留下限兜底，不做上限；高峰已经在 raw 阶段完成分层抬升和历史上限控制，final 阶段不再二次强上限
    SELECT
        pos_store_id,
        biz_date,
        material_code,
        material_base_unit_code,
        total_cap_kg,
        sellout_factor_for_total,
        sellout_risk_score,
        demand_day_level,
        total_lower_factor,
        total_upper_factor,
        hist_dynamic_upper_kg,
        stock_flow_factor,
        stock_flow_stat_ref_kg,
        is_recent_trend_up,
        dynamic_promo_factor,
        dynamic_promo_ratio_7d,
        dynamic_promo_days_7d,
        total_corr_cap_kg_raw,
        ROUND(
            CASE
                WHEN total_cap_kg <= 0 THEN 0
                WHEN demand_day_level <> 'peak'
                 AND total_corr_cap_kg_raw
                     < total_cap_kg
                       * NVL(total_lower_factor, 0.9)
                       * NVL(dynamic_promo_factor, 1.0)
                THEN total_cap_kg
                     * NVL(total_lower_factor, 0.9)
                     * NVL(dynamic_promo_factor, 1.0)
                -- 节假日当前 raw 阶段暂不调整，仍保留最终上限兜底，避免极端异常。
                WHEN demand_day_level = 'holiday'
                 AND total_corr_cap_kg_raw >
                     GREATEST(
                         total_cap_kg * NVL(total_upper_factor, 1.4),
                         NVL(hist_dynamic_upper_kg, 0)
                     )
                THEN GREATEST(
                         total_cap_kg * NVL(total_upper_factor, 1.4),
                         NVL(hist_dynamic_upper_kg, 0)
                     )

                ELSE total_corr_cap_kg_raw
            END
        , 6) AS total_corr_cap_kg
    FROM mutton_total_cap_calibrated
),
customer_material_unit_code AS (
    SELECT
        customer_code,
        source_code,
        sap_code,
        unit_name AS order_unit_name,
        unit_code AS order_unit_code
    FROM (
        SELECT
            customer_code,
            source_code,
            sap_code,
            unit_name,
            unit_code,
            ROW_NUMBER() OVER (
                PARTITION BY customer_code, sap_code
                ORDER BY source_code, unit_code
            ) AS rn
        FROM argo_2.src_sealstock_gyl_t_customer_product_rel_hf
        WHERE ds = MAX_PT('argo_2.src_sealstock_gyl_t_customer_product_rel_hf')
          AND customer_code IS NOT NULL
          AND sap_code IS NOT NULL
    ) t
    WHERE rn = 1
),
material_unit AS (
    SELECT DISTINCT
        material_code,
        material_base_unit_code,
        material_base_unit_name,
        material_unit_code,
        material_unit_name,
        unit_denominator,
        unit_molecule
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
),
final_result_base AS (
    SELECT
        a.store_code,
        a.pos_store_id,
        a.biz_date,
        a.material_code,
        a.material_name,
        a.forecast_qty_raw,
        a.forecast_qty_corr,
        a.sellout_uplift_qty,
        a.raw_demand_kg,
        a.corr_demand_kg,
        NVL(c.total_cap_kg, 0) AS total_cap_kg,
        NVL(
            cf.total_corr_cap_kg,
            ROUND(NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0), 6)
        ) AS total_corr_cap_kg,
        NVL(c.material_base_unit_code, '') AS material_base_unit_code,
        ROUND(
            a.corr_demand_kg
            - NVL(
                cf.total_corr_cap_kg,
                ROUND(NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0), 6)
              )
        , 6) AS demand_corr_cap_diff_kg,
        CASE
            WHEN
                CASE
                    WHEN (
                        NVL(
                            cf.total_corr_cap_kg,
                            ROUND(NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0), 6)
                        )
                        - FLOOR(
                            NVL(
                                cf.total_corr_cap_kg,
                                ROUND(NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0), 6)
                            )
                        )
                    ) >= 0.3
                    THEN FLOOR(
                            NVL(
                                cf.total_corr_cap_kg,
                                ROUND(NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0), 6)
                            )
                         ) + 1
                    ELSE FLOOR(
                            NVL(
                                cf.total_corr_cap_kg,
                                ROUND(NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0), 6)
                            )
                         )
                END < 1
            THEN 1
            ELSE
                CASE
                    WHEN (
                        NVL(
                            cf.total_corr_cap_kg,
                            ROUND(NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0), 6)
                        )
                        - FLOOR(
                            NVL(
                                cf.total_corr_cap_kg,
                                ROUND(NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0), 6)
                            )
                        )
                    ) >= 0.3
                    THEN FLOOR(
                            NVL(
                                cf.total_corr_cap_kg,
                                ROUND(NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0), 6)
                            )
                         ) + 1
                    ELSE FLOOR(
                            NVL(
                                cf.total_corr_cap_kg,
                                ROUND(NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0), 6)
                            )
                         )
                END
        END AS promo_rounded_order_kg,
        -- 反推动促修正前的连续公斤数，用于判断百分比修正是否被1kg取整吃掉
        NVL(
            cf.total_corr_cap_kg,
            ROUND(NVL(c.total_cap_kg, 0) * NVL(a.sellout_factor, 1.0), 6)
        ) / GREATEST(NVL(cf.dynamic_promo_factor, 1.0), 0.01) AS pre_promo_corr_cap_kg,
        NVL(cf.dynamic_promo_factor, 1.0) AS dynamic_promo_factor,
        NVL(cf.dynamic_promo_ratio_7d, 0.0) AS dynamic_promo_ratio_7d,
        NVL(cf.dynamic_promo_days_7d, 0) AS dynamic_promo_days_7d,
        COALESCE(cf.demand_day_level, 'normal') AS demand_day_level,
        a.loss_rate,
        1.0 AS min_order_unit_kg,
        a.sellout_factor,
        a.sellout_risk_score,
        a.rule_version,
        GETDATE() AS etl_time
    FROM mutton_material_agg a
    LEFT JOIN mutton_total_cap c
      ON a.pos_store_id = c.pos_store_id
     AND a.biz_date = c.biz_date
     AND a.material_code = c.material_code
    LEFT JOIN mutton_total_cap_calibrated_final cf
      ON a.pos_store_id = cf.pos_store_id
     AND a.biz_date = cf.biz_date
     AND a.material_code = cf.material_code
),
final_result_rounding AS (
    -- 动促修正前的二舍三入结果，用于强动促场景的1kg开货单位校正
    SELECT
        b.*,
        CASE
            WHEN
                CASE
                    WHEN b.pre_promo_corr_cap_kg - FLOOR(b.pre_promo_corr_cap_kg) >= 0.3
                    THEN FLOOR(b.pre_promo_corr_cap_kg) + 1
                    ELSE FLOOR(b.pre_promo_corr_cap_kg)
                END < 1
            THEN 1
            ELSE
                CASE
                    WHEN b.pre_promo_corr_cap_kg - FLOOR(b.pre_promo_corr_cap_kg) >= 0.3
                    THEN FLOOR(b.pre_promo_corr_cap_kg) + 1
                    ELSE FLOOR(b.pre_promo_corr_cap_kg)
                END
        END AS pre_promo_rounded_order_kg
    FROM final_result_base b
),
final_result AS (
    SELECT
        r.*,
        CASE
            -- 强动促：占比超过30%、同峰型持续至少3天、修正前至少3kg；
            -- 若百分比修正被整数开货规则吃掉，确保最终至少减少1kg
            WHEN r.demand_day_level <> 'holiday'
             AND r.dynamic_promo_ratio_7d > 0.30
             AND r.dynamic_promo_days_7d >= 3
             AND r.pre_promo_rounded_order_kg >= 3
            THEN GREATEST(
                1,
                LEAST(
                    r.promo_rounded_order_kg,
                    r.pre_promo_rounded_order_kg - 1
                )
            )
            ELSE r.promo_rounded_order_kg
        END AS final_order_kg
    FROM final_result_rounding r
)

SELECT
    COALESCE(d.store_code, sm.store_code) AS store_code,
    COALESCE(d.store_name, sm.store_name) AS store_name,
    f.pos_store_id,
    COALESCE(sm.customer_code, d.customer_code) AS customer_code,
    f.biz_date,
    f.material_code,
    f.material_name,
    cm.source_code,
    ROUND(f.forecast_qty_raw, 6) AS forecast_qty_raw,
    ROUND(f.forecast_qty_corr, 6) AS forecast_qty_corr,
    ROUND(f.raw_demand_kg, 6) AS raw_demand_kg,
    ROUND(f.corr_demand_kg, 6) AS corr_demand_kg,
    ROUND(f.total_cap_kg, 6) AS total_cap_kg,
    ROUND(f.total_corr_cap_kg, 6) AS total_corr_cap_kg,
    f.final_order_kg,
    CASE
        WHEN mu.unit_molecule IS NULL OR mu.unit_molecule = 0 THEN NULL
        ELSE ROUND(
            f.final_order_kg
            * CAST(mu.unit_denominator AS DOUBLE)
            / CAST(mu.unit_molecule AS DOUBLE)
        , 6)
    END AS final_order_open_unit,
    ROUND(f.sellout_factor, 2) AS sellout_factor,
    ROUND(f.sellout_risk_score, 2) AS sellout_risk_score,
    COALESCE(pt.peak_day_type, '低峰日') AS peak_day_type,
    f.material_base_unit_code,
    mu.material_base_unit_name,
    cm.order_unit_code,
    cm.order_unit_name,
    f.rule_version,
    f.etl_time
FROM final_result f
LEFT JOIN org_mapping d
  ON f.pos_store_id = d.pos_store_id
LEFT JOIN date_peak_type pt
  ON f.biz_date = pt.biz_date
LEFT JOIN store_material sm
  ON f.pos_store_id = sm.pos_store_id
 AND f.material_code = sm.material_code
LEFT JOIN special_store ss
  ON f.pos_store_id = ss.pos_store_id
LEFT JOIN customer_material_unit_code cm
  ON COALESCE(sm.customer_code, d.customer_code) = cm.customer_code
 AND f.material_code = cm.sap_code
LEFT JOIN material_unit mu
  ON f.material_code = mu.material_code
 AND cm.order_unit_code = mu.material_unit_code
WHERE sm.pos_store_id IS NOT NULL
   OR ss.pos_store_id IS NOT NULL
;


