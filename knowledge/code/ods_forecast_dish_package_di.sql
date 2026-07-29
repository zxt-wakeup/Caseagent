--@exclude_input=alg_prd.ods_activity_package_df
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2023-03-24 14:18:51
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--SELECT * FROM alg_prd.ods_activity_dish_df WHERE ds = 20230330;
--SELECT * FROM alg_prd.ods_activity_package_df WHERE ds = 20230330;

-----单独列出套餐
WITH act_pg AS (SELECT package_dish_code --套餐编码
                      ,package_dish_name --套餐名称
                      ,start_time        --活动起始时间
                      ,end_time         --活动结束时间
                  FROM alg_prd.ods_activity_package_df  --活动套餐信息
                WHERE ds = MAX_PT('alg_prd.ods_activity_package_df')
                  AND end_time >= '${bizdate}'
                )
,act_dish AS (SELECT package_dish_code --套餐编码
                    ,package_dish_name --套餐名称
                    ,type_name         --菜品类型
                    ,dish_code         --菜品编码
                    ,dish_name         --菜品名称
                    ,standard_name     --规格/数量
                    ,dish_unicode      --菜品短编码
                    ,act_dish_type     --套餐类型
                    ,act_dish_class    --菜品类别
                    ,act_dish_pro      --菜品原始比重
                  FROM alg_prd.ods_activity_dish_df  --活动套餐菜品信息
                WHERE ds = MAX_PT('alg_prd.ods_activity_dish_df')
                ) 
,pg AS (
    SELECT 
        a.dish_connect_stan_id,                           	--菜品主键
        a.saleQuantity-a.retreatQuantity 					AS pay_quantity,   --实收数量
        replace(a.busi_date,'-','') 	AS ds
    from
    (
        SELECT dish_connect_stan_id
            , SUM(quantity) 											AS saleQuantity
            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
            --, SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
            --, SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
            , busi_date
            ,ds
            ,store_code
        FROM edw_prd.dwd_trd_order_di 
        where ds = '${bizdate}' 
            AND dish_type = '4'
            --AND dish_code IN ('1000000145','1000000146','1000000132','1000000133','1000000151','1000000152')
            AND dish_code IN (SELECT package_dish_code FROM act_pg)
            AND ds <= '20230928' --活动结束日期
            AND pos_id IN(
                SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2'
            )
        GROUP BY dish_connect_stan_id,ds,store_code,busi_date
    ) a
)
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_package_di PARTITION (ds = '${bizdate}',type = 'rollup')
SELECT a.store_code    --门店编码
      ,a.ds             AS adb_time --业务日期
      ,a.dish_code      AS act_dish_code --套餐菜品编码
      ,MAX(a.dish_name) AS act_dish_name --套餐菜品名称    
      ,CASE WHEN act_pg.package_dish_name LIKE '%双人%' THEN 'c02'  --228/238日销双人餐
            WHEN act_pg.package_dish_name LIKE '%四人%' THEN 'c04'  --388/398日销四人餐
      ELSE NULL END AS act_dish_type
      ,''               AS dish_unicode --菜品唯一编码
      ,a.dish_code      AS dish_code --菜品编码
      ,MAX(a.dish_name) AS dish_name --菜品名称
      ,a.dish_type_children_code --菜品小类编码
      ,MAX(a.dish_type_children_name) AS dish_type_children_name --菜品小类名称
      ,CASE
          WHEN datediff(TO_DATE('${bizdate}','yyyymmdd'), TO_DATE(act_pg.end_time,'yyyymmdd'), 'dd') >= 0 THEN NULL 
          ELSE datediff(TO_DATE('${bizdate}','yyyymmdd'), TO_DATE(act_pg.start_time,'yyyymmdd'), 'dd') + 1 
       END AS sale_today --套餐售卖第N天
      ,act_pg.start_time || '-' || act_pg.end_time AS sale_cycle --套餐售卖周期
      ,datediff(TO_DATE(act_pg.end_time,'yyyymmdd'), TO_DATE(act_pg.start_time,'yyyymmdd'), 'dd') + 1
        AS sale_total --套餐售卖总天数
      ,c.area_city_id --城市id
      ,c.pro_id       --省份id
      ,SUM(NVL(b.sale_quantity,0)) AS real_qty --实际销量
FROM 
    (SELECT
        store_code,mdm_dish_id
        ,dish_code
        ,dish_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,ds
    FROM cmdm.dim_itm_dish
    WHERE --is_delete = 'N'
    --AND is_sale = 'Y'
    store_code IS NOT NULL
    AND ds = '${bizdate}'
    ) a 
JOIN act_pg
ON a.dish_code = act_pg.package_dish_code
JOIN 
    (SELECT
        dish_connect_stan_id
        ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
        ,ds
    FROM 
        pg
    WHERE 
        ds = '${bizdate}' 
    GROUP BY 
        dish_connect_stan_id,ds   
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
LEFT JOIN (
    SELECT 
        store_code,
        decode(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) as area_city_id,
        decode(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) as pro_id,
        store_type,
        city_name,
        ds
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
    ) c
ON a.store_code = c.store_code
GROUP BY 
    a.store_code
    ,a.dish_code
    ,a.dish_type_children_code
    ,a.ds
    ,c.area_city_id
    ,c.pro_id
    ,act_pg.start_time
    ,act_pg.end_time
    ,act_pg.package_dish_name
;

-----追加套餐内菜品信息
-------套餐和套餐内菜品的对应关系
WITH act_pg AS (SELECT package_dish_code --套餐编码
                      ,package_dish_name --套餐名称
                      ,start_time        --活动起始时间
                      ,end_time         --活动结束时间
                  FROM alg_prd.ods_activity_package_df  --活动套餐信息
                WHERE ds = MAX_PT('alg_prd.ods_activity_package_df')
                  AND end_time >= '${bizdate}'
                )
,act_dish AS (SELECT package_dish_code --套餐编码
                    ,package_dish_name --套餐名称
                    ,type_name         --菜品类型
                    ,dish_code         --菜品编码
                    ,dish_name         --菜品名称
                    ,standard_name     --规格/数量
                    ,dish_unicode      --菜品短编码
                    ,act_dish_type     --套餐类型
                    ,act_dish_class    --菜品类别
                    ,act_dish_pro      --菜品原始比重
                  FROM alg_prd.ods_activity_dish_df  --活动套餐菜品信息
                WHERE ds = MAX_PT('alg_prd.ods_activity_dish_df')
                )
,pg AS (SELECT   t_parent.dish_code AS act_dish_code
                    ,t_parent.dish_name AS act_dish_name
                    ,t_child.dish_connect_stan_id
                    ,t_child.store_code
                    ,t_child.ds
                    ,t_child.saleQuantity-t_child.retreatQuantity-t_child.freeQuantity-t_child.giftQuantity AS real_qty   --实收数量
                FROM (SELECT order_dish_id -- parent_id
                            ,dish_code -- 菜品编码
                            ,MAX(dish_name) AS dish_name -- 菜品名称
                            ,ds
                        FROM edw_prd.dwd_trd_order_di 
                        WHERE ds = '${bizdate}'
                        AND dish_type = '4'
                        --AND dish_code IN ('1000000145','1000000146','1000000132','1000000133','1000000151','1000000152')
                        AND dish_code IN (SELECT package_dish_code FROM act_pg)
                            AND ds <= '20230928'
                            AND pos_id IN(SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2')
                        GROUP BY order_dish_id,dish_code,ds
                            ) AS t_parent
                INNER JOIN(SELECT a.parent_id -- 父类id
                                 ,a.dish_connect_stan_id
                                 ,a.store_code
                                 ,a.ds
                                 , SUM(quantity) 											AS saleQuantity
                                 , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
                                 , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
                                 , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
                                 FROM edw_prd.dwd_trd_order_di AS a
                                 WHERE a.ds = '${bizdate}'
                                     AND a.dish_type = '1'
                                     AND a.parent_id IS NOT NULL -- 只要套餐明细菜品
                                 GROUP BY a.parent_id -- 父类id
                                         ,a.dish_connect_stan_id
                                         ,a.store_code
                                         ,a.ds
                           UNION
                           SELECT a.parent_id -- 父类id
                                 ,b.dish_connect_stan_id
                                 ,b.store_code
                                 ,b.ds
                                 , SUM(b.quantity) 											    AS saleQuantity
                                 , SUM(if(b.dish_abnormal_status = 'retreat', b.quantity, 0)) 	    AS retreatQuantity
                                 , SUM(if(b.dish_abnormal_status = 'freeCharge', b.quantity, 0))   AS freeQuantity
                                 , SUM(if(b.dish_abnormal_status = 'gift', b.quantity, 0)) 		AS giftQuantity 
                             FROM edw_prd.dwd_trd_order_di AS a
                             LEFT JOIN edw_prd.dwd_trd_order_di AS b  
                                     ON a.order_dish_id = b.parent_id
                                 AND a.store_code = b.store_code 
                                 AND b.ds = '${bizdate}'
                                 AND b.parent_id IS NOT NULL -- 只要套餐明细菜品
                                 AND b.dish_type = '3'
                             WHERE a.ds = '${bizdate}'
                               AND a.parent_id IS NOT NULL -- 只要套餐明细菜品
                               AND a.dish_type = '2'
                             --AND a.order_dish_id = '5C03FABB68464F9C020040FF18BC0000'
                             --AND a.store_code = '108200'
                             GROUP BY b.parent_id -- 父类id
                                     ,a.parent_id -- 父类id
                                     ,b.dish_connect_stan_id
                                     ,b.store_code
                                     ,b.ds
                            )t_child
                    ON t_parent.order_dish_id = t_child.parent_id
                    AND t_parent.ds = t_child.ds
               )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_package_di PARTITION (ds = '${bizdate}',type = 'details')
SELECT a.store_code                     --门店编码
      ,a.ds                 AS adb_time --业务日期
      ,b.act_dish_code                  --套餐菜品编码
      ,MAX(b.act_dish_name) AS act_dish_name  --套餐菜品名称       
      ,CASE WHEN act_pg.package_dish_name LIKE '%双人%' THEN 'c02'  --228/238日销双人餐
            WHEN act_pg.package_dish_name LIKE '%四人%' THEN 'c04'  --388/398日销四人餐
      ELSE NULL END AS act_dish_type
      ,a.dish_unicode                   --菜品唯一编码
      ,a.dish_code                      --菜品编码
      ,MAX(a.dish_name)     AS dish_name --菜品名称
      ,a.dish_type_children_code --菜品小类编码
      ,MAX(a.dish_type_children_name) AS dish_type_children_name --菜品小类名称
      ,CASE
          WHEN datediff(TO_DATE('${bizdate}','yyyymmdd'), TO_DATE(act_pg.end_time,'yyyymmdd'), 'dd') >= 0 THEN NULL 
          ELSE datediff(TO_DATE('${bizdate}','yyyymmdd'), TO_DATE(act_pg.start_time,'yyyymmdd'), 'dd') + 1 
       END AS sale_today --套餐售卖第N天
      ,act_pg.start_time || '-' || act_pg.end_time AS sale_cycle --套餐售卖周期
      ,datediff(TO_DATE(act_pg.end_time,'yyyymmdd'), TO_DATE(act_pg.start_time,'yyyymmdd'), 'dd') + 1
        AS sale_total --套餐售卖总天数
      ,c.area_city_id --城市id
      ,c.pro_id       --省份id
      ,SUM(NVL(b.real_qty,0)) AS real_qty --实际销量
FROM 
    (SELECT
        store_code,mdm_dish_id
        ,dish_code
        ,dish_unicode
        ,dish_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,ds
    FROM cmdm.dim_itm_dish
    WHERE --is_delete = 'N'
    --AND is_sale = 'Y'
    store_code IS NOT NULL
    AND ds = '${bizdate}'
    ) a 
JOIN 
    (SELECT act_dish_code
           ,act_dish_name
           ,dish_connect_stan_id
           ,ds
           ,SUM(real_qty) AS real_qty   --实收数量FROM 
    FROM pg
    WHERE 
        ds = '${bizdate}' 
    GROUP BY 
        act_dish_code,act_dish_name,dish_connect_stan_id,ds   

    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
JOIN act_pg
ON b.act_dish_code = act_pg.package_dish_code
LEFT JOIN (
    SELECT 
        store_code,
        decode(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) as area_city_id,
        decode(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) as pro_id,
        store_type,
        city_name,
        ds
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
    ) c
ON a.store_code = c.store_code
--WHERE a.store_code = '110064'
GROUP BY 
    a.store_code
    ,a.dish_code
    ,a.dish_type_children_code
    ,a.dish_unicode
    ,a.ds
    ,b.act_dish_code
    ,c.area_city_id
    ,c.pro_id
    ,act_pg.start_time
    ,act_pg.end_time
    ,act_pg.package_dish_name
;

