--@exclude_input=argo_2.dwd_chain_scm_material_calc_df
--@exclude_input=alg_prd.dwd_small_start_inventory_df
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_output=alg_prd.ads_small_scm_should_inventory_bi_di
--@exclude_output=argo_2.dwd_chain_scm_material_calc_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-29 15:06:04
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

set odps.sql.type.system.odps2 = true;
-- 当天推送完成后 删除bi_time < 本次推送日期的所有数据
-- 兼容处理当天无数据的数据
WITH tb AS (
    SELECT pos_store_id,material_code
        FROM argo_2.dwd_material_relate_priority_df_wastage
    WHERE ds = MAX_PT ("argo_2.dwd_material_relate_priority_df_wastage")
    AND rn = 1
    GROUP BY pos_store_id,material_code
),bom_relate AS 
    (SELECT material_code,material_group_id
    FROM argo_2.src_jxc_scm_material_group_relation_df AS a
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
      AND material_group_id IS NOT NULL
      AND dr = 'N'
    GROUP BY material_code,material_group_id
),bom_relate_re AS (
    SELECT a.shop_id
        ,bom_relate.material_group_id
        ,MAX(CAST(NVL(ca.theory_stock_without_ontheway,a.calc_inventory_out) as DOUBLE)) AS calc_inventory_out  -- 配置类型 理论库存
        ,MAX(a.theory_consume) AS theory_consume  -- 配置类型 理论消耗
    FROM argo_2.dwd_small_start_inventory_df AS a
    JOIN bom_relate
      ON a.material_code = bom_relate.material_code
    LEFT JOIN argo_2.dwd_chain_scm_material_calc_df AS ca
      ON a.shop_id = ca.shop_id
     AND a.material_code = ca.material_code
     AND ca.ds = MAX_PT('argo_2.dwd_chain_scm_material_calc_df')
    WHERE a.ds = '${today}'
    GROUP BY a.shop_id
        ,bom_relate.material_group_id
)
,bom_relate_new AS (
    SELECT b.shop_id
        ,b.material_group_id
        ,a.material_code
        ,b.calc_inventory_out  -- 配置类型 理论库存
        ,b.theory_consume  -- 配置类型 理论消耗
    FROM bom_relate AS a
    JOIN bom_relate_re AS b
    ON a.material_group_id = b.material_group_id
)
,old_8 AS (
    SELECT shop_id
        ,material_code
        ,surplus_available_stock
    FROM argo_2.src_seal_stock_scm_inventory_day_hf
    WHERE ds = '${today08}'
)
INSERT OVERWRITE TABLE alg_prd.ads_small_scm_should_inventory_bi_di PARTITION(ds='${today}')
SELECT a.shop_id
      ,a.material_code
      ,CASE 
        WHEN tb.material_code IS NOT NULL AND NVL(ca.theory_stock_without_ontheway,a.calc_inventory_out) >= 0 THEN NVL(ca.theory_stock_without_ontheway,a.calc_inventory_out)
        WHEN tb.material_code IS NOT NULL THEN c.calc_inventory_out
        WHEN c.material_code IS NULL THEN NVL(ca.theory_stock_without_ontheway,a.calc_inventory_out)
        ELSE 0 END AS calc_inventory  -- 配置类型 理论库存
      ,NVL(a.theory_consume,0) AS theory_consume  -- 配置类型 理论消耗
      ,CAST(TO_DATE('${today}', 'yyyymmdd') AS TIMESTAMP) AS bi_time
      ,old_8.surplus_available_stock  --8点剩余库存
FROM argo_2.dwd_small_start_inventory_df AS a
LEFT JOIN tb
  ON a.shop_id = tb.pos_store_id
 AND a.material_code = tb.material_code
LEFT JOIN bom_relate_new AS c
  ON a.material_code = c.material_code
 AND a.shop_id = c.shop_id
LEFT JOIN argo_2.dwd_chain_scm_material_calc_df AS ca
  ON a.shop_id = ca.shop_id
 AND a.material_code = ca.material_code
 AND ca.ds = MAX_PT('argo_2.dwd_chain_scm_material_calc_df')
LEFT JOIN old_8
  ON a.shop_id = old_8.shop_id
 AND a.material_code = old_8.material_code
WHERE a.ds = '${today}'
  --and a.shop_id = '683D24F9C82DB5DB000163E32A492010'
  --AND a.material_code IN ('3013363','4028139')
;