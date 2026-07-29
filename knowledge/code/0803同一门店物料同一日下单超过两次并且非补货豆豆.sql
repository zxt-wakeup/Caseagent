SELECT  REPLACE(SUBSTR(create_time,1,10),'-','') ,REPLACE(SUBSTR(delivery_date,1,10),'-','') 
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        AND creator = '长沙十五店'
        AND REPLACE(SUBSTR(create_time,1,10),'-','') <> REPLACE(SUBSTR(delivery_date,1,10),'-','') 



---查看过去一个月物料开货情况
WITH tb AS 
(SELECT 
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,store_name
        ,b.sap_product_code -- 物料编码
        ,a.delivery_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
        ,create_time
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
            ,REPLACE(SUBSTR(create_time,1,10),'-','') AS create_time
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        --排除创建日期和交货日期为同一天的情况
        AND REPLACE(SUBSTR(create_time,1,10),'-','') <> REPLACE(SUBSTR(delivery_date,1,10),'-','')
        AND REPLACE(SUBSTR(create_time,1,10),'-','') >= 20230701
        -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
        -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
        ) a 
    INNER JOIN (
        SELECT  
            order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) c 
    ON a.customer_code = c.code
    JOIN (SELECT sap_store_id,store_name
            FROM cmdm.dim_pub_store_basic_lite
            WHERE ds = 20230802
            AND store_type = '大陆') AS st 
      ON c.sap_code = st.sap_store_id
    )
SELECT create_time AS "下单日期"
      ,store_name AS "门店名称"
      ,sap_product_code AS "物料编码"
      ,MAX(mt.material_name) AS "物料名称"
      ,COUNT(1) AS "下单次数"
      --,CONCAT(real_ship_num,'|') AS "订货数量"
FROM tb  
LEFT JOIN (SELECT material_code,MAX(material_name) AS material_name
           FROM uds.ads_supply_scm_material_unit_conversion_view_df
          WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
           GROUP BY material_code
           ) AS mt
      ON tb.sap_product_code = mt.material_code
WHERE store_name NOT IN ('西安十一店','西安二十六店','西安二店','西安十五店','西安二十九店','西安三十三店'
                                ,'西安三十八店','西安四十二店','西安四十七店','西安五十八店','西安六店','西安九店'
                                ,'西安十店','西安十三店','西安十七店','西安十九店','西安二十店','西安二十二店'
                                ,'西安二十三店','西安二十七店','西安三十四店','西安三十六店','西安三十七店','西安四十六店'
                                ,'西安四十八店','西安五十三店','西安五十五店','西安六十店','西安六十四店','宝鸡一店'
                                -----0717新增10家门店
                                '北京三店','北京十一店','北京十七店','北京十九店','北京三十五店','北京四十三店','北京五十店',
                                '北京五十一店','北京五十五店','北京九十三店'                                                
                                                )
  AND mt.material_name IS NOT NULL --剔除查询不到的物料
GROUP BY store_name,sap_product_code,create_time HAVING COUNT(1) > 2
;