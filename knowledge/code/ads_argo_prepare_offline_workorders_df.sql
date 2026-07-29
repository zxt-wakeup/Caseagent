--odps sql 
--********************************************************************--
--创建时间:2026-05-12 10:50:57
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



 WITH forecast AS (
    SELECT
        store_code,
        store_name,
        forecast_date,
        hh,
        dish_unicode,
        dish_name,
        standard_name,
        group_role_name,
        hour_sale_cnt,
        prepare_standard_seconds,
        sum_time
    FROM argo_2.ads_argo_prepare_dish_hour_df
    WHERE ds = MAX_PT('argo_2.ads_argo_prepare_dish_hour_df')
      AND store_name in ('北京七十二店','北京八十三店','北京八十二店')
),

config AS (
    SELECT
        store_code,
        store_name,
        group_role_code,
        group_role_name,
        sale_start_time,
        sale_end_time,
        CAST(REPLACE(SUBSTR(sale_start_time, 1, 2), ':', '') AS BIGINT) AS sale_start_hh,
        CASE
            WHEN CAST(REPLACE(SUBSTR(sale_end_time, 1, 2), ':', '') AS BIGINT) = 0
                THEN 24
        ELSE CAST(REPLACE(SUBSTR(sale_end_time, 1, 2), ':', '') AS BIGINT)
        END AS sale_end_hh,
        CAST(REPLACE(SUBSTR(prepare_start_time, 1, 2), ':', '') AS BIGINT) AS prepare_start_hh,
        CASE
            WHEN CAST(REPLACE(SUBSTR(prepare_end_time, 1, 2), ':', '') AS BIGINT) = 0
                THEN 24
            ELSE CAST(REPLACE(SUBSTR(prepare_end_time, 1, 2), ':', '') AS BIGINT)
        END AS prepare_end_hh
    FROM argo_2.src_t_dish_prepare_store_config
    WHERE ds = MAX_PT('argo_2.src_t_dish_prepare_store_config')
      --AND store_name = '北京八十三店'
)
INSERT OVERWRITE TABLE argo_2.ads_argo_prepare_offline_workorders_df PARTITION(ds='${today}')
SELECT
    f.forecast_date                                                AS forecast_date,
    f.store_code                                                   AS store_code,
    f.store_name                                                   AS store_name,
    dish_unicode,
    '备菜工单'                                                     AS prepare_time,
    f.dish_name                                                    AS dish_name,
    f.standard_name                                                AS standard_name,
    group_role_code                                                as group_role_code,
    f.group_role_name                                              AS group_role_name,
    CONCAT(
        LPAD(CAST(c.prepare_start_hh AS STRING), 2, '0'),
        ':00-',
        LPAD(CAST(c.prepare_end_hh AS STRING), 2, '0'),
        ':00'
    )                                                             AS take_time,
    SUM(f.hour_sale_cnt)                                           AS suggest_take_nums,
    ROUND(SUM(f.hour_sale_cnt * f.prepare_standard_seconds / 60), 2)
                                                                  AS suggest_take_times
FROM forecast f
JOIN config c
  ON f.store_code = c.store_code
 AND f.group_role_name = c.group_role_name
 AND CAST(f.hh AS BIGINT) >= c.sale_start_hh
 AND CAST(f.hh AS BIGINT) <  c.sale_end_hh
GROUP BY
    f.forecast_date,
    f.store_code,
    f.store_name,
    dish_unicode,
    f.dish_name,
    f.standard_name,
    group_role_code,
    f.group_role_name,
    c.prepare_start_hh,
    c.prepare_end_hh
;



-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_prepare_offline_workorders_df(
--         forecast_date string COMMENT "预测日期",
--         store_code STRING COMMENT '门店编码',
--         store_name STRING COMMENT '门店名称快照',
--         dish_unicode STRING COMMENT '菜品短编码',
--         prepare_time STRING COMMENT '备菜工时',
--         dish_name STRING COMMENT '工单名称',
--         standard_name STRING COMMENT '菜品规格',
--         group_role_code STRING COMMENT '建议岗位编码',
--         group_role_name STRING COMMENT '建议岗位',
--         take_time STRING COMMENT '建议备制时段',
--         suggest_take_nums STRING COMMENT '菜品建议备菜量',
--         suggest_take_times STRING COMMENT '菜品建议备菜时长（分钟）'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='备制时段离线备菜工单生成') 
-- LIFECYCLE 36500

-- ;
