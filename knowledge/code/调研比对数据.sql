 

--------1.1.过去30天夜间菜品占比
drop table uat.bz_30_dish;
create table uat.bz_30_dish AS 
 WITH sell_out1 AS -----沽清表
(
SELECT store_code
      ,dish_code
      ,REPLACE(SUBSTR(case when  substring(create_time,12,2)>='00' and  substring(create_time,12,2)<'08'
     then dateadd(data_time,-1,'dd')  else data_time end,1,10),'-','') AS ds
 FROM uds.ads_itm_sell_out_increase_di a 
WHERE REPLACE(SUBSTR(case when  substring(create_time,12,2)>='00' and  substring(create_time,12,2)<'08'
     then dateadd(data_time,-1,'dd')  else data_time end,1,10),'-','') >= 20240616
  AND REPLACE(SUBSTR(case when  substring(create_time,12,2)>='00' and  substring(create_time,12,2)<'08'
     then dateadd(data_time,-1,'dd')  else data_time end,1,10),'-','') <= 20240715
  --AND store_code = '116555'
  AND ds > 20240616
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
                        WHERE ds >= '20240616'
                          AND ds <= '20240715' --AND is_delete = 'N' 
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
            WHERE a.ds >= '20240616'
            AND a.ds <= '20240715'
            and  ( SUBSTRING (order_dish_time_ex,12,8)>='22:00:00' or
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
            WHERE ds >= '20240615'
              AND ds <= '20240721' --AND is_delete = 'N' 
            --AND is_sale = 'Y'
            GROUP BY store_code
                    ,dish_code 
                    ,dish_unicode 
                    ) d
      ON a.store_code = d.store_code
     AND a.dish_unicode = d.dish_unicode
    WHERE a.ds >= '20240615'
        AND a.ds <= '20240716'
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
;
--------1.2.预测夜班桌数占全天桌数比例
create table uat.bz_table_dish AS 
SELECT store_code
      ,ds
      ,SUM(IF(time_region = 'night',forecast_qty,0))/SUM(forecast_qty) AS tb_ro
FROM alg_prd.ads_forecast_table_evaluation_all_di AS a
WHERE ds >= '20240716'
  AND ds <= '20240722'
  AND model = 'final'
  AND calc_date_t = 0
  --AND store_code = '116555'
GROUP BY store_code
      ,ds
;


--------2.1.未来7天夜班菜品真实销量
DROP TABLE uat.to_7_qty;
create table uat.to_7_qty AS 
 WITH sell_out1 AS -----沽清表
(
SELECT store_code
      ,dish_code
      ,REPLACE(SUBSTR(case when  substring(create_time,12,2)>='00' and  substring(create_time,12,2)<'08'
     then dateadd(data_time,-1,'dd')  else data_time end,1,10),'-','') AS ds
 FROM uds.ads_itm_sell_out_increase_di a 
WHERE REPLACE(SUBSTR(case when  substring(create_time,12,2)>='00' and  substring(create_time,12,2)<'08'
     then dateadd(data_time,-1,'dd')  else data_time end,1,10),'-','') >= 20240616
  AND REPLACE(SUBSTR(case when  substring(create_time,12,2)>='00' and  substring(create_time,12,2)<'08'
     then dateadd(data_time,-1,'dd')  else data_time end,1,10),'-','') <= 20240715
  --AND store_code = '116555'
  AND ds > 20240716
GROUP BY store_code
      ,dish_code
      ,REPLACE(SUBSTR(case when  substring(create_time,12,2)>='00' and  substring(create_time,12,2)<'08'
     then dateadd(data_time,-1,'dd')  else data_time end,1,10),'-','')
)
,dish AS (
        SELECT a.store_code
            ,a.store_name             --商户名称
            ,a.dish_code
            ,a.dish_name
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
                        WHERE ds >= '20240716'
                          AND ds <= '20240722' --AND is_delete = 'N' 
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
            WHERE a.ds >= '20240716'
            AND a.ds <= '20240722'
            and  ( SUBSTRING (order_dish_time_ex,12,8)>='22:00:00' or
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
                ,a.dish_name
            )
SELECT a.store_code
      ,a.store_name             --商户名称
      ,a.dish_code
      ,a.dish_unicode
      ,a.dish_name
      ,a.ds
      ,qty
FROM dish AS a
--WHERE store_code = '116555'
;

--------2.2.过去30天夜间菜品占比预测未来7天夜班销量
--------2.3.预测夜班桌数占全天桌数比例预测未来7天夜班菜品销量
DROP TABLE uat.bd_0722;
CREATE TABLE uat.bd_0722 AS 
SELECT z.store_code
      ,z.store_name             --商户名称
      ,z.dish_code
      ,z.dish_unicode
      ,z.dish_name
      ,z.ds
      ,z.qty AS "实际销量"
      ,a.dish_ro*forecast_qty AS "预测销量1"
      ,t.tb_ro*forecast_qty AS "预测销量2"
FROM uat.bz_30_dish AS a --过去30天
JOIN alg_prd.ads_forecast_dish_sale_evaluation_di AS b --预测销量
  ON a.store_code = b.store_code
 AND a.dish_unicode = b.dish_unicode
 AND a.week = IF(WEEKDAY(TO_DATE(b.ds,'yyyymmdd')) IN ('5','6','0'),1,0) 
 AND b.ds >= 20240716
 AND b.ds <= 20240722
 AND b.model = 'final'
JOIN uat.to_7_qty AS z
  ON b.ds = z.ds 
 AND a.store_code = z.store_code
 AND a.dish_unicode = z.dish_unicode
JOIN uat.bz_table_dish AS t
  ON b.ds = t.ds 
 AND a.store_code = t.store_code
--WHERE z.store_code = '116555'
;

 
SELECT 
     AVG(预测销量1) AS "平均预测值"
    ,AVG(实际销量) AS 平均实际值
    ,SUM(IF(预测销量1>实际销量,预测销量1-实际销量,0))/SUM(实际销量) AS 正向偏差率
    ,SUM(IF(预测销量1<实际销量,实际销量-预测销量1,0))/SUM(实际销量) AS 逆向偏差率
    ,SUM(ABS(实际销量-预测销量1))/SUM(实际销量) AS 综合偏差率
    ,SUM(IF(预测销量1-实际销量>5 AND (预测销量1-实际销量)/实际销量>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(实际销量-预测销量1>5 AND (实际销量-预测销量1)/实际销量>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(实际销量-预测销量1)>5 AND ABS(实际销量-预测销量1)/实际销量>0.2,1,0))/COUNT(1) AS 综合badcase率
    ,COUNT(DISTINCT store_code) AS 预测门店数
    ,COUNT(DISTINCT dish_unicode) AS 预测菜品数
    ,COUNT(DISTINCT store_code || dish_unicode) AS 预测店品数
FROM uat.bd_0722 
;
SELECT ds,
     AVG(预测销量2) AS "平均预测值"
    ,AVG(实际销量) AS 平均实际值
    ,SUM(IF(预测销量2>实际销量,预测销量2-实际销量,0))/SUM(实际销量) AS 正向偏差率
    ,SUM(IF(预测销量2<实际销量,实际销量-预测销量2,0))/SUM(实际销量) AS 逆向偏差率
    ,SUM(ABS(实际销量-预测销量2))/SUM(实际销量) AS 综合偏差率
    ,SUM(IF(预测销量2-实际销量>5 AND (预测销量2-实际销量)/实际销量>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(实际销量-预测销量2>5 AND (实际销量-预测销量2)/实际销量>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(实际销量-预测销量2)>5 AND ABS(实际销量-预测销量2)/实际销量>0.2,1,0))/COUNT(1) AS 综合badcase率
    ,COUNT(DISTINCT store_code) AS 预测门店数
    ,COUNT(DISTINCT dish_unicode) AS 预测菜品数
    ,COUNT(DISTINCT store_code || dish_unicode) AS 预测店品数
FROM uat.bd_0722
GROUP BY ds
;


--------1.1.过去30天夜间菜品占比
--------1.2.预测夜班桌数占全天桌数比例
--------2.1.未来7天夜班菜品真实销量
--------2.2.过去30天夜间菜品占比预测未来7天夜班销量
--------2.3.预测夜班桌数占全天桌数比例预测未来7天夜班菜品销量




 
SELECT ds,
     AVG(预测销量1) AS "平均预测值"
    ,AVG(实际销量) AS 平均实际值
    ,SUM(IF(预测销量1>实际销量,预测销量1-实际销量,0))/SUM(实际销量) AS 正向偏差率
    ,SUM(IF(预测销量1<实际销量,实际销量-预测销量1,0))/SUM(实际销量) AS 逆向偏差率
    ,SUM(ABS(实际销量-预测销量1))/SUM(实际销量) AS 综合偏差率
    ,SUM(IF(预测销量1-实际销量>5 AND (预测销量1-实际销量)/实际销量>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(实际销量-预测销量1>5 AND (实际销量-预测销量1)/实际销量>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(实际销量-预测销量1)>5 AND ABS(实际销量-预测销量1)/实际销量>0.2,1,0))/COUNT(1) AS 综合badcase率
    ,SUM(IF(预测销量2>实际销量,预测销量2-实际销量,0))/SUM(实际销量) AS 正向偏差率
    ,SUM(IF(预测销量2<实际销量,实际销量-预测销量2,0))/SUM(实际销量) AS 逆向偏差率
    ,SUM(ABS(实际销量-预测销量2))/SUM(实际销量) AS 综合偏差率
    ,SUM(IF(预测销量2-实际销量>5 AND (预测销量2-实际销量)/实际销量>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(实际销量-预测销量2>5 AND (实际销量-预测销量2)/实际销量>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(实际销量-预测销量2)>5 AND ABS(实际销量-预测销量2)/实际销量>0.2,1,0))/COUNT(1) AS 综合badcase率
FROM uat.bd_0722
GROUP BY ds
;
SELECT ds
    ,SUM(IF(预测销量2>实际销量,预测销量2-实际销量,0))/SUM(实际销量) AS 正向偏差率
    ,SUM(IF(预测销量2<实际销量,实际销量-预测销量2,0))/SUM(实际销量) AS 逆向偏差率
    ,SUM(ABS(实际销量-预测销量2))/SUM(实际销量) AS 综合偏差率
    ,SUM(IF(预测销量2-实际销量>5 AND (预测销量2-实际销量)/实际销量>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(实际销量-预测销量2>5 AND (实际销量-预测销量2)/实际销量>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(实际销量-预测销量2)>5 AND ABS(实际销量-预测销量2)/实际销量>0.2,1,0))/COUNT(1) AS 综合badcase率
FROM uat.bd_0722
GROUP BY ds
;
