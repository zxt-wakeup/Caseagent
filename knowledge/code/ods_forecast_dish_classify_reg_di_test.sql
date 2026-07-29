--odps sql 
--********************************************************************--
--创建时间:2022-11-22 10:39:48
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

 WITH store_dish_data AS (
    SELECT
        b.store_code
        ,a.dish_type_children_code
        ,a.dish_type_children_name
        ,a.dish_unicode
        ,b.ds
        ,SUM(b.sale_quantity) as sale_quantity
    FROM (
        SELECT 
            a.store_code,
            a.mdm_dish_id,
            b.sale_quantity,
            a.ds
        FROM cmdm.dim_itm_dish a
        LEFT JOIN (
            SELECT
                dish_connect_stan_id
                ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
                ,ds
            FROM edw_prd.dws_trd_dish_sale_shop_di
            WHERE ds >='20210901'
            AND ds <= '${bizdate}'
            GROUP BY dish_connect_stan_id,ds
            )b 
        ON a.mdm_dish_id = b.dish_connect_stan_id
        AND a.ds = b.ds
        WHERE a.ds >='20210901'
        AND a.ds <= '${bizdate}'
        -- and a.mdm_dish_id='465a49774a1546e5baab2797e93968aa-0df03430928340248898fada4e96ecdc-DFD6508AD4000000A00000000014001D'
        AND a.is_sale = 'Y'
        AND a.is_delete = 'N'
        and a.store_code is not null
        and a.dish_unicode is not null
        ) b
    LEFT JOIN(
        SELECT 
            mdm_dish_id,
            dish_type_children_code,
            dish_type_children_name,
            dish_unicode,
            dish_type,
            store_code
        from cmdm.dim_itm_dish
        where ds = '${bizdate}'
        and store_code is not null
        and dish_unicode is not null
        ) a 
    on a.mdm_dish_id = b.mdm_dish_id
    AND a.store_code = b.store_code
    where a.dish_type IN ('1','2')
    and b.store_code in (select distinct store_code from cmdm.dim_pub_store_basic b where ds='${bizdate}' and store_type='大陆')
    AND (a.dish_type_children_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
    OR a.dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
    group by b.store_code,a.dish_type_children_code,a.dish_type_children_name,a.dish_unicode,b.ds
)
,

dish3 as (
    SELECT 
        dish_unicode,
        dish_type_children_code,
        dish_type_children_name,
        sale_quantity,
        row_number() over(partition by dish_unicode order by sale_quantity desc) as rn
    FROM (
        SELECT 
            dish_unicode,
            dish_type_children_code,
            dish_type_children_name,
            sale_quantity,
            row_number() over(partition by dish_unicode order by sale_quantity desc) as rn
        FROM (
            SELECT 
                dish_unicode,
                dish_type_children_code,
                dish_type_children_name,
                sum(nvl(sale_quantity,0)) as sale_quantity
            FROM store_dish_data
            GROUP BY 
                dish_unicode,
                dish_type_children_code,
                dish_type_children_name
            ) a 
        ) b
    WHERE rn=1
)


,
store_data AS (
    SELECT
        store_code
        ,area_city_id
        ,area_level
        ,pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM cmdm.dim_pub_store_basic
    WHERE ds = '${bizdate}'
    AND store_type='大陆'
),
ds_data AS (
    select
        to_char(date_time,"yyyymmdd") as ds,
        day_of_week
    from cmdm.dim_date_ya
),
base_data AS (
    SELECT
        store_dish_data.store_code
        ,store_dish_data.ds
        ,case 
            when store_dish_data.dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567'
            when dish3.dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
            when dish3.dish_type_children_name = '饮料' then '1301' 
            else dish3.dish_type_children_code 
        end as dish_type_children_code
        ,sum(nvl(store_dish_data.sale_quantity,0)) as qty
    FROM store_dish_data
    LEFT JOIN (
        SELECT * FROM uat.dish3_temp_zpy
        WHERE ds='${bizdate}'
    ) dish3
    ON store_dish_data.dish_unicode = dish3.dish_unicode
    WHERE dish3.dish_unicode IS NOT NULL 
    GROUP BY store_dish_data.store_code,store_dish_data.ds
    ,case 
            when store_dish_data.dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567'
            when dish3.dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
            when dish3.dish_type_children_name = '饮料' then '1301' 
            else dish3.dish_type_children_code 
        end
),
order_data AS (
    select
        base_data.store_code
        ,store_data.area_city_id
        ,store_data.area_level
        ,store_data.pro_id
        ,store_data.mj
        ,base_data.dish_type_children_code                                                                                                                                                                                                                                                                                                                                                                                                                        
        ,ds_data.day_of_week
        ,base_data.ds
        ,base_data.qty
    FROM base_data
    JOIN ds_data 
    ON base_data.ds = ds_data.ds
    JOIN store_data 
    ON base_data.store_code = store_data.store_code
)
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_classify_reg_di_test PARTITION (ds)
select 
    store_code               --门店编码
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
