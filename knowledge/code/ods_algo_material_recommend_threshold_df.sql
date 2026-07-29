--odps sql 
--********************************************************************--
--创建时间:2023-06-27 11:30:44
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ods_algo_material_recommend_threshold_df PARTITION (ds = ${today})
SELECT 
    if(a.store_name is not null,a.store_name,c.store_name) as store_name,
    category_name,
    if(a.material_code is not null,a.material_code,c.material_code) as material_code,
    if(a.material_name is not null,a.material_name,c.material_name) as material_name,
    (NVL(min_target_inventory,0) *unit_molecule) / unit_denominator as min_target_inventory,
    (NVL(max_target_inventory,0) *unit_molecule) / unit_denominator as max_target_inventory,
    if(b.unit_name is not null, b.unit_name, c.order_num_unit) as material_base_unit_name,
    if(b.material_base_unit_code is not null, b.material_base_unit_code, c.order_num_unit_code) as material_base_unit_code,
    if(rule_sign is not null, rule_sign, 1) as rule_target_inventory_sign
FROM 
    (SELECT 
        store_name,
        category_name,
        material_code,
        material_name,
        min_target_inventory,
        max_target_inventory,
        recommendunit,
        recommendunitcode
        , 0 as rule_sign 
    FROM alg_prd.src_algo_material_recommend_threshold_df
    WHERE ds = MAX_PT ("alg_prd.src_algo_material_recommend_threshold_df")
    and store_name is not null
    ) a 
LEFT JOIN 
    (SELECT 
        material_unit_code,material_code,unit_denominator ,unit_molecule,material_base_unit_code,unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = MAX_PT ('udi.ods_caiwu_t006a_df')
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    WHERE 
        ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) b  
ON a.material_code = b.material_code
AND a.recommendunitcode = b.material_unit_code
full outer join
(
    SELECT 
    *
    FROM 
    alg_prd.src_algo_material_recommend_threshold_confirm_df
    WHERE ds= MAX_PT ("alg_prd.src_algo_material_recommend_threshold_confirm_df")
    and store_name is not null
) c
on a.store_name=c.store_name
and a.material_code=c.material_code
and a.material_name=c.material_name
;
