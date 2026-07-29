--门店名称        物料编码        物料名称
--天津一店        4027008        脆脆毛肚（四川誉屹，叶片，3KG/包）


 SELECT 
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
        INNER JOIN 
            (SELECT date_time,holiday_type,'black' AS flag FROM cmdm.dim_date_ya) c 
        ON TO_DATE(a.ds,'yyyymmdd') = c.date_time
        WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
        AND change_type = 'REDUCE_SALE' 
        AND change_time 
        BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate_55}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        AND CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        --AND NOT EXISTS (SELECT 1 FROM alg_prd.ods_black_list_day_psd e 
        --                where (e.shop_id = '*' or (a.shop_id = e.shop_id))
        --                AND (e.material_code = '*' or (a.material_code = e.material_code ))
        --                AND TO_CHAR(a.change_time,'yyyymmdd') >= e.begin_date 
        --                AND TO_CHAR(a.change_time,'yyyymmdd') <= e.end_date
        --                AND c.flag = e.flag
        --                )
    AND a.material_code = '4027008'
    AND a.shop_name = '天津一店'
        GROUP BY 
            shop_id
            ,a.material_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            ,b.material_base_unit_name,b.material_base_unit_code
            ,a.ds
            ,IF(WEEKDAY(TO_DATE(
                IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                ,'yyyymmdd')) >= 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'周末','工作日')
                


SELECT *
        FROM udi.ods_chain_scm_material_change_record_df a 
        WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
        AND change_type = 'REDUCE_SALE' 
        AND change_time 
        BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate_55}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        AND CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    AND a.material_code = '4027008'
    AND a.shop_name = '天津一店' 



SELECT 
            store_code,material_code 
        FROM alg_prd.dwd_algo_ikms_material_forecast_df 
        WHERE ds = MAX_PT ('alg_prd.dwd_algo_ikms_material_forecast_df')
  AND store_code = '102244'
  AND material_code = '3023752'
        GROUP BY 
            store_code,material_code