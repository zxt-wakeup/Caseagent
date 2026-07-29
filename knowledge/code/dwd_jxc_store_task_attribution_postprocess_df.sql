--odps sql
--********************************************************************--
--创建时间:2026-07-09
--创建者:张文修-宋振组
--功能说明：动促归因BI看板聚合结果
--加工逻辑：
--  1. 基于动促归因主表，按菜品任务粒度先去重金额，避免物料行放大动促金额
--  2. 产出整体维度：busi_date + has_short + not_open + mid_store_flag
--  3. 产出归因维度：busi_date + mid_store_flag + reason
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_task_attribution_postprocess_2_df (
--     busi_date              STRING COMMENT '业务日期',
--     task_date              DATETIME COMMENT '动促日期（日期格式）',
--     metric_code            STRING COMMENT '指标编码：overall整体结果/reason归因结果/dimension短保智能开货维度',
--     metric_name            STRING COMMENT '指标名称',
--     dimension              STRING COMMENT '维度名称',
--     has_short              BIGINT COMMENT '是否含短保品，整体结果使用',
--     not_open               BIGINT COMMENT '是否非智能开货，整体结果使用',
--     mid_store_flag         BIGINT COMMENT '是否中部门店',
--     reason                 STRING COMMENT '归因原因，归因结果使用',
--     task_discount_money    DOUBLE COMMENT '动促优惠额',
--     task_cnt               BIGINT COMMENT '任务物料条目数',
--     sort_no                BIGINT COMMENT '排序号'
-- )
-- COMMENT '动促归因BI看板聚合结果'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );

WITH detail_base AS (
    SELECT  busi_date
            ,store_code
            ,pos_store_id
            ,customer_code
            ,store_name
            ,task_name
            ,task_receive_time
            ,dish_id
            ,dish_code
            ,dish_unicode
            ,dish_name
            ,dish_type
            ,material_code
            ,material_name
            ,material_group_id_adj
            ,short_flag
            ,is_cover
            ,recommend_cnt_30
            ,task_sale_money
            ,reason
            ,mid_store_flag
            ,recommend_date
            ,rn
    FROM    argo_2.dwd_jxc_store_task_attribution_main_df
    WHERE   ds = '${bizdate}'
)

-- 菜品任务粒度，先把物料行聚到一条，避免金额被物料数放大。
,dish_task_base AS (
    SELECT  busi_date
            ,store_code
            ,pos_store_id
            ,customer_code
            ,store_name
            ,task_name
            ,task_receive_time
            ,dish_id
            ,dish_code
            ,dish_unicode
            ,dish_name
            ,dish_type
            ,MAX(CASE WHEN short_flag = 1 THEN 1 ELSE 0 END) AS has_short
            ,MIN(
                CASE
                    WHEN NVL(is_cover, 0) = 0 OR NVL(recommend_cnt_30, 0) = 0
                    THEN 1 ELSE 0 END
             ) AS not_open
            ,MAX(NVL(mid_store_flag, 0)) AS mid_store_flag
            ,MAX(NVL(task_sale_money, 0)) AS task_discount_money
            ,COUNT(1) AS task_cnt
            ,1-MIN(
                CASE
                    WHEN NVL(is_cover, 0) = 0 OR NVL(recommend_cnt_30, 0) = 0
                    THEN 1 ELSE 0 END
             ) AS is_open
    FROM    detail_base
    GROUP BY busi_date
             ,store_code
             ,pos_store_id
             ,customer_code
             ,store_name
             ,task_name
             ,task_receive_time
             ,dish_id
             ,dish_code
             ,dish_unicode
             ,dish_name
             ,dish_type
)

-- 每个门店菜品保留一个归因，优先级与 dwd_jxc_store_task_attribution_postprocess_df 保持一致。
,dish_reason_base AS (
    SELECT  busi_date
            ,pos_store_id
            ,dish_code
            ,dish_unicode
            ,material_code
            ,material_name
            ,reason
            ,NVL(mid_store_flag, 0) AS mid_store_flag
            ,dish_type -- 二级归因
    FROM    (
		                SELECT  busi_date
		                        ,pos_store_id
		                        ,dish_code
		                        ,dish_unicode
	                        ,material_code
	                        ,material_name
		                        ,reason
		                        ,mid_store_flag
		                        ,dish_type
	                        ,ROW_NUMBER() OVER (
	                            PARTITION BY busi_date, pos_store_id, dish_unicode
	                            ORDER BY CASE reason
	                                        WHEN '算法推荐偏高' THEN 1
                                        WHEN '运营推荐偏高' THEN 2
                                        WHEN '中台推荐偏高' THEN 3
                                        WHEN '门店多开' THEN 4
                                        WHEN '未开货' THEN 5
                                        WHEN '非智能开货' THEN 6
                                        ELSE 7
	                                     END
	                                     ,CASE WHEN recommend_date IS NULL THEN 1 ELSE 0 END
	                                     ,rn ASC
	                                     ,CASE dish_type
	                                        WHEN '兜底问题' THEN 1
	                                        WHEN '预测偏高' THEN 2
	                                        WHEN '预估期初库存偏低' THEN 3
	                                        WHEN '其他(安全库存/规格/运筹)' THEN 4
	                                        ELSE 5
	                                      END
	                        ) AS row_num
	                FROM    detail_base
	            ) t
    WHERE   row_num = 1
	)

,overall_result AS (
    SELECT  busi_date
            ,'overall' AS metric_code
            ,'整体结果' AS metric_name
            ,has_short
            ,not_open
            ,mid_store_flag
            ,CAST(NULL AS STRING) AS reason
            ,SUM(task_discount_money) AS task_discount_money
            ,SUM(task_cnt) AS task_cnt
            ,1 AS sort_no
    FROM    dish_task_base
    GROUP BY busi_date
             ,has_short
             ,not_open
             ,mid_store_flag
)

,reason_result AS (
    SELECT  a.busi_date
            ,'reason' AS metric_code
            ,'归因结果' AS metric_name
            ,a.has_short
            ,a.not_open
            ,b.mid_store_flag
            ,b.reason
            ,SUM(a.task_discount_money) AS task_discount_money
            ,SUM(a.task_cnt) AS task_cnt
            ,2 AS sort_no
    FROM    dish_task_base a
    INNER JOIN dish_reason_base b
    ON      a.busi_date = b.busi_date
    AND     a.pos_store_id = b.pos_store_id
    AND     a.dish_code = b.dish_code
    AND     a.dish_unicode = b.dish_unicode
	    GROUP BY a.busi_date
	             ,a.has_short
	             ,a.not_open
	             ,b.mid_store_flag
	             ,b.reason
)

,sub_reason_result AS (
    SELECT  a.busi_date
            ,'subreason' AS metric_code
            ,'二级归因结果' AS metric_name
            ,a.has_short
            ,a.not_open
            ,b.mid_store_flag
            ,b.dish_type AS reason
            ,SUM(a.task_discount_money) AS task_discount_money
            ,SUM(a.task_cnt) AS task_cnt
            ,3 AS sort_no
    FROM    dish_task_base a
    INNER JOIN dish_reason_base b
    ON      a.busi_date = b.busi_date
    AND     a.pos_store_id = b.pos_store_id
    AND     a.dish_code = b.dish_code
    AND     a.dish_unicode = b.dish_unicode
    WHERE   b.reason = '算法推荐偏高'
    GROUP BY a.busi_date
             ,a.has_short
             ,a.not_open
             ,b.mid_store_flag
             ,b.dish_type
)

,dimension_result AS (
    SELECT  busi_date
            ,'dimension' AS metric_code
            ,'短保智能开货维度' AS metric_name
            ,CASE
                WHEN has_short = 1 AND not_open = 0 THEN '短保品+智能开货'
                WHEN has_short = 1 AND not_open = 1 THEN '短保品+非智能开货'
                WHEN has_short = 0 AND not_open = 0 THEN '非短保品+智能开货'
                WHEN has_short = 0 AND not_open = 1 THEN '非短保品+非智能开货'
             END AS dimension
            ,CAST(NULL AS BIGINT) AS has_short
            ,CAST(NULL AS BIGINT) AS not_open
            ,mid_store_flag
            ,CAST(NULL AS STRING) AS reason
            ,SUM(task_discount_money) AS task_discount_money
            ,SUM(task_cnt) AS task_cnt
            ,4 AS sort_no
    FROM    dish_task_base
    GROUP BY busi_date
             ,CASE
                WHEN has_short = 1 AND not_open = 0 THEN '短保品+智能开货'
                WHEN has_short = 1 AND not_open = 1 THEN '短保品+非智能开货'
                WHEN has_short = 0 AND not_open = 0 THEN '非短保品+智能开货'
                WHEN has_short = 0 AND not_open = 1 THEN '非短保品+非智能开货'
              END
	             ,mid_store_flag
)

,dish_task_sale_result AS (
    SELECT  busi_date
            ,'dish_task_sale' AS metric_code
            ,'菜品动促销售' AS metric_name
            ,CONCAT(dish_name, ' (', dish_code, ')') AS dimension
            ,max(has_short) as has_short -- 菜品有短保品则归位短保品
            ,sum(is_open) as not_open -- 这里的not_open 代表 is_open
            ,mid_store_flag
            ,CAST(NULL AS STRING) AS reason
            ,SUM(task_discount_money) AS task_discount_money
            ,SUM(task_cnt) AS task_cnt
            ,5 AS sort_no
    FROM    dish_task_base
    GROUP BY busi_date
             ,CONCAT(dish_name, ' (', dish_code, ')')
            --  ,has_short
            --  ,not_open
             ,mid_store_flag
	)

,material_task_sale_result AS (
    SELECT  a.busi_date
            ,'material_task_sale' AS metric_code
            ,'物料动促销售' AS metric_name
            ,CONCAT(b.material_name, ' (', b.material_code, ')') AS dimension
            ,MAX(a.has_short) AS has_short
            ,SUM(a.is_open) AS not_open -- 这里的not_open 代表 is_open
            ,b.mid_store_flag
            ,CAST(NULL AS STRING) AS reason
            ,SUM(a.task_discount_money) AS task_discount_money
            ,SUM(a.task_cnt) AS task_cnt
            ,6 AS sort_no
    FROM    dish_task_base a
    INNER JOIN dish_reason_base b
    ON      a.busi_date = b.busi_date
    AND     a.pos_store_id = b.pos_store_id
    AND     a.dish_code = b.dish_code
    AND     a.dish_unicode = b.dish_unicode
    GROUP BY a.busi_date
             ,CONCAT(b.material_name, ' (', b.material_code, ')')
             ,b.mid_store_flag
)

,final_result AS (
	    SELECT  busi_date
	            ,TO_DATE(busi_date, 'yyyymmdd') AS task_date
	            ,metric_code
            ,metric_name
            ,CAST(NULL AS STRING) AS dimension
            ,has_short
            ,not_open
            ,mid_store_flag
            ,reason
            ,task_discount_money
            ,task_cnt
            ,sort_no
    FROM    overall_result

    UNION ALL

    SELECT  busi_date
            ,TO_DATE(busi_date, 'yyyymmdd') AS task_date
            ,metric_code
            ,metric_name
            ,CAST(NULL AS STRING) AS dimension
            ,has_short
            ,not_open
            ,mid_store_flag
            ,reason
            ,task_discount_money
            ,task_cnt
            ,sort_no
	    FROM    reason_result

    UNION ALL

    SELECT  busi_date
            ,TO_DATE(busi_date, 'yyyymmdd') AS task_date
            ,metric_code
            ,metric_name
            ,CAST(NULL AS STRING) AS dimension
            ,has_short
            ,not_open
            ,mid_store_flag
            ,reason
            ,task_discount_money
            ,task_cnt
            ,sort_no
    FROM    sub_reason_result

	    UNION ALL

	    SELECT  busi_date
            ,TO_DATE(busi_date, 'yyyymmdd') AS task_date
            ,metric_code
            ,metric_name
            ,dimension
            ,has_short
            ,not_open
            ,mid_store_flag
            ,reason
            ,task_discount_money
	            ,task_cnt
	            ,sort_no
	    FROM    dimension_result

    UNION ALL

    SELECT  busi_date
            ,TO_DATE(busi_date, 'yyyymmdd') AS task_date
            ,metric_code
            ,metric_name
            ,dimension
            ,has_short
            ,not_open
            ,mid_store_flag
            ,reason
            ,task_discount_money
	            ,task_cnt
	            ,sort_no
	    FROM    dish_task_sale_result

    UNION ALL

    SELECT  busi_date
            ,TO_DATE(busi_date, 'yyyymmdd') AS task_date
            ,metric_code
            ,metric_name
            ,dimension
            ,has_short
            ,not_open
            ,mid_store_flag
            ,reason
            ,task_discount_money
            ,task_cnt
            ,sort_no
    FROM    material_task_sale_result
    WHERE   dimension is not null -- 不展示无bom物料的结果
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_store_task_attribution_postprocess_2_df PARTITION(ds='${bizdate}')
SELECT  busi_date
        ,TO_DATE(busi_date, 'yyyymmdd') AS task_date
        ,metric_code
        ,metric_name
        ,dimension
        ,has_short
        ,not_open
        ,mid_store_flag
        ,reason
        ,task_discount_money
        ,task_cnt
        ,sort_no
FROM    final_result
;

-- select * from argo_2_dev.dwd_jxc_store_task_attribution_preprocess_df    
-- where ds = '${bizdate}'
