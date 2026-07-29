--odps sql 
--********************************************************************--
--创建时间:2025-04-30 10:46:57
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
FROM udi.src_aidish_pro_bom_stock_consume_df
                       WHERE ds = '${bizdate}'
                         AND status = 'Y'
                         AND dr = 'N';

--src_chain_scm_wf_dish_report_df_remainder 08 16每天两次更新
--每天计算前一天 08 16 的新品

SELECT * from
alg_prd.ads_alg_dish_preference_label_di
WHERE ds = MAX_PT('alg_prd.ads_alg_dish_preference_label_di')


-- DROP TABLE alg_prd.ads_alg_dish_preference_label
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_alg_dish_preference_label_di(
-- 	dish_code STRING COMMENT '菜品code',
-- 	dish_name STRING COMMENT '菜品名称',
-- 	material_list STRING COMMENT '物料list',
-- 	label_name STRING COMMENT '标签名称',
--     label_value STRING COMMENT '标签内容'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='菜品分人群推荐表');