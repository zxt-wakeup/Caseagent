SELECT
            pos_store_id,
            shop_name,
            material_code,
            material_name,
            last_modify_time,
            dish_list,
            bom_name,
            material_list,
            is_type,
            unit_code,
            unit_name,
            sku_code
            FROM alg_prd.ads_shop_material_takedown_di
            WHERE ds > 2024041616
              AND shop_name NOT IN ('鄂尔多斯一店','赤峰一店','呼和浩特一店',
                                    '哈尔滨三店','哈尔滨一店','长春六店',
                                    '长春一店','哈尔滨四店','吉林二店')
;