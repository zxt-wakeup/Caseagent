--odps sql 
--********************************************************************--
--创建时间:2023-08-08 17:10:26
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
        FROM alg_prd.src_jxc_scm_open_new_cycle_configuration_df_test AS a
        WHERE ds = MAX_PT('alg_prd.src_jxc_scm_open_new_cycle_configuration_df_test')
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
        FROM alg_prd.src_jxc_scm_open_new_cycle_configuration_df_test AS a
        WHERE ds = MAX_PT('alg_prd.src_jxc_scm_open_new_cycle_configuration_df_test')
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
FROM alg_prd.src_jxc_scm_open_new_cycle_configuration_df_test AS a
WHERE ds = MAX_PT('alg_prd.src_jxc_scm_open_new_cycle_configuration_df_test')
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
INSERT OVERWRITE TABLE alg_prd.ads_jxc_scm_open_new_cycle_configuration_df_test PARTITION (ds = '${bizdate}')
SELECT pos_store_id
      ,cycle_type
      ,time_interval
      ,no_open_date_type
      ,no_open_date 
      ,material_code
      ,weight
      ,GETDATE()
FROM tb2
--WHERE pos_store_id = 'CA431F23E40000008000000000140054'
;
