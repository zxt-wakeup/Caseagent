--odps sql 
--********************************************************************--
--create time:2025-11-04 11:03:51
--********************************************************************--
INSERT OVERWRITE TABLE argo_2.ads_openstore_store_df PARTITION (ds = '${today}')
SELECT pos_store_id
      ,store_name
      ,rn1
FROM argo_2.ads_openstore_store_df
WHERE ds = '${bizdate}'
UNION ALL
SELECT pos_store_id
      ,store_name
      ,CAST(row_number() OVER (PARTITION BY rn ORDER BY rn DESC)%5+1 AS STRING ) AS rn1
FROM (
    SELECT '1' AS rn,a.pos_store_id,a.store_name
    FROM argo_2.dwd_jxc_store_material_base_df AS a
    WHERE a.ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
      AND NOT EXISTS(
                SELECT 1
                  FROM argo_2.ads_openstore_store_df AS c
                 WHERE c.ds = '${bizdate}'
                   AND c.pos_store_id = a.pos_store_id
      )
    GROUP BY a.pos_store_id,a.store_name
)
;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_openstore_store_df(
-- 	pos_store_id STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 rn1 STRING COMMENT '任务分流编码'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='智能开货门店任务分流留痕表');


-- select pos_store_id,store_name from argo_2.dwd_jxc_store_material_base_df
-- where ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
-- GROUP BY pos_store_id,store_name;



-- select pos_store_id,shop_name from alg_prd.ads_openstore_material_df
-- WHERE ds = MAX_PT('alg_prd.ads_openstore_material_df')
-- GROUP BY  pos_store_id,shop_name;
