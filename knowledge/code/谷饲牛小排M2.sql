--odps sql 
--********************************************************************--
--创建时间:2025-04-09 10:01:12
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--68E8D2BB6AABFFEB000000001163B000
select *
from
alg_prd.ads_alg_materia_relate_di
where ds=MAX_PT ('alg_prd.ads_alg_materia_relate_di')
and material_code='4051839' and shopid='43EDBBF047B50A00000163E06628F01B';
--4051839
--4047140
select *
from
alg_prd.ads_alg_materia_relate_di
where ds=MAX_PT ('alg_prd.ads_alg_materia_relate_di')
and materia_relate_id='68E8D2BB6AABFFEB000000001163B000' and shopid='43EDBBF047B50A00000163E06628F01B'
;

SELECT *
FROM udi.src_chain_scm_material_change_record_di a
WHERE ds=20250308
and material_code='4051839' and shop_id='43EDBBF047B50A00000163E06628F01B';


SELECT *
FROM udi.ods_chain_scm_material_change_record_df a
WHERE ds=MAX_PT('udi.ods_chain_scm_material_change_record_df')
and material_code in ('4051839','4047140') and shop_id='43EDBBF047B50A00000163E06628F01B'
 AND a.change_time >= TO_DATE('${today-60}', 'yyyymmdd')