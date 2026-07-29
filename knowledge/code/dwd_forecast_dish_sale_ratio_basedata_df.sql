--@exclude_input=argo_2.src_yc_shop_hf
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2025-11-18 15:16:33
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE IF NOT EXISTS argo_2.dwd_forecast_dish_sale_ratio_basedata_df(
	pos_store_id STRING COMMENT 'pos门店id',
    store_code STRING COMMENT '门店ID',
    area_city_id STRING COMMENT '城市ID',
    pro_id STRING COMMENT '省份ID',
    day_of_week STRING COMMENT '星期几',
    dish_unicode STRING COMMENT '菜品唯一编码',
    dish_type_children_code STRING COMMENT '菜品小类编码',
    sale_quantity BIGINT COMMENT '销量'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品销量占比预测源数据(算法)');

INSERT OVERWRITE TABLE argo_2.dwd_forecast_dish_sale_ratio_basedata_df PARTITION (ds = '${bizdate}')
SELECT 
    a.pos_store_id
    ,a.store_code
    ,c.area_city_id
    ,c.pro_id
    ,d.day_of_week
    ,a.dish_unicode
    ,a.dish_type_children_code
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity 
FROM (
    SELECT 
        a.pos_store_id,
        a.store_code,
        a.mdm_dish_id,
        a.dish_type_children_code,
        a.dish_type_children_name,
        b.dish_unicode,
        a.ds
    FROM (
        SELECT
            pos_store_id,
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
        AND dish_type_children_code IS NOT NULL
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
    FROM (SELECT dish_connect_stan_id,NVL(pay_quantity,0) + NVL(free_quantity,0) + NVL(gift_quantity,0) AS pay_quantity,ds 
            FROM edw_prd.dws_trd_dish_sale_shop_di
           WHERE ds = '${bizdate}' 
        )
    GROUP BY 
        dish_connect_stan_id,
        ds   
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
LEFT JOIN (
    SELECT 
        pos_store_id,
        store_code,
        decode(t1.city_name,'中国澳门','820000','中国台湾','710000','中国香港','810000',t2.city_code) as area_city_id,
        decode(t1.city_name,'中国澳门','820000','中国台湾','710000','中国香港','810000',t1.prov_code) as pro_id,
        if(t1.nation_code='CHN','大陆','非大陆') as store_type,
        t1.city_name,
        t1.ds
    FROM argo_2.ads_algo_gyl_base_organization_day_df t1
    JOIN argo_2.src_yc_shop_hf t2
    on t1.pos_store_id = t2.pos_id
        and t2.ds = MAX_PT('argo_2.src_yc_shop_hf')
    WHERE t1.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
) c
ON a.pos_store_id = c.pos_store_id
-- AND a.ds = c.ds
LEFT JOIN (
    select
        to_char(date_time,"yyyymmdd") as ds,
        day_of_week
    from cmdm.dim_date_ya
    ) d 
ON a.ds = d.ds
WHERE (c.store_type = '大陆' OR city_name IN ('中国澳门','中国台湾','中国香港'))
GROUP BY 
    a.pos_store_id
    ,a.store_code
    ,c.area_city_id
    ,c.pro_id
    ,d.day_of_week
    ,a.dish_unicode
    ,a.dish_type_children_code
;
