--odps sql 
--********************************************************************--
--创建时间:2023-06-07 13:51:28
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--会员

dwd_mbr_individual_needs_di --会员个性需求20230619

alg_prd.ads_mbr_individual_needs_di 
alg_prd.dwd_mbr_individual_needs_di --会员个性需求
de_qbi_ads_mbr_individual_needs_di

--排号
alg_prd.ads_trd_order_food_not_arriving_di --订餐未到店

ads_trd_row_num_not_arrive_di --排号未到店

uds 会员到店维护

--黑产
alg_prd.dws_anticheat_staff_score_di员工积分推送系列

dwd_anticheat_report_block_di --举报封号 20230710发布

ads_anticheat_monitor_result_di --更新 策略监控 于 20230703合并举报监控分区hh=25

ads_padreport_di（alg_prd.ads_report_feature_di）
de_qbi_ads_report_feature_di --举报会员特征20230629

alg_prd.ads_white_features_hi --白名单会员特征20230612

ads_anticheat_white_list_hi_V2 --白名单更新20230601

ads_In_report_feishusheet_di --内部举报数据

--进销存

ads_chain_scm_collect_di --海报系统操作领用明细20230711
de_qbi_ads_chain_scm_collect_di