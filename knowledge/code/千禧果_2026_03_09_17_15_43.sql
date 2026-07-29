--odps sql 
--********************************************************************--
--创建时间:2026-03-09 17:15:47
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT material_base_unit_name,recommendunit
FROM argo_2.ads_algo_material_recommend_check_df
where ds = 2026030911
    AND store_name='深圳二十六店' and material_code=4031654;

select recommendunit,recommendunitcode
from argo_2.ads_material_recommend_num_di
where ds = 'result' AND shopname='深圳二十六店' and material_code=4031654;

SELECT unit_no
FROM argo_2.dwd_strategy_inputdata_merge_hf
where ds = 2026030911
    AND shop_name='深圳二十六店' and material_code=4031654;


select        
        unit_no,unit_name
 from argo_2.dwd_algo_material_strategy_optimize_df
 WHERE ds = MAX_PT('argo_2.dwd_algo_material_strategy_optimize_df') AND store_name='深圳二十六店' and material_code=4031654;

SELECT 
    material_unit_code,material_unit_name,material_code,unit_denominator ,
    unit_molecule,material_base_unit_code,material_base_unit_name
FROM argo_2.dwd_jxc_scm_material_unit_base_df
WHERE ds = '${bizdate}' and material_unit_code='Z18' and material_code=4031654;