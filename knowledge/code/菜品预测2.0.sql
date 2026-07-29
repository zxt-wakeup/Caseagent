--odps sql 
--********************************************************************--
--创建时间:2023-06-28 14:37:16
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- set odps.sql.session.resources=forecast_dish_classify_features.py;

WITH tb AS 
(SELECT 
        shop_id
        ,a.material_code
        ,MAX(material_name) AS material_name
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,ABS(ROUND(SUM(NVL((change_amount* b.unit_molecule) / b.unit_denominator,0)),2)) AS sale_quantity
        ,b.material_base_unit_name,b.material_base_unit_code,a.ds
        ,IF(WEEKDAY(TO_DATE(
                        IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                        ,'yyyymmdd')) >= 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'周末','工作日') AS day_type
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_unit_code,material_code,unit_denominator,unit_molecule,material_base_unit_code,unit_name AS material_base_unit_name 
        FROM 
            edw_prd.dws_itm_scm_material_unit_conversion_df a 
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
            ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
        ) b
    ON a.material_unit_code = b.material_unit_code
    AND a.material_code = b.material_code
    INNER JOIN 
        (SELECT date_time,holiday_type FROM cmdm.dim_date_ya) c 
    ON TO_DATE(a.ds,'yyyymmdd') = c.date_time
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE' 
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('20230611','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    AND CONCAT(TO_CHAR(TO_DATE('20230625','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id
        ,a.material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        ,b.material_base_unit_name,b.material_base_unit_code
        ,a.ds
        ,IF(WEEKDAY(TO_DATE(
            IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            ,'yyyymmdd')) >= 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'周末','工作日'))

SELECT a.*
-- TRANSFORM(a.*) using 'python forecast_dish_classify_features.py'
FROM tb as a 
distribute by shop_id sort by shop_id,material_code,busi_date
