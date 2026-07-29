SELECT
COUNT(1)
FROM 
(
    SELECT tmp.*,
        if(tmp.beginning_inventory>0, tmp.beginning_inventory, 0) as new_beginning_inventory,
        if (hour(current_timestamp()) < 19, 0.3, 0.8) as sell_rate,
        if (is_thaw_time==1, tmp.sell_num_avg_today+tmp.sell_num_avg_tomorrow+tmp.sell_num_avg_sellday, tmp.sell_num_avg_today+tmp.sell_num_avg_tomorrow) as sell_num2,
        CASE 
            WHEN tmp.material_base_unit_name in ('包','袋') THEN 5 * tmp.spec_proportion
            WHEN  tmp.material_base_unit_name in ("千克","公斤") THEN 10 * tmp.spec_proportion
            WHEN  tmp.material_base_unit_name in ("盒") THEN 20 * tmp.spec_proportion
            WHEN  tmp.material_base_unit_name in ("筐") THEN 2 * tmp.spec_proportion
            ELSE 4 * tmp.spec_proportion
        END as delta
    FROM 
        alg_prd.ads_algo_material_recommend_check_df tmp
    WHERE 
        tmp.ds = '${today}'
        AND tmp.parent_category_name in ('果蔬','保鲜')
        AND tmp.area LIKE '%厦门%'
        AND tmp.shop_id IN (SELECT  shop_id
        FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
        WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
        AND     config_id = 10062
        AND     dr = 'N')
        AND tmp.is_distribute = '是'
        AND NOT EXISTS 
    (SELECT * FROM alg_prd.src_algo_material_recommend_cutoff_df b WHERE b.ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df')
    AND tmp.store_name = b.shop_name AND tmp.category_name = b.category_name
    )
    ) a;

-- 221  + 914 

SELECT
  DISTINCT shop_name
 FROM alg_prd.dwd_scm_sales_order_task_forecast_hf
 WHERE ds = '2024102916';




CREATE table hzy_linshi1029_haibao as 
SELECT
  data_id,
  bussiness_type,
  source_code,
  status,
  version,
  check_status,
  recommend,
  recommend_unit,
  deliver_date,
  primary_cause,
  secondary_cause,
  is_sell_out,
  notes,
  check_result,
  sheet_token,
  sheet_id,
  hs,
  type
 FROM alg_prd.dwd_seal_stock_extract_check_df_transfer
 WHERE hs = '2024102917' 
 AND type = 'experiment01'
  ORDER BY data_id;


CREATE table hzy_linshi1029_feishu as 
SELECT * from(
 SELECT
  *
 FROM alg_prd.src_feishu_extract_material_recommend_check_df
 WHERE hs = '2024102917' 
 AND type = 'experiment01'
UNION ALL 
 SELECT
  *
 FROM alg_prd.src_feishu_extract_material_recommend_check_df
 WHERE hs = '2024102916' 
 AND type = 'vegetable')
 ORDER BY data_id;

 select * from alg_prd.src_inspected_seals_pull_back where hs>0 and data_id='dc74dc21-0fbe-4445-a85b-f915787e48b1';
 -- ads_algo_material_recommend_check_df
select * from alg_prd.ads_algo_material_recommend_check_df where ds=2024102913 and data_id='dc74dc21-0fbe-4445-a85b-f915787e48b1';


SELECT * from(
 SELECT
  *
 FROM alg_prd.src_feishu_extract_material_recommend_check_df
 WHERE hs = '2024102917' 
 AND type = 'experiment01'
UNION ALL 
 SELECT
  *
 FROM alg_prd.src_feishu_extract_material_recommend_check_df
 WHERE hs = '2024102916' 
 AND type = 'vegetable')
 where data_id='dc74dc21-0fbe-4445-a85b-f915787e48b1'
 ORDER BY data_id;


-- CREATE table linshi_1030_xiafamingxi as 
 SELECT
  shop_name,
  parent_category_code,
COUNT(1)
 FROM alg_prd.dwd_scm_sales_order_task_forecast_hf
 WHERE ds = '2024103017'
 GROUP BY   shop_name,
  parent_category_code;

  SELECT  *
FROM    
    (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' AND check_status = 2
    AND type IN ('experiment02','experiment01') AND status IN ('0','3')
    ) a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
ON  a.data_id = b.data_id
WHERE parent_category_name IN ('酒水','火锅底料','冷冻','常温')
                        OR (area NOT LIKE '%厦门%' AND parent_category_name IN ('果蔬','保鲜')) limit 100;
                        
SELECT check_status,COUNT(1) FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' 
    AND type IN ('experiment02','experiment01') AND status IN ('0','3') GROUP BY check_status;

SELECT check_status,COUNT(1) FROM alg_prd.src_feishu_extract_material_recommend_check_df  WHERE hs = '${todayhh}' 
    AND type IN ('experiment02','experiment01')  GROUP BY check_status;

SELECT DISTINCT version FROM alg_prd.src_feishu_extract_material_recommend_check_df  WHERE hs = '${todayhh}' 
AND type IN ('experiment02','experiment01') AND status IN ('0','3');


--- 飞书
SELECT * FROM alg_prd.src_feishu_extract_material_recommend_check_df a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = 20241030) b  
ON  a.data_id = b.data_id
WHERE a.hs = '${todayhh}'  and b.parent_category_name in ('酒水','冷冻')
    AND a.type IN ('experiment02','experiment01') ORDER BY a.data_id limit 5000;

---  海豹
SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = 20241030) b  
ON  a.data_id = b.data_id
WHERE a.hs = '${todayhh}'  and b.parent_category_name in ('酒水','冷冻') limit 5000;
--- 
SELECT check_status,COUNT(1) FROM alg_prd.src_feishu_extract_material_recommend_check_df  WHERE hs = '${todayhh}' 
    AND type IN ('experiment02','experiment01') ORDER BY a.data_id limit 5000;