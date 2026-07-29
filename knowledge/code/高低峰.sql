--odps sql 
--********************************************************************--
--创建时间:2025-03-17 16:03:48
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with sell1_new AS --节假日修正高低峰
(SELECT 
    shop_id,material_code,avg_hight_dailysales,avg_low_dailysales,avg_dailysales_7
FROM 
    alg_prd.ads_algo_material_avg_dailysales_fix_df 
WHERE 
    ds = MAX_PT ('alg_prd.ads_algo_material_avg_dailysales_fix_df')
),
material_dim as (
    SELECT 
    a.material_code,a.category_name,b.material_name 
    FROM (SELECT *  from udi.ods_chain_scm_material_category_rel_df 
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_category_rel_df') 
    ) a
    LEFT JOIN (
        SELECT * from uds.ads_supply_scm_material_unit_conversion_view_df
        WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
    )b on a.material_code = b.material_code
    GROUP BY a.material_code,a.category_name,b.material_name 
)

SELECT * FROM sell1_new a
JOIN material_dim b
ON a.material_code = b.material_code
WHERE 
    b.category_name like '%酒%' and
  a.avg_hight_dailysales>a.avg_dailysales_7 * 5
;

SELECT *
FROM 
alg_prd.ads_algo_material_avg_dailysales_fix_df 
WHERE 
    ds = MAX_PT ('alg_prd.ads_algo_material_avg_dailysales_fix_df')
    AND material_code='4031502' AND shop_name='北京八十九店'