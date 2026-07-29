--odps sql 
--********************************************************************--
--创建时间:2025-10-20 10:33:48
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT label_id,count(1) cnt
FROM alg_prd.dwd_alg_dish_recommend_event_show_di
WHERE ds >= '20250615'
    and nvl(bill_no,'')!='' and nvl(pos_store_id,'')!='' and nvl(dish_code,'')!='' and nvl(mbr_id,'')!=''
GROUP BY label_id