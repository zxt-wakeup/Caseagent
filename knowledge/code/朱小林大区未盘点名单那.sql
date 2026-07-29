--odps sql 
--********************************************************************--
--创建时间:2023-05-19 09:49:00
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


----0504至今未盘点数据
SELECT adb_time,store_name,manager_name,manager_fmy_name,manager_region_name
FROM uds.ads_itm_region_inventory_log_di
WHERE ds >= 20230503
  AND inventory_material_list is null 
  AND manager_region_name = '朱小林'
;