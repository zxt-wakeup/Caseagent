--odps sql 
--********************************************************************--
--创建时间:2026-03-06 13:53:22
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



SELECT is_order_day,recommendnum_1,recommendnum,recommendnum_hc
FROM argo_2.ads_algo_material_recommend_check_df
where ds = 2026030411
    AND store_name='佛山四店' and material_code=4059204;


SELECT fc_list,ord_way,real_inventory,material_unit_x,day_diff,order_freq
FROM argo_2.dwd_strategy_inputdata_merge_hf
WHERE ds=2026030411 and shop_name='佛山四店' and material_code=4059204 ; 