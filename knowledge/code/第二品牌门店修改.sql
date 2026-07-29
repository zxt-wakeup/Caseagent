SELECT 
        store_code
        ,area_level
        ,sap_store_id 
        ,pro_id          --省份ID
        ,pro_name        --省份
        ,area_city_id    --地级市ID
        ,area_city_name  --地级市
        ,store_city_name --城市
    FROM udi.ods_polaris_store_sapcode_city_df
    WHERE ds='${bizdate}'