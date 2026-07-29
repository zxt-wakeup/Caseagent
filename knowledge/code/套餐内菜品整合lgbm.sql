--odps sql 
--********************************************************************--
--创建时间:2023-02-06 09:58:47
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH pg AS (
    SELECT 
        a.dish_connect_stan_id,                           	--菜品主键
        a.saleQuantity-a.retreatQuantity-a.freeQuantity-a.giftQuantity 					AS pay_quantity,   --实收数量
        replace(a.busi_date,'-','') 	AS ds
    from
    (
        SELECT dish_connect_stan_id
            , SUM(quantity) 											AS saleQuantity
            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
            , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
            , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
            , busi_date
            ,ds
            ,store_code
            , COALESCE(actual_price,dish_price) 						AS dish_price
            , dish_full_name
        FROM edw_prd.dwd_trd_order_di 
        where ds = '${bizdate}' 
            and is_combo_detail = 'Y' --只取套餐明细数据
            AND dish_type IN ('1', '3', '4') 
            AND pos_id IN(
                SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2'
            )
        GROUP BY dish_connect_stan_id,ds,store_code,busi_date,COALESCE(actual_price,dish_price),dish_full_name
    ) a
)
SELECT
        dish_connect_stan_id
        ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
        ,ds
    FROM 
        pg
    WHERE 
        ds = '${bizdate}' 
    GROUP BY 
        dish_connect_stan_id,ds   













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
    FROM edw_prd.dws_trd_dish_sale_shop_di
    WHERE ds = '${bizdate}' 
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
GROUP BY 
    a.store_code
    ,c.area_city_id
    ,c.pro_id
    ,d.day_of_week
    ,a.dish_unicode
    ,a.dish_type_children_code
;





SELECT version
 FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE ds = '20230219'
  AND model = 'final'
  AND calc_date_t = '0'
  AND store_code = '100644'
;

SELECT version
 FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE ds = '20230219'
  AND model = 'final'
  AND calc_date_t = '1'
  AND store_code = '100644'
;

SELECT calc_date_t,version,count(1)
 FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE ds = '20230219'
  AND model = 'lgbm'
  AND store_code = '100644'
group by calc_date_t,version
;


-----------------------------------------------
SELECT datediff(TO_DATE('${bizdate}','yyyymmdd'), TO_DATE('${bizdate}','yyyymmdd'), 'dd')

SELECT 
     pred.version
    ,pred.calc_date_t
    ,pred.forecast_date
FROM (
    SELECT 
        store_code,
        dish_unicode,
        forecast_date,
        forecast_qty,
        calc_log,
        version,
        source,
        ds
        ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS calc_date
        ,datediff(TO_DATE('${bizdate}','yyyymmdd'), TO_DATE(ds,'yyyymmdd'), 'dd') AS calc_date_t
    FROM alg_prd.dws_forecast_dish_sale_result_di 
    WHERE 
        ds >= '${bizdate8}'
    AND ds <= '${bizdate}' 
    AND forecast_date > '${bizdate}'
    AND store_code = '100644'
    AND dish_unicode = '10004'
    ) pred --预测
LEFT JOIN (SELECT store_code
                 ,dish_unicode
                 ,sale_quantity
                 ,ds
           FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di --原始13类菜品
           WHERE ds = '${bizdate}' 
           UNION
           SELECT store_code
                 ,dish_unicode
                 ,sale_quantity
                 ,ds
           FROM alg_prd.ods_forecast_dish_sale_pocket_basedata_di  --兜底全部菜品
           WHERE ds = '${bizdate}' 
           ) real
ON pred.store_code = real.store_code
AND pred.dish_unicode = real.dish_unicode
AND pred.forecast_date = real.ds
JOIN(
    SELECT 
        DISTINCT 
        store_code
        ,dish_code
        ,dish_name
        ,NVL(dish_unicode,dish_code) AS dish_unicode --无菜品唯一编码时用菜品编码代替
        ,case 
            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567' 
            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
            when dish_type_children_name = '饮料' then '1301' 
            else dish_type_children_code 
        end as dish_type_children_code
        ,case 
            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
            when dish_type_children_name = '饮料' then '饮料' 
            else dish_type_children_name 
        end as dish_type_children_name
    FROM cmdm.dim_itm_dish
    WHERE ds = '${bizdate}'
    AND is_delete = 'N' 
    AND is_sale = 'Y'
    ) item 
ON pred.store_code = item.store_code
AND REPLACE(pred.dish_unicode,'pg_','') = item.dish_unicode
WHERE pred.store_code = '100644'
AND pred.forecast_date >= NVL(pred.calc_date,TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd'))
--AND pred.store_code = '120441'
AND pred.forecast_date = '20230218'
group by  pred.version,pred.calc_date_t,pred.forecast_date
;



SELECT 
        store_code,
        dish_unicode,
        forecast_date,
        forecast_qty,
        calc_log,
        version,
        source,
        ds
        ,TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd') AS calc_date
        ,datediff(TO_DATE('${bizdate}','yyyymmdd'), TO_DATE(ds,'yyyymmdd'), 'dd') AS calc_date_t
    FROM alg_prd.dws_forecast_dish_sale_result_di 
    WHERE 
        ds >= '${bizdate8}'
    AND ds <= '${bizdate}' 
    AND forecast_date >= '${bizdate}'
    AND store_code = '100644'
    AND dish_unicode = '04293'
;
SELECT ds,forecast_date
    FROM alg_prd.dws_forecast_dish_sale_result_di 
WHERE ds = 20230219
group by ds,forecast_date
;



SELECT store_code,dish_unicode,forecast_date,forecast_qty,source,calc_log,version
            FROM alg_prd.dwd_forecast_dish_sale_model_di



SELECT * FROM uat.c_xiao_dou_20230219;

SELECT *
FROM alg_prd.dwd_algo_material_grading_wi
WHERE ws = 20230219
  AND shop_name LIKE '%北京四十五%'
;
