--odps sql 
--********************************************************************--
--创建时间:2023-01-31 17:00:31
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_pocket_basedata_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code,a.mdm_dish_id
    ,a.dish_unicode
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
    ,MAX(c.person_cou) AS person_cou
FROM 
    (SELECT
        store_code,NVL(dish_unicode,dish_code) AS dish_unicode,mdm_dish_id,ds
    FROM cmdm.dim_itm_dish
    WHERE is_delete = 'N'
    AND is_sale = 'Y'
    AND ds = '${bizdate}'
    ) a 
LEFT JOIN 
    (SELECT
        dish_connect_stan_id
        ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
        ,ds
    FROM 
        edw_prd.dws_trd_dish_sale_shop_di
    WHERE 
        ds = '${bizdate}' 
    GROUP BY 
        dish_connect_stan_id,ds   
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
LEFT JOIN 
    (SELECT 
        store_code
        ,busi_date
        ,ds
        ,SUM(nvl(person_cou,0)) as person_cou
    FROM edw_prd.dwd_trd_pos_bill_di  
    WHERE ds = '${bizdate}'
    and pay_status = '2'
    GROUP BY 
        store_code
        ,busi_date
        ,ds) c 
ON a.ds = c.ds 
AND a.store_code = c.store_code
WHERE a.store_code = '102365'
GROUP BY 
    a.store_code
    ,a.dish_unicode
    ,a.ds
    ,a.mdm_dish_id
;

SELECT *
FROM alg_prd.ods_forecast_dish_sale_basedata_di
WHERE ds = 20230130
  AND store_code = '102365'
;

SELECT ds
        ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
    FROM 
        edw_prd.dws_trd_dish_sale_shop_di
    WHERE 
        ds >= '${bizdate}' 
    AND dish_code = '1000000132'
GROUP BY ds

    AND dish_connect_stan_id IN ('596B55F94E144514000163E304446000-C133535B5C000000A60000000016E000'
                                ,'596B7724A6144514000163E304446000-C133535B5C000000A60000000016E000'
                                ,'596C6BD1702CD80A000163E304446000-C133535B5C000000A60000000016E000')

SELECT *
    FROM 
        edw_prd.dws_trd_dish_sale_shop_di
    WHERE 
        ds >= '${bizdate}'   
    AND dish_connect_stan_id IN ('596B55F94E144514000163E304446000-C133535B5C000000A60000000016E000'
                                ,'596B7724A6144514000163E304446000-C133535B5C000000A60000000016E000'
                                ,'596C6BD1702CD80A000163E304446000-C133535B5C000000A60000000016E000')

SELECT *
    FROM cmdm.dim_itm_dish
    WHERE ds = '${bizdate}'
  --AND store_code = '102365'
    AND mdm_dish_id = '596B55F94E144514000163E304446000-C133535B5C000000A60000000016E000'
  AND dish_code = '102365'
  ;
  
SELECT *
    FROM udi.ods_pcm_pro_dish_df
    WHERE ds >= '${bizdate}'
  --AND store_code = '102365'
  AND dish_code = '1000000132'
  ;


  