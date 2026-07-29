--@exclude_input=argo_2.ads_argo_nomid_intel_ratio_df
--@exclude_input=argo_2.ads_argo_nomid_material_cover_df
--odps sql 
--********************************************************************--
--创建时间:2026-04-03 14:55:53
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH gq AS (
    SELECT
        1 AS k,
        no_mid_gq_num,
        no_mid_sale_num,
        no_mid_gq_ratio,
        mid_gq_num,
        mid_sale_num,
        mid_gq_ratio
    FROM argo_2.ads_argo_guqing_ratio_df
    WHERE ds = '${bizdate}'
),
td AS (
    SELECT
        1 AS k,
        no_mid_turn_days,
        mid_turn_days
    FROM argo_2.ads_argo_turnove_days_df
    WHERE ds = '${bizdate}'
),
rr AS (
    SELECT
        1 AS k,
        mid_return_ratio,
        no_mid_return_ratio
    FROM argo_2.ads_argo_return_ratio_df
    WHERE ds = '${bizdate}'
),
ar AS (
    SELECT
        1 AS k,
        mid_accept_ratio,
        no_mid_accept_ratio
    FROM argo_2.ads_argo_opengoods_accept_ratio_df
    WHERE ds = '${bizdate}'
),
ea AS (
    SELECT
        1 AS k,
        money,
        total_store_cnt,
        total_days,
        avg_money
    FROM argo_2.ads_argo_expired_amount_df
    WHERE ds = '${bizdate}'
),
mc AS (
    SELECT
        1 AS k,
        mid_cover_ratio,
        all_money,
        mid_cover_money,
        mid_cover_money_ratio,
        intel_but_not_money,
        intel_but_not_money_ratio,
        intel_but_not_num_ratio,
        beef_money,
        not_intel_open_stat
    FROM argo_2.ads_argo_material_cover_df
    WHERE ds = '${bizdate}'
),
nmc AS (
    SELECT
        1 AS k,
        no_mid_material_group_num,
        no_mid_material_group_num_cover,
        no_mid_cover_ratio
    FROM argo_2.ads_argo_nomid_material_cover_df
    WHERE ds = '${bizdate}'
),
ir_mid AS (
    SELECT
        1 AS k,
        all_open_count,
        intel_count,
        no_intel_count,
        intel_count_ratio,
        no_intel_count_ratio,
        mid_accept_ratio,
        intel_ratio,
        alldata_unintal
    FROM argo_2.ads_argo_intel_ratio_df
    WHERE ds = '${bizdate}'
),
ir_no AS (
    SELECT
        1 AS k,
        all_open_count,
        intel_count,
        no_intel_count,
        intel_count_ratio,
        no_intel_count_ratio,
        mid_accept_ratio,
        intel_ratio,
        alldata_unintal
    FROM argo_2.ads_argo_nomid_intel_ratio_df
    WHERE ds = '${bizdate}'
)
INSERT OVERWRITE TABLE argo_2.ads_argo_all_summary_df PARTITION(ds='${bizdate}')
SELECT
    gq.no_mid_gq_num            AS `非中台门店沽清数`,
    gq.no_mid_sale_num          AS `非中台门店售卖数`,
    gq.no_mid_gq_ratio          AS `非中台门店沽清率`,
    gq.mid_gq_num               AS `中台门店沽清数`,
    gq.mid_sale_num             AS `中台门店售卖数`,
    gq.mid_gq_ratio             AS `中台门店沽清率`,

    td.no_mid_turn_days         AS `非中台门店周转天数`,
    td.mid_turn_days            AS `中台门店周转天数`,

    rr.mid_return_ratio         AS `中台门店退货率`,
    rr.no_mid_return_ratio      AS `非中台门店退货率`,

    ar.mid_accept_ratio         AS `中台门店采纳率`,
    ar.no_mid_accept_ratio      AS `非中台门店采纳率`,

    ea.money                    AS `总金额`,
    ea.total_store_cnt          AS `门店数`,
    ea.total_days               AS `总店天`,
    ea.avg_money                AS `店天均过期金额`,

    mc.mid_cover_ratio           AS `中台智能开货物料覆盖率`,
    mc.all_money                 AS `历史开货总金额`,
    mc.mid_cover_money           AS `智能开货物料金额`,
    mc.mid_cover_money_ratio     AS `智能开货物料金额占比`,
    mc.intel_but_not_money       AS `可智能开货但是非智能开货_总金额`,
    mc.intel_but_not_money_ratio AS `可智能开货但是非智能开货_总金额占全部总金额的比例`,
    mc.intel_but_not_num_ratio   AS `可智能开货但暂未智能开货数量占比`,
    mc.beef_money                AS `鲜牛肉金额`,
    mc.not_intel_open_stat       AS `曾经可智能现在已蜀海不可开货占比`,

    nmc.no_mid_material_group_num       AS `非中台智能开货物料集数`,
    nmc.no_mid_material_group_num_cover AS `非中台全部开货替换物料集`,
    nmc.no_mid_cover_ratio              AS `非中台智能开货物料覆盖率`,

    ir_mid.all_open_count        AS `中台门店总开货记录数`,
    ir_mid.intel_count           AS `中台门店智能开货记录数`,
    ir_mid.no_intel_count        AS `中台门店非智能开货记录数`,
    ir_mid.intel_count_ratio     AS `中台门店智能开货记录占比`,
    ir_mid.no_intel_count_ratio  AS `中台门店非智能开货记录占比`,
    ir_mid.mid_accept_ratio      AS `中台门店智能开货采纳率`,
    ir_mid.intel_ratio           AS `中台门店自动化率`,
    ir_mid.alldata_unintal       AS `中台门店整体未智能开货`,

    ir_no.all_open_count         AS `非中台门店总开货记录数`,
    ir_no.intel_count            AS `非中台门店智能开货记录数`,
    ir_no.no_intel_count         AS `非中台门店非智能开货记录数`,
    ir_no.intel_count_ratio      AS `非中台门店智能开货记录占比`,
    ir_no.no_intel_count_ratio   AS `非中台门店非智能开货记录占比`,
    ir_no.mid_accept_ratio       AS `非中台门店智能开货采纳率`,
    ir_no.intel_ratio            AS `非中台门店自动化率`,
    ir_no.alldata_unintal        AS `非中台门店未智能开货占比`
FROM gq
LEFT JOIN td     ON gq.k = td.k
LEFT JOIN rr     ON gq.k = rr.k
LEFT JOIN ar     ON gq.k = ar.k
LEFT JOIN ea     ON gq.k = ea.k
LEFT JOIN mc     ON gq.k = mc.k
LEFT JOIN nmc    ON gq.k = nmc.k
LEFT JOIN ir_mid ON gq.k = ir_mid.k
LEFT JOIN ir_no  ON gq.k = ir_no.k
;




-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_all_summary_df(
--     no_mid_gq_num DOUBLE COMMENT '非中台门店沽清数',
--     no_mid_sale_num DOUBLE COMMENT '非中台门店售卖数',
--     no_mid_gq_ratio DOUBLE COMMENT '非中台门店沽清率',
--     mid_gq_num DOUBLE COMMENT '中台门店沽清数',
--     mid_sale_num DOUBLE COMMENT '中台门店售卖数',
--     mid_gq_ratio DOUBLE COMMENT '中台门店沽清率',

--     no_mid_turn_days DOUBLE COMMENT '非中台门店周转天数',
--     mid_turn_days DOUBLE COMMENT '中台门店周转天数',

--     mid_return_ratio DOUBLE COMMENT '中台门店退货率',
--     no_mid_return_ratio DOUBLE COMMENT '非中台门店退货率',

--     mid_accept_ratio DOUBLE COMMENT '中台门店采纳率',
--     no_mid_accept_ratio DOUBLE COMMENT '非中台门店采纳率',

--     money DOUBLE COMMENT '总金额',
--     total_store_cnt DOUBLE COMMENT '门店数',
--     total_days DOUBLE COMMENT '总店天',
--     avg_money DOUBLE COMMENT '店天均过期金额',

--     mid_cover_ratio DOUBLE COMMENT '中台智能开货物料覆盖率',
--     all_money DOUBLE COMMENT '历史开货总金额',
--     mid_cover_money DOUBLE COMMENT '智能开货物料金额',
--     mid_cover_money_ratio DOUBLE COMMENT '智能开货物料金额占比',
--     intel_but_not_money DOUBLE COMMENT '可智能开货但是非智能开货_总金额',
--     intel_but_not_money_ratio DOUBLE COMMENT '可智能开货但是非智能开货_总金额占全部总金额的比例',
--     intel_but_not_num_ratio DOUBLE COMMENT '可智能开货但暂未智能开货数量占比',
--     beef_money DOUBLE COMMENT '鲜牛肉金额',
--     not_intel_open_stat STRING COMMENT '曾经可智能现在已蜀海不可开货占比',

--     no_mid_material_group_num DOUBLE COMMENT '非中台智能开货物料集数',
--     no_mid_material_group_num_cover DOUBLE COMMENT '非中台全部开货替换物料集',
--     no_mid_cover_ratio DOUBLE COMMENT '非中台智能开货物料覆盖率',

--     mid_all_open_count DOUBLE COMMENT '中台门店总开货记录数',
--     mid_intel_count DOUBLE COMMENT '中台门店智能开货记录数',
--     mid_no_intel_count DOUBLE COMMENT '中台门店非智能开货记录数',
--     mid_intel_count_ratio DOUBLE COMMENT '中台门店智能开货记录占比',
--     mid_no_intel_count_ratio DOUBLE COMMENT '中台门店非智能开货记录占比',
--     mid_store_accept_ratio DOUBLE COMMENT '中台门店智能开货采购率',
--     mid_intel_ratio DOUBLE COMMENT '中台门店自动化率',
--     mid_alldata_unintal DOUBLE COMMENT '中台门店整体未智能开货',

--     no_mid_all_open_count DOUBLE COMMENT '非中台门店总开货记录数',
--     no_mid_intel_count DOUBLE COMMENT '非中台门店智能开货记录数',
--     no_mid_no_intel_count DOUBLE COMMENT '非中台门店非智能开货记录数',
--     no_mid_intel_count_ratio DOUBLE COMMENT '非中台门店智能开货记录占比',
--     no_mid_no_intel_count_ratio DOUBLE COMMENT '非中台门店非智能开货记录占比',
--     no_mid_store_accept_ratio DOUBLE COMMENT '非中台门店智能开货采购率',
--     no_mid_intel_ratio DOUBLE COMMENT '非中台门店自动化率',
--     no_mid_alldata_unintal DOUBLE COMMENT '非中台门店整体未智能开货'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS aliorc
-- TBLPROPERTIES (
--     'columnar.nested.type'='true',
--     'comment'='argo汇总指标宽表'
-- );





-- SELECT
--     no_mid_gq_ratio          AS `非中台门店沽清率`,
--     mid_gq_ratio             AS `中台门店沽清率`,

--     no_mid_turn_days         AS `非中台门店周转天数`,
--     mid_turn_days            AS `中台门店周转天数`,

--     no_mid_return_ratio      AS `非中台门店退货率`,
--     mid_return_ratio         AS `中台门店退货率`,

--     no_mid_accept_ratio      AS `非中台门店采纳率`,
--     mid_accept_ratio         AS `中台门店采纳率`,

--     avg_money                AS `店天均过期金额`,

--     mid_cover_ratio           AS `中台智能开货物料覆盖率`,
--     no_mid_cover_ratio              AS `非中台智能开货物料覆盖率`,

--     mid_intel_ratio           AS `中台门店自动化率`,
--     no_mid_intel_ratio            AS `非中台门店自动化率`
--  FROM argo_2.ads_argo_all_summary_df
--  WHERE ds = '20260408' 