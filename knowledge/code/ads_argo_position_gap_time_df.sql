--odps sql 
--********************************************************************--
--创建时间:2026-06-03 11:15:20
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


 WITH position_predict AS (
    SELECT
        store_code,
        store_name,
        REPLACE(SUBSTR(CAST(forecast_date AS STRING), 1, 10), '-', '') AS forecast_date,
        data_type,
        all_people_num,
        priority,
        position_code,
        position_name,
        position_people_num
    FROM argo_2.ads_argo_position_schedule_suggest_df
    WHERE ds = MAX_PT('argo_2.ads_argo_position_schedule_suggest_df')
      AND position_people_num IS NOT NULL
),

shift_config AS (
    SELECT
        store_code,
        store_name,
        group_role_code AS position_code,
        group_role_name AS position_name,
        workday_shift_minutes,
        holiday_shift_minutes
    FROM argo_2.src_t_dish_prepare_shift_config
    WHERE ds = MAX_PT('argo_2.src_t_dish_prepare_shift_config')
),

position_standard AS (
    SELECT
        p.store_code,
        p.store_name,
        p.forecast_date,
        p.data_type,
        p.all_people_num,
        p.priority,
        p.position_code,
        p.position_name,
        p.position_people_num,
        CASE
            WHEN p.data_type = '节假日' THEN s.holiday_shift_minutes
            ELSE s.workday_shift_minutes
        END AS standard_shift_minutes,
        p.position_people_num *
        CASE
            WHEN p.data_type = '节假日' THEN s.holiday_shift_minutes
            ELSE s.workday_shift_minutes
        END AS position_total_standard_minutes
    FROM position_predict p
    LEFT JOIN shift_config s
      ON p.store_code = s.store_code
     AND p.position_code = s.position_code
),

prepare_pos_time AS (
    SELECT
        store_code,
        store_name,
        REPLACE(SUBSTR(CAST(forecast_date AS STRING), 1, 10), '-', '') AS forecast_date,
        group_role_code AS position_code,
        group_role_name AS position_name,
        SUM(sum_time) AS prepare_predict_seconds
    FROM argo_2.ads_argo_prepare_dish_hour_df
    WHERE ds = MAX_PT('argo_2.ads_argo_prepare_dish_hour_df')
      AND group_role_code IS NOT NULL
    GROUP BY
        store_code,
        store_name,
        REPLACE(SUBSTR(CAST(forecast_date AS STRING), 1, 10), '-', ''),
        group_role_code,
        group_role_name
),

pass_dish_time AS (
    SELECT
        store_code,
        store_name,
        REPLACE(SUBSTR(CAST(forecast_date AS STRING), 1, 10), '-', '') AS forecast_date,
        group_role_code AS position_code,
        group_role_name AS position_name,
        SUM(pass_dish_time_day) AS pass_dish_predict_seconds
    FROM argo_2.ads_argo_pass_dish_pallet_day_df
    WHERE ds = MAX_PT('argo_2.ads_argo_pass_dish_pallet_day_df')
    GROUP BY
        store_code,
        store_name,
        REPLACE(SUBSTR(CAST(forecast_date AS STRING), 1, 10), '-', ''),
        group_role_code,
        group_role_name
)


INSERT OVERWRITE TABLE argo_2.ads_argo_position_gap_time_df PARTITION(ds='${today}')
SELECT
    s.store_code,
    s.store_name,
    s.forecast_date,
    s.data_type,
    s.all_people_num,
    s.priority,
    s.position_code,
    s.position_name,
    s.position_people_num,

    s.standard_shift_minutes,
    s.position_total_standard_minutes,
    s.position_total_standard_minutes * 60 AS position_total_standard_seconds,

    COALESCE(p.prepare_predict_seconds, 0) AS prepare_predict_seconds,

    CASE
        WHEN s.position_name like "%上菜%"
        THEN COALESCE(d.pass_dish_predict_seconds, 0)
        ELSE 0
    END AS pass_dish_predict_seconds,

    COALESCE(p.prepare_predict_seconds, 0)
    + CASE
        WHEN s.position_name like "%上菜%"
        THEN COALESCE(d.pass_dish_predict_seconds, 0)
        ELSE 0
      END AS position_original_predict_seconds,

    s.position_total_standard_minutes * 60
    - (
        COALESCE(p.prepare_predict_seconds, 0)
        + CASE
            WHEN s.position_name like "%上菜%"
            THEN COALESCE(d.pass_dish_predict_seconds, 0)
            ELSE 0
          END
      ) AS position_original_gap_seconds

FROM position_standard s
LEFT JOIN prepare_pos_time p
  ON s.store_code = p.store_code
 AND s.forecast_date = p.forecast_date
 AND s.position_code = p.position_code
LEFT JOIN pass_dish_time d
  ON s.store_code = d.store_code
 AND s.forecast_date = d.forecast_date
 AND s.position_code = d.position_code
ORDER BY
    s.store_code,
    s.forecast_date,
    s.priority,
    s.position_code
;





-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_position_gap_time_df(
--     store_code STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
--     forecast_date STRING COMMENT '预测日期',
--     data_type STRING COMMENT '日期类型',
--     all_people_num DOUBLE COMMENT '门店总建议人数',
--     priority BIGINT COMMENT '岗位优先级',
--     position_code STRING COMMENT '岗位编码',
--     position_name STRING COMMENT '岗位名称',
--     position_people_num DOUBLE COMMENT '岗位建议人数',
--     standard_shift_minutes DECIMAL(38,18) COMMENT '岗位班次标准时长（分钟）',
--     position_total_standard_minutes DECIMAL(38,18) COMMENT '岗位单日标准总工时（分钟）= 岗位建议人数 × 岗位班次标准时长',
--     position_total_standard_seconds DECIMAL(38,18) COMMENT '岗位单日标准总工时（秒）= 岗位单日标准总工时（分钟）× 60',
--     prepare_predict_seconds DECIMAL(38,18) COMMENT '单日原始备菜预测工时（秒）',
--     pass_dish_predict_seconds DECIMAL(38,18) COMMENT '单日原始上菜预测工时（秒），仅上菜窗口岗位有值',
--     position_original_predict_seconds DECIMAL(38,18) COMMENT '岗位单日原始预测工时（秒），上菜窗口=备菜工时+上菜工时，其他岗位=备菜工时',
--     position_original_gap_seconds DECIMAL(38,18) COMMENT '岗位单日原始预测缺口工时（秒）= 岗位单日标准总工时（秒）- 岗位单日原始预测工时（秒）'
-- )
-- PARTITIONED BY (
--     ds STRING COMMENT '分区日期'
-- )
-- STORED AS aliorc
-- TBLPROPERTIES (
--     'columnar.nested.type'='true',
--     'comment'='单日各岗位原始预测缺口工时表'
-- );
