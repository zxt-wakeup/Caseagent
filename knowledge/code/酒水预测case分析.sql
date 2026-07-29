---------调研西安门店酒水badcase偏差情况
SELECT 
    a.data_time 
    ,a.model_name
    ,AVG(a.forecast_qty) AS 平均预测值
    ,AVG(a.real_qty) AS 平均实际值
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS 正向偏差率
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS 逆向偏差率
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS 综合偏差率
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS 综合badcase率
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di a 
INNER JOIN uds.ads_pub_grant_store_df b
 ON a.store_code = b.store_code
AND b.ds = 20230221
WHERE b.city_name like '%西安%'
AND a.dish_type_children_name like '%酒水%'
AND a.calc_date_t = 1
AND a.ds > 20230215
--AND a.model = 'pocket'
group BY a.data_time ,a.model_name
;

--按照方差降序，取头部数据进行差异分析，选取门店为西安二十店、选取菜品为青岛9度，选取调研日期为20230221，分析当天账单详情，盘点酒水点单范围
SELECT *
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di
WHERE ds >= 20230215
  AND store_code = '105474'
  AND dish_unicode = '73033'
;



SELECT 
    a.store_code
    ,c.area_city_id
    ,c.pro_id
    ,d.day_of_week
    ,a.dish_unicode
    ,a.dish_type_children_code
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity 
FROM (
    SELECT 
        a.store_code,
        a.mdm_dish_id,
        a.dish_type_children_code,
        a.dish_type_children_name,
        b.dish_unicode,
        a.ds
    FROM (
        SELECT
            store_code,
            dish_code,
            standard_code,
            standard_name,
            mdm_dish_id,
            case 
                when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567' 
                when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
                when dish_type_children_name = '饮料' then '1301' 
                else dish_type_children_code 
            end as dish_type_children_code,
            case 
                when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
                when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                when dish_type_children_name = '饮料' then '饮料' 
                else dish_type_children_name 
            end as dish_type_children_name,
            ds
        FROM cmdm.dim_itm_dish
        WHERE ds = '${bizdate}'
        AND is_delete = 'N' 
        AND is_sale = 'Y'
        AND (dish_type_children_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
        OR dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
        ) a 
    LEFT JOIN (
        SELECT mdm_dish_id,dish_unicode
        FROM cmdm.dim_itm_dish
        WHERE ds = MAX_PT('cmdm.dim_itm_dish')
        ) b 
    ON a.mdm_dish_id = b.mdm_dish_id
    ) a 
LEFT JOIN 
    (SELECT
        dish_connect_stan_id,
        CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity,
        ds
    FROM (SELECT dish_connect_stan_id,pay_quantity,ds 
            FROM edw_prd.dws_trd_dish_sale_shop_di
           WHERE ds = '${bizdate}' 
          -- UNION ALL
          --SELECT dish_connect_stan_id,pay_quantity,ds 
          --  FROM pg
          -- WHERE ds = '${bizdate}' 
        )
    GROUP BY 
        dish_connect_stan_id,
        ds   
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
    WHERE ds = '${bizdate}' 
    ) c
ON a.store_code = c.store_code
AND a.ds = c.ds
LEFT JOIN (
    select
        to_char(date_time,"yyyymmdd") as ds,
        day_of_week
    from cmdm.dim_date_ya
    ) d 
ON a.ds = d.ds
WHERE (c.store_type = '大陆' OR city_name IN ('澳门','台湾','香港')) 
  AND a.ds >= 20230215
  AND a.store_code = '105474'
  AND a.dish_unicode = '73033'
GROUP BY 
    a.store_code
    ,c.area_city_id
    ,c.pro_id
    ,d.day_of_week
    ,a.dish_unicode
    ,a.dish_type_children_code
;

---找出西安二十店 21号 点餐下单表 青岛9度
SELECT *
FROM edw_prd.dwd_trd_order_di
WHERE ds = 20230221
AND store_code = '105474'
;
SELECT bill_no,SUM(quantity)
FROM edw_prd.dwd_trd_order_di
WHERE ds = 20230221
AND store_code = '105474'
AND dish_code = '13040033'
group by bill_no;

edw_prd.dwd_trd_order_di
SELECT bill_no,SUM(quantity),SUM(quantity*dish_price)
FROM edw_prd.dwd_trd_order_di
WHERE ds = 20230221
AND store_code = '105474'
--AND dish_code = '13040033'
AND bill_no in (SELECT bill_no
                        FROM edw_prd.dwd_trd_order_di
                        WHERE ds = 20230221
                        AND store_code = '105474'
                        AND dish_code = '13040033' )
group by bill_no;

--查看锅底下单时间和结账时间  计算就餐时间
SELECT a.bill_no
      ,person_cou,bill_money
      ,open_time
      ,order_dish_time_ex
      ,bill_time
      ,datediff(CAST(bill_time AS datetime),CAST(order_dish_time_ex AS datetime), 'mi')/60
FROM edw_prd.dwd_trd_pos_bill_di a
LEFT JOIN (SELECT bill_no,dish_name,order_dish_time_ex
            FROM edw_prd.dwd_trd_order_di
            WHERE ds = 20230221
            AND store_code = '105474'
            AND dish_type = '3'
            AND bill_no in (SELECT bill_no
                                    FROM edw_prd.dwd_trd_order_di
                                    WHERE ds = 20230221
                                    AND store_code = '105474'
                                    AND dish_code = '13040033' )) b
ON a.bill_no = b.bill_no
WHERE store_code = '105474'
AND ds = 20230221
AND a.bill_no in (SELECT bill_no
                        FROM edw_prd.dwd_trd_order_di
                        WHERE ds = 20230221
                        AND store_code = '105474'
                        AND dish_code = '13040033' )


;

--查看青岛9度头部账单内其他菜品情况
SELECT *
FROM edw_prd.dwd_trd_order_di
WHERE ds = 20230221
AND store_code = '105474'
AND bill_no in (SELECT bill_no
                        FROM edw_prd.dwd_trd_order_di
                        WHERE ds = 20230221
                        AND store_code = '105474'
                        AND dish_code = '13040033' )
;

SELECT *
FROM edw_prd.dwd_trd_pos_bill_di a
WHERE ds = 20230221
AND store_code = '105474'
AND bill_no in (SELECT bill_no
                        FROM edw_prd.dwd_trd_order_di
                        WHERE ds = 20230221
                        AND store_code = '105474'
                        AND dish_code = '13040033' )


--查看锅底下单时间和结账时间  计算就餐时间 和 酒水下单情况比较
SELECT a.bill_no
      ,person_cou,bill_money
      ,open_time
      ,order_dish_time_ex
      ,bill_time
      ,datediff(CAST(bill_time AS datetime),CAST(order_dish_time_ex AS datetime), 'mi')/60
FROM edw_prd.dwd_trd_pos_bill_di a
LEFT JOIN (SELECT bill_no,dish_name,order_dish_time_ex
            FROM edw_prd.dwd_trd_order_di
            WHERE ds = 20230221
            AND store_code = '105474'
            AND dish_type = '3'
            AND bill_no in (SELECT bill_no
                                    FROM edw_prd.dwd_trd_order_di
                                    WHERE ds = 20230221
                                    AND store_code = '105474' )) b
ON a.bill_no = b.bill_no
WHERE store_code = '105474'
AND ds = 20230221
AND a.bill_no in (SELECT bill_no
                        FROM edw_prd.dwd_trd_order_di
                        WHERE ds = 20230221
                        AND store_code = '105474' )
;



----查看超过3小时的账单内酒水信息
SELECT bill_no,dish_name,SUM(quantity)
FROM edw_prd.dwd_trd_order_di
WHERE ds = 20230221
AND store_code = '105474'
AND bill_no in ('2023022100032',
                '2023022100043',
                '2023022100166',
                '2023022100188',
                '2023022100231',
                '2023022200018',
                '2023022200028',
                '2023022200030',
                '2023022200038')
GROUP BY bill_no,dish_name
;

--判断西安整个二月份就餐时间超过3小时账单酒水下单情况
SELECT a.store_code
      ,a.store_name
      ,a.bill_no
      ,person_cou,bill_money
      ,open_time
      ,order_dish_time_ex
      ,bill_time
      ,datediff(CAST(bill_time AS datetime),CAST(order_dish_time_ex AS datetime), 'mi')/60
FROM edw_prd.dwd_trd_pos_bill_di a
LEFT JOIN (SELECT bill_no,dish_name,order_dish_time_ex,store_code
            FROM edw_prd.dwd_trd_order_di
            WHERE ds LIKE '202302%'
            --AND dish_type = '3'
            ) b
ON a.bill_no = b.bill_no
AND a.store_code = b.store_code
WHERE ds LIKE '202302%'
AND store_name LIKE '西安%' 
AND datediff(CAST(bill_time AS datetime),CAST(order_dish_time_ex AS datetime), 'mi') > 180 
;

--判断西安整个二月份就餐时间超过3小时账单酒水下单情况
--查看酒水下单数量
WITH tb as (SELECT a.store_code
                  ,a.bill_no
                  ,MAX(datediff(CAST(bill_time AS datetime),CAST(order_dish_time_ex AS datetime), 'mi')/60) AS sj
              FROM edw_prd.dwd_trd_pos_bill_di a
              LEFT JOIN (SELECT bill_no,dish_name,order_dish_time_ex,store_code
                          FROM edw_prd.dwd_trd_order_di
                          WHERE ds LIKE '202302%'
                          --AND dish_type = '3'
                          ) b
              ON a.bill_no = b.bill_no
              AND a.store_code = b.store_code
              WHERE ds LIKE '202302%'
              AND store_name LIKE '西安%' 
              AND datediff(CAST(bill_time AS datetime),CAST(order_dish_time_ex AS datetime), 'mi') > 180
              GROUP BY a.store_code,a.bill_no )
SELECT COUNT(DISTINCT a.bill_no) AS "账单数量"
      ,COUNT(DISTINCT CASE WHEN dish.dish_code IS NOT NULL THEN a.bill_no ELSE NULL END) AS "酒水下单账单数量"
      ,SUM(CASE WHEN dish.dish_code IS NOT NULL THEN quantity ELSE 0 END)/
            COUNT(DISTINCT CASE WHEN dish.dish_code IS NOT NULL THEN a.bill_no ELSE NULL END)
         AS "平均酒水数量"
FROM edw_prd.dwd_trd_order_di AS a
JOIN tb 
 ON a.bill_no = tb.bill_no
AND a.store_code = tb.store_code
LEFT JOIN (SELECT store_code,dish_code
            FROM cmdm.dim_itm_dish
           WHERE dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒')
             AND ds = 20230223
             group by store_code,dish_code
            ) AS dish 
    ON a.store_code = dish.store_code
   AND a.dish_code = dish.dish_code
WHERE ds LIKE '202302%'
;


