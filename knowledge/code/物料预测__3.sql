--odps sql 
--********************************************************************--
--创建时间:2025-03-03 15:34:34
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select * from alg_prd.ads_forecast_data_fusion_std_fix_di
where ds = '${bizdate}'
limit 100;


SELECT COUNT(1) FROM alg_prd.src_feishu_dwd_dish_new_df WHERE ds = '${bizdate}';