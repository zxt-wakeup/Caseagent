    
WITH dish AS
    (SELECT 
        a.pos_shop_code,pos_shop_name,material_code,a.dish_code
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
        (SELECT dish_code,material_code
        FROM udi.ods_ikms_dish_material_rel_df 
        WHERE ds  = '20221109' AND del_flag = '0'
        GROUP BY dish_code,material_code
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
                    ,t_package.arrive_time
            FROM    (
                                    SELECT  bill_no
                                            ,send_batch_no
                                            ,dept_id -- 商户id
                                            ,FROM_UNIXTIME(CAST(ts / 1000 AS BIGINT)) AS arrive_time 
                                    FROM    udi.ods_ikms_ckms_send_package_df
                                    WHERE   ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
                                    AND     status = 1
                                    AND     TO_CHAR(FROM_UNIXTIME(CAST(ts / 1000 AS BIGINT)),'yyyymmdd') >= '20221026'
                                    AND     TO_CHAR(FROM_UNIXTIME(CAST(ts / 1000 AS BIGINT)),'yyyymmdd') <= '20221109'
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
                    ,t_package.arrive_time
            )
,busi AS 
(SELECT 
            dish_connect_stan_id,store_code,quantity,order_dish_time_ex
        FROM edw_prd.dwd_trd_order_di 
        WHERE  ds <= '20221109'
        AND ds >= '20221026'
        AND (is_combo_detail IS NULL OR is_combo_detail = 'N')
        AND dish_type IN ('1', '3', '4')
        AND pos_id IN (SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds >= '20221025' AND pay_status='2')
)
,item AS 
(SELECT
        store_code,mdm_dish_id
        ,IF (standard_code = '01' ,2,1) standard_code
    FROM cmdm.dim_itm_dish
    WHERE  
        dish_type IN ('1','2')
    AND is_delete = 'N' 
    AND 
        ds = '20221109'
    AND dish_code = '03010013' 
    GROUP BY 
    store_code,mdm_dish_id,IF (standard_code = '01' ,2,1)
        )
SELECT 
    a.pos_shop_code,'售出' type ,quantity*standard_code AS qty,order_dish_time_ex
FROM 
    store a 
INNER JOIN 
    item b 
ON a.pos_shop_code = b.store_code
INNER JOIN 
    busi c 
ON b.mdm_dish_id = c.dish_connect_stan_id
UNION ALL
SELECT 
b.pos_shop_code,'到货' AS type,material_count AS qty,arrive_time
FROM store a
INNER JOIN 
    dish b 
ON a.pos_shop_code = b.pos_shop_code
INNER JOIN 
    shuhai c 
ON a.pos_shop_code = c.pos_shop_code
AND b.material_code = c.material_code
WHERE b.dish_code = '03010013'


;