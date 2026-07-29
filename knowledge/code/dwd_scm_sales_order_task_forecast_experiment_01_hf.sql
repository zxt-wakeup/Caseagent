--odps sql 
--********************************************************************--
--创建时间:2023-08-14 17:16:20
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dwd_scm_sales_order_task_forecast_hf PARTITION (ds)
SELECT  shop_id
        ,shop_name
        ,material_code
        ,material_name
        ,source_code
        ,recommend
        ,recommend_unit
        ,'' AS recommend_unit_code
        ,bussiness_type
        ,version
        ,deliver_date
        ,'${today}'
FROM    alg_prd.ods_feishu_material_recommend_check_di
WHERE   hs = '${today}'
AND     check_status = '已核查'
AND type = 'experiment01'
AND status IN ('0','3')
UNION ALL 
SELECT 
    a.shop_id
    ,a.shop_name
    ,material_code
    ,material_name
    ,source_code
    ,recommend
    ,recommend_unit
    ,'' AS recommend_unit_code
    ,bussiness_type
    ,version
    ,deliver_date
    ,'${today}'
FROM 
    (SELECT  
        a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.source_code
        ,a.recommend
        ,a.recommend_unit
        ,a.bussiness_type
        ,a.version
        ,a.deliver_date
        ,b.material_replace_code
    FROM    alg_prd.ods_feishu_material_recommend_check_di a
    INNER JOIN 
        (SELECT 
            material_code,MAX(material_replace_code) AS material_replace_code
        FROM alg_prd.src_algo_material_recommend_replace_df
        WHERE ds = MAX_PT ('alg_prd.src_algo_material_recommend_replace_df')
        GROUP BY material_code
        ) b
    ON a.material_code = b.material_code
    WHERE   a.hs = '${today}'
    AND a.type = 'experiment01'
    ) a 
INNER JOIN 
    (SELECT 
    a.shop_id,a.shop_name,b.material_replace_code
    ,SUM(IF(a.status IN (0,3),1,0)) AS flag
FROM 
    (SELECT  
        shop_id
        ,shop_name
        ,status
        ,material_code
    FROM    alg_prd.ods_feishu_material_recommend_check_di
    WHERE   hs = '${today}'
    AND     check_status = '已核查'
    AND type = 'experiment01'
    ) a 
INNER JOIN 
    (SELECT 
        material_code,MAX(material_replace_code) AS material_replace_code
    FROM alg_prd.src_algo_material_recommend_replace_df
    WHERE ds = MAX_PT ('alg_prd.src_algo_material_recommend_replace_df')
    GROUP BY material_code
    ) b   
ON  a.material_code = b.material_code
GROUP BY 
    a.shop_id,a.shop_name,b.material_replace_code
HAVING 
    SUM(IF(a.status IN (0,3),1,0)) = 0
    ) b 
ON a.material_replace_code = b.material_replace_code AND a.shop_id = b.shop_id
;


INSERT OVERWRITE TABLE alg_prd.alg_backflow_flag PARTITION (type = 'scm_sales_order_task_forecast')
SELECT 
    'scm_sales_order_task_forecast' AS key
    ,CAST(version AS bigint) AS value
FROM 
    alg_prd.dwd_scm_sales_order_task_forecast_hf
WHERE 
    ds = '${today}'
GROUP BY
    version
;
