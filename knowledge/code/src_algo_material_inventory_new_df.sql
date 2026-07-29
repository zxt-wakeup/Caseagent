-- CREATE TABLE IF NOT EXISTS alg_prd_dev.src_algo_material_inventory_new_df(
-- 	pos_store_id STRING COMMENT '门店',
-- 	 store_code STRING COMMENT '门店',
-- 	 material_code STRING COMMENT '映射物料编码',
-- 	 material_unit STRING COMMENT '物料单位',
-- 	 inventory STRING COMMENT '库存',
-- 	 trans_inventory STRING COMMENT '在途库存',
-- 	 out_sale STRING COMMENT '到货后出库数量',
-- 	 residue STRING COMMENT '理论剩余数量'
-- ) 
-- PARTITIONED BY (ds STRING,
-- 	 hs STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='订货所需库存数据');

--
INSERT OVERWRITE TABLE alg_prd.src_algo_material_inventory_new_df PARTITION(ds='${today}',hs='${hh}')
WITH  inventory_view AS(
SELECT 
  shop_id AS pos_store_id,
  material_code,
  available_stock AS inventory, -- 库存快照，8/12点库存
  material_unit_code AS material_unit 
FROM alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df 
WHERE ds = '${today}'),
-- 处理在途库存 (对应 inputTransInventory)
trans_inventory_view AS (
SELECT
  pos_store_id,
  store_code,
  material_code,
  TO_JSON(
    MAP_AGG(  -- 使用 MAP_AGG 替代 MAP(COLLECT_LIST...)
      delivery_date,
      NAMED_STRUCT(
        'material_unit', material_unit,
        'unsigned_inventory', unsigne_inventory,
        'unsigne_inventory_signfor', unsigne_inventory_signfor
      )
    )
  ) AS trans_inventory
FROM (
  -- 原始数据查询部分保持不变
  SELECT 
    shop_id AS pos_store_id,
    store_code,
    material_code,
    NVL(onthewaynum, 0) + NVL(onthewaynum_signfor, 0) AS unsigne_inventory,
    NVL(onthewaynum, 0) AS unsigne_inventory_signfor,
    onthewayunitcode AS material_unit,
    SUBSTR(REPLACE(onthewaydate, '-', ''), 1, 8) AS delivery_date
  FROM alg_prd.dws_stock_opengoods_ontheway_material_replace_df
  WHERE ds = '${todayhh}' 
) src
GROUP BY pos_store_id, store_code, material_code),
-- 处理出库数据 (对应 inputMaterialOutBound)
 outbound_view AS(
SELECT 
  shop_id AS pos_store_id,
  material_code,
  COALESCE(out_sale, 0) AS out_sale,
  COALESCE(residue, 0) AS residue 
FROM alg_prd.dwd_material_out_bound_df
WHERE ds = (SELECT MAX(ds) FROM alg_prd.dwd_material_out_bound_df)),

-- 最终合并 (对应 Python 的 merge 逻辑)
t_merged AS (
    SELECT
        COALESCE(i.pos_store_id, t.pos_store_id) AS pos_store_id,
        t.store_code,
        COALESCE(i.material_code, t.material_code) AS material_code,
        i.material_unit AS material_unit,
        COALESCE(i.inventory, 0) AS inventory,
        COALESCE(t.trans_inventory, '{}') AS trans_inventory
    FROM inventory_view i
    FULL OUTER JOIN trans_inventory_view t
        ON i.pos_store_id = t.pos_store_id
        AND i.material_code = t.material_code
)
SELECT
    COALESCE(tm.pos_store_id, o.pos_store_id) AS pos_store_id,
    COALESCE(tm.store_code,b.store_code),
    COALESCE(tm.material_code, o.material_code) AS material_code,
    tm.material_unit,
    COALESCE(tm.inventory, 0) AS inventory,
    COALESCE(tm.trans_inventory, '{}') AS trans_inventory,
    COALESCE(o.out_sale, 0) AS out_sale,
    COALESCE(o.residue, 0) AS residue
FROM t_merged tm
FULL OUTER JOIN outbound_view o
    ON tm.pos_store_id = o.pos_store_id
    AND tm.material_code = o.material_code
left JOIN ( SELECT  pos_store_id
            ,store_code
    FROM    cmdm.dim_pub_store_basic a 
    where a.ds = MAX_PT('cmdm.dim_pub_store_basic')
    UNION 
    SELECT  pos_store_id
            ,store_code
    FROM    cmdm.dim_pub_store_basic a 
    where a.ds = ${bizdate_1} and pos_store_id not in (SELECT  pos_store_id
    FROM    cmdm.dim_pub_store_basic a 
    where a.ds = MAX_PT('cmdm.dim_pub_store_basic'))) b on COALESCE(tm.pos_store_id, o.pos_store_id) = b.pos_store_id;
;