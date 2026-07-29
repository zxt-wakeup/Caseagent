CREATE TABLE uat.liuj20240515_01 LIFECYCLE 10 AS 
--在途数据
SELECT  c.store_name -- 客户编码
        ,c.city_name
        ,b.sap_product_code -- 物料编码
        ,b.product_name
        ,a.create_time -- 交货日期
        ,b.real_ship_num -- 实发数量
        ,b.unit_no -- 物料开货单位编码
        ,unit_name
FROM    (
            SELECT  order_code -- 订单编码
                    ,customer_code -- 顾客编码
                    ,delivery_date -- 交货日期
                    ,receiver_time
                    ,last_modifier_time
                    ,customer_name
                    ,order_status
                    ,create_time
            FROM    udi.ods_supc_gyl_t_hi_order_hh_df
            WHERE   ds = '20240515'
            AND     hh = '8'
            AND TO_CHAR(create_time,'yyyymmdd') >= '20230501'
            AND TO_CHAR(create_time,'yyyymmdd') <= '20240430'
        ) a
INNER JOIN  (
                SELECT  order_code -- 订单编码
                        ,sap_product_code -- 物料编码
                        ,item_status -- 物料状态
                        ,NVL(real_ship_num,0) AS real_ship_num -- 实收数量
                        ,unit_no -- 物料开货单位编码
                        ,unit_name
                        ,product_name
                FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE   ds = '20240515'
                AND     hh = '8'
            ) b
ON      a.order_code = b.order_code
INNER JOIN 
    (SELECT  
        store_code
        ,store_name
        ,pos_store_id
        ,sap_store_id
        ,city_name
        ,code AS customer_code
        ,store_no
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = '${bizdate}'
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = '${bizdate}'
                            ) 
                ) b 
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
    ) c  
ON a.customer_code = c.customer_code
WHERE   product_name like '%牛肉末%'
;

SELECT COUNT(1) FROM uat.liuj20240515_01;