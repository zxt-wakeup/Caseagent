--odps sql 
--********************************************************************--
--创建时间:2023-04-19 15:17:58
--创建者:刘杰 
--所属主题：
--功能说明：智能开货安全库存
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT 
    a.material_code,(stock_usage * unit_molecule) / unit_denominator AS proportion,material_base_unit_code
FROM
    (SELECT 
        b.material_code,b.stock_usage,b.stock_unit_code,b.dish_unicode
        ,ROW_NUMBER() OVER(PARTITION BY b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
    FROM 
        (SELECT 
            bom_relate_id,dish_code
            ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
        FROM 
            udi.src_aidish_pro_bom_area_df 
        WHERE
            ds = max_pt('udi.src_aidish_pro_bom_area_df') AND change_status = "1" AND dr ='N' AND nation_code = 'CN'
        ) a 
    INNER JOIN 
        (SELECT 
            bom_relate_id,materia_relate_id,material_code
            ,stock_usage,stock_unit_code,dish_unicode
        FROM 
            udi.src_aidish_pro_bom_stock_consume_df 
        WHERE 
            ds = max_pt('udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
        ) b
    ON  a.bom_relate_id = b.bom_relate_id
    AND a.rn = 1) a 
INNER JOIN
    (SELECT material_code,material_unit_code,unit_molecule,unit_denominator,material_base_unit_code FROM edw_prd.dws_itm_scm_material_unit_conversion_df WHERE ds = max_pt('edw_prd.dws_itm_scm_material_unit_conversion_df')) b 
ON a.material_code = b.material_code
AND a.stock_unit_code = b.material_unit_code
WHERE rn1 = 1
AND a.material_code = '4016843'

;