--odps sql 
--********************************************************************--
--创建时间:2022-09-21 15:55:07
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_basedata_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,a.dish_unicode
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
FROM 
    (SELECT
        store_code,dish_unicode,mdm_dish_id,ds
    FROM cmdm.dim_itm_dish
    WHERE dish_type IN ('1','2')
    AND is_delete = 'N'
    AND is_sale = 'Y'
    AND ds = '${bizdate}'
    AND store_code is NOT NULL 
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
GROUP BY 
    a.store_code
    ,a.dish_unicode
    ,a.ds
;