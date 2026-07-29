    
WITH dish AS
    (SELECT 
        a.pos_shop_code,pos_shop_name,material_code,a.dish_code,dish_name
    FROM 
        (SELECT 
            pos_shop_code,pos_shop_name,dish_code
        FROM 
            udi.ods_ikms_dish_standard_df 
        WHERE 
            ds = '20221108'
        AND serving_divide_type IN ('1','2')
        AND enable = 'Y'
        AND switch_num IS NOT NULL
        GROUP BY 
            pos_shop_code,pos_shop_name,dish_code
        ) a
    INNER JOIN 
        (SELECT dish_code,material_code,dish_name
        FROM udi.ods_ikms_dish_material_rel_df 
        WHERE ds  = '20221109' AND del_flag = '0'
        GROUP BY dish_code,material_code,dish_name
        ) b
    ON  a.dish_code = b.dish_code)
,store AS        
    (SELECT 
            a.pos_shop_code
        FROM 
            (SELECT dept_id,pos_shop_code
            FROM udi.ods_ikms_ikms_shop_df 
            WHERE ds = '20221109' AND del_flag = 0 AND enable_bi = 'Y'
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
            AND a.ds = '20221109'
            AND b.ds = '20221109'
            GROUP BY a.dept_id
            ) b 
        ON  a.dept_id = b.dept_id
    )
, shuhai AS 
    (SELECT  
                    t_shop.pos_shop_code -- pos门店编码
                    ,t_bill_detail.material_code
                    ,COUNT(t_bill_detail.material_count) AS material_count -- 物料数量
                    ,TO_CHAR(t_package.arrive_time,'yyyymmdd') AS arrive_time
            FROM    (
                                    SELECT  bill_no
                                            ,send_batch_no
                                            ,dept_id -- 商户id
                                            ,FROM_UNIXTIME(CAST(ts / 1000 AS BIGINT)) AS arrive_time 
                                    FROM    udi.ods_ikms_ckms_send_package_df
                                    WHERE   ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
                                    AND     status = 1
                                    AND     TO_CHAR(FROM_UNIXTIME(CAST(ts / 1000 AS BIGINT)),'yyyymmdd') >= '20220930'
                                    AND     TO_CHAR(FROM_UNIXTIME(CAST(ts / 1000 AS BIGINT)),'yyyymmdd') <= '20221110'
                                GROUP BY 
                                    bill_no, dept_id ,FROM_UNIXTIME(CAST(ts / 1000 AS BIGINT)),send_batch_no
                                ) t_package
                        LEFT OUTER JOIN (
                                            SELECT  package_bill_no
                                                    ,material_code
                                                    , material_count -- 物料数量
                                            FROM    udi.ods_ikms_ckms_send_bill_detail_df
                                            WHERE   ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
                                        ) t_bill_detail
                        ON      t_package.bill_no = t_bill_detail.package_bill_no 
            LEFT OUTER JOIN (
                                SELECT  shop_name -- 门店名称
                                        ,dept_id -- 商户id
                                        ,pos_shop_code -- pos_shop_code
                                FROM    udi.ods_ikms_ikms_shop_df
                                WHERE   ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
                                GROUP BY shop_name,dept_id,pos_shop_code
                            ) t_shop
            ON      t_package.dept_id = t_shop.dept_id
            GROUP BY 
            t_shop.pos_shop_code -- pos门店编码
                    ,t_bill_detail.material_code
                    ,TO_CHAR(t_package.arrive_time,'yyyymmdd')
            )
,busi AS 
(SELECT 
    b.store_code,b.dish_code,a.busi_date,SUM(quantity*standard_code) qty
FROM 
(SELECT 
            dish_connect_stan_id,store_code,quantity,replace(busi_date,'-','') busi_date
        FROM edw_prd.dwd_trd_order_di 
        WHERE  ds <= '20221110'
        AND ds >= '20221001'
        AND (is_combo_detail IS NULL OR is_combo_detail = 'N')
        AND dish_type IN ('1', '3', '4')
        AND pos_id IN (SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds >= '20220930' AND pay_status='2')
) a 
INNER JOIN 
(SELECT
        store_code,mdm_dish_id,dish_code
        ,IF (standard_code = '01' ,2,1) standard_code
    FROM cmdm.dim_itm_dish
    WHERE  
        dish_type IN ('1','2')
    AND is_delete = 'N' 
    AND 
        ds = '20221109'
    GROUP BY 
    store_code,mdm_dish_id,IF (standard_code = '01' ,2,1),dish_code
        ) b 
ON a.dish_connect_stan_id = b.mdm_dish_id 
GROUP BY 
    b.store_code,b.dish_code,a.busi_date
)
,forecast AS 
    (SELECT 
        a.store_code,a.ds,b.dish_code,SUM(forecast_qty*standard_code) forecast_qty
        ,SUM(real_qty*standard_code) real_qty
    FROM 
        (SELECT 
            store_code,dish_unicode,ds,forecast_qty,real_qty
        FROM 
            alg_prd.ads_forecast_dish_sale_evaluation_di
        WHERE 
            ds >= '20221001'
        AND model = 'final'
        ) a 
    INNER JOIN 
        (SELECT
            store_code,dish_unicode,dish_code
            ,IF (standard_code = '01' ,2,1) standard_code
        FROM cmdm.dim_itm_dish
        WHERE  
            dish_type IN ('1','2')
        AND is_delete = 'N' 
        AND ds = '20221109'
        GROUP BY 
            store_code,dish_unicode,IF (standard_code = '01' ,2,1),dish_code
        ) b 
    ON a.store_code = b.store_code AND a.dish_unicode = b.dish_unicode
    GROUP BY 
       a.store_code,a.ds,b.dish_code
    )

SELECT 
    b.pos_shop_name
    ,b.dish_name
    ,d.busi_date
    ,c.material_count AS income
    ,d.qty
    ,ROUND(e.forecast_qty,0) forecast_qty
FROM store a
INNER JOIN 
    dish b 
ON a.pos_shop_code = b.pos_shop_code
INNER JOIN 
    shuhai c 
ON a.pos_shop_code = c.pos_shop_code
AND b.material_code = c.material_code
INNER JOIN 
    busi d 
ON a.pos_shop_code = d.store_code
AND b.dish_code = d.dish_code
AND c.arrive_time = TO_CHAR(DATEADD(TO_DATE(d.busi_date,'yyyymmdd'),-1,'dd'),'yyyymmdd')
INNER JOIN 
    forecast e 
ON a.pos_shop_code = e.store_code
AND b.dish_code = e.dish_code
AND d.busi_date = e.ds 
--WHERE b.dish_code = '03010013'


