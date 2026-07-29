--odps sql 
--********************************************************************--
--创建时间:2023-05-24 13:14:18
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

de_feishu_inventory_big_gap_df
de_feishu_inventory_detail_bypic_df
de_feishu_boss_inventory_detail_bypic_df
de_feishu_region_fail_check_store_df
de_feishu_boss_region_fail_check_store_df
de_feishu_region_check_inventory_df
