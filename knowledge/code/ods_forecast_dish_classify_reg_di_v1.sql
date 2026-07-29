--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2022-08-22 14:04:14
--创建者:刘杰 
--所属主题：(例如：算法)
--功能说明：菜品分类预测——字典表
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_forecast_dish_classify_reg_di_v1
-- (
--     store_code                  STRING   COMMENT '门店编码',
--     area_city_id                  STRING   COMMENT '城市编码',
--     area_level                  STRING   COMMENT '城市等级',
--     pro_id                  STRING   COMMENT '省份id',
--     mj                  STRING   COMMENT '是否美甲',
--     dish_type_children_code                  STRING   COMMENT '菜品分类编码',
--     day_of_week                  STRING   COMMENT '周几(0-7,0对应周天)',
--     adb_time                  STRING   COMMENT '业务时间',
-- 	qty						  bigint   COMMENT '销量'
-- ) 
-- COMMENT '菜品分类预测基础数据表_增加菜品分类字典表'
-- PARTITIONED BY
-- (
--     ds                  STRING  
-- );


WITH store_dish_data AS 
    (SELECT
        b.store_code
        ,b.dish_type_children_code
        ,b.dish_type_children_name
        ,'${bizdate}' AS ds
        ,SUM(NVL(a.sale_quantity,0)) as sale_quantity
    FROM
        (SELECT
            dish_connect_stan_id
            ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
            ,ds
        FROM 
            edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds = '${bizdate}' 
        GROUP BY dish_connect_stan_id,ds   
        ) a 
    RIGHT JOIN 
        (SELECT 
            mdm_dish_id,dish_type_children_code,dish_type_children_name,store_code
        FROM 
            alg_prd.dwd_forecast_itm_dish_df 
        WHERE ds = max_pt('alg_prd.dwd_forecast_itm_dish_df')
        AND (dish_type_children_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
		OR dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
        ) b
    ON  a.dish_connect_stan_id = b.mdm_dish_id
    group by b.store_code,b.dish_type_children_code,b.dish_type_children_name,a.ds
  )
,store_data AS 
    (SELECT
        store_code
        ,CASE 
        WHEN country_name = '中国台湾' THEN '710000' 
        WHEN country_name = '中国香港' THEN '810000' 
        WHEN country_name = '中国澳门' THEN '820000' 
        ELSE area_city_id END area_city_id
    ,CASE WHEN country_name IN ('中国台湾','中国香港','中国澳门') THEN '一线城市' ELSE area_level END area_level
    ,CASE 
        WHEN country_name = '中国台湾' THEN '710000' 
        WHEN country_name = '中国香港' THEN '810000' 
        WHEN country_name = '中国澳门' THEN '820000' 
        ELSE pro_id END pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = '${bizdate}'
    AND (store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
    
    )
,ds_data AS 
    (select
    to_char(date_time,"yyyymmdd") as ds,
    day_of_week
    from cmdm.dim_date_ya
    )
,base_data AS 
    (SELECT
        store_dish_data.store_code
        ,store_dish_data.ds
        ,case 
            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567'
            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
            when dish_type_children_name = '饮料' then '1301' 
            else dish_type_children_code 
            end 
        as dish_type_children_code
        ,sum(nvl(store_dish_data.sale_quantity,0)) as qty
    FROM
        store_dish_data
    GROUP BY
        store_dish_data.store_code
        ,store_dish_data.ds
        ,case 
            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567'
            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
            when dish_type_children_name = '饮料' then '1301' 
        else dish_type_children_code end
    )
,order_data AS 
    (SELECT 
        base_data.store_code
        ,store_data.area_city_id
        ,store_data.area_level
        ,store_data.pro_id
        ,store_data.mj
        ,base_data.dish_type_children_code                                                                                                                                                                                                                                                                                                                                                                                                                        
        ,ds_data.day_of_week
        ,base_data.ds
        ,base_data.qty
    FROM
        base_data
    JOIN 
        ds_data 
    ON  base_data.ds = ds_data.ds
    JOIN 
        store_data 
    ON  base_data.store_code = store_data.store_code
  )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_classify_reg_di_v1 PARTITION (ds)
select store_code               --门店编码
      ,area_city_id             --城市编码
      ,area_level               --城市级别
      ,pro_id                   --省份id
      ,mj                       --是否有美甲
      ,dish_type_children_code  --菜品小类编码
      ,day_of_week              --周几 周天为0
      ,ds                       AS adb_time   --业务时间
      ,qty                      --菜品数量
      ,ds
  from order_data 
  ;

