SELECT  
        a.shopname
        ,a.material_name
        ,a.material_code
        ,a.recommendnum AS 旧推荐值
        ,b.recommendnum AS 新推荐值
        ,c.recommend AS 运营修改值
        ,d.real_order * a.unitdenominator / a.unitmolecule AS 门店实际下单
        ,GET_JSON_OBJECT(a.calc_log,"$.parent_category_name")
        ,GET_JSON_OBJECT(b.calc_log,'$.hood.hood_sign') AS hood_sign
FROM    (
            SELECT  *
            FROM    alg_prd.ads_material_recommend_num_di
            WHERE   ds = '20240701'
            AND version = '20240701132839'
            -- AND shopname = '南昌五店'
            -- AND material_code = '3004565'
        ) a
LEFT JOIN   (
                SELECT  *
                FROM    alg_prd_dev.ads_material_recommend_num_di
                WHERE   ds = 'result'
            --     AND shopname = '南昌五店'
            -- AND material_code = '3004565'
            ) b
ON      a.shopid = b.shopid
AND     a.material_code = b.material_code
LEFT JOIN   (
                SELECT  *
                FROM    alg_prd.ads_seal_stock_all_index_di
                WHERE   ds = '20240626'
            ) d
ON      a.shopid = d.shop_id
AND     a.material_code = d.material_code
LEFT JOIN 
        (SELECT * FROM alg_prd.dwd_scm_sales_order_task_forecast_hf WHERE ds = '2024070117') c  
ON  a.shopid = c.shop_id AND a.material_code = c.material_code
WHERE  
    ABS(a.recommendnum - NVL(b.recommendnum,0)) >0
