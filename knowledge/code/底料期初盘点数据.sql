--odps sql 
--********************************************************************--
--创建时间:2023-06-29 09:39:45
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

create table uat.liujie_002 LIFECYCLE 1 AS  
SELECT  
    b.shop_name,a.material_code,a.material_name,b.available_stock,ABS(round(c.open_num_today,2)) AS reduce_sale,b.material_unit,b.ds
FROM 
    (SELECT 
        material_code,material_name
    FROM 
        alg_prd.ads_jxc_material_grading_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    and parent_category_name = '火锅底料'
    GROUP BY
    material_code ,material_name  
        ) a 
INNER JOIN 
    (SELECT * FROM alg_prd.dwd_seal_stock_scm_inventory_df WHERE ds >= '20230501' AND shop_name LIKE '西安%') b 
ON a.material_code = b.material_code
LEFT JOIN
    (SELECT 
            shop_id,material_code,material_base_unit_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            AS busi_date
            ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
        FROM udi.ods_chain_scm_material_change_record_df a 
        LEFT JOIN 
            (SELECT 
                material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
            FROM 
                edw_prd.dws_itm_scm_material_unit_conversion_df
            WHERE ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
            ) b 
        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
        AND change_type = 'REDUCE_SALE'
        AND change_time >= CONCAT(TO_CHAR(TO_DATE('20230501','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        AND (CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12 OR CAST(SUBSTR(change_time,12,2) AS BIGINT ) <8)
        GROUP BY shop_id,material_code,material_base_unit_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    ) c 
ON b.shop_id = c.shop_id 
AND a.material_code = c.material_code
AND b.ds = c.busi_date
;
SELECT COUNT(1) FROM uat.liujie_002;