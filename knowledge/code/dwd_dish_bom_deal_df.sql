--odps sql 
--********************************************************************--
--创建时间:2023-09-28 14:06:08
--创建者:刘杰 
--所属主题：
--功能说明：处理菜品对物料用量的关系
--加工逻辑：
--影响说明
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;
 
--只统计菜品
WITH dish_list AS
    (SELECT * FROM 
        (SELECT a.store_code,a.pos_store_id,a.store_name,a.dish_code,a.dish_unicode,a.dish_name,a.mdm_dish_id 
            ,ROW_NUMBER() OVER (PARTITION BY store_code,dish_code,dish_unicode ORDER BY ts DESC) rn 
    FROM cmdm.dim_itm_dish a WHERE ds = '${bizdate}' AND dish_type = '1' AND is_sale = 'Y' AND is_delete = 'N')
    WHERE rn = 1
    )
--菜品对应的物料
,dish_material AS 
    (SELECT 
        a.store_code,a.material_code,a.dish_unicode,a.materia_relate_id
        ,ROW_NUMBER() OVER(PARTITION BY a.store_code,a.dish_unicode,a.materia_relate_id ORDER BY IF(b.available_stock >0,1,0) DESC,priority DESC , IF(b.available_stock >0,1,0) DESC,NVL(a.last_order_time,'1900-01-01 00:00:00') ASC) rn 
    FROM 
        (SELECT store_code,material_code,dish_unicode,materia_relate_id,priority ,last_order_time,pos_store_id
        FROM alg_prd.dwd_material_relate_priority_df
        WHERE ds = MAX_PT ('alg_prd.dwd_material_relate_priority_df')
        ) a 
    LEFT JOIN 
        (SELECT 
            * 
        FROM 
            alg_prd.dws_stock_goods_inventory_snapshot_day_df
        WHERE 
            ds = '${today}'
        ) b  
    ON  a.pos_store_id = b.shop_id AND a.material_code = b.material_code
    )

,md AS 
(
    SELECT  a.store_code
            ,a.store_name
            ,NVL(b.city_id,1) AS city_id
            ,1 AS cou
    FROM    cmdm.dim_pub_store_basic_lite a
    LEFT JOIN udi.ods_supply_td_shop_df AS b
    ON      a.store_name = b.store_name
    AND     b.ds = MAX_PT('udi.ods_supply_td_shop_df')
    WHERE   a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
    AND     a.store_type = '大陆'
)
,stock_usage AS 
    (
SELECT  store_code
        ,store_old_code
        ,dish_code
        ,material_code
        ,material_name
        ,standard_name
        ,stock_usage
        ,stock_unit_code
        ,stock_unit --物料单位
        ,dish_unicode
        ,standard_relate_id
        ,materia_relate_id
FROM    (
            SELECT  a.store_code
                    ,a.store_old_code
                    ,a.dish_code
                    ,b.material_code
                    ,b.material_name
                    ,b.standard_name
                    ,b.stock_usage
                    ,b.stock_unit_code
                    ,b.stock_unit --物料单位
                    ,b.dish_unicode
                    ,b.standard_relate_id
                    ,materia_relate_id
                    ,ROW_NUMBER() OVER (PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST(b.stock_usage AS INT) DESC ) rn1
            FROM    (
                        SELECT 
                        store_code,store_old_code,bom_relate_id,dish_code
                    FROM alg_prd.dwd_bom_relate_view_df
                    where ds = MAX_PT('alg_prd.dwd_bom_relate_view_df')
                    ) a
            INNER JOIN  (
                            SELECT  bom_relate_id
                                    ,materia_relate_id
                                    ,material_code
                                    ,material_name
                                    ,standard_name
                                    ,standard_relate_id
                                    ,stock_usage
                                    ,stock_unit
                                    ,stock_unit_code
                                    ,dish_unicode
                            FROM    udi.src_aidish_pro_bom_stock_consume_df
                            WHERE   ds = '${bizdate}'
                            AND     status = 'Y'
                            AND     dr = 'N'
                        ) b
            ON      a.bom_relate_id = b.bom_relate_id
        ) 
WHERE   rn1 = 1
    ) 

INSERT OVERWRITE TABLE alg_prd.dwd_dish_bom_deal_df PARTITION (ds = '${bizdate}')
SELECT
    a.store_code,a.pos_store_id,a.store_name,a.dish_code,a.dish_unicode,a.dish_name,a.mdm_dish_id,b.materia_relate_id,b.material_code,b.material_name,b.stock_usage,b.stock_unit,b.stock_unit_code
    ,CAST (c.rn  AS INT)
FROM 
    dish_list a 
LEFT JOIN 
    stock_usage b  
ON (a.store_code = b.store_code OR a.store_code = b.store_old_code) AND a.dish_unicode = b.dish_unicode 
LEFT JOIN
    dish_material c  
ON (b.store_code = c.store_code OR b.store_old_code = c.store_code) AND b.dish_unicode = c.dish_unicode AND b.materia_relate_id = c.materia_relate_id AND b.material_code = c.material_code

;
