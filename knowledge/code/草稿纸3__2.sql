SELECT  shopname
FROM    alg_prd.ads_material_recommend_num_di
WHERE   ds = 'result'
AND GET_JSON_OBJECT(calc_log,"$.route_categories") <> '早截单'
GROUP BY shopname
HAVING COUNT(DISTINCT GET_JSON_OBJECT(calc_log,'$.str_deliver_date')) > 1
;

SELECT sap_code,short_name,sap_code,arrival_period
    FROM udi.src_gyl_t_base_organization_df 
    WHERE ds = '${bizdate}'
;

SELECT  shopname,GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date'),GET_JSON_OBJECT(calc_log,'$.tgt_inv.leading_time'),IF(business_type= 'ZS',0,1),COUNT(1)
FROM    alg_prd.ads_material_recommend_num_di
WHERE   ds = 'result'
AND GET_JSON_OBJECT(calc_log,"$.route_categories") <> '早截单'
GROUP BY shopname,GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date'),GET_JSON_OBJECT(calc_log,'$.tgt_inv.leading_time'),IF(business_type= 'ZS',0,1)
;

SELECT  shopname,GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date'),COUNT(1)
FROM    alg_prd_dev.ads_material_recommend_num_di
WHERE   ds = 'result'
AND GET_JSON_OBJECT(calc_log,"$.route_categories") <> '早截单'
GROUP BY shopname,GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date')
;

SELECT * 
FROM    alg_prd.ads_material_recommend_num_di
WHERE   ds = 'result'
AND GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date') is null
;