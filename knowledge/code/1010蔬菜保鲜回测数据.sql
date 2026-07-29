--odps sql 
--********************************************************************--
--创建时间:2023-10-10 14:41:50
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--北京六十店
WITH 
qty AS (SELECT 
                shop_id
                ,a.material_code
                ,MAX(material_name) AS material_name
                ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                AS busi_date
                ,ABS(ROUND(SUM(NVL((change_amount* b.unit_molecule) / b.unit_denominator,0)),2)) AS sale_quantity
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
                (SELECT date_time,holiday_type FROM cmdm.dim_date_ya) c 
                ON TO_DATE(a.ds,'yyyymmdd') = c.date_time
            JOIN
                (SELECT 
                material_code,category_name,parent_category_name,category_id,parent_category_id
                FROM 
                udi.src_chain_scm_material_category_rel_df
                WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
                --AND parent_category_name = "火锅底料"
                ) d
                ON a.material_code = d.material_code
            WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
            AND change_type = 'REDUCE_SALE' 
            --AND shop_id = 'F243919F64000000C20000000014B005'
            AND change_time 
            BETWEEN CONCAT(TO_CHAR(TO_DATE('20230901','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
            AND CONCAT(TO_CHAR(TO_DATE('20231009','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
            GROUP BY 
                shop_id
                ,a.material_code
                ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
)
SELECT a.store_code AS "门店编码"
      ,b.store_name AS "门店名称"
      ,a.material_code AS "物料编码"
      ,a.material_name AS "物料名称"
      ,a.biz_date AS "业务日期"
      ,a.forecast_qty AS "预测销量"
      ,qty.sale_quantity AS "实际销量"
      ,(qty.sale_quantity - a.forecast_qty)/qty.sale_quantity AS "偏差率"
      ,w.is_abc AS "ABC品"
FROM alg_prd.ads_forecast_dish_sale_data_di AS a
JOIN cmdm.dim_pub_store_basic AS b 
  ON a.store_code = b.store_code
 AND b.ds = 20231009
LEFT JOIN alg_prd.dwd_algo_material_grading_wi AS w
       ON a.ds = w.ws
      AND w.ws >= 20230901
      AND a.material_code = w.material_code
      AND b.pos_store_id = w.shop_id
LEFT JOIN qty
       ON b.pos_store_id = qty.shop_id
      AND a.material_code = qty.material_code
      AND a.biz_date = qty.busi_date
WHERE a.ds >= 20230901
  AND a.biz_date <= 20231009
  AND a.biz_date = REPLACE(SUBSTR(dateadd(to_date(a.calc_date, 'yyyymmdd'), 2, 'dd'),1,10),'-','')
  AND a.store_code = '109151'
  AND a.material_code IN ('4752750','4027126','4027854','4000179','1013303','4027758'
                ,'4032408','4732881','4700095','4016895','3001899','4028107','1002112'
                ,'1000649','4000629','1013097','4700060','4032828','1000198')
ORDER BY a.biz_date
;

--北京六十一店
WITH 
qty AS (SELECT 
                shop_id
                ,a.material_code
                ,MAX(material_name) AS material_name
                ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                AS busi_date
                ,ABS(ROUND(SUM(NVL((change_amount* b.unit_molecule) / b.unit_denominator,0)),2)) AS sale_quantity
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
                (SELECT date_time,holiday_type FROM cmdm.dim_date_ya) c 
                ON TO_DATE(a.ds,'yyyymmdd') = c.date_time
            JOIN
                (SELECT 
                material_code,category_name,parent_category_name,category_id,parent_category_id
                FROM 
                udi.src_chain_scm_material_category_rel_df
                WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
                --AND parent_category_name = "火锅底料"
                ) d
                ON a.material_code = d.material_code
            WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
            AND change_type = 'REDUCE_SALE' 
            --AND shop_id = 'F243919F64000000C20000000014B005'
            AND change_time 
            BETWEEN CONCAT(TO_CHAR(TO_DATE('20230901','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
            AND CONCAT(TO_CHAR(TO_DATE('20231009','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
            GROUP BY 
                shop_id
                ,a.material_code
                ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
)
SELECT a.store_code AS "门店编码"
      ,b.store_name AS "门店名称"
      ,a.material_code AS "物料编码"
      ,a.material_name AS "物料名称"
      ,a.biz_date AS "业务日期"
      ,a.forecast_qty AS "预测销量"
      ,qty.sale_quantity AS "实际销量"
      ,(qty.sale_quantity - a.forecast_qty)/qty.sale_quantity AS "偏差率"
      ,w.is_abc AS "ABC品"
FROM alg_prd.ads_forecast_dish_sale_data_di AS a
JOIN cmdm.dim_pub_store_basic AS b 
  ON a.store_code = b.store_code
 AND b.ds = 20231009
LEFT JOIN alg_prd.dwd_algo_material_grading_wi AS w
       ON a.ds = w.ws
      AND w.ws >= 20230901
      AND a.material_code = w.material_code
      AND b.pos_store_id = w.shop_id
LEFT JOIN qty
       ON b.pos_store_id = qty.shop_id
      AND a.material_code = qty.material_code
      AND a.biz_date = qty.busi_date
WHERE a.ds >= 20230901
  AND a.biz_date <= 20231009
  AND a.biz_date = REPLACE(SUBSTR(dateadd(to_date(a.calc_date, 'yyyymmdd'), 2, 'dd'),1,10),'-','')
  AND a.store_code = '108786'
  AND a.material_code IN ('4752750','4027126','4027854','4000179','1013303','4027758'
                         ,'4032408','4732881','4700095','4016895','4032489','3001899'
                         ,'4028107','1002112','1000649','4000629','1013097','4700060'
                         ,'4032828','1000198')
ORDER BY a.biz_date
;
