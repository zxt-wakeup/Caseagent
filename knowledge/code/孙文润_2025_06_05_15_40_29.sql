

---关联菜品销量
SELECT store_code,
cast(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list') as string),
GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt') 
FROM alg_prd.ads_algo_material_recommend_num_di
WHERE ds = '20250605'
;

