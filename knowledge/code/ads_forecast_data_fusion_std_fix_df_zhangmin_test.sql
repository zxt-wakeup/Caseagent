--@exclude_input=alg_prd.ads_algo_material_claim_di
--odps sql 
--********************************************************************--
--创建时间:2025-11-20 14:58:35
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

SET odps.sql.hive.compatible = true
;

SET odps.sql.python.version = cp37
;

-- CREATE TABLE IF NOT EXISTS argo_2.ads_forecast_data_fusion_std_fix_df(
-- 	store_code STRING COMMENT '门店编码',
--     pos_store_id STRING COMMENT '门店id',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 fc_list STRING COMMENT '未来n天预测值'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='开货所用的预测标准差数据');
INSERT OVERWRITE TABLE argo_2_dev.ads_forecast_data_fusion_std_fix_df_zhangmin_test PARTITION (ds = ${todayhh})
WITH hist_sales AS 
(
    SELECT  shop_id
            ,material_code
            ,biz_date
            ,sale_avg
            ,sale_standard
    FROM    (
                -- SELECT  store_code
                --         ,material_code
                --         ,biz_date
                --         ,sale_avg
                --         ,sale_standard
                --         ,ROW_NUMBER() OVER (PARTITION BY store_code,material_code,biz_date ORDER BY etl_time DESC ) AS rn
                -- FROM    alg_prd.dwd_forecast_dish_psd_di -- 历史销量表 每日11：30
                -- WHERE   ds BETWEEN DATE_FORMAT(DATE_SUB(TO_DATE(${today},'yyyyMMdd'),7),'yyyyMMdd') AND ${today}
                -- AND     biz_date >= ${today}
                SELECT  /*+ MAPJOIN(b) */
                        CASE    WHEN b.date_attribute = 1 THEN std_hight_dailysales
                                WHEN b.date_attribute = 2 THEN std_low_dailysales
                                ELSE 0
                        END AS sale_standard
                        ,CASE   WHEN b.date_attribute = 1 THEN avg_hight_dailysales
                                WHEN b.date_attribute = 2 THEN avg_low_dailysales
                                ELSE 0
                        END AS sale_avg
                        ,a.material_code
                        ,a.shop_id
                        ,b.use_date AS biz_date
                FROM    (
                            SELECT  *
                            FROM    argo_2_dev.ads_algo_material_avg_dailysales_fix_df_zhangmin_test -- WHERE   ds = '${today}'
                            WHERE   ds = '${today}'
                        ) a
                CROSS JOIN  (
                                SELECT  TO_CHAR(use_date,'yyyymmdd') use_date
                                        ,week_day
                                        ,date_attribute
                                        ,sales_blacklist
                                FROM    argo_2.ads_alg_ieos_marketing_calendar_df
                                WHERE   ds = "${today}"
                                AND     TO_CHAR(use_date,'yyyymmdd') > '${bizdate}'
                                AND     TO_CHAR(use_date,'yyyymmdd') <= TO_CHAR(DATE_ADD(TO_DATE('${bizdate}','yyyymmdd'),8),'yyyymmdd')
                            ) b
            ) t
)
,store AS 
(
    SELECT  store_code
            ,store_old_code
            ,pos_store_id
            ,store_name
    FROM    argo_2.ads_algo_gyl_base_organization_day_df
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
) -- ,hist_sales_all AS 
-- (
--     SELECT  NVL(b.store_code,c.store_code) AS store_code
--             ,a.material_code
--             ,a.biz_date
--             ,a.sale_avg
--             ,a.sale_standard
--             ,NVL(b.pos_store_id,c.pos_store_id) AS pos_store_id
--             ,NVL(b.store_name,c.store_name) AS store_name
--     FROM    hist_sales a
--     LEFT JOIN store b
--     ON      a.store_code = b.store_code
--     LEFT JOIN store c
--     ON      a.store_code = c.store_old_code
-- )
,fc_data_temp AS 
(
    SELECT  a.store_code
            ,a.pos_store_id
            ,a.material_code
            ,a.biz_date
            ,a.forecast_qty
            ,NVL(b.sale_avg,0) AS sale_avg
            ,NVL(b.sale_standard,0) AS sale_standard
            ,c.parent_category_name
            ,CASE   WHEN a.forecast_qty > 0 THEN b.sale_standard / a.forecast_qty
                    ELSE 0
            END AS cv -- 计算变异系数
            ,round(LOG(2,a.forecast_qty * 10),0) AS int_fc_qty -- 
            ,0 AS std_fix_sign
            ,b.sale_standard AS new_std
            ,'' AS log
    FROM    argo_2.ads_forecast_dish_sale_data_df a
    LEFT JOIN hist_sales b
    ON      a.biz_date = b.biz_date
    AND     a.pos_store_id = b.shop_id
    AND     a.material_code = b.material_code
    LEFT JOIN   (
                    SELECT  material_code
                            ,parent_category_name
                    FROM    argo_2.src_jxc_scm_material_category_rel_df -- 物料分类表--hh调度
                    WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
                ) c
    ON      a.material_code = c.material_code
    WHERE   a.ds = '${bizdate}'
    AND     a.biz_date >= ${today}
) ---
-- 创建临时表存储 limit_data 的结果
,limit_data_temp AS 
(
    SELECT  parent_category_name
            ,CAST(forecast_level AS FLOAT) AS int_fc_qty
            ,CAST(upper_limit_cv AS FLOAT) AS upper_limit_cv
    FROM    argo_2.src_algo_material_forecast_std_cv_data_df -- 0点完成
    WHERE   ds = "${today}"
) -- 计算每个 parent_category_name 的 upper_limit_cv 的最小值和最大值
,limit_data_agg AS 
(
    SELECT  parent_category_name
            ,MIN(upper_limit_cv) AS min_upper_limit_cv
            ,MAX(upper_limit_cv) AS max_upper_limit_cv
    FROM    limit_data_temp
    GROUP BY parent_category_name
) -- 合并数据并计算新的标准差
,fc_data_final AS 
(
    SELECT  store_code
            ,pos_store_id
            ,material_code
            ,biz_date
            ,forecast_qty
            ,sale_avg
            ,sale_standard
            ,parent_category_name
            ,cv
            ,int_fc_qty
            ,log
            ,upper_limit_cv
            ,min_upper_limit_cv
            ,max_upper_limit_cv
            ,upper_limit_cv_new
            ,CASE   WHEN cv > upper_limit_cv_new THEN upper_limit_cv_new * forecast_qty
                    ELSE sale_standard
            END AS new_std
            ,CASE   WHEN cv > upper_limit_cv_new THEN 1
                    ELSE 0
            END AS std_fix_sign
    FROM    (
                SELECT  f.store_code
                        ,f.pos_store_id
                        ,f.material_code
                        ,f.biz_date
                        ,f.forecast_qty
                        ,f.sale_avg
                        ,f.sale_standard
                        ,f.parent_category_name
                        ,f.cv
                        ,f.int_fc_qty
                        ,f.std_fix_sign
                        ,f.new_std
                        ,f.log
                        ,l.upper_limit_cv
                        ,a.min_upper_limit_cv
                        ,a.max_upper_limit_cv
                        ,IF(l.upper_limit_cv IS NULL AND f.int_fc_qty > 0,a.max_upper_limit_cv,IF(l.upper_limit_cv IS NULL AND f.int_fc_qty < 0,a.min_upper_limit_cv,l.upper_limit_cv)) AS upper_limit_cv_new
                FROM    fc_data_temp f
                LEFT JOIN limit_data_temp l
                ON      f.parent_category_name = l.parent_category_name
                AND     f.int_fc_qty = l.int_fc_qty
                LEFT JOIN limit_data_agg a
                ON      f.parent_category_name = a.parent_category_name
            ) 
) -- 最终结果表
,claim_data AS 
(
    --- 1年没更新了
    SELECT  store_code
            ,shop_id
            ,material_code
            ,CAST(NVL(claim_ratio,0) AS FLOAT) AS claim_ratio
            ,CAST(NVL(loss_ratio,0) AS FLOAT) AS loss_ratio
            ,CAST(NVL(claim_loss_ratio,0) AS FLOAT) AS claim_loss_ratio
    FROM    alg_prd.ads_algo_material_claim_di
    WHERE   NVL(claim_loss_ratio,0) > 0
    AND     ds = ${today}
)
,fc_tab_data AS 
(
    SELECT  a.store_code
            ,NVL(b.pos_store_id,c.pos_store_id) AS pos_store_id
            ,NVL(b.store_name,c.store_name) AS store_name
            ,SUM(forecast_qty) AS fc_table
            ,ds AS biz_date
    FROM    alg_prd.ads_forecast_table_evaluation_di a -- 日调度每天10.14完成
    LEFT JOIN store b
    ON      a.store_code = b.store_code
    LEFT JOIN store c
    ON      a.store_code = c.store_old_code
    WHERE   ds >= '${today}'
    AND     model = 'final'
    GROUP BY a.store_code
             ,NVL(b.pos_store_id,c.pos_store_id)
             ,NVL(b.store_name,c.store_name)
             ,ds
)
,divides_data AS 
(
    SELECT  pos_store_id
            ,material_code
            ,NVL(divides,'N') AS divides
    FROM    (
                SELECT  pos_store_id
                        ,material_code
                        ,is_abc AS divides
                FROM    argo_2.dwd_jxc_material_grading_wi_df --日调度 abc品信息
                WHERE   ds = "${bizdate}"
            ) 
) --下述完成拼接
,merge1 AS 
(
    SELECT  a.store_code
            ,a.pos_store_id
            ,a.material_code
            ,a.biz_date
            ,forecast_qty
            ,sale_avg
            ,sale_standard
            ,parent_category_name
            ,cv
            ,int_fc_qty
            ,std_fix_sign
            ,new_std
            ,log
            ,CAST(NVL(b.claim_ratio,0) AS FLOAT) AS claim_ratio
            ,CAST(NVL(b.loss_ratio,0) AS FLOAT) AS loss_ratio
            ,CAST(NVL(b.claim_loss_ratio,0) AS FLOAT) AS claim_loss_ratio
            ,NVL(d.divides,'N') AS divides
            ,CAST(NVL(c.fc_table,0) AS FLOAT) AS fc_table
    FROM    fc_data_final a
    LEFT JOIN claim_data b
    ON      a.store_code = b.store_code
    AND     a.material_code = b.material_code
    LEFT JOIN fc_tab_data c
    ON      a.pos_store_id = c.pos_store_id
    AND     a.biz_date = c.biz_date
    LEFT JOIN divides_data d
    ON      a.pos_store_id = d.pos_store_id
    AND     a.material_code = d.material_code
) --- 拼接json
,temp_json_data AS 
(
    SELECT  store_code
            ,pos_store_id
            ,material_code
            ,biz_date
            ,TO_JSON(
                    NAMED_STRUCT('forecast_qty',round(forecast_qty,4),
                                 'new_std',round(new_std,4),
                                 'sale_standard',round(sale_standard,4),
                                 'std_fix_sign',round(std_fix_sign,4),
                                 'divides',divides,
                                 'claim_ratio',round(claim_ratio,4),
                                 'loss_ratio',round(loss_ratio,4),
                                 'claim_loss_ratio',round(claim_loss_ratio,4),
                                 'fc_table',round(fc_table,4),
                                 'int_fc_qty',int_fc_qty)
            ) AS json_data
    FROM    merge1
)
,temp_json_data2 AS 
(
    SELECT  store_code
            ,pos_store_id
            ,material_code
            ,COLLECT_LIST(TO_JSON(MAP(biz_date,json_data))) AS json_data
    FROM    temp_json_data
    GROUP BY store_code
             ,pos_store_id
             ,material_code
) --- 完成
,temp_hzy_onthewaytest_e AS 
(
    SELECT  store_code
            ,pos_store_id
            ,material_code
            ,consist_json(json_data) AS json_data
    FROM    temp_json_data2 a
)SELECT  *
FROM    temp_hzy_onthewaytest_e
;

