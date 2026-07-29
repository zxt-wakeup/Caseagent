--odps sql 
--********************************************************************--
--创建时间:2024-01-26 10:00:21
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH main_data AS 
    (SELECT 
        shop_id,material_code,shop_name,material_name
    FROM 
        alg_prd.dwd_scm_sales_order_task_forecast_hf
    WHERE 
        ds = '2024012512'
    GROUP BY 
        shop_id,material_code,shop_name,material_name
    )
,sell1_new AS --节假日修正高低峰
    (SELECT 
        shop_id,material_code,avg_hight_dailysales,avg_low_dailysales,ds,material_unit_code,material_unit
    FROM 
        alg_prd.ads_algo_material_avg_dailysales_fix_df 
    WHERE 
        ds >= '20240119'
    )
,real_out AS 
    (SELECT  
        shop_id
        ,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
        ,ROUND(SUM(NVL(change_amount,0)),2) AS sale_quantity
    FROM    udi.ods_chain_scm_material_change_record_df
    WHERE   ds = MAX_PT("udi.ods_chain_scm_material_change_record_df") 
    AND change_type = 'REDUCE_SALE' 
    AND change_time BETWEEN '2024-01-19 08:00:00' AND '2024-01-26 08:00:00'
    GROUP BY shop_id
            ,material_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd'))
    )

SELECT 
    a.shop_name
    ,a.material_code
    ,a.material_name
    ,IF(WEEKDAY(TO_DATE(b.ds,'yyyymmdd')) >= 4,avg_hight_dailysales,avg_low_dailysales) AS 高低峰数据
    ,ABS(NVL(sale_quantity,0)) AS 实际出库
    ,IF(WEEKDAY(TO_DATE(b.ds,'yyyymmdd')) >= 4,avg_hight_dailysales,avg_low_dailysales) - ABS(NVL(sale_quantity,0)) AS 差异
    ,material_unit_code,material_unit
FROM 
    main_data a 
LEFT JOIN 
    sell1_new b  
ON  a.shop_id = b.shop_id AND a.material_code = b.material_code 
LEFT JOIN 
    real_out c  
ON  b.shop_id = c.shop_id AND b.material_code = c.material_code AND b.ds = c.busi_date
;

