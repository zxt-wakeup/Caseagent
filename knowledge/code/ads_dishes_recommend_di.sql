--odps sql 
--********************************************************************--
--创建时间:2022-11-24 10:39:30
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH 
--近一天销量
  store_dish_data AS (
    --近一天销量
    SELECT
    a.store_code
    ,a.dish_type_parent_code
    ,a.dish_unicode
    ,a.ds
    ,SUM(b.sale_quantity) as sale_quantity
    ,'1' AS qty_dt
    FROM
    cmdm.dim_itm_dish a
    LEFT JOIN 
        (SELECT
            dish_connect_stan_id
            ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
            ,ds
        FROM 
            edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds = '${yestdate}' 
        GROUP BY dish_connect_stan_id,ds   
        ) b
    ON a.ds = b.ds 
    AND a.mdm_dish_id = b.dish_connect_stan_id
    WHERE a.ds = '${yestdate}'
     AND a.dish_type IN ('1','2')
     AND a.is_sale = 'Y'
     AND a.is_delete = 'N'
    group by a.store_code,a.dish_type_parent_code,a.dish_unicode,a.ds
    --近7天销量
    UNION ALL
    SELECT
    a.store_code
    ,a.dish_type_parent_code
    ,a.dish_unicode
    ,a.ds
    ,SUM(b.sale_quantity) as sale_quantity
    ,'7' AS qty_dt
    FROM
    cmdm.dim_itm_dish a
    LEFT JOIN 
        (SELECT
            dish_connect_stan_id
            ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
            ,ds
        FROM 
            edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds <= '${yestdate}' 
          AND ds > '${yestdate_7}' 
        GROUP BY dish_connect_stan_id,ds   
        ) b
    ON a.mdm_dish_id = b.dish_connect_stan_id
    WHERE a.ds = '${yestdate}' 
     AND a.dish_type IN ('1','2')
     AND a.is_sale = 'Y'
     AND a.is_delete = 'N'
    group by a.store_code,a.dish_type_parent_code,a.dish_unicode,a.ds
    --近30天销量
    UNION ALL
    SELECT
    a.store_code
    ,a.dish_type_parent_code
    ,a.dish_unicode
    ,a.ds
    ,SUM(b.sale_quantity) as sale_quantity
    ,'30' AS qty_dt
    FROM
    cmdm.dim_itm_dish a
    LEFT JOIN 
        (SELECT
            dish_connect_stan_id
            ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
            ,ds
        FROM 
            edw_prd.dws_trd_dish_sale_shop_di
        WHERE ds <= '${yestdate}' 
     AND ds > '${yestdate_30}' 
        GROUP BY dish_connect_stan_id,ds   
        ) b
    ON a.mdm_dish_id = b.dish_connect_stan_id
    WHERE a.ds = '${yestdate}'
     AND a.dish_type IN ('1','2')
     AND a.is_sale = 'Y'
     AND a.is_delete = 'N'
    group by a.store_code,a.dish_type_parent_code,a.dish_unicode,a.ds
  ),
  store_data AS (
    SELECT
    store_code
    ,area_city_id
    ,area_level
    ,pro_id
    FROM
    cmdm.dim_pub_store_basic
    WHERE
    ds = '${yestdate}'
    AND store_type='大陆'
  ),
  order_data AS (
    select
    base_data.store_code
    ,store_data.area_city_id
    ,base_data.dish_type_parent_code
    ,base_data.dish_unicode
    ,base_data.ds
    ,base_data.sale_quantity AS qty
    ,base_data.qty_dt
    FROM
    store_dish_data AS base_data
    JOIN store_data 
        ON base_data.store_code = store_data.store_code
    WHERE base_data.sale_quantity > 0

  )
INSERT OVERWRITE TABLE alg_prd.ads_dishes_recommend_di PARTITION (ds= '${today}',qty_dt)
select store_code               --门店编码
      ,area_city_id             --城市编码
      ,dish_type_parent_code  --菜品小类编码
      ,dish_unicode  --菜品编码
      ,ds                       AS adb_time   --业务时间
      ,qty                      --菜品数量
      ,GETDATE() AS  etl_time
      ,qty_dt
  from order_data 
  --order by store_code,dish_type_parent_code,ds
  --WHERE store_code = '120113'
  ;

