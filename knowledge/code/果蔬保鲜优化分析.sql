SELECT
  store_code,
  shopid,
  shopname,
  material_name,
  material_code,
  recommendnum,
  recommendunit,
  recommendunitcode,
  turnunitcode,
  turnunitname,
  sourcecode,
  unitdenominator,
  unitmolecule,
  orderdate,
  currentdate,
  version,
  status,
  business_type,
  ds,
  GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory'),
  NVL(GET_JSON_OBJECT(calc_log,'$.hood.hood_sign'),"false"),
  NVL(GET_JSON_OBJECT(calc_log,'$.hood'),"false"),
    NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_hood_type_low_apply'),"false"),
        NVL(GET_JSON_OBJECT(calc_log,'$.hood.recommend_base_old_recoder'),"false"),
                NVL(GET_JSON_OBJECT(calc_log,'$.hood.recommend_num_with_tran'),"false")
 FROM alg_prd_dev.ads_material_recommend_num_di
 WHERE ds = 'result'  and NVL(GET_JSON_OBJECT(calc_log,'$.hood'),"false")!='false'
 and  NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"false")='短保品' and GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory')!=0 limit 1000;




WITH   table0 as (
    select mbr_id from(SELECT mbr_id
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT('cmdm.dim_mbr_private_basic')
        GROUP BY mbr_id))
SELECT COUNT(1) from table0;

SELECT
  mbr_id,
  coupon_type_id,
  label,
  avg_money,
  avg_reduce_money,
  coupon_type_name,
  uplift,
  t1_value,
  t2_value,
  ds
 FROM alg_prd.dwd_mbr_marketing_model_result_uplift
 WHERE ds = '20241127';