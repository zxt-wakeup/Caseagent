--odps sql 
--********************************************************************--
--创建时间:2025-04-09 11:08:00
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT *
FROM udi.src_chain_scm_material_change_record_di
WHERE ds = '${bizdate}' 



SELECT *
FROM udi.ods_chain_pro_dish_loss_record_df
WHERE ds=20250407
    AND loss_rate > 0
    AND dr = 'N' and material_code in ('4051839','4047140')
;

SELECT *
FROM udi.ods_chain_pro_dish_loss_record_df
WHERE ds=20250407
    AND loss_rate > 0
    AND dr = 'N' and material_code in ('4051839','4047140')


SELECT *
FROM udi.ods_chain_pro_dish_loss_record_df
WHERE ds=20250407
    AND loss_rate > 0
    AND dr = 'N' and material_code in 
(SELECT
    material_code
FROM alg_prd.src_jxc_scm_material_group_relation_df
WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
AND dr = 'N' and  material_group_id='40116')
;

SELECT * FROM 
 (SELECT dish_code,material_code,MAX(loss_rate) loss_rate,ROUND(1 - MAX(loss_rate)/100,2) AS use_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY material_code,dish_code)t WHERE dish_code IS NULL OR dish_code = ''