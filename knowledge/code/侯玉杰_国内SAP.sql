--@exclude_input=udi.ods_chain_scm_material_category_rel_df
--@exclude_input=udi.src_caiwu_makt_hf
--@exclude_input=uds.ads_supply_scm_material_unit_conversion_view_df
--odps sql 
--********************************************************************--
--创建时间:2023-09-15 15:11:01
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（新增物料推送）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



--先把三张表抽取全量
--再把mard mara中和t_customer_product_rel中上架的物料找出来
--两者进行比对，取第二张表不在第一张表中存在的
WITH tb AS (
--MARD
SELECT '800' AS mandt,CAST(CAST(matnr AS BIGINT) AS STRING) AS matnr,'1' AS status
 FROM udi.src_jxc_mard_hf
 WHERE hs = MAX_PT('udi.src_jxc_mard_hf')
 --AND matnr not like '%1000002%'
 UNION
--MARA
SELECT '800' AS mandt,CAST(CAST(matnr AS BIGINT) AS STRING) AS matnr,'1' AS status
 FROM udi.src_jxc_mara_hf
 WHERE hs = MAX_PT('udi.src_jxc_mara_hf')
 --AND matnr not like '%1000002%'
 UNION
--t_customer_product_rel
SELECT '800' AS mandt,CAST(CAST(sap_code AS BIGINT) AS STRING) AS matnr,CAST(status AS STRING) AS status
 FROM udi.src_jxc_t_customer_product_rel_hf
 WHERE ds = MAX_PT('udi.src_jxc_t_customer_product_rel_hf')
 --AND sap_code not like '%1000002%'
 )
INSERT OVERWRITE TABLE alg_prd.ads_jxc_material_new_hf PARTITION (hs = '${todayhs}',type = 'all')
SELECT tb.mandt
      ,tb.matnr
      ,MAX(maktx) AS matname
      ,status
FROM tb
LEFT JOIN (SELECT CAST(CAST(matnr AS BIGINT) AS STRING) AS matnr,MAX(maktx) AS maktx
            FROM udi.src_caiwu_makt_hf
            WHERE hs = MAX_PT('udi.src_caiwu_makt_hf')
           GROUP BY CAST(CAST(matnr AS BIGINT) AS STRING)
           )AS mt
      ON tb.matnr = mt.matnr
WHERE tb.matnr NOT IN (SELECT material_code
                FROM udi.ods_chain_scm_material_category_rel_df
                WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                AND parent_category_name IN ('其他','杂货','手作饮品类','员工餐','成品菜'))
GROUP BY tb.mandt,tb.matnr,status
;


INSERT OVERWRITE TABLE alg_prd.ads_jxc_material_new_hf PARTITION (hs = '${todayhs}',type = 'new')
SELECT mandt
      ,matnr
      ,matname
      ,status
FROM alg_prd.ads_jxc_material_new_hf AS a
WHERE hs = '${todayhs}'
  AND status = '1'
  AND type = 'all'
  AND matnr IS NOT NULL
  AND matname IS NOT NULL
  AND NOT EXISTS(SELECT 1 
                 FROM alg_prd.ads_jxc_material_new_hf AS b
                 WHERE b.hs = '${todayhs_2}'
                   AND b.type = 'all'
                   AND a.matnr = b.matnr
                 )
;

INSERT OVERWRITE TABLE alg_prd.ads_jxc_material_new_hf PARTITION (hs = '${todayhs}',type = 'new_to')
SELECT mandt --过去48小时新增物料
                  ,matnr
                  ,matname
                  ,status
            FROM alg_prd.ads_jxc_material_new_hf AS a
            WHERE hs >= '${yestdayhs}'
            --AND hs <= '${QQQ}'
            AND status = '1'
            AND type = 'new'
            AND matnr IS NOT NULL
            AND matname IS NOT NULL
            AND matnr IN (SELECT material_code
                            FROM uds.ads_supply_scm_material_unit_conversion_view_df AS smuc
                            WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
                            AND smuc.material_unit_code = smuc.material_base_unit_code 
                            GROUP BY material_code)
            AND matnr NOT IN (SELECT matnr 
                                FROM alg_prd.ads_jxc_material_new_hf
                                WHERE hs >= '${yestdayhs}'
                                  AND type = 'new_to'
                                  )
;
