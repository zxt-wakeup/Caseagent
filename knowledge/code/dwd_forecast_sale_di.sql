
WITH inventory AS 
    (SELECT 
        shop_name,material_code,material_name,material_unit,inventory_num_last,inventory_num_today,sale_quantity
        ,sale_quantity+award_staff+allocate_num_total+waste_num_total+refund_num_total+staff_meal+wm_zt_bussincome
        +store_sale_bussincome+customer_safeguard AS all_quantity,material_price
        ,open_num_today
        ,TO_CHAR(DATEADD(TO_DATE(adb_time,'yyyymmdd'),-1,'dd'),'yyyymmdd') AS adb_time
    FROM 
        uds.ads_trd_material_inventory_detail_di_v2
    WHERE 
        ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
    )
,dish AS 
    (SELECT 
        b.ds,a.dish_code,a.material_code,b.store_code,dish_name,dish_type_parent_name,dish_type_children_name,dish_price
    FROM 
        (SELECT  
            dish_code,material_code
        FROM    
            udi.ods_aidish_tb_dish_bom_detail_di
        WHERE   
            ds = '${bizdate}'
        GROUP BY 
            dish_code,material_code
        ) a 
    INNER JOIN 
        (SELECT
            ds,store_code,dish_code,dish_type_parent_name,dish_type_children_name,dish_name,min(dish_price) AS dish_price
        FROM cmdm.dim_itm_dish
        WHERE  
            is_delete = 'N' 
        AND ds = '${bizdate}'
        AND dish_type_parent_name = '酒水'
        GROUP BY 
            ds,store_code,dish_code,dish_type_parent_name,dish_type_children_name,dish_name
        ) b 
    ON  a.dish_code = b.dish_code
    )
,store AS 
    (SELECT 
        store_code
    FROM 
        (SELECT 
            store_code,ds,SUM(real_qty) AS real_qty
        FROM 
            alg_prd.ods_forecast_sale_table_basedata_di
        WHERE 
            ds >= '20221001' AND ds <= '20221031'
        GROUP BY 
            store_code,ds
        ) a
    GROUP BY 
        store_code
    HAVING COUNT(1) = 31 AND MIN(real_qty) >= 100   
    )
,psd AS 
    (SELECT 
        a.store_code,a.dish_code
        ,IF(WEEKDAY(TO_DATE('${bizdate}','yyyymmdd')) IN (0,1,2,3),a.forecast_sale,b.forecast_sale)
        ||','||IF(WEEKDAY(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-1,'dd')) IN (0,1,2,3),a.forecast_sale,b.forecast_sale)
        ||','||IF(WEEKDAY(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-2,'dd')) IN (0,1,2,3),a.forecast_sale,b.forecast_sale)
        AS forecast_sale
        ,IF(WEEKDAY(TO_DATE('${bizdate}','yyyymmdd')) IN (0,1,2,3),a.sd,b.sd)
        ||','||IF(WEEKDAY(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-1,'dd')) IN (0,1,2,3),a.sd,b.sd)
        ||','||IF(WEEKDAY(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-2,'dd')) IN (0,1,2,3),a.sd,b.sd)
        AS sd
    FROM 
        (SELECT 
            store_code,dish_code,forecast_sale,sd,day_type,ds  
        FROM alg_prd.dwd_dish_sale_psd_di
        WHERE ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-2,'dd'),'yyyymmdd')
        AND day_type = '工作日'
        ) a
    INNER JOIN 
        (SELECT 
            store_code,dish_code,forecast_sale,sd,day_type,ds  
        FROM alg_prd.dwd_dish_sale_psd_di
        WHERE ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-2,'dd'),'yyyymmdd')
        AND day_type = '周末'
        ) b
    ON a.store_code = b.store_code AND a.dish_code = b.dish_code
    )
-- ,cycle AS 
--     (SELECT 
--         sap_code,min(arrival_period) AS arrival_period
--     FROM 
--     (SELECT 
--         product_id,min(arrival_period) AS arrival_period
--     FROM 
--         udi_dev.src_shuhai_t_customer_product_period_rel_df
--     WHERE ds = '20221102'
--     GROUP BY product_id
--     ) a 
--     LEFT JOIN 
--     (SELECT sap_code,source_code FROM udi_dev.gyl_t_product_sku_3
--     WHERE ds = '20221103'
--     GROUP BY 
--     sap_code,source_code
--     ) b
--     ON a.product_id = b.source_code  
--     GROUP BY sap_code
--     )
,store1 AS 
    (SELECT store_code,store_name FROM cmdm.dim_pub_store_basic WHERE ds = '${bizdate}')
--字段 店 菜品类型 菜品 日期 开货周期 保质期 物料编码 物料规格 期初库存 期末库存 销售数量 总出库数
--预测销量 psd 预测销量标准差 成本 单价
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_sale_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code,b.dish_type_parent_name,b.dish_type_children_name,b.dish_name
    ,e.adb_time,'1','',e.material_code,e.material_unit,e.inventory_num_last
    ,e.inventory_num_today,e.sale_quantity,e.all_quantity,'',c.forecast_sale,c.sd
    ,e.material_price,b.dish_price,e.open_num_today
FROM 
    store a
INNER JOIN 
    dish b 
ON a.store_code = b.store_code
INNER JOIN 
    store1 d 
ON a.store_code = d.store_code
INNER JOIN 
    inventory e 
ON e.shop_name = d.store_name AND b.material_code = e.material_code
-- INNER JOIN 
--     cycle f  
-- ON  e.material_code = f.sap_code
INNER JOIN 
    psd c 
ON b.store_code = c.store_code AND b.dish_code = c.dish_code
-- AND b.ds = TO_CHAR(DATEADD(TO_DATE(c.ds,'yyyymmdd'),-2,'dd'),'yyyymmdd')
 ;

