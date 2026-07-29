--odps sql 
--********************************************************************--
--create time:2025-10-10 16:32:42
--********************************************************************--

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
            argo_2.dwd_jxc_scm_material_unit_base_df a 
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
            ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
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
INSERT OVERWRITE TABLE argo_2.dwd_algo_material_avg_dailysales_df PARTITION (ds = '${bizdate}')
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



-- CREATE TABLE IF NOT EXISTS argo_2.dwd_algo_material_avg_dailysales_df(
-- 	shop_id STRING COMMENT 'pos门店编码',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 avg_dailysales_7 DOUBLE COMMENT '七日均销',
-- 	 material_unit STRING COMMENT '物料单位',
-- 	 material_unit_code STRING COMMENT '物料单位编码',
-- 	 `version` BIGINT COMMENT '版本',
-- 	 avg_hight_dailysales DOUBLE COMMENT '高峰销量',
-- 	 avg_low_dailysales DOUBLE COMMENT '低峰销量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='门店物料七日均销数据');