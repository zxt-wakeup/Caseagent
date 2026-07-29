--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-02-24 15:54:26
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_reconstitution_basedata_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,c.area_city_id
    ,c.pro_id
    ,d.day_of_week
    ,a.dish_unicode
    ,a.dish_type_children_code
    ,tab.real_qty AS table_cou_r
    ,tab.forecast_qty AS table_cou_f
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
        --AND (dish_type_children_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
        --OR dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
        AND dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒')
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
LEFT JOIN (SELECT store_code,SUM(real_qty) AS real_qty,SUM(forecast_qty) AS forecast_qty
             FROM alg_prd.ads_forecast_table_evaluation_all_di
            WHERE ds = '${bizdate}' 
              AND model='final'
              AND calc_date_t = 0
            GROUP BY store_code
              ) AS tab
ON a.store_code = tab.store_code
WHERE (c.store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
GROUP BY 
    a.store_code
    ,c.area_city_id
    ,c.pro_id
    ,d.day_of_week
    ,a.dish_unicode
    ,a.dish_type_children_code
    ,tab.real_qty
    ,tab.forecast_qty
;
