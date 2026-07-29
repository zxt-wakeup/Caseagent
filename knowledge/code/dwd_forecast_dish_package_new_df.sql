--odps sql 
--********************************************************************--
--创建时间:2025-11-18 15:57:35
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE IF NOT EXISTS argo_2.dwd_forecast_dish_package_new_df(
    pos_store_id STRING COMMENT 'pos门店id',
    store_code STRING COMMENT '门店编码',
    adb_time STRING COMMENT '业务日期',
    act_dish_code STRING COMMENT '套餐菜品编码',
    act_dish_name STRING COMMENT '套餐菜品名称',
    dish_unicode STRING COMMENT '菜品唯一编码',
    dish_code STRING COMMENT '菜品编码',
    dish_name STRING COMMENT '菜品名称',
    dish_type_children_code STRING COMMENT '菜品小类编码',
    dish_type_children_name STRING COMMENT '菜品小类名称',
    area_city_id STRING COMMENT '城市id',
    pro_id STRING COMMENT '省份id',
    real_qty STRING COMMENT '实际销量'
) 
PARTITIONED BY (ds STRING,
	 `type` STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品销量预测_套餐活动基础表_NEW');

-----追加套餐内菜品信息
-------套餐和套餐内菜品的对应关系
WITH pg AS (
    SELECT   t_parent.dish_code AS act_dish_code
        ,t_parent.dish_name AS act_dish_name
        ,t_child.dish_connect_stan_id
        ,t_child.pos_store_id
        ,t_child.ds
        ,t_child.saleQuantity-t_child.retreatQuantity-t_child.freeQuantity-t_child.giftQuantity AS real_qty   --实收数量
    FROM (
        SELECT order_dish_id -- parent_id
                ,dish_code -- 菜品编码
                ,MAX(dish_name) AS dish_name -- 菜品名称
                ,ds
        FROM edw_prd.dwd_trd_order_di 
        WHERE ds = '${bizdate}'
        AND dish_type = '4'
            AND pos_id IN(SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2')
        GROUP BY order_dish_id,dish_code,ds
    ) AS t_parent
    INNER JOIN(
        SELECT a.parent_id -- 父类id
            ,a.dish_connect_stan_id
            ,a.pos_store_id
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
            ,a.pos_store_id
            ,a.ds
        UNION
        SELECT a.parent_id -- 父类id
            ,b.dish_connect_stan_id
            ,b.pos_store_id
            ,b.ds
            , SUM(b.quantity) 											    AS saleQuantity
            , SUM(if(b.dish_abnormal_status = 'retreat', b.quantity, 0)) 	    AS retreatQuantity
            , SUM(if(b.dish_abnormal_status = 'freeCharge', b.quantity, 0))   AS freeQuantity
            , SUM(if(b.dish_abnormal_status = 'gift', b.quantity, 0)) 		AS giftQuantity 
        FROM edw_prd.dwd_trd_order_di AS a
        LEFT JOIN edw_prd.dwd_trd_order_di AS b  
        ON a.order_dish_id = b.parent_id
            AND a.pos_store_id = b.pos_store_id 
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
                ,b.pos_store_id
                ,b.ds
    )t_child
    ON t_parent.order_dish_id = t_child.parent_id
    AND t_parent.ds = t_child.ds
)
-- ,new_old_store as (
--     select store_code,store_old_code,pos_store_id
--     from argo_2.ads_algo_gyl_base_organization_day_df
--     where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
-- )


INSERT OVERWRITE TABLE argo_2.dwd_forecast_dish_package_new_df PARTITION (ds = '${bizdate}',type = 'details')
SELECT a.pos_store_id
    ,c.store_code                     --门店编码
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
        pos_store_id,store_code,mdm_dish_id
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
-- left join new_old_store d
-- on a.pos_store_id = d.pos_store_id
GROUP BY 
    a.pos_store_id
    ,c.store_code
    ,a.dish_code
    ,a.dish_type_children_code
    ,a.dish_unicode
    ,a.ds
    ,b.act_dish_code
    ,c.area_city_id
    ,c.pro_id
;
