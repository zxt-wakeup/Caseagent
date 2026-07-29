--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2023-08-21 10:39:49
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（套餐实际销量）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



-----追加套餐内菜品信息
-------套餐和套餐内菜品的对应关系
WITH pg AS (SELECT   t_parent.dish_code AS act_dish_code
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
                        --AND ds <= '20230831'
                        --AND store_code = '100644'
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
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_package_new_di PARTITION (ds = '${bizdate}',type = 'details')
SELECT a.store_code                     --门店编码
      ,a.ds                 AS adb_time --业务日期
      ,b.act_dish_code                  --套餐菜品编码
      ,MAX(b.act_dish_name) AS act_dish_name  --套餐菜品名称       
      ,a.dish_unicode                   --菜品唯一编码
      ,a.dish_code                      --菜品编码
      ,MAX(a.dish_name)     AS dish_name --菜品名称
      ,a.dish_type_children_code --菜品小类编码
      ,MAX(a.dish_type_children_name) AS dish_type_children_name --菜品小类名称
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
    --AND store_code = '100644'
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
;

