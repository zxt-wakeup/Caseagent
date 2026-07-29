--@exclude_input=udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
--odps sql 
--********************************************************************--
--创建时间:2023-02-08 16:16:31
--创建者:刘杰 
--所属主题：
--功能说明：菜品对应物料近7天和近14天日均销量
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH material AS 
    (SELECT 
        dish_code,material_code,material_name,standard_name,stock_usage
        ,stock_unit_code,stock_unit,dish_unicode,standard_relate_id
    FROM 
        (SELECT 
            a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
            ,b.stock_unit_code,b.stock_unit,b.dish_unicode,b.standard_relate_id
            ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
        FROM 
            (SELECT 
                bom_relate_id,dish_code
                ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
            FROM 
                udi.src_aidish_pro_bom_area_df 
            WHERE
                ds = '${bizdate}' AND change_status = "1" AND dr ='N' 
                --AND a.nation_code = 'CN'
                AND channel_code = 'POS'
            ) a 
        INNER JOIN 
            (SELECT 
                bom_relate_id_b AS bom_relate_id,materia_relate_id,material_code,material_name_b AS material_name,standard_name,standard_relate_id
                ,stock_usage,stock_unit,stock_unit_code,dish_unicode
            FROM 
                udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
            WHERE 
                ds = Max_pt('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
            ) b
        ON  a.bom_relate_id = b.bom_relate_id
        AND a.rn = 1
        )
    WHERE rn1 = 1
    )
    select * from material
    where material_code = '3005374';
,dish_sale AS 
    (SELECT store_code,dish_unicode,sale_quantity,ds
    FROM alg_prd.ods_forecast_dish_basedata_di 
    WHERE ds >= '${biz-14}' AND sale_quantity > 0
    AND dish_unicode in ('1008399','1008497','1010848','1018650')
    )
INSERT OVERWRITE TABLE alg_prd.dws_material_sale_df PARTITION (ds = '${bizdate}')
SELECT 
    material_code,store_code,stock_unit_code
    ,ROUND(SUM(IF(ds >= '${biz-7}',sale_quantity,0)) / 7,2) AS avg_sale_7
    ,ROUND(SUM(sale_quantity) / 14,2) AS avg_sale_14
FROM 
    (SELECT 
        b.material_code,a.store_code,b.stock_unit_code,a.ds
        ,SUM(a.sale_quantity * b.stock_usage) AS sale_quantity
    FROM 
        dish_sale a 
    INNER JOIN 
        material b 
    ON  a.dish_unicode = b.dish_unicode
    GROUP BY 
        b.material_code,a.store_code,b.stock_unit_code,a.ds 
    ) a 
GROUP BY 
    material_code,store_code,stock_unit_code

;
