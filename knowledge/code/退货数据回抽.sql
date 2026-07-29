    SELECT  customer_code
            ,store_code
            ,store_name
            ,pos_store_id
            ,city_code
            ,city_name
            ,material_code
            ,price
            ,base_unit_price
            ,create_time
            ,ds
            ,unit_no
    FROM    argo_2_dev.dwd_jxc_order_store_material_price_df
    where ds =20260515