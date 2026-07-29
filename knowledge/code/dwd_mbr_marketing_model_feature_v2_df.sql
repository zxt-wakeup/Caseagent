--odps sql 
--********************************************************************--
--创建时间:2025-07-15 16:54:10
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：广告模型的特征新增，365内的相关消费特征，帮助模型区分不同类型的用户。
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

---
INSERT OVERWRITE TABLE alg_prd.dwd_mbr_marketing_model_feature_v2_df PARTITION(ds = '${bizdate}')
WITH base AS (
    SELECT
        mbr_id,
        account_money,
        discount_money,
        CASE WHEN ds >= '${today_30}'  THEN 1 END AS flg_1m,
        CASE WHEN ds >= '${today_90}'  THEN 1 END AS flg_3m,
        CASE WHEN ds >= '${today_180}' THEN 1 END AS flg_6m,
        CASE WHEN ds >= '${today_365}' THEN 1 END AS flg_1y,
        CASE WHEN ds >= '${today_730}' AND ds < '${today_1095}' THEN 1 END AS flg_2y,
        CASE WHEN ds >= '${today_1095}'  THEN 1 END AS flg_3y
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds <='${bizdate}'
      AND account_money > 0
      AND discount_rate > 80
      AND is_empl_dining = '0'
      AND busi_table_cou > 0
),
agg AS (
    SELECT
        mbr_id,
        NVL(SUM(CASE WHEN flg_1m = 1 THEN 1 ELSE 0 END),0)     AS one_month_consume_times,
        NVL( AVG(CASE WHEN flg_1m = 1 THEN account_money END),0) AS one_month_avg_account,
        NVL( AVG(CASE WHEN flg_1m = 1 THEN discount_money END),0) AS one_m_avg_discount,

        NVL(SUM(CASE WHEN flg_3m = 1 THEN 1 ELSE 0 END),0)     AS three_month_consume_times,
        NVL( AVG(CASE WHEN flg_3m = 1 THEN account_money END),0) AS three_month_avg_account,
        NVL( AVG(CASE WHEN flg_3m = 1 THEN discount_money END),0) AS three_m_avg_discount,

        NVL(SUM(CASE WHEN flg_6m = 1 THEN 1 ELSE 0 END),0)     AS six_month_consume_times,
        NVL( AVG(CASE WHEN flg_6m = 1 THEN account_money END),0) AS six_month_avg_account,
        NVL( AVG(CASE WHEN flg_6m = 1 THEN discount_money END),0) AS six_m_avg_discount,

        NVL(SUM(CASE WHEN flg_1y = 1 THEN 1 ELSE 0 END),0)     AS one_year_consume_times,
        NVL( AVG(CASE WHEN flg_1y = 1 THEN account_money END),0) AS one_year_avg_account,
        NVL( AVG(CASE WHEN flg_1y = 1 THEN discount_money END),0) AS one_year_avg_discount,

        NVL(SUM(CASE WHEN flg_2y = 1 THEN 1 ELSE 0 END),0)     AS two_year_consume_times,
        NVL( AVG(CASE WHEN flg_2y = 1 THEN account_money END),0) AS two_y_avg_account,
        NVL( AVG(CASE WHEN flg_2y = 1 THEN discount_money END),0) AS two_y_avg_discount,

        NVL(SUM(CASE WHEN flg_3y = 1 THEN 1 ELSE 0 END),0)     AS three_year_consume_times,
        NVL( AVG(CASE WHEN flg_3y = 1 THEN account_money END),0) AS three_year_avg_account,
        NVL( AVG(CASE WHEN flg_3y = 1 THEN discount_money END),0) AS three_year_avg_discount
    FROM base
    GROUP BY mbr_id
)
SELECT * FROM agg;

-- 
-- select * from uat.ai_sale_advertiser_short;

-- ---
-- CREATE TABLE IF NOT EXISTS alg_prd.dwd_mbr_marketing_model_feature_v2_df(
-- 		  mbr_id STRING,
-- 	 one_month_consume_times BIGINT,
-- 	 one_month_avg_account DOUBLE,
-- 	 one_m_avg_discount DOUBLE,
-- 	 three_month_consume_times BIGINT,
-- 	 three_month_avg_account DOUBLE,
-- 	 three_m_avg_discount DOUBLE,
-- 	 six_month_consume_times BIGINT,
-- 	 six_month_avg_account DOUBLE,
-- 	 six_m_avg_discount DOUBLE,
-- 	 one_year_consume_times BIGINT,
-- 	 one_year_avg_account DOUBLE,
-- 	 one_year_avg_discount DOUBLE,
-- 	 two_year_consume_times BIGINT,
-- 	 two_y_avg_account DOUBLE,
-- 	 two_y_avg_discount DOUBLE,
-- 	 three_year_consume_times BIGINT,
-- 	 three_year_avg_account DOUBLE,
-- 	 three_year_avg_discount DOUBLE)
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='用户特征新增2') 
-- LIFECYCLE 700;