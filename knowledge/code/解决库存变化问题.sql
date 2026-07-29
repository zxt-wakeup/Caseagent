-- material_category AS 
--     (SELECT 
--         material_code,category_name,parent_category_name,category_id,parent_category_id
--     FROM 
--         udi.src_chain_scm_material_category_rel_df
--     WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
--     );

---- 
SELECT
  a.pos_store_id,
  store_code,
  b.parent_category_name,
  b.category_name,
  a.material_code,
  material_unit,
  a.inventory,
  c.inventory as inventory08,
  a.trans_inventory,
  c.trans_inventory as trans_inventory08,
  out_sale,
  residue,
  ds,
  hs
 FROM alg_prd.src_algo_material_inventory_df a
 LEFT JOIN (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')   
) b on a.material_code = b.material_code
LEFT JOIN (SELECT
  pos_store_id,
  a.material_code,
  inventory,
  trans_inventory

 FROM alg_prd.src_algo_material_inventory_df a
 LEFT JOIN (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')   
) b on a.material_code = b.material_code
 WHERE ds = '20241206' 
 AND hs = '08' and b.parent_category_name='酒水') c 
 ON a.material_code = c.material_code AND a.pos_store_id=c.pos_store_id
 WHERE ds = '20241206' 
 AND hs = '11' and b.parent_category_name='酒水' and a.material_code='4000451' and a.store_code='114891';


--
select * from alg_prd.src_seal_stock_scm_inventory_12_df;





--
 SELECT  *   FROM 
        alg_prd.ads_material_recommend_num_di 
    WHERE
        ds = '20241206' and SUBSTR(version,9,2)=11 and store_code='114891' and material_code = '4000451';



---
SELECT
  pos_store_id,
  store_code,
  b.parent_category_name,
  b.category_name,
  a.material_code,
  material_unit,
  inventory,
  trans_inventory,
  out_sale,
  residue,
  ds,
  hs
 FROM alg_prd.src_algo_material_inventory_df a
 LEFT JOIN (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')   
) b on a.material_code = b.material_code
 WHERE ds = '20241209' 
 AND hs = '08' and b.parent_category_name='酒水';





---
 SELECT  *   FROM 
        alg_prd.ads_material_recommend_num_di 
    WHERE
        ds = '20241101' and SUBSTR(version,9,2)=11 and shopname='北京八十二店';
---

SELECT
  id,
  shop_code,
  shop_name,
  shop_id,
  province_name,
  province_code,
  city_name,
  city_code,
  depots_name,
  depots_code,
  material_code,
  material_name,
  material_unit_code,
  material_unit,
  goods_name,
  goods_code,
  open_time,
  total_inventory,
  surplus_available_stock,
  available_stock,
  loss_inventory,
  differences_inventory,
  refund_lock_inventory,
  seal_order_lock_inventory,
  refund_inventory,
  status,
  dr,
  creator,
  modifier,
  create_time,
  update_time,
  mapping_goods_py_full,
  mapping_goods_py_short,
  version,
  ds
 FROM alg_prd.src_seal_stock_scm_inventory_12_df
 WHERE ds = '20241210' ;













SELECT 
                'X' AS link_flag
                ,GET_JSON_OBJECT(config_values_json,'$.formula') AS formula
                ,GET_JSON_OBJECT(config_values_json,'$.priority') AS priority
                ,GET_JSON_OBJECT(config_values_json,'$.value') AS value
                ,REPLACE(REPLACE(config_values_json,"('","['"),"')","']") AS config_values_json
            FROM alg_prd.src_scm_config_field_value_group_df
            WHERE ds = MAX_PT ('alg_prd.src_scm_config_field_value_group_df')
            AND module_type='order_goods_config'
            AND status = 0;



---
select sum(if(is_rate_30<0.9,1,0)),COUNT(1) from alg_prd.dwd_algo_material_strategy_optimize_di 
where ds=MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di');




--- 
-- WITH   table0 as (
--     SELECT mbr_id from(
--     SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
--     FROM (
--         SELECT id, mbr_id,ds
--         FROM uds.ads_cdp_segmentations_detail_di
--         WHERE id IN (1008117) and ds >20241111
--     ) a
--     LEFT JOIN (
--         SELECT mbr_id, unionid
--         FROM cmdm.dim_mbr_private_basic
--         WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
--         GROUP BY mbr_id, unionid
--     )b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
-- SELECT COUNT(distinct mbr_id) FROM(
-- SELECT a.mbr_id,b.activity_name FROM table0 a left JOIN (SELECT
--   member_id,
--   activity_id,
--   activity_name,
--   message_type,
--   status,
--   send_time,
--   errcontent,
--   cdp_group_id,
--   mbr_mobile,
--   etl_time,
--   ds
--  FROM uds.ads_cdp_mbr_message_push_record_df
--  WHERE ds = '20241209' and status=1) b
-- ON a.mbr_id = b.member_id WHERE b.activity_name not like "%沉默会员%");


-- ---

-- WITH   table0 as (
--     SELECT mbr_id from(
--     SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
--     FROM (
--         SELECT id, mbr_id,ds
--         FROM uds.ads_cdp_segmentations_detail_di
--         WHERE id IN (1008117) and ds >20241111
--     ) a
--     LEFT JOIN (
--         SELECT mbr_id, unionid
--         FROM cmdm.dim_mbr_private_basic
--         WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
--         GROUP BY mbr_id, unionid
--     ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
-- table01 as (
--     SELECT mbr_id from(
--     SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
--     FROM (
--         SELECT id, mbr_id,ds
--         FROM uds.ads_cdp_segmentations_detail_di
--         WHERE id IN (1008044, 1008052, 1008053, 1008054, 1008056, 1008058, 1008059, 1008062, 1008063, 1008064, 1008065, 
--         1008066, 1008067, 1008075, 1008077, 1008081, 1008083, 1008084, 1008085, 1008086, 1008089, 1008090) and ds >20241111
--     ) a
--     LEFT JOIN (
--         SELECT mbr_id, unionid
--         FROM cmdm.dim_mbr_private_basic
--         WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
--         GROUP BY mbr_id, unionid
--     ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
-- table03 as(
--     SELECT mbr_id FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
--                 WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
--                             and remark like "%总部发起-沉默会员-算法%" 
-- ),
-- table1 as(
--    SELECT mbr_id,1 as type
--     FROM  table03 
--     UNION 
--     SELECT mbr_id,0 as type from table0 c where
--         not EXISTS (SELECT 1 FROM  volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon b where ds=MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon') and  c.mbr_id = b.mbr_id)
--         and not EXISTS (SELECT mbr_id FROM  edw_prd.dwd_mbr_new_coupon_record_df e1
--                 WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and  send_time>'2024-11-17 00:00:00' 
--                             and remark like "%沉默会员%" and e1.mbr_id = c.mbr_id)
--         and  RAND(12345)<0.17
-- )
-- select type,COUNT(1) from table1 GROUP BY TYPE;



---
select * from alg_prd.ads_material_recommend_num_di where ds = 'result' and shopname IN('西安五十八店','赣州二店','杭州三十三店') and material_code='4042091';