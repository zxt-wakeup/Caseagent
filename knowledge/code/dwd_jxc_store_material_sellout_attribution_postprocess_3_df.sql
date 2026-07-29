--odps sql
--********************************************************************--
-- 功能说明：门店物料缺货归因看板聚合结果（支持 area/city_name/store_name 任意维度组合）
-- 来源明细：argo_2.dwd_jxc_store_material_sellout_attribution_main_df
-- 说明：
-- 1. adb_time 保留归因日期。
-- 2. area/city_name/store_name 预聚合 8 种组合，未选择的维度置 NULL。
-- 3. area/city_name/store_name 均为 NULL 时，口径与原 postprocess 全局结果一致。
--********************************************************************--

set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_material_sellout_attribution_postprocess_2_df (
--     adb_time                DATETIME  COMMENT '归因日期',
--     area                    STRING COMMENT '大区，NULL 表示该维度未选择',
--     city_name               STRING COMMENT '城市名称，NULL 表示该维度未选择',
--     store_name              STRING COMMENT '门店名称，NULL 表示该维度未选择',
--     mid_store_flag          BIGINT COMMENT '中台门店标识',
--     metric_code             STRING COMMENT '指标编码',
--     metric_name             STRING COMMENT '指标名称',
--     attribution_level       STRING COMMENT '归因层级',
--     reason                  STRING COMMENT '一级归因或菜品沽清归因',
--     sub_reason              STRING COMMENT '二级归因',
--     metric_value            DOUBLE COMMENT '指标值',
--     case_cnt                BIGINT COMMENT '案例数量',
--     ratio                   DOUBLE COMMENT '占比',
--     sort_no                 BIGINT COMMENT '排序号'
-- )
-- COMMENT '门店物料缺货归因看板多维聚合结果'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );

WITH detail_base AS (
    SELECT  adb_time
            ,NVL(area, '未知') AS area
            ,NVL(city_name, '未知') AS city_name
            ,NVL(store_name, '未知') AS store_name
            ,NVL(mid_store_flag, 0) AS mid_store_flag
            ,pos_store_id
            ,dish_code
            ,NVL(material_group_id_adj, material_code) AS material_group_id_adj
            ,sellout_group
            ,order_issue_flag
            ,reason_level_1
            ,CASE
                WHEN reason_level_2 IS NULL OR reason_level_2 = '' THEN '其他'
                ELSE reason_level_2
             END AS reason_level_2
            ,CASE
                WHEN reason in ('未开货(可替换物料)', '未开货(其他)') THEN '未推荐开货'
                ELSE reason
             END AS reason
            ,sub_reason
    FROM    argo_2.dwd_jxc_store_material_sellout_attribution_main_df
    WHERE   ds = '${bizdate}'
    AND     adb_time = '${bizdate}'
)

-- 基础维度明细。只保留真实 area/city_name/store_name，不生成维度聚合组合。
,dim_detail_base AS (
    SELECT  CONCAT(adb_time, '|base|', area, '|', city_name, '|', store_name) AS dim_key
            ,area AS dim_area
            ,city_name AS dim_city_name
            ,store_name AS dim_store_name
            ,d.*
    FROM    detail_base d
)

-- 1. 沽清菜品去重粒度
,dish_base AS (
    SELECT  dim_key
            ,adb_time
            ,dim_area
            ,dim_city_name
            ,dim_store_name
            ,mid_store_flag
            ,pos_store_id
            ,dish_code
    FROM    dim_detail_base
    GROUP BY dim_key
             ,adb_time
             ,dim_area
             ,dim_city_name
             ,dim_store_name
             ,mid_store_flag
             ,pos_store_id
             ,dish_code
)

,dish_total AS (
    SELECT  dim_key
            ,adb_time
            ,dim_area
            ,dim_city_name
            ,dim_store_name
            ,mid_store_flag
            ,COUNT(*) AS dish_cnt
    FROM    dish_base
    GROUP BY dim_key
             ,adb_time
             ,dim_area
             ,dim_city_name
             ,dim_store_name
             ,mid_store_flag
)

-- 菜品维度是否由物料缺货导致
,dish_material_sellout_flag AS (
    SELECT  dim_key
            ,adb_time
            ,dim_area
            ,dim_city_name
            ,dim_store_name
            ,mid_store_flag
            ,pos_store_id
            ,dish_code
            ,MAX(
                CASE
                    WHEN order_issue_flag = 1
                         AND sellout_group = 1
                         AND reason <> '不缺货'
                    THEN 1
                    ELSE 0
                 END
             ) AS if_material_sellout
    FROM    dim_detail_base
    GROUP BY dim_key
             ,adb_time
             ,dim_area
             ,dim_city_name
             ,dim_store_name
             ,mid_store_flag
             ,pos_store_id
             ,dish_code
)

-- 物料组维度是否缺货
,material_group_sellout_flag AS (
    SELECT  dim_key
            ,adb_time
            ,dim_area
            ,dim_city_name
            ,dim_store_name
            ,mid_store_flag
            ,pos_store_id
            ,material_group_id_adj
            ,MAX(
                CASE
                    WHEN order_issue_flag = 1
                         AND sellout_group = 1
                         AND reason <> '不缺货'
                    THEN 1
                    ELSE 0
                 END
             ) AS if_material_sellout
    FROM    dim_detail_base
    GROUP BY dim_key
             ,adb_time
             ,dim_area
             ,dim_city_name
             ,dim_store_name
             ,mid_store_flag
             ,pos_store_id
             ,material_group_id_adj
)

-- 物料缺货归因统计范围：仅保留发生物料缺货的物料组
,material_sellout_detail_base AS (
    SELECT  *
    FROM    (
                SELECT  d.*
                        ,MAX(
                            CASE
                                WHEN order_issue_flag = 1
                                     AND sellout_group = 1
                                     AND reason <> '不缺货'
                                THEN 1
                                ELSE 0
                             END
                         ) OVER (
                            PARTITION BY dim_key
                                         ,pos_store_id
                                         ,material_group_id_adj
                         ) AS if_material_sellout
                FROM    dim_detail_base d
            ) t
    WHERE   if_material_sellout = 1
)

-- pos_store_id + dish_code 维度，按菜品沽清原因优先级取原始一级/二级归因
,reason_level_order AS (
    SELECT  dim_key
            ,adb_time
            ,dim_area
            ,dim_city_name
            ,dim_store_name
            ,mid_store_flag
            ,pos_store_id
            ,dish_code
            ,reason_level_1 AS reason_level_1_order
            ,reason_level_2 AS reason_level_2_order
    FROM    (
                SELECT  dim_key
                        ,adb_time
                        ,dim_area
                        ,dim_city_name
                        ,dim_store_name
                        ,mid_store_flag
                        ,pos_store_id
                        ,dish_code
                        ,reason_level_1
                        ,reason_level_2
                        ,ROW_NUMBER() OVER (
                            PARTITION BY dim_key
                                         ,pos_store_id
                                         ,dish_code
                            ORDER BY CASE reason_full
                                        WHEN '门店问题-门店误操作' THEN 1
                                        WHEN '售完下架-售完下架' THEN 2
                                        WHEN '门店问题-菜品替换' THEN 3
                                        WHEN '其他-公司促销活动' THEN 4
                                        WHEN '日清菜品-日清菜品' THEN 5
                                        WHEN '门店问题-延迟上架' THEN 6
                                        WHEN '门店问题-备菜计划不足' THEN 7
                                        WHEN '门店问题-门店减量' THEN 8
                                        WHEN '正向销售波动-正向销售波动' THEN 9
                                        WHEN '门店问题-门店漏开' THEN 10
                                        WHEN '门店问题-库存问题' THEN 11
                                        WHEN '其他-低销品控制损耗' THEN 12
                                        WHEN '其他-其他' THEN 13
                                        ELSE 999
                                     END
                                     ,reason_full
                        ) AS rn
                FROM    (
                            SELECT  dim_key
                                    ,adb_time
                                    ,dim_area
                                    ,dim_city_name
                                    ,dim_store_name
                                    ,mid_store_flag
                                    ,pos_store_id
                                    ,dish_code
                                    ,reason_level_1
                                    ,reason_level_2
                                    ,CONCAT(reason_level_1, '-', reason_level_2) AS reason_full
                            FROM    dim_detail_base
                            GROUP BY dim_key
                                     ,adb_time
                                     ,dim_area
                                     ,dim_city_name
                                     ,dim_store_name
                                     ,mid_store_flag
                                     ,pos_store_id
                                     ,dish_code
                                     ,reason_level_1
                                     ,reason_level_2
                        ) s
            ) r
    WHERE   rn = 1
)

-- pos_store_id + material_group_id_adj 维度，按缺货原因优先级取二级缺货归因
,sub_reason_order AS (
    SELECT  dim_key
            ,adb_time
            ,dim_area
            ,dim_city_name
            ,dim_store_name
            ,mid_store_flag
            ,pos_store_id
            ,material_group_id_adj
            ,sub_reason AS sub_reason_order
    FROM    (
                SELECT  dim_key
                        ,adb_time
                        ,dim_area
                        ,dim_city_name
                        ,dim_store_name
                        ,mid_store_flag
                        ,pos_store_id
                        ,material_group_id_adj
                        ,sub_reason
                        ,ROW_NUMBER() OVER (
                            PARTITION BY dim_key
                                         ,pos_store_id
                                         ,material_group_id_adj
                            ORDER BY CASE
                                        WHEN sub_reason = '非智能开货' THEN 1
                                        WHEN sub_reason = '未推荐开货' THEN 2
                                        WHEN sub_reason = '物流问题' THEN 3
                                        WHEN sub_reason = '业务调低' THEN 4
                                        WHEN sub_reason = '算法推荐偏低' THEN 5
                                        WHEN sub_reason IS NULL OR sub_reason = '' THEN 1000
                                        ELSE 999
                                     END
                                     ,sub_reason
                        ) AS rn
                FROM    (
                            SELECT  dim_key
                                    ,adb_time
                                    ,dim_area
                                    ,dim_city_name
                                    ,dim_store_name
                                    ,mid_store_flag
                                    ,pos_store_id
                                    ,material_group_id_adj
                                    ,sub_reason
                            FROM    dim_detail_base
                            GROUP BY dim_key
                                     ,adb_time
                                     ,dim_area
                                     ,dim_city_name
                                     ,dim_store_name
                                     ,mid_store_flag
                                     ,pos_store_id
                                     ,material_group_id_adj
                                     ,sub_reason
                        ) s
            ) r
    WHERE   rn = 1
)

-- pos_store_id + dish_code 下，优先选择存在物料缺货的物料组
,dish_material_attribution_order AS (
    SELECT  t.dim_key
            ,t.adb_time
            ,t.dim_area
            ,t.dim_city_name
            ,t.dim_store_name
            ,t.mid_store_flag
            ,t.pos_store_id
            ,t.dish_code
            ,t.material_group_id_adj
            ,t.if_material_sellout
            ,r.reason_level_1_order
            ,r.reason_level_2_order
            ,s.sub_reason_order
            ,ROW_NUMBER() OVER (
                PARTITION BY t.dim_key
                             ,t.pos_store_id
                             ,t.dish_code
                ORDER BY t.if_material_sellout DESC
                         ,t.material_group_id_adj
            ) AS rn
    FROM    (
                SELECT  dim_key
                        ,adb_time
                        ,dim_area
                        ,dim_city_name
                        ,dim_store_name
                        ,mid_store_flag
                        ,pos_store_id
                        ,dish_code
                        ,material_group_id_adj
                        ,MAX(
                            CASE
                                WHEN order_issue_flag = 1
                                     AND reason <> '不缺货'
                                THEN 1
                                ELSE 0
                             END
                         ) AS if_material_sellout
                FROM    dim_detail_base
                GROUP BY dim_key
                         ,adb_time
                         ,dim_area
                         ,dim_city_name
                         ,dim_store_name
                         ,mid_store_flag
                         ,pos_store_id
                         ,dish_code
                         ,material_group_id_adj
            ) t
    LEFT JOIN reason_level_order r
    ON      t.dim_key = r.dim_key
    AND     t.pos_store_id = r.pos_store_id
    AND     t.dish_code = r.dish_code
    LEFT JOIN sub_reason_order s
    ON      t.dim_key = s.dim_key
    AND     t.pos_store_id = s.pos_store_id
    AND     t.material_group_id_adj = s.material_group_id_adj
)

,dish_attribution_base AS (
    SELECT  dim_key
            ,adb_time
            ,dim_area
            ,dim_city_name
            ,dim_store_name
            ,mid_store_flag
            ,pos_store_id
            ,dish_code
            ,CASE
                WHEN if_material_sellout = 1 THEN '物料缺货'
                ELSE reason_level_1_order
             END AS reason
            ,CASE
                WHEN if_material_sellout = 1 THEN NVL(sub_reason_order, '其他')
                ELSE reason_level_2_order
             END AS sub_reason
    FROM    dish_material_attribution_order
    WHERE   rn = 1
)

,dish_attribution_agg_level1 AS (
    SELECT  dim_key
            ,adb_time
            ,dim_area
            ,dim_city_name
            ,dim_store_name
            ,mid_store_flag
            ,reason
            ,case_cnt
            ,ROUND(CAST(case_cnt AS DOUBLE) / NULLIF(CAST(SUM(case_cnt) OVER (PARTITION BY dim_key) AS DOUBLE), 0), 3) AS ratio
    FROM    (
                SELECT  dim_key
                        ,adb_time
                        ,dim_area
                        ,dim_city_name
                        ,dim_store_name
                        ,mid_store_flag
                        ,reason
                        ,COUNT(*) AS case_cnt
                FROM    dish_attribution_base
                GROUP BY dim_key
                         ,adb_time
                         ,dim_area
                         ,dim_city_name
                         ,dim_store_name
                         ,mid_store_flag
                         ,reason
            ) a
)

,dish_attribution_agg_level2 AS (
    SELECT  dim_key
            ,adb_time
            ,dim_area
            ,dim_city_name
            ,dim_store_name
            ,mid_store_flag
            ,reason
            ,sub_reason
            ,case_cnt
            ,ROUND(CAST(case_cnt AS DOUBLE) / NULLIF(CAST(SUM(case_cnt) OVER (PARTITION BY dim_key) AS DOUBLE), 0), 3) AS ratio
    FROM    (
                SELECT  dim_key
                        ,adb_time
                        ,dim_area
                        ,dim_city_name
                        ,dim_store_name
                        ,mid_store_flag
                        ,reason
                        ,sub_reason
                        ,COUNT(*) AS case_cnt
                FROM    dish_attribution_base
                GROUP BY dim_key
                         ,adb_time
                         ,dim_area
                         ,dim_city_name
                         ,dim_store_name
                         ,mid_store_flag
                         ,reason
                         ,sub_reason
            ) a
)

-- 一级缺货归因
,reason_agg_level1 AS (
    SELECT  dim_key
            ,adb_time
            ,dim_area
            ,dim_city_name
            ,dim_store_name
            ,mid_store_flag
            ,reason
            ,case_cnt
            ,ROUND(CAST(case_cnt AS DOUBLE) / NULLIF(CAST(SUM(case_cnt) OVER (PARTITION BY dim_key) AS DOUBLE), 0), 3) AS ratio
    FROM    (
                SELECT  dim_key
                        ,adb_time
                        ,dim_area
                        ,dim_city_name
                        ,dim_store_name
                        ,mid_store_flag
                        ,reason
                        ,COUNT(*) AS case_cnt
                FROM    material_sellout_detail_base
                WHERE   reason <> '不缺货'
                GROUP BY dim_key
                         ,adb_time
                         ,dim_area
                         ,dim_city_name
                         ,dim_store_name
                         ,mid_store_flag
                         ,reason
            ) t
)

-- 算法问题二级归因
,reason_agg_level2 AS (
    SELECT  dim_key
            ,adb_time
            ,dim_area
            ,dim_city_name
            ,dim_store_name
            ,mid_store_flag
            ,reason
            ,sub_reason
            ,case_cnt
            ,ROUND(CAST(case_cnt AS DOUBLE) / NULLIF(CAST(SUM(case_cnt) OVER (PARTITION BY dim_key) AS DOUBLE), 0), 3) AS ratio
    FROM    (
                SELECT  dim_key
                        ,adb_time
                        ,dim_area
                        ,dim_city_name
                        ,dim_store_name
                        ,mid_store_flag
                        ,reason
                        ,sub_reason
                        ,COUNT(*) AS case_cnt
                FROM    material_sellout_detail_base
                WHERE   reason <> '不缺货'
                AND     reason = '算法推荐偏低'
                GROUP BY dim_key
                         ,adb_time
                         ,dim_area
                         ,dim_city_name
                         ,dim_store_name
                         ,mid_store_flag
                         ,reason
                         ,sub_reason
            ) t
)

,dashboard_result AS (
    SELECT  adb_time
            ,dim_area AS area
            ,dim_city_name AS city_name
            ,dim_store_name AS store_name
            ,mid_store_flag
            ,'sellout_dish_cnt' AS metric_code
            ,'沽清菜品数' AS metric_name
            ,'summary' AS attribution_level
            ,CAST(NULL AS STRING) AS reason
            ,CAST(NULL AS STRING) AS sub_reason
            ,CAST(dish_cnt AS DOUBLE) AS metric_value
            ,CAST(dish_cnt AS BIGINT) AS case_cnt
            ,CAST(NULL AS DOUBLE) AS ratio
            ,CAST(1 AS BIGINT) AS sort_no
    FROM    dish_total

    UNION ALL

    SELECT  adb_time
            ,dim_area AS area
            ,dim_city_name AS city_name
            ,dim_store_name AS store_name
            ,mid_store_flag
            ,'material_sellout_dish_cnt' AS metric_code
            ,'物料缺货导致的沽清菜品数' AS metric_name
            ,'summary' AS attribution_level
            ,CAST(NULL AS STRING) AS reason
            ,CAST(NULL AS STRING) AS sub_reason
            ,CAST(SUM(if_material_sellout) AS DOUBLE) AS metric_value
            ,CAST(SUM(if_material_sellout) AS BIGINT) AS case_cnt
            ,ROUND(CAST(SUM(if_material_sellout) AS DOUBLE) / NULLIF(CAST(COUNT(*) AS DOUBLE), 0), 3) AS ratio
            ,CAST(2 AS BIGINT) AS sort_no
    FROM    dish_material_sellout_flag
    GROUP BY adb_time
             ,dim_area
             ,dim_city_name
             ,dim_store_name
             ,mid_store_flag

    UNION ALL

    SELECT  adb_time
            ,dim_area AS area
            ,dim_city_name AS city_name
            ,dim_store_name AS store_name
            ,mid_store_flag
            ,'material_sellout_material_cnt' AS metric_code
            ,'缺货物料数' AS metric_name
            ,'summary' AS attribution_level
            ,CAST(NULL AS STRING) AS reason
            ,CAST(NULL AS STRING) AS sub_reason
            ,CAST(SUM(if_material_sellout) AS DOUBLE) AS metric_value
            ,CAST(SUM(if_material_sellout) AS BIGINT) AS case_cnt
            ,CAST(NULL AS DOUBLE) AS ratio
            ,CAST(3 AS BIGINT) AS sort_no
    FROM    material_group_sellout_flag
    GROUP BY adb_time
             ,dim_area
             ,dim_city_name
             ,dim_store_name
             ,mid_store_flag

    UNION ALL

    SELECT  adb_time
            ,dim_area AS area
            ,dim_city_name AS city_name
            ,dim_store_name AS store_name
            ,mid_store_flag
            ,'dish_sellout_attribution_ratio_level1' AS metric_code
            ,'菜品沽清一级归因占比' AS metric_name
            ,'dish_level1' AS attribution_level
            ,reason
            ,CAST(NULL AS STRING) AS sub_reason
            ,CAST(case_cnt AS DOUBLE) AS metric_value
            ,case_cnt
            ,ratio
            ,CAST(4 AS BIGINT) AS sort_no
    FROM    dish_attribution_agg_level1

    UNION ALL

    SELECT  adb_time
            ,dim_area AS area
            ,dim_city_name AS city_name
            ,dim_store_name AS store_name
            ,mid_store_flag
            ,'dish_sellout_attribution_ratio_level2' AS metric_code
            ,'菜品沽清二级归因占比' AS metric_name
            ,'dish_level2' AS attribution_level
            ,reason
            ,sub_reason
            ,CAST(case_cnt AS DOUBLE) AS metric_value
            ,case_cnt
            ,ratio
            ,CAST(5 AS BIGINT) AS sort_no
    FROM    dish_attribution_agg_level2

    UNION ALL

    SELECT  adb_time
            ,dim_area AS area
            ,dim_city_name AS city_name
            ,dim_store_name AS store_name
            ,mid_store_flag
            ,'reason_agg_level1' AS metric_code
            ,'一级缺货归因' AS metric_name
            ,'level1' AS attribution_level
            ,reason
            ,CAST(NULL AS STRING) AS sub_reason
            ,CAST(case_cnt AS DOUBLE) AS metric_value
            ,case_cnt
            ,ratio
            ,CAST(6 AS BIGINT) AS sort_no
    FROM    reason_agg_level1

    UNION ALL

    SELECT  adb_time
            ,dim_area AS area
            ,dim_city_name AS city_name
            ,dim_store_name AS store_name
            ,mid_store_flag
            ,'reason_agg_level2' AS metric_code
            ,'算法问题二级归因' AS metric_name
            ,'level2' AS attribution_level
            ,reason
            ,sub_reason
            ,CAST(case_cnt AS DOUBLE) AS metric_value
            ,case_cnt
            ,ratio
            ,CAST(7 AS BIGINT) AS sort_no
    FROM    reason_agg_level2
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_store_material_sellout_attribution_postprocess_4_df PARTITION(ds='${bizdate}')
SELECT  CAST(TO_DATE(adb_time, 'yyyymmdd') AS DATETIME) AS adb_time
        ,area
        ,city_name
        ,store_name
        ,mid_store_flag
        ,metric_code
        ,metric_name
        ,attribution_level
        ,reason
        ,sub_reason
        ,metric_value
        ,case_cnt
        ,ratio
        ,sort_no
FROM    dashboard_result
;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_material_sellout_attribution_postprocess_4_df (
--     adb_time                DATETIME COMMENT '归因日期',
--     area                    STRING  COMMENT '大区',
--     city_name               STRING  COMMENT '城市名称',
--     store_name              STRING  COMMENT '门店名称',
--     mid_store_flag          BIGINT  COMMENT '中台门店标识，1中台门店0非中台门店',
--     metric_code             STRING  COMMENT '指标编码',
--     metric_name             STRING  COMMENT '指标名称',
--     attribution_level       STRING  COMMENT '归因层级，summary/dish_level1/dish_level2/level1/level2',
--     reason                  STRING  COMMENT '一级归因或菜品沽清归因',
--     sub_reason              STRING  COMMENT '二级归因',
--     metric_value            DOUBLE  COMMENT '指标值',
--     case_cnt                BIGINT  COMMENT '案例数量',
--     ratio                   DOUBLE  COMMENT '占比',
--     sort_no                 BIGINT  COMMENT '排序号'
-- )
-- COMMENT '门店物料缺货归因看板聚合结果（dashboard_result）'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );
