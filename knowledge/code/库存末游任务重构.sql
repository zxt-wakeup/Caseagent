-- SELECT 
--   pos_store_id,
--   store_code,
--   material_code,
--   CONCAT(
--     '{', 
--     CONCAT_WS(',', 
--       COLLECT_LIST(
--         CONCAT(
--           '"', delivery_date, '":{',
--           '"material_unit":"', material_unit, '",',
--           '"unsigned_inventory":', CAST(unsigne_inventory AS STRING), ',',
--           '"unsigne_inventory_signfor":', CAST(unsigne_inventory_signfor AS STRING), '}'
--         )
--       )
--     ),
--     '}'
--   ) AS trans_inventory
-- FROM (
--   -- 原始数据查询部分
--   SELECT 
--     shop_id AS pos_store_id,
--     store_code,
--     material_code,
--     NVL(onthewaynum, 0) + NVL(onthewaynum_signfor, 0) AS unsigne_inventory,
--     NVL(onthewaynum, 0) AS unsigne_inventory_signfor,
--     onthewayunitcode AS material_unit,
--     SUBSTR(REPLACE(onthewaydate, '-', ''), 1, 8) AS delivery_date
--   FROM alg_prd.dws_stock_opengoods_ontheway_material_replace_df
--   WHERE ds = '${ds}'  -- 使用Hive变量替换
-- ) src  where pos_store_id='404EC3403C7CD7B9000163E06628F00A'
-- GROUP BY pos_store_id, store_code, material_code;
--


-- ---
-- SELECT
--   pos_store_id,
--   store_code,
--   material_code,
--   TO_JSON(
--     MAP_AGG(  -- 使用 MAP_AGG 替代 MAP(COLLECT_LIST...)
--       delivery_date,
--       NAMED_STRUCT(
--         'material_unit', material_unit,
--         'unsigned_inventory', unsigne_inventory,
--         'unsigne_inventory_signfor', unsigne_inventory_signfor
--       )
--     )
--   ) AS trans_inventory
-- FROM (
--   -- 原始数据查询部分保持不变
--   SELECT 
--     shop_id AS pos_store_id,
--     store_code,
--     material_code,
--     NVL(onthewaynum, 0) + NVL(onthewaynum_signfor, 0) AS unsigne_inventory,
--     NVL(onthewaynum, 0) AS unsigne_inventory_signfor,
--     onthewayunitcode AS material_unit,
--     SUBSTR(REPLACE(onthewaydate, '-', ''), 1, 8) AS delivery_date
--   FROM alg_prd.dws_stock_opengoods_ontheway_material_replace_df
--   WHERE ds = '${ds}' and shop_id='404EC3403C7CD7B9000163E06628F00A'
-- ) src
-- GROUP BY pos_store_id, store_code, material_code;

---
select trans_inventory_all_real 
from alg_prd.ads_algo_material_recommend_check_df where ds=2025022812;
--- 



-- 创建临时视图代替 Python 类
DROP TABLE uat.intel_order_remake_1;
CREATE table uat.intel_order_remake_1 as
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
    tm.store_code,
    COALESCE(tm.material_code, o.material_code) AS material_code,
    tm.material_unit,
    COALESCE(tm.inventory, 0) AS inventory,
    COALESCE(tm.trans_inventory, '{}') AS trans_inventory,
    COALESCE(o.out_sale, 0) AS out_sale,
    COALESCE(o.residue, 0) AS residue
FROM t_merged tm
FULL OUTER JOIN outbound_view o
    ON tm.pos_store_id = o.pos_store_id
    AND tm.material_code = o.material_code;
;


----
SELECT
  a.pos_store_id,
  a.store_code,
  a.material_code,
  a.material_unit,
  a.inventory,
  b.inventory AS inventoryb,
  a.trans_inventory,
  b.trans_inventory as trans_inventoryb,
  a.out_sale,
  b.out_sale as out_saleb,
  a.residue,
  b.residue as residueb
 FROM uat.intel_order_remake_1 a 
 left JOIN(SELECT
            pos_store_id,
            store_code,
            material_code,
            material_unit,
            inventory,
            trans_inventory,
            out_sale,
            residue,
            ds,
            hs
            FROM alg_prd.src_algo_material_inventory_df
            WHERE ds = '20250228' 
            AND hs = '17') b on a.pos_store_id = b.pos_store_id and a.material_code = b.material_code 
            and a.material_unit = b.material_unit and a.store_code=b.store_code;



---
SELECT
  a.pos_store_id,
  a.store_code,
  a.material_code,
  a.material_unit,
  a.trans_inventory,
  b.trans_inventory as trans_inventoryb,
  a.residue,
  b.residue as br,
  a.inventory,
  b.inventory AS inventoryb,a.out_sale,b.out_sale as bs,
  GET_JSON_OBJECT(a.trans_inventory,'$.20250304') as a1,
  GET_JSON_OBJECT(GET_JSON_OBJECT(a.trans_inventory,'$.20250304'),'$.unsigned_inventory') a11,
    GET_JSON_OBJECT(GET_JSON_OBJECT(a.trans_inventory,'$.20250304'),'$.unsigne_inventory_signfor') a111,
GET_JSON_OBJECT(b.trans_inventory,'$.20250304') as b1,
  GET_JSON_OBJECT(GET_JSON_OBJECT(b.trans_inventory,'$.20250304'),'$.unsigned_inventory') b11,
    GET_JSON_OBJECT(GET_JSON_OBJECT(b.trans_inventory,'$.20250304'),'$.unsigne_inventory_signfor') b111
 FROM (select * from alg_prd.src_algo_material_inventory_df WHERE ds = '20250304' AND hs = 8 ) a 
 full JOIN(SELECT
            pos_store_id,
            store_code,
            material_code,
            material_unit,
            inventory,
            trans_inventory,
            out_sale,
            residue,
            ds,
            hs
            FROM alg_prd.src_algo_material_inventory_new_df
            WHERE ds = '20250304' 
            AND hs = 8) b on a.pos_store_id = b.pos_store_id and a.material_code = b.material_code 
            and a.material_unit = b.material_unit 
            WHERE (GET_JSON_OBJECT(GET_JSON_OBJECT(a.trans_inventory,'$.20250304'),'$.unsigned_inventory')!=GET_JSON_OBJECT(GET_JSON_OBJECT(b.trans_inventory,'$.20250304'),'$.unsigned_inventory'))
            or(GET_JSON_OBJECT(GET_JSON_OBJECT(a.trans_inventory,'$.20250304'),'$.unsigne_inventory_signfor')!=GET_JSON_OBJECT(GET_JSON_OBJECT(b.trans_inventory,'$.20250304'),'$.unsigne_inventory_signfor'))
            or(a.residue!=b.residue or a.inventory!=b.inventory);

---
select * from alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df
where ds=20250303 and shop_id='4010F6F09A77ACE2000163E06628F01F' and material_code='1500691';

--
select COUNT(1) from alg_prd.src_algo_material_inventory_new_df 
WHERE ds = '20250303' AND hs = 8 
and store_code is not NULL ;
---
select * from alg_prd.src_algo_material_inventory_df WHERE ds = '20250303' AND hs = 8 and store_code is not NULL;


---
SELECT * from alg_prd_dev.src_algo_material_inventory_new_df where ds=20250303 and hs=10;