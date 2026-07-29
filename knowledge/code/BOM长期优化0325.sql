SELECT *
FROM alg_prd.src_pos_pro_bom_material_pro_bom_stock_consume_df
WHERE ds = MAX_PT('alg_prd.src_pos_pro_bom_material_pro_bom_stock_consume_df')


SELECT  wl.bom_relate_id
        ,wl.material_name
        ,wl.taste_relate_id
        ,wl.bom_material_type
        ,wl.deduct_id
        ,wl.relate_id
        ,b.bom_relate_id_b
        ,b.materia_relate_id
        ,b.material_code
        ,b.material_name_b
        ,b.standard_name
        ,b.standard_relate_id
        ,b.stock_usage
        ,b.stock_unit
        ,b.stock_unit_code
        ,b.dish_unicode
        ,b.priority
FROM    (
            SELECT  bom_relate_id
                    ,material_name
                    ,taste_relate_id
                    ,bom_material_type
                    ,deduct_id
                    ,relate_id
            FROM    pro_bom_material
            WHERE   dr = 'N'
            AND     bom_material_type IN ('1','2')
        ) wl
INNER JOIN  (
                SELECT  bom_relate_id AS bom_relate_id_b
                        ,materia_relate_id
                        ,material_code
                        ,material_name AS material_name_b
                        ,standard_name
                        ,standard_relate_id
                        ,stock_usage
                        ,stock_unit
                        ,stock_unit_code
                        ,dish_unicode
                        ,priority
                FROM    pro_bom_stock_consume
                WHERE   status = 'Y'
                AND     dr = 'N'
            ) b
ON      wl.relate_id = b.materia_relate_id
;


SELECT COUNT(1)
FROM (
    SELECT 
            a.bom_relate_id,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.material_name,a.relate_id 
            ,DENSE_RANK() OVER(PARTITION BY b.dish_unicode,b.materia_relate_id ORDER BY CAST (b.priority AS INT) DESC) rn
        ,b.bom_relate_id AS bom_relate_id_b
        ,b.materia_relate_id
        ,b.material_code
        ,b.material_name as material_name_b
        ,b.standard_name
        ,b.standard_relate_id
        ,b.stock_usage
        ,b.stock_unit
        ,b.stock_unit_code
        ,b.dish_unicode
        ,b.priority
        FROM udi.src_ipms_pro_bom_material_df AS a
        INNER JOIN 
            udi.src_aidish_pro_bom_stock_consume_df b  
        ON  a.relate_id = b.materia_relate_id
        and b.ds = MAX_PT ('udi.src_aidish_pro_bom_stock_consume_df') AND b.status = 'Y' AND b.dr ='N'        
        WHERE a.dr = 'N' 
        AND a.ds = MAX_PT ('udi.src_ipms_pro_bom_material_df') 
        AND a.bom_material_type IN ('1','2')
) relate
WHERE rn = 1


SELECT COUNT(1)
FROM (
    SELECT a.bom_relate_id,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.material_name,a.relate_id 
            ,DENSE_RANK() OVER(PARTITION BY a.dish_unicode,a.materia_relate_id ORDER BY CAST (a.priority AS INT) DESC) rn
        ,a.bom_relate_id_b
        ,a.materia_relate_id
        ,a.material_code
        ,a. material_name_b
        ,a.standard_name
        ,a.standard_relate_id
        ,a.stock_usage
        ,a.stock_unit
        ,a.stock_unit_code
        ,a.dish_unicode
        ,a.priority
FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df as a
WHERE ds = MAX_PT ('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
)
WHERE rn = 1
