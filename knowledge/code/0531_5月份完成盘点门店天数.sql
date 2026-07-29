SELECT store_name
                ,SUM(CASE WHEN inventory_material_list IS NULL THEN 0 ELSE 1 END) AS "完成盘点天数"
            FROM uds.ads_itm_region_inventory_log_di
            WHERE ds >= 20230504
            GROUP BY store_name
;

SELECT shop_name
            ,SUBSTR(adb_time,1,6) AS adb_time
            ,COUNT(1) AS total_days
    FROM(
        SELECT shop_name -- pos门店id
                ,REPLACE(SUBSTR(inventory_date,1,10),'-','') AS adb_time
                ,WM_CONCAT('#',material_code) AS inventory_material_list -- 当日盘点物料集合
        FROM udi.ods_chain_scm_inventory_count_details_df
        WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
            AND SUBSTR(REPLACE(SUBSTR(inventory_date,1,10),'-',''),1,8) >= '20230504'
        GROUP BY shop_name
                ,REPLACE(SUBSTR(inventory_date,1,10),'-','')
        HAVING inventory_material_list IS NOT NULL
    )temp 
    GROUP BY shop_name
            ,SUBSTR(adb_time,1,6)
            ;