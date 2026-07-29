with kh1 AS (
    SELECT store_code
          ,material_code
          ,avg_sale --近7日均销
          ,inventory --海豹库存 customer_code
          ,customer_code
          ,order_date_real_order --订货日实际下单数
    FROM alg_prd.ads_seal_stock_all_index_di
    WHERE ds = MAX_PT('alg_prd.ads_seal_stock_all_index_di') 
    AND data_id IN (SELECT MAX(data_id) AS data_id
                FROM alg_prd.ads_seal_stock_all_index_di
                WHERE ds = MAX_PT('alg_prd.ads_seal_stock_all_index_di') 
                GROUP BY store_code
                        ,material_code
                )
)
,real_order AS (
    SELECT 
        kh1.store_code
       ,b.material_code
       ,b.unit_no   
       ,MAX(unit_name) AS unit_name
       ,MAX(order_data) AS order_data
    FROM 
        (SELECT  
            order_code,customer_code,create_time AS order_data
        FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '${bizdate}' AND hh = '23'
        AND order_status IN ('finish','process')
        AND TO_CHAR(create_time,'yyyymmdd') >= '${bizdate_30}'
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code AS material_code,unit_no,unit_name      
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${bizdate}' AND hh = '23'
        AND item_status IN ('ready','delivery','init','receipt')
        AND nvl(real_ship_num,order_num) > 0
        ) b 
    ON a.order_code = b.order_code
    JOIN kh1
      ON kh1.customer_code = a.customer_code
     AND kh1.material_code = b.material_code
    GROUP BY 
        kh1.store_code
       ,b.material_code
       ,b.unit_no
)
,real_order_cnt AS (
    SELECT store_code
    ,material_code
    ,'{'|| WM_CONCAT(',','"'||rn ||'":"'||unit_no||'"') ||'}' AS unit_no
    ,'{'|| WM_CONCAT(',','"'||rn ||'":"'||unit_name||'"') ||'}' AS unit_name
    FROM (
        SELECT store_code
        ,material_code
        ,unit_no   
        ,unit_name
        ,row_number() OVER (PARTITION BY store_code,material_code ORDER BY order_data DESC) AS rn
        FROM real_order
        )
--WHERE store_code = '100764'
--  AND material_code = '4025221'
GROUP BY store_code
    ,material_code
)
INSERT OVERWRITE TABLE alg_prd.dwd_alg_material_strategy_unit_df PARTITION (ds = '${today}')
select * from real_order_cnt;

---

---- 
-- CREATE TABLE IF NOT EXISTS alg_prd.dwd_alg_material_strategy_unit_df(
--          store_code STRING COMMENT '中台门店编码',
--          material_code STRING COMMENT '物料名称',
--         unit_no STRING COMMENT '使用过的单位',
--          unit_name STRING COMMENT '使用过的单位名称')
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='最近下单单位');