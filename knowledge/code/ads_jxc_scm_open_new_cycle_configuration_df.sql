--odps sql 
--********************************************************************--
--创建时间:2023-08-17 09:43:23
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（开货频率）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--shop_id 门店id
--material_code 物料编码
--parent_category_id 自建一级分类id
--config_type 0:门店-物料； 1:门店； 2:门店-分类
WITH tb AS 
(
---店维度
SELECT a.pos_store_id
      ,a.cycle_type
      ,a.time_interval
      ,a.no_open_date_type
      ,a.no_open_date 
      ,b.material_code
      ,3 AS weight
FROM (SELECT shop_id AS pos_store_id
            ,cycle_type
            ,time_interval
            ,no_open_date_type
            ,no_open_date 
            ,1 AS rel
        FROM alg_prd.src_jxc_scm_open_new_cycle_configuration_df AS a
        WHERE ds = MAX_PT('alg_prd.src_jxc_scm_open_new_cycle_configuration_df')
          AND config_type = '1'
          AND dr = 'N'
        ) AS a
LEFT JOIN (SELECT material_code
                 ,1 AS rel
             FROM udi.ods_chain_scm_material_category_rel_df
             WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
            ) AS b
       ON a.rel = b.rel
--WHERE a.pos_store_id = 'E66F7658D00000008A0000000014B00C'
UNION ALL
---店分类维度
SELECT a.pos_store_id
      ,a.cycle_type
      ,a.time_interval
      ,a.no_open_date_type
      ,a.no_open_date 
      ,b.material_code
      ,2 AS weight
FROM (SELECT shop_id AS pos_store_id
            ,cycle_type
            ,time_interval
            ,no_open_date_type
            ,no_open_date 
            ,parent_category_id
        FROM alg_prd.src_jxc_scm_open_new_cycle_configuration_df AS a
        WHERE ds = MAX_PT('alg_prd.src_jxc_scm_open_new_cycle_configuration_df')
          AND config_type = '2'
          AND dr = 'N'
        ) AS a
LEFT JOIN (SELECT material_code
                 ,parent_category_id
             FROM udi.ods_chain_scm_material_category_rel_df
             WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
            ) AS b
       ON a.parent_category_id = b.parent_category_id
UNION ALL
---店物料维度
SELECT shop_id AS pos_store_id
      ,cycle_type
      ,time_interval
      ,no_open_date_type
      ,no_open_date 
      ,material_code
      ,1 AS weight
FROM alg_prd.src_jxc_scm_open_new_cycle_configuration_df AS a
WHERE ds = MAX_PT('alg_prd.src_jxc_scm_open_new_cycle_configuration_df')
  AND config_type = '0'
  AND dr = 'N'
)
,tb2 AS --判断优先级 店物料 > 店分类 > 店
(
SELECT pos_store_id
      ,cycle_type
      ,time_interval
      ,no_open_date_type
      ,no_open_date 
      ,material_code
      ,weight
      ,row_number() OVER (PARTITION BY pos_store_id, material_code ORDER BY weight ASC) AS rn
FROM tb
WHERE material_code IS NOT NULL
)
,bm AS (
SELECT  pos_store_id
        ,code
FROM    cmdm.dim_pub_store_basic a
LEFT JOIN   (
                SELECT  code
                        ,sap_code
                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                WHERE   ds = '${bizdate}'
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                            WHERE   ds = '${bizdate}'
                        ) 
            ) b
ON      a.sap_store_id = sap_code
WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,customer_product AS 
    (SELECT 
        customer_code,sap_code 
        FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    )
,customer_product2 AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
    GROUP BY 
        customer_code,sap_code
    )
,kc AS 
    (SELECT shopid AS pos_store_id
        ,material_code
    FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
    WHERE ds = MAX_PT('alg_prd.dws_stock_goods_ontheway_snapshot_hh_df')
    AND NVL(onthewaynum,0) > 0
    UNION
    SELECT shop_id AS pos_store_id
        ,material_code
    FROM alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df
    WHERE ds = MAX_PT('alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df')
    AND NVL(surplus_available_stock,0) > 0)
INSERT OVERWRITE TABLE alg_prd.ads_jxc_scm_open_new_cycle_configuration_df PARTITION (ds = '${bizdate}')
SELECT tb2.pos_store_id
      ,cycle_type
      ,time_interval
      ,no_open_date_type
      ,no_open_date 
      ,material_code
      ,weight
      ,GETDATE()
FROM tb2
JOIN bm
  ON bm.pos_store_id = tb2.pos_store_id
LEFT JOIN customer_product AS cu --限制为只取可开货物料
  ON cu.customer_code = bm.code
 AND cu.sap_code = tb2.material_code
LEFT JOIN customer_product2 AS cu2 --限制为可替换物料中在蜀海可开货物料存在
  ON cu2.customer_code = bm.code
 AND cu2.sap_code = tb2.material_code
 WHERE ( --1.运营配置可替换物料
        (material_code IN (SELECT
  material_code
 FROM alg_prd.src_jxc_scm_material_group_relation_df
 WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
 AND dr = 'N'
 GROUP BY material_code)
        AND cu2.sap_code IS NOT NULL
        )
    OR --2.开货状态为可开货的物料
        (
        cu.sap_code IS NOT NULL
        )
    OR --3.库存或在途库存不为0的物料
        (
        EXISTS(SELECT 1
                 FROM kc
                WHERE tb2.pos_store_id = kc.pos_store_id
                  AND tb2.material_code = kc.material_code
                )
        )
 )
;