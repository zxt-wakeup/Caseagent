--@exclude_input=argo_2.dwd_consume_material_change_df
--odps sql 
--********************************************************************--
--创建时间:2026-06-25 10:18:52
--创建者:李杰-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_jxc_consumables_inventory_diff_fix_df (
--     shop_id                     STRING  COMMENT '门店ID',
--     shop_name                   STRING  COMMENT '门店名称',
--     material_code               STRING  COMMENT '物料编码',
--     material_name               STRING  COMMENT '物料名称',
--     last_change_time            DATETIME COMMENT '当天最后一次盘点时间',
--     change_date                 STRING   COMMENT '盘点自然日期',
--     need_consume_fix            BIGINT  COMMENT '是否需要用消耗量修正盘亏',
--     daily_diff_amount           DOUBLE  COMMENT '原始盘差',
--     daily_change_type           STRING  COMMENT '原始日盘差类型',
--     unit_usage                  DOUBLE  COMMENT '单位使用量',
--     consume_real_qty            DOUBLE  COMMENT '营业桌数/营业额',
--     consume_amount              DOUBLE  COMMENT '消耗量',
--     fixed_daily_diff_amount     DOUBLE  COMMENT '修正盘差',
--     fixed_change_type           STRING  COMMENT '修正后盘差类型',
--     recent_continuous_type      STRING  COMMENT '最近两次连续同类型盘差'
-- )
-- COMMENT '消耗品盘差修正'
-- PARTITIONED BY (
--     ds STRING COMMENT '分区日期'
-- );


WITH inventory_view AS (
    SELECT
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.change_type,
        a.change_amount,
        a.change_time,
        TO_CHAR(a.change_time, 'yyyymmdd') AS change_date
    FROM udi.ods_chain_scm_material_change_record_df a
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
        ON b.ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
       AND b.pos_store_id = a.shop_id
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
      AND a.change_time >= TO_DATE('${today-30}', 'yyyymmdd')
      AND a.change_time < TO_DATE('${today}', 'yyyymmdd')
      AND a.change_type IN ('REDUCE_INVENTORY_LOSS', 'ADD_INVENTORY_PROFIT')
      AND a.extend_item_id like 'HDL%'
      AND EXISTS (
          SELECT 1
          FROM argo_2.src_scm_material_configuration_item_df xlt
          WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
            AND a.material_code = xlt.material_code
            AND xlt.dr = 'N'
            AND xlt.config_type = 'LABEL'
            AND xlt.config_value = 'WASTAGE'
      )
      and exists (
            select 1
            from argo_2.dwd_jxc_consumables_strategy_deal_df con
            where ds = max_pt('argo_2.dwd_jxc_consumables_strategy_deal_df')
            and a.shop_id = con.pos_store_id
            and a.material_code = con.material_code
      )
),

inventory_mark AS (
    SELECT
        shop_id,
        shop_name,
        material_code,
        material_name,
        NVL(change_amount, 0) AS change_amount,
        change_time,
        change_date
    FROM inventory_view
),

inventory_daily_base AS (
    SELECT
        shop_id,
        MAX(shop_name) AS shop_name,
        material_code,
        MAX(material_name) AS material_name,
        change_date,
        CASE
            WHEN HOUR(MAX(change_time)) >= 18
                THEN change_date
            WHEN HOUR(MAX(change_time)) >= 0 AND HOUR(MAX(change_time)) <= 9
                THEN TO_CHAR(DATEADD(MAX(change_time), -1, 'dd'), 'yyyymmdd')
            ELSE change_date
        END AS inventory_busi_date,
        MAX(change_time) AS last_change_time,
        SUM(change_amount) AS daily_diff_amount
    FROM inventory_mark
    GROUP BY
        shop_id,
        material_code,
        change_date
),

inventory_daily AS (
    SELECT
        *,
        CASE
            WHEN HOUR(last_change_time) >= 18
              OR (HOUR(last_change_time) >= 0 AND HOUR(last_change_time) <= 9)
                THEN 1
            ELSE 0
        END AS need_consume_fix
    FROM inventory_daily_base
),

consume_unit_usage AS (
    SELECT
        shop_id,
        material_code,
        SUBSTR(ds, 1, 8) AS consume_date,
        MAX(one_table_use) AS unit_usage
    FROM argo_2.dwd_consume_material_change_df
    WHERE ds >= CONCAT('${today-31}', '11')
      AND ds < CONCAT('${today}', '11')
      AND ds like '%11'
    GROUP BY
        shop_id,
        material_code,
        SUBSTR(ds, 1, 8)
),

strategy_raw AS (
    SELECT
        pos_store_id AS shop_id,
        material_code,
        NVL(category_level2, '桌均') AS busi_type
    FROM argo_2.dwd_mid_jxc_consumables_strategy_deal_df
    WHERE ds = MAX_PT('argo_2.dwd_mid_jxc_consumables_strategy_deal_df')
),

strategy_norm AS (
    SELECT
        shop_id,
        material_code,
        REPLACE(
            REPLACE(
                REPLACE(
                    REPLACE(
                        REPLACE(
                            REPLACE(busi_type, '；', ';'),
                        '，', ';'),
                    ',', ';'),
                '|', ';'),
            '/', ';'),
        '、', ';') AS norm_busi_type
    FROM strategy_raw
),

strategy_exploded AS (
    SELECT
        shop_id,
        material_code,
        TRIM(eval_busi_type) AS eval_busi_type
    FROM strategy_norm
    LATERAL VIEW EXPLODE(SPLIT(norm_busi_type, ';')) t AS eval_busi_type
),

strategy_valid AS (
    SELECT DISTINCT
        shop_id,
        material_code,
        CASE
            WHEN eval_busi_type IS NOT NULL
             AND TRIM(eval_busi_type) IN ('桌均', '下饭菜', '大火锅', '拌饭', '外卖总营业额')
                THEN TRIM(eval_busi_type)
            ELSE '桌均'
        END AS eval_busi_type
    FROM strategy_exploded
),

strategy_flags AS (
    SELECT
        shop_id,
        material_code,
        MAX(CASE WHEN eval_busi_type = '外卖总营业额' THEN 1 ELSE 0 END) AS has_takeout_total,
        MAX(CASE WHEN eval_busi_type <> '桌均' THEN 1 ELSE 0 END) AS has_non_table
    FROM strategy_valid
    GROUP BY
        shop_id,
        material_code
),

strategy_multi AS (
    SELECT DISTINCT
        v.shop_id,
        v.material_code,
        v.eval_busi_type
    FROM strategy_valid v
    LEFT JOIN strategy_flags f
        ON v.shop_id = f.shop_id
       AND v.material_code = f.material_code
    WHERE NOT (
            f.has_takeout_total = 1
        AND v.eval_busi_type IN ('下饭菜', '大火锅', '拌饭')
    )
      AND NOT (
            f.has_non_table = 1
        AND v.eval_busi_type = '桌均'
    )
),

org AS (
    SELECT *
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
),

store_info AS (
    SELECT DISTINCT
        stand_store_id AS store_code,
        store_name
    FROM udi.src_supply_td_shop_hf
    WHERE pt = (SELECT MAX(pt) FROM udi.src_supply_td_shop_hf)
),

table_qty AS (
    SELECT
        COALESCE(b.pos_store_id, b1.pos_store_id) AS shop_id,
        TO_CHAR(CAST(a.open_time AS DATETIME), 'yyyymmdd') AS consume_date,
        '桌均' AS eval_busi_type,
        SUM(CAST(NVL(a.busi_table_cou, 0) AS DOUBLE)) AS real_qty
    FROM edw_prd.dwd_trd_pos_bill_di a
    LEFT JOIN org b
        ON a.store_code = b.store_code
    LEFT JOIN org b1
        ON a.store_code = b1.store_old_code
    WHERE a.ds >= '${today-31}'
      AND a.ds < '${today}'
      AND a.pay_status = 2
      AND a.busi_table_cou > 0
    GROUP BY
        COALESCE(b.pos_store_id, b1.pos_store_id),
        TO_CHAR(CAST(a.open_time AS DATETIME), 'yyyymmdd')
),

takeout_qty AS (
    SELECT
        COALESCE(b.pos_store_id, b1.pos_store_id) AS shop_id,
        TO_CHAR(CAST(a.create_time AS DATETIME), 'yyyymmdd') AS consume_date,
        a.busi_type AS eval_busi_type,
        SUM(CAST(a.income_tax / 1000 AS DOUBLE)) AS real_qty
    FROM (
        SELECT
            NVL(q.store_code, w.store_code) AS store_code,
            q.busi_type,
            q.income_tax,
            q.create_time,
            q.ds
        FROM argo_2.ads_trd_krywm_store_bill_details_df q
        LEFT JOIN store_info w
            ON q.store_name = w.store_name
        WHERE q.ds >= '${today-31}'
          AND q.ds < '${today}'
    ) a
    LEFT JOIN org b
        ON a.store_code = b.store_code
    LEFT JOIN org b1
        ON a.store_code = b1.store_old_code
    WHERE a.income_tax > 0
      AND a.busi_type IN ('下饭菜', '大火锅', '拌饭')
    GROUP BY
        COALESCE(b.pos_store_id, b1.pos_store_id),
        TO_CHAR(CAST(a.create_time AS DATETIME), 'yyyymmdd'),
        a.busi_type
),

real_qty_base AS (
    SELECT shop_id, consume_date, eval_busi_type, real_qty FROM table_qty
    UNION ALL
    SELECT shop_id, consume_date, eval_busi_type, real_qty FROM takeout_qty
),

real_qty_ext AS (
    SELECT
        shop_id,
        consume_date,
        eval_busi_type,
        SUM(real_qty) AS real_qty
    FROM real_qty_base
    GROUP BY
        shop_id,
        consume_date,
        eval_busi_type

    UNION ALL

    SELECT
        shop_id,
        consume_date,
        '外卖总营业额' AS eval_busi_type,
        SUM(real_qty) AS real_qty
    FROM real_qty_base
    WHERE eval_busi_type IN ('下饭菜', '大火锅', '拌饭')
    GROUP BY
        shop_id,
        consume_date
),

consume_amount_daily AS (
    SELECT
        u.shop_id,
        u.material_code,
        u.consume_date,
        MAX(u.unit_usage) AS unit_usage,
        SUM(NVL(r.real_qty, 0)) AS consume_real_qty,
        MAX(u.unit_usage) * SUM(NVL(r.real_qty, 0)) AS consume_amount
    FROM consume_unit_usage u
    JOIN strategy_multi s
        ON u.shop_id = s.shop_id
       AND u.material_code = s.material_code
    LEFT JOIN real_qty_ext r
        ON u.shop_id = r.shop_id
       AND u.consume_date = r.consume_date
       AND s.eval_busi_type = r.eval_busi_type
    GROUP BY
        u.shop_id,
        u.material_code,
        u.consume_date
),

daily_with_fix AS (
    SELECT
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.change_date,
        a.last_change_time,
        a.need_consume_fix,
        a.daily_diff_amount,

        CASE
            WHEN a.daily_diff_amount < 0 THEN 'REDUCE_INVENTORY_LOSS'
            WHEN a.daily_diff_amount > 0 THEN 'ADD_INVENTORY_PROFIT'
            ELSE 'NO_DIFF'
        END AS daily_change_type,

        b.unit_usage,
        b.consume_real_qty,
        b.consume_amount,

        CASE
            WHEN a.daily_diff_amount < 0
             AND a.need_consume_fix = 1
                THEN a.daily_diff_amount + NVL(b.consume_amount, 0)
            ELSE a.daily_diff_amount
        END AS fixed_daily_diff_amount
    FROM inventory_daily a
    LEFT JOIN consume_amount_daily b
        ON a.shop_id = b.shop_id
       AND a.material_code = b.material_code
       AND a.inventory_busi_date = b.consume_date
)
,result_base as (
    SELECT
        shop_id,
        shop_name,
        material_code,
        material_name,
        last_change_time,
        change_date,
        need_consume_fix,

        daily_diff_amount,
        daily_change_type,

        unit_usage,
        consume_real_qty,
        consume_amount,

        fixed_daily_diff_amount,
        CASE
            WHEN fixed_daily_diff_amount < 0 THEN 'REDUCE_INVENTORY_LOSS'
            WHEN fixed_daily_diff_amount > 0 THEN 'ADD_INVENTORY_PROFIT'
            ELSE 'NO_DIFF'
        END AS fixed_change_type
    FROM daily_with_fix
)

,recent_2 AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY shop_id, material_code
            ORDER BY change_date DESC, last_change_time DESC
        ) AS rn
    FROM result_base
)
,recent_2_check AS (
    SELECT
        shop_id,
        material_code,
        COUNT(1) AS recent_valid_cnt,
        COUNT(DISTINCT fixed_change_type) AS recent_type_cnt,
        MAX(fixed_change_type) AS recent_continuous_type
    FROM recent_2
    WHERE rn <= 2
    GROUP BY
        shop_id,
        material_code
)
,recent_continuous as (
    SELECT
        a.*,
        CASE
            WHEN b.recent_valid_cnt = 2
            AND b.recent_type_cnt = 1
                THEN b.recent_continuous_type
            ELSE NULL
        END AS recent_continuous_type,
        ROW_NUMBER() over(partition by a.shop_id,a.material_code order by last_change_time desc) rn
    FROM result_base a
    LEFT JOIN recent_2_check b
        ON a.shop_id = b.shop_id
    AND a.material_code = b.material_code
)
insert overwrite table argo_2.dwd_jxc_consumables_inventory_diff_fix_df PARTITION (ds = '${bizdate}')
select shop_id,shop_name,material_code,material_name,last_change_time,change_date,need_consume_fix,daily_diff_amount,
    daily_change_type,unit_usage,consume_real_qty,consume_amount,fixed_daily_diff_amount,fixed_change_type,
    recent_continuous_type
from recent_continuous
where rn = 1
;

