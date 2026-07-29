--odps sql 
--********************************************************************--
--创建时间:2023-06-12 17:21:45
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;





alter table udi_dev.src_chain_scm_inventory_df_sap  add columns (available_stock STRING comment '剩余可用库存');
alter table udi.src_chain_scm_inventory_df_sap  add columns (available_stock STRING comment '剩余可用库存');

alter table udi_dev.ods_chain_scm_inventory_df_sap  add columns (available_stock STRING comment '剩余可用库存');
alter table udi.ods_chain_scm_inventory_df_sap  add columns (available_stock STRING comment '剩余可用库存');


