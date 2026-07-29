--odps sql 
--********************************************************************--
--创建时间:2022-09-05 10:59:29
--创建者:刘杰 
--所属主题：
--功能说明：根据预测的菜品销量换算物料
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH forecast AS 
    (SELECT
        store_code,dish_unicode,forecast_date AS pred_date,IF(forecast_qty >0,forecast_qty,0) AS pred_qty,version,ds
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds = '${bizdate}' 
    )
,store AS 
    (SELECT 
            a.pos_shop_code
        FROM 
            (SELECT dept_id,pos_shop_code
            FROM udi.ods_ikms_ikms_shop_df 
            WHERE ds = '${bizdate}' AND del_flag = 0 AND enable_bi = 'Y'
            ) a 
        INNER JOIN 
            (SELECT 
                a.dept_id
            FROM 
                udi.ods_ikms_ikms_device_df a 
            LEFT JOIN 
                udi.ods_ikms_ikms_station_df b 
            ON  a.station_code = b.station_code 
            WHERE   
                a.enable = 'Y'
            AND a.del_flag = '0'
            AND b.station_type = '1'
            AND a.device_category = '1'
            AND b.del_flag = '0'
            AND b.`enable` = 'Y'
            AND a.ds = '${bizdate}'
            AND b.ds = '${bizdate}'
            GROUP BY a.dept_id
            ) b 
        ON  a.dept_id = b.dept_id
        )
,dish AS
    (SELECT 
        a.pos_shop_code,pos_shop_name,code,switch_num,material_code
    FROM 
        (SELECT 
            pos_shop_code,pos_shop_name,code,switch_num,dish_code
        FROM 
            udi.ods_ikms_dish_standard_df 
        WHERE 
            ds = '${bizdate}'
        AND serving_divide_type IN ('1','2')
        AND enable = 'Y'
        AND switch_num IS NOT NULL
        ) a
    INNER JOIN 
        (SELECT dish_code,material_code
        FROM udi.ods_ikms_dish_material_rel_df 
        WHERE ds  = '${bizdate}' AND del_flag = '0'
        GROUP BY dish_code,material_code
        ) b
    ON  a.dish_code = b.dish_code
    INNER JOIN 
        store c 
    ON  a.pos_shop_code = c.pos_shop_code
    )
,wine AS
    (SELECT 
        itm.store_code 
        ,t_bom_detail.dish_short_code
        ,t_bom_detail.material_code
        ,t_unit.unit_molecule / t_unit.unit_denominator AS switch_num
FROM    (
            SELECT  dish_short_code,material_code,material_name,dish_bom_id,del_flag,stock_unit_code
            FROM    udi.ods_aidish_tb_dish_bom_detail_di
            WHERE   ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
        ) t_bom_detail
LEFT JOIN (
                    SELECT  id
                            ,del_flag
                            ,status
                    FROM    udi.ods_aidish_tb_dish_bom_di
                    WHERE   ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
                ) t_bom
ON      t_bom.id = t_bom_detail.dish_bom_id
INNER JOIN 
        (SELECT material_code,material_unit_code,unit_denominator,unit_molecule
        FROM udi.ods_supply_scm_material_unit_conversion_view_df
        WHERE   ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd') 
        ) t_unit        
ON t_bom_detail.material_code = t_unit.material_code
AND t_bom_detail.stock_unit_code = t_unit.material_unit_code 
INNER JOIN 
    (SELECT
        store_code,dish_unicode
    FROM cmdm.dim_itm_dish
    WHERE is_delete = 'N' 
      AND is_sale = 'Y'
      AND dish_type IN ('1','2')
      AND ds = '${bizdate}'
      AND dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒')
      AND store_code IN (SELECT pos_shop_code FROM store)
      ) itm
ON  t_bom_detail.dish_short_code = itm.dish_unicode
WHERE   t_bom.del_flag = '0'
AND     t_bom_detail.del_flag = '0'
AND     t_bom.status = '1'
GROUP BY t_bom_detail.dish_short_code
         ,t_bom_detail.material_code
         ,t_unit.unit_denominator
         ,t_unit.unit_molecule
         ,itm.store_code
         
)
--INSERT OVERWRITE TABLE alg_prd.ads_forecast_material_di PARTITION (ds = '${bizdate}')
SELECT 
    UUID() AS data_id,a.ds AS adb_time
    ,a.store_code,b.material_code,a.pred_date 
    ,CAST(SUM(a.pred_qty * b.switch_num) AS BIGINT ) AS pred_num,a.version
    ,GETDATE()
FROM 
    forecast a 
INNER JOIN
    (
    --SELECT pos_shop_code,code,material_code,switch_num FROM dish
    --UNION ALL 
    SELECT store_code AS pos_shop_code,dish_short_code AS code,material_code,switch_num FROM wine
    ) b 
ON  a.dish_unicode = b.code
AND a.store_code = b.pos_shop_code
--WHERE a.store_code = '112035'
GROUP BY 
   a.store_code,a.pred_date ,b.material_code,a.version,a.ds
;
