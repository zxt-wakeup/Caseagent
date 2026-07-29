--odps sql 
--********************************************************************--
--创建时间:2024-07-24 11:06:18
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



--------1.1.过去30天夜间菜品占比
 WITH sell_out1 AS -----沽清表
(
SELECT store_code
      ,dish_code
      ,REPLACE(SUBSTR(case when  substring(create_time,12,2)>='00' and  substring(create_time,12,2)<'08'
     then dateadd(data_time,-1,'dd')  else data_time end,1,10),'-','') AS ds
 FROM uds.ads_itm_sell_out_increase_di a 
WHERE REPLACE(SUBSTR(case when  substring(create_time,12,2)>='00' and  substring(create_time,12,2)<'08'
     then dateadd(data_time,-1,'dd')  else data_time end,1,10),'-','') >= '${bizdate_30}'
  AND REPLACE(SUBSTR(case when  substring(create_time,12,2)>='00' and  substring(create_time,12,2)<'08'
     then dateadd(data_time,-1,'dd')  else data_time end,1,10),'-','') <= '${bizdate}'
  --AND store_code = '116555'
  AND ds > '${bizdate_30}'
GROUP BY store_code
      ,dish_code
      ,REPLACE(SUBSTR(case when  substring(create_time,12,2)>='00' and  substring(create_time,12,2)<'08'
     then dateadd(data_time,-1,'dd')  else data_time end,1,10),'-','')
)
,dish AS (
        SELECT a.store_code
            ,a.store_name             --商户名称
            ,a.dish_code
            ,a.ds
            ,IF(WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) IN ('5','6','0'),1,0) AS week
            ,a.dish_unicode
            ,SUM(a.saleQuantity-a.retreatQuantity-a.freeBenefitQuantity) AS qty --夜班实收数量
        FROM (SELECT a.store_code
                ,a.store_name             --商户名称
                ,a.ds
                ,d.dish_code
                ,d.dish_unicode
                , max(dish_name) 											AS dish_name
                , max(dish_type) 											AS dish_type
                , SUM(quantity) 											AS saleQuantity
                , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
                , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
                , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
                , SUM(if(dish_abnormal_status = 'couponing', quantity, 0)) 	AS couponQuantity
                , SUM(COALESCE(service_charge_money, 0)) 					AS serviceChargeMoney
                , SUM(COALESCE(ignore_money, 0)) 							AS ignoreMoney
                , SUM(COALESCE(dish_discount_money, 0)) 					AS dishDiscountMoney
                , SUM(COALESCE(gift_card_money, 0)) 						AS giftCardMoney
                , SUM(COALESCE(avg_bill_discount_money, 0)) 				AS avgMoney
                , COUNT(DISTINCT pos_id)									AS order_quantity  -- 订单量
                , SUM(if(dish_abnormal_status = 'freeBenefit', quantity, 0)) 	AS freeBenefitQuantity
            FROM 
                edw_prd.dwd_trd_order_di  a 
            JOIN    (
                        SELECT  store_code
                                ,dish_code
                                ,mdm_dish_id
                                ,dish_unicode
                                ,ds
                        FROM    cmdm.dim_itm_dish
                        WHERE ds >= '${bizdate_30}'
                          AND ds <= '${bizdate}' --AND is_delete = 'N' 
                        --AND is_sale = 'Y'
                    ) d
            ON      d.ds = a.ds
            AND     d.mdm_dish_id = a.dish_connect_stan_id
                join 
            (SELECT  
                                distinct store_code,store_name,pos_store_id AS shop_id,
                                bus_open_date,manager_region_name

                            FROM cmdm.dim_pub_store_basic a
                            WHERE ds = '${bizdate}'
                            and store_type='大陆'
                            ) b 
            on a.store_name=b.store_name
            WHERE a.ds >= '${bizdate_30}'
            AND a.ds <= '${bizdate}'
            and  ( SUBSTRING (order_dish_time_ex,12,8)>='20:30:00' or
            SUBSTRING (order_dish_time_ex,12,8)<=concat(SUBSTRING(bus_open_date,7,2),':00:00') )
            AND (is_combo_detail IS NULL OR is_combo_detail = 'N')
            AND dish_type IN ('1', '3', '4')
            GROUP BY a.store_code
                ,a.store_name             --商户名称
                ,a.ds
                ,d.dish_code
                ,d.dish_unicode
                    ) AS a
        WHERE NOT EXISTS(SELECT 1
                   FROM  sell_out1
                   WHERE a.ds = sell_out1.ds
                     AND a.store_code = sell_out1.store_code
                     AND a.dish_code  = sell_out1.dish_code
        )
        AND NOT EXISTS(SELECT 1 --剔除动促影响
                   FROM  alg_prd.dwd_urgent_history_df AS b
                   WHERE a.ds = b.ds
                     AND a.store_code = b.store_code
                     AND a.dish_unicode  = b.dish_unicode
        )
        GROUP BY a.store_code
                ,a.store_name             --商户名称
                ,a.ds
                ,a.dish_code
                ,a.dish_unicode
          ,IF(WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) IN ('5','6','0'),1,0) 
            )
,z_qty AS (
    SELECT a.store_code
          ,d.dish_code
          ,a.dish_unicode
          ,a.ds
          ,SUM(sale_quantity) AS qty
    FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di AS a
    JOIN ( SELECT  store_code
                    ,dish_code 
                    ,dish_unicode 
            FROM    cmdm.dim_itm_dish
            WHERE ds >= '${bizdate_30}'
              AND ds <= '${bizdate}' --AND is_delete = 'N' 
            --AND is_sale = 'Y'
            GROUP BY store_code
                    ,dish_code 
                    ,dish_unicode 
                    ) d
      ON a.store_code = d.store_code
     AND a.dish_unicode = d.dish_unicode
    WHERE a.ds >= '${bizdate_30}'
        AND a.ds <= '${bizdate}'
    AND NOT EXISTS(SELECT 1
                    FROM  sell_out1
                    WHERE a.ds = sell_out1.ds
                      AND a.store_code = sell_out1.store_code
                      AND d.dish_code  = sell_out1.dish_code
        )
    GROUP BY a.store_code
          ,d.dish_code
          ,a.dish_unicode
          ,a.ds

)
,bz_30_dish AS (
            SELECT a.store_code
                ,a.dish_code
                ,a.dish_unicode
                ,week
                ,SUM(a.qty) AS z_qty
                ,SUM(b.qty) AS f_qty
                ,ROUND(SUM(a.qty)/SUM(b.qty),4) AS dish_ro
            FROM dish AS a
            JOIN z_qty AS b
            ON a.store_code = b.store_code
            AND a.dish_unicode = b.dish_unicode
            AND a.ds = b.ds
            --WHERE a.store_code = '116555'
            GROUP BY a.store_code
                ,a.dish_code
                ,a.dish_unicode
                ,week
)
INSERT OVERWRITE TABLE alg_prd.ads_dish_night_plan_di PARTITION (ds)
SELECT a.store_code
      ,st.store_name             --商户名称
      ,a.dish_code
      ,a.dish_unicode
      ,b.dish_name
      ,b.ds AS data_time
      ,standard_name
      ,d.dish_type_parent_name
      ,d.dish_type_children_name
      ,a.dish_ro*forecast_qty AS qty
      ,NULL
      ,b.ds
FROM bz_30_dish AS a --过去30天
JOIN alg_prd.ads_forecast_dish_sale_evaluation_di AS b --预测销量
  ON a.store_code = b.store_code
 AND a.dish_unicode = b.dish_unicode
 AND a.week = IF(WEEKDAY(TO_DATE(b.ds,'yyyymmdd')) IN ('5','6','0'),1,0) 
 AND b.ds >= '${today}'
 AND b.ds <= '${today_7}'
 AND b.model = 'final' 
JOIN cmdm.dim_pub_store_basic AS st 
  ON b.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN (SELECT store_code
            ,store_name
            ,dish_code
            ,dish_unicode 
            ,MAX(standard_name) AS standard_name
            ,MAX(dish_type_parent_name) AS dish_type_parent_name
            ,MAX(dish_type_children_name) AS dish_type_children_name
        FROM cmdm.dim_itm_dish 
        WHERE ds = MAX_PT ('cmdm.dim_itm_dish')
        AND is_sale = 'Y'
        AND is_delete = 'N'
        GROUP BY store_code
            ,store_name
            ,dish_code
            ,dish_unicode
            ) AS d
      ON a.store_code = d.store_code
     AND a.dish_code = d.dish_code
     AND a.dish_unicode = d.dish_unicode
--WHERE a.store_code = '100704'
--  AND a.dish_code IN ('9010311','9020448','9060089','10010337','10020031'
--                    ,'10030155','90000100','90000578','9040069','9060100'
--                    ,'70000277','70002338','90003698','10020051','10020053'
--                    ,'10020560','10030312','70000950','90003966','90003728'
--                    ,'90003543')
;

WITH tb AS (
SELECT a.store_code
            ,a.store_name             --商户名称
            ,a.dish_code
            ,a.ds 
            ,a.dish_unicode
            ,SUM(a.saleQuantity-a.retreatQuantity-a.freeBenefitQuantity) AS qty --夜班实收数量
        FROM (SELECT a.store_code
                ,a.store_name             --商户名称
                ,a.ds
                ,d.dish_code
                ,d.dish_unicode
                , max(dish_name) 											AS dish_name
                , max(dish_type) 											AS dish_type
                , SUM(quantity) 											AS saleQuantity
                , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
                , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
                , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
                , SUM(if(dish_abnormal_status = 'couponing', quantity, 0)) 	AS couponQuantity
                , SUM(COALESCE(service_charge_money, 0)) 					AS serviceChargeMoney
                , SUM(COALESCE(ignore_money, 0)) 							AS ignoreMoney
                , SUM(COALESCE(dish_discount_money, 0)) 					AS dishDiscountMoney
                , SUM(COALESCE(gift_card_money, 0)) 						AS giftCardMoney
                , SUM(COALESCE(avg_bill_discount_money, 0)) 				AS avgMoney
                , COUNT(DISTINCT pos_id)									AS order_quantity  -- 订单量
                , SUM(if(dish_abnormal_status = 'freeBenefit', quantity, 0)) 	AS freeBenefitQuantity
            FROM 
                edw_prd.dwd_trd_order_di  a 
            JOIN    (
                        SELECT  store_code
                                ,dish_code
                                ,mdm_dish_id
                                ,dish_unicode
                                ,ds
                        FROM    cmdm.dim_itm_dish
                        WHERE ds = '${bizdate}' --AND is_delete = 'N' 
                        --AND is_sale = 'Y'
                    ) d
            ON      d.ds = a.ds
            AND     d.mdm_dish_id = a.dish_connect_stan_id
                join 
            (SELECT  
                                distinct store_code,store_name,pos_store_id AS shop_id,
                                bus_open_date,manager_region_name

                            FROM cmdm.dim_pub_store_basic a
                            WHERE ds = '${bizdate}'
                            and store_type='大陆'
                            ) b 
            on a.store_name=b.store_name
            WHERE a.ds = '${bizdate}'
            and  ( SUBSTRING (order_dish_time_ex,12,8)>='20:30:00' or
            SUBSTRING (order_dish_time_ex,12,8)<=concat(SUBSTRING(bus_open_date,7,2),':00:00') )
            AND (is_combo_detail IS NULL OR is_combo_detail = 'N')
            AND dish_type IN ('1', '3', '4')
            GROUP BY a.store_code
                ,a.store_name             --商户名称
                ,a.ds
                ,d.dish_code
                ,d.dish_unicode
                    ) AS a
        --WHERE a.store_code = '100704'
        GROUP BY a.store_code
                ,a.store_name             --商户名称
                ,a.ds
                ,a.dish_code
                ,a.dish_unicode 
)
INSERT OVERWRITE TABLE alg_prd.ads_dish_night_plan_di PARTITION (ds = '${bizdate}')
SELECT
  a.store_code,
  a.store_name,
  a.dish_code,
  a.dish_unicode,
  a.dish_name,
  a.data_time,
  a.standard_name,
  a.dish_type_parent_name,
  a.dish_type_children_name,
  a.qty,
  tb.qty AS re_qty
 FROM alg_prd.ads_dish_night_plan_di AS a
 LEFT JOIN tb
        ON a.store_code = tb.store_code
   AND a.dish_unicode = tb.dish_unicode
WHERE a.ds = '${bizdate}'
;