--@exclude_input=argo_2.ads_algo_short_shelf_items_order_df
--@exclude_input=argo_2.ads_argo_dish_profit_abcde_di
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-04-22 15:50:46
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

-- ============================================================================
-- 短保品预测偏差监控（中台+智能开货门店，门店+物料维度）
-- 输出表：argo_2.ads_short_shelf_badcase_monitor_di
-- ============================================================================
SET odps.sql.type.system.odps2 = true
;

-- 1. 有效门店：同时属于“智能开货”和“中台门店”
WITH valid_stores AS 
(
    SELECT  t1.pos_store_id
            ,t1.store_name
    FROM    (
                SELECT  DISTINCT pos_store_id
                        ,store_name
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) t1
    INNER JOIN  (
                    SELECT  store_name
                    FROM    argo_2.src_feishu_argo_mid_store_df
                    WHERE   ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
                    AND     flag = '是'
                ) t2
    ON      t1.store_name = t2.store_name
) -- 2. 短保品基础数据（预测 vs 实际）
,base_data AS 
(
    SELECT  SUBSTR(a.ds,1,8) AS calc_date
            ,a.store_code
            ,a.shop_id 
            ,a.material_code
            ,a.material_name
            ,a.predict_order
            ,sso.calc_date_real_order_label AS actual_order -- 正向偏差（预测偏高）
            ,a.predict_order - sso.calc_date_real_order_label AS positive_diff -- 负向偏差（实际偏高）
            ,sso.calc_date_real_order_label - a.predict_order AS negative_diff -- 绝对偏差
            ,ABS(a.predict_order - sso.calc_date_real_order_label) AS abs_diff
    FROM    argo_2.ads_algo_material_recommend_check_df a
    INNER JOIN argo_2.ads_algo_short_shelf_items_order_secondly_df sso --20260714 修改上游表
    -- INNER JOIN argo_2.ads_algo_short_shelf_items_order_df sso
    ON      a.shop_id = sso.shop_id --store_code 和shaop_id不要同时用,shop_id就是pos_shop_id
    AND     a.parent_category_id = sso.parent_category_id
    AND     a.material_code = sso.material_code -- AND     sso.ds = CONCAT(REPLACE(CAST(DATE_SUB(TO_DATE(SUBSTR(a.ds,1,8),'yyyymmdd'),1) AS STRING),'-',''),'10')
    WHERE   a.ds = '${bizdate}11' -- 注意：a.ds 格式为 yyyymmddHH
    AND     sso.ds = '${bizdate+1}10'
    AND     sso.calc_date = SUBSTR(a.ds,1,8)
    AND     SUBSTR(a.ds,9,2) = '11'
    AND     a.predict_order IS NOT NULL
    AND     sso.calc_date_real_order_label IS NOT NULL
    AND     sso.calc_date_real_order_label > 0 -- 实际销量大于0，避免除零
) -- 3. 关联有效门店并计算偏差率、badcase
,detail_with_badcase AS 
(
    SELECT  b.calc_date
            ,b.shop_id 
            ,v.store_name
            ,b.material_code
            ,b.material_name
            ,b.predict_order
            ,b.actual_order
            ,b.abs_diff
            ,ROUND(b.abs_diff / NULLIF(b.actual_order,0),4) AS deviation_rate -- 正向badcase：预测偏高 且 绝对偏差>5 且 偏差率>0.2
            ,CASE   WHEN b.positive_diff > 5 AND b.positive_diff / NULLIF(b.actual_order,0) > 0.2 THEN 1
                    ELSE 0
            END AS positive_badcase -- 负向badcase：实际偏高 且 绝对偏差>5 且 偏差率>0.2
            ,CASE   WHEN b.negative_diff > 5 AND b.negative_diff / NULLIF(b.actual_order,0) > 0.2 THEN 1
                    ELSE 0
            END AS negative_badcase -- 综合badcase：正向或负向任一为1
            ,CASE   WHEN (b.positive_diff > 5
                        AND b.positive_diff / NULLIF(b.actual_order,0) > 0.2)
                        OR (
                                b.negative_diff > 5
                                    AND b.negative_diff / NULLIF(b.actual_order,0) > 0.2
                    ) THEN 1
                    ELSE 0
            END AS combined_badcase
    FROM    base_data b
    INNER JOIN valid_stores v
    ON      b.shop_id = v.pos_store_id
) -- 4. 写入结果表（明细）
,material_band AS 
(
    SELECT  pos_store_id
            ,material_code
            ,MIN(abc_band) AS material_band
    FROM    (
                SELECT  DISTINCT m.pos_store_id
                        ,m.material_code
                        ,d.abc_band
                FROM    argo_2.dwd_dish_status_df m
                JOIN    argo_2.ads_argo_dish_profit_abcde_di d
                ON      m.dish_unicode = d.dish_unicode
                AND     d.ds = MAX_PT('argo_2.ads_argo_dish_profit_abcde_di') -- 取菜品表最大分区
                WHERE   m.ds = MAX_PT('argo_2.dwd_dish_status_df') -- 取物料关系表最大分区
                AND     m.is_sale = 'Y'
                AND     m.is_delete = 'N'
            ) t
    GROUP BY pos_store_id
             ,material_code
)
INSERT OVERWRITE TABLE argo_2.ads_short_shelf_badcase_monitor_df PARTITION (ds = '${bizdate}')
SELECT  calc_date
        ,a.shop_id
        ,store_name
        ,a.material_code
        ,material_name
        ,predict_order
        ,actual_order
        ,abs_diff
        ,deviation_rate
        ,positive_badcase
        ,negative_badcase
        ,combined_badcase AS warning
        ,'${today}' AS etl_time,
        coalesce(material_band,'E') as band --物料没有配bom就可能没有band，如果ABCDband的话，理论应该会配bom
FROM    detail_with_badcase a
LEFT JOIN material_band band
ON      a.material_code = band.material_code
AND a.shop_id = band.pos_store_id
;
-- ALTER TABLE argo_2_dev.ads_short_shelf_badcase_monitor_df 
-- ADD COLUMNS (
--     band STRING COMMENT '利润band'
-- );
-- ALTER TABLE argo_2.ads_short_shelf_badcase_monitor_df 
-- ADD COLUMNS (
--     band STRING COMMENT '利润band'
-- );
-- ============================================================================
-- 目标表建表语句（需提前执行）
-- -- -- ============================================================================
-- DROP TABLE argo_2.ads_short_shelf_badcase_monitor_df
-- CREATE TABLE IF NOT EXISTS argo_2.ads_short_shelf_badcase_monitor_df
-- (
--     calc_date         STRING COMMENT '计算日期（yyyyMMdd）'
--     ,store_code       STRING COMMENT '门店编码'
--     ,store_name       STRING COMMENT '门店名称'
--     ,material_code    STRING COMMENT '物料编码'
--     ,material_name    STRING COMMENT '物料名称'
--     ,predict_order    DOUBLE COMMENT '预测订单量'
--     ,actual_order     DOUBLE COMMENT '实际订单量'
--     ,abs_diff         DOUBLE COMMENT '绝对偏差'
--     ,deviation_rate   DOUBLE COMMENT '偏差率'
--     ,positive_badcase INT COMMENT '正向badcase（预测偏高）'
--     ,negative_badcase INT COMMENT '负向badcase（预测偏低）'
--     ,warning          INT COMMENT '是否预警'
--     ,etl_time         STRING COMMENT '数据写入时间'
-- )
-- PARTITIONED BY 
-- (
--     ds                STRING
-- )
-- STORED AS aliorc
-- TBLPROPERTIES ('columnar.nested.type' = 'true','comment' = '指标计算中台门店表_短保品预测监控')
-- ;
-- SELECT COUNT(DISTINCT store_name) as store_num from argo_2.ads_short_shelf_badcase_monitor_di WHERE ds = '20260421'