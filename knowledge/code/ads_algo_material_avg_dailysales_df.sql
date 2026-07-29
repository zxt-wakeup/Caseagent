--@exclude_input=udi.ods_chain_scm_outbound_detail_df
--odps sql 
--********************************************************************--
--创建时间:2023-02-13 16:29:21
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- WITH table AS 
--     (SELECT 
--         shop_id
--         ,shop_name
--         ,material_code
--         ,material_name
--         ,material_unit_code
--         ,material_unit
--         ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
--         AS busi_date
--         ,ABS(ROUND(SUM(NVL(change_amount,0)),2)) AS sale_quantity        
--     FROM udi.ods_chain_scm_material_change_record_df
--     WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
--     AND change_type = 'REDUCE_SALE' 
--     AND change_time 
--     BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz-7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
--     AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
--     GROUP BY 
--         shop_id
--         ,shop_name
--         ,material_code
--         ,material_name
--         ,material_unit_code
--         ,material_unit
--         ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
--     )
-- INSERT OVERWRITE TABLE alg_prd.ads_algo_material_avg_dailysales_df PARTITION (ds = '${bizdate}')
-- SELECT 
--     shop_id
--     ,shop_name
--     ,material_name
--     ,material_code
--     ,ROUND(AVG(sale_quantity),2) AS avg_dailysales_7
--     --,ROUND(SUM(sale_quantity)/7,2) AS avg_dailysales_7
--     ,material_unit
--     ,material_unit_code
--     ,CAST(TO_CHAR(GETDATE(),'yyyymmddhhmmss') AS BIGINT ) AS version
--     ,20 AS avg_hight_dailysales
--     ,10 AS avg_low_dailysales
-- FROM    
--     table
-- GROUP BY 
--     shop_id
--     ,shop_name
--     ,material_code
--     ,material_name
--     ,material_unit_code
--     ,material_unit
-- ;



WITH sale_out AS 
    (SELECT 
        shop_id
        ,a.material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,IF (DATEDIFF(TO_DATE('${today}','yyyymmdd'),IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,change_time,dateadd(change_time,-1,'dd')))>=8,2,1) AS type
        ,ABS(ROUND(SUM(NVL((change_amount* b.unit_molecule) / b.unit_denominator,0)),2)) AS sale_quantity
        ,b.material_base_unit_name,b.material_base_unit_code
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_unit_code,material_code,unit_denominator,unit_molecule,material_base_unit_code,unit_name AS material_base_unit_name 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df a 
        LEFT JOIN 
            (SELECT 
                msehi AS unit_code -- 单位编码
                ,MAX(mseht) AS unit_name -- 单位名称
            FROM udi.ods_caiwu_t006a_df 
            WHERE ds = MAX_PT('udi.ods_caiwu_t006a_df')
            AND spras = '1'
            GROUP BY msehi
            ) b 
        ON  a.material_base_unit_code = b.unit_code
        WHERE 
            ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b
    ON a.material_unit_code = b.material_unit_code
    AND a.material_code = b.material_code
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE' 
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-14}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    and IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')) !='20241231'
    GROUP BY 
        shop_id
        ,a.material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        ,IF (DATEDIFF(TO_DATE('${today}','yyyymmdd'),IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,change_time,dateadd(change_time,-1,'dd')))>=8,2,1)  
        ,b.material_base_unit_name,b.material_base_unit_code
    )
, sale_out1 AS 
    (SELECT 
        shop_id,material_code,busi_date,sale_quantity,type,material_base_unit_name,material_base_unit_code
        ,ROW_NUMBER() OVER (PARTITION By shop_id,material_code,type ORDER BY sale_quantity) rn 
    FROM 
        sale_out
    )
, sale_out2 AS 
    (SELECT 
        shop_id,material_code,busi_date,sale_quantity,type,material_base_unit_name,material_base_unit_code
        ,ROW_NUMBER() OVER (PARTITION By shop_id,material_code,type ORDER BY sale_quantity DESC) rn 
    FROM 
        sale_out
    )
, name AS
    (SELECT * FROM 
    (SELECT 
        shop_id
        ,shop_name
        ,material_code
        ,material_name
        ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY material_name) rn 
    FROM udi.ods_chain_scm_material_change_record_df 
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE' 
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-14}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    and  IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')) !='20241231'
    )
    WHERE rn = 1
    )
INSERT OVERWRITE TABLE alg_prd.ads_algo_material_avg_dailysales_df PARTITION (ds = '${bizdate}')
SELECT 
    a.shop_id
    ,a.shop_name
    ,a.material_name
    ,a.material_code
    ,ROUND(NVL(SUM(IF(b.type=1,b.sale_quantity,0))/SUM(IF(b.type=1,1,0)),0),2) AS avg_dailysales_7
    ,b.material_base_unit_name
    ,b.material_base_unit_code
    ,CAST(TO_CHAR(GETDATE(),'yyyymmddhhmiss') AS BIGINT ) AS version
    ,ROUND(SUM(IF(c.rn<=3,c.sale_quantity,0))/6,2) AS avg_dailysales_high
    ,ROUND(SUM(IF(b.rn<=4,b.sale_quantity,0))/8,2) AS avg_dailysales_low
FROM 
    name a 
INNER JOIN
    sale_out1 b
ON a.shop_id = b.shop_id
AND a.material_code = b.material_code
INNER JOIN 
    sale_out2 c
ON a.shop_id = c.shop_id
AND a.material_code = c.material_code
AND b.rn = c.rn 
AND b.type = c.type
GROUP BY 
    a.shop_id
    ,a.shop_name
    ,a.material_name
    ,a.material_code
    ,b.material_base_unit_name
    ,b.material_base_unit_code
;