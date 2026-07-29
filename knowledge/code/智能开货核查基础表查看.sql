-- SELECT
-- max(length(rule_value))
--  FROM alg_prd_dev.ads_algo_material_recommend_check_df
--  WHERE ds = '2024101515';

-- INSERT INTO alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds) 
-- SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
-- WHERE ds = '2024102015';


-- INSERT INTO alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds) 
-- SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
-- WHERE ds = '2024101513';


INSERT INTO alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds) 
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024102413';


SELECT distinct hood_order_type FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds>'2024101915';


SELECT 
    a.hc_num,b.xr_num
FROM 
    (SELECT COUNT(*) AS hc_num,'X' AS flag FROM alg_prd.src_feishu_material_check_cutorder_di_monitor 
    WHERE hs = '2024102217' AND type IN ('normal') 
    ) a 
LEFT JOIN 
    (SELECT
        COUNT(1) AS xr_num,'X' AS flag 
    FROM 
        alg_prd.ads_algo_material_recommend_check_df a
    WHERE 
        ds = '2024102213'
    AND is_distribute = '是'
    AND (shop_id IN (SELECT  shop_id
                    FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
                    WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                    AND     config_id = 10062
                    AND     dr = 'N')
                AND parent_category_name IN ('酒水','火锅底料','冷冻','常温','果蔬','保鲜')
    AND NOT EXISTS 
    (SELECT * FROM alg_prd.src_algo_material_recommend_cutoff_df b WHERE b.ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df')
    AND a.store_name = b.shop_name AND a.category_name = b.category_name
    )
        )
    ) b  
ON  a.flag = b.flag;

--
SELECT
  folder_name,
  folder_token,
  sheet_name,
  sheet_token,
  etl_time,
  type,
  hi
 FROM alg_prd.ads_algo_feis_token_hi
 WHERE hi > '2024101217';




 SELECT
  shop_id,
  shop_name,
  material_code,
  material_name,
  source_code,
  recommend,
  recommend_unit,
  recommend_unit_code,
  bussiness_type,
  version,
  deliver_date,
  parent_category_id,
  parent_category_name,
  material_group_id,
  ds
 FROM alg_prd.dwd_scm_sales_order_task_forecast_hf
 WHERE ds = '2024102910' and shop_name = '福清一店';


SELECT
version
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2024102813';



 SELECT  COUNT(1)
FROM    
    (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' AND check_status = 2
    AND type IN ('experiment02','experiment01') AND status IN ('0','3')
    ) a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
ON  a.data_id = b.data_id
WHERE parent_category_name IN ('酒水','火锅底料','冷冻','常温')
                        OR (area NOT LIKE '%厦门%' AND parent_category_name IN ('果蔬','保鲜'));



SELECT  COUNT(1)
FROM    
    (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' AND check_status = 2
    AND type IN ('experiment02','experiment01') AND status IN ('0','3')
    ) a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
ON  a.data_id = b.data_id;


SELECT  shop_id,parent_category_name,business_type
FROM    
    (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer WHERE hs = '${todayhh}' AND check_status = 2
    AND type IN ('experiment02','experiment01') AND status IN ('0','3')
    ) a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
ON  a.data_id = b.data_id
WHERE parent_category_name IN ('酒水','火锅底料','冷冻','常温')
                        OR (area NOT LIKE '%厦门%' AND parent_category_name IN ('果蔬','保鲜')) GROUP BY shop_id,parent_category_name,business_type
;

--- leading_time = 1,
select leading_time,deliver_date from alg_prd.ads_algo_material_recommend_check_df WHERE ds= 2024102915 and store_name = '福州十一店' and  material_name = '金银玉米';
select * from alg_prd.ads_algo_material_recommend_check_df WHERE ds= 2024103015 and store_name = '福州十一店' and  material_name = '金银玉米';

--- 


SELECT
 store_name
 FROM alg_prd.ads_put_in_foundation_di
 WHERE ds = '20241107' GROUP BY store_name;


 SELECT  version,SUBSTR(version,9,2)   FROM 
        alg_prd.ads_material_recommend_num_di 
    WHERE
        ds = '20241101' and SUBSTR(version,9,2)=11;


SELECT
    material_code,MAX(material_group_id) AS material_replace_code
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    and material_code in('3001899','3720471')
    GROUP BY material_code;



SELECT
  city_name,
  store_code,
  store_name,
  parent_category_name,
  parent_category_id,
  category_name,
  category_id,
  material_code,
  material_name,
  real_qty_last5,
  open_num_last7,
  forecast_qty_2,
  recommendnum,
  sorting_inventory,
  change_amount,
  sorting_inventory_last1,
  change_amount_last1,
  open_num_low,
  open_num_high,
  material_base_unit_code,
  material_base_unit_name,
  safe_inventory,
  surplus_available_stock,
  version,
  business_type,
  divides,
  safe_day,
  add_last1,
  reduce_last1,
  sell_num,
  trans_inventory_all,
  sell_num_low,
  sell_num_hight,
  safe_inventory_avg,
  forecast_inventory_avg,
  recommendnum_hc,
  status,
  real_calc_sell,
  forecast,
  recommendnum_1,
  recommendunit,
  max_qty,
  shop_id,
  source_code,
  real_inventory,
  receive
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2024111711' AND  parent_category_name = '火锅底料' and is_distribute='是' and category_name='底料';

 SELECT real_inventory from  alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2024111811' AND  parent_category_name = '酒水' and is_distribute='是' and 
 real_inventory!=0;


 SELECT inventory from alg_prd.src_algo_material_inventory_df a where ds=20241118 and hs = 11
 and ( SELECT 1 from  alg_prd.ads_algo_material_recommend_check_df b
 WHERE ds = '2024111811' AND  parent_category_name = '酒水' and is_distribute='是');


-- SELECT real_inventory from  alg_prd.ads_algo_material_recommend_check_df
-- WHERE ds = '2024111812' AND  parent_category_name = '酒水' and real_inventory=0;
SELECT * FROM alg_prd.dwd_algo_material_constraint_condition_di WHERE hi='2024111811';


SELECT          'X' AS link_flag
                ,GET_JSON_OBJECT(config_values_json,'$.formula') AS formula
                ,GET_JSON_OBJECT(config_values_json,'$.priority') AS priority
                ,GET_JSON_OBJECT(config_values_json,'$.value') AS value
                ,REPLACE(REPLACE(config_values_json,"('","['"),"')","']") AS config_values_json
            FROM alg_prd.src_scm_config_field_value_group_df
            WHERE ds = MAX_PT ('alg_prd.src_scm_config_field_value_group_df')
            AND module_type='order_goods_config'
            AND status = 0;


SELECT     parent_category_name, 
    status, recommendnum,
    recommendnum_1,
    recent_order_forbid_date_cnt, 
    sell_num_avg_begin_inventory, 
    sell_num_avg_after_tomorrow,recommendunitcode,unit_denominator,unit_molecule from(
SELECT 
            city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,a.material_code,material_name,real_qty_last5,open_num_last7,
            forecast_qty_2,recommendnum,sorting_inventory,change_amount,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,a.material_base_unit_code,
            material_base_unit_name,safe_inventory,surplus_available_stock,version,business_type,divides,safe_day,add_last1,reduce_last1,sell_num,trans_inventory_all,
            sell_num_low,sell_num_hight,safe_inventory_avg,forecast_inventory_avg,recommendnum_hc,status,real_calc_sell,forecast,recommendnum_1,recommendunit,
            max_qty,shop_id,source_code,real_inventory,receive,trans_inventory_all_real,trans_inventory_today,trans_inventory_tomorrow,material_replace_code
            ,is_short_sku
            ,expiration_date,max_inventory_date,date_of_stocking,non_daily_leading_time,recent_order_forbid_date_cnt,inventory_level,if(store_delivery_type= '非日配店','非日配',store_delivery_type),order_type,
            hood_sign,deliver_date,short_insurance_inventory,leading_time,sell_num_avg_today,sell_num_avg_tomorrow,sell_num_avg_after_tomorrow,
            sell_num_avg_yesterday,sell_num_avg_begin_inventory,sell_num_avg_sellday,trans_sell_num_avg,spec_proportion,real_order_num,min_target_inventory,
            max_target_inventory,is_weekend,next_order_date,is_order_day,sales_days,is_open_gyl,is_sale,recommendunitcode,IF (is_thaw_time='1','是','否')
            ,forecast_today,forecast_tomorrow,forecast_after_tomorrow,forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7,forecast_yesterday
            ,NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_4_sale'),0),NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_5_sale'),0)
            ,NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_6_sale'),0),NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_7_sale'),0)
            ,replace_material_status --判断规则True还是False
            ,b.unit_denominator
            ,b.unit_molecule
        FROM 
            (SELECT
                *,'X' AS link_flag
            FROM 
                alg_prd.ads_algo_material_recommend_check_df
            WHERE 
                ds = '2024111411' and store_name = '长沙二十八店' and material_code='1000155'
            ) a 
        left JOIN (
 SELECT 
        material_unit_code,material_code,unit_denominator ,unit_molecule,material_base_unit_code,unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '20241113'
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    WHERE 
        ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')) b on a.material_code=b.material_code and a.recommendunitcode = b.material_unit_code
);


--- 
SELECT
    (NVL(a.trans_inventory_all,0) - NVL(a.trans_inventory_tomorrow,0) - NVL(a.trans_inventory_t2,0) - NVL(a.trans_inventory_t3,0)),
    IF(a.leading_time >= 2,NVL(a.trans_inventory_tomorrow,0),0) + IF(a.leading_time >= 3,NVL(a.trans_inventory_t2,0),0),
    IF(a.leading_time >= 1,a.calc_date_sale,0) ,
    IF(a.leading_time >= 1,a.tomorrow_sale,0) ,
    IF(a.leading_time >= 2,a.after_tomorrow_sale,0),
    leading_time,
    NVL(((a.recommendnum * l.unit_molecule) / l.unit_denominator),0)
        AS sell_num_avg_begin_inventory
 FROM alg_prd.ads_algo_material_recommend_check_df a where 
 ds = '2024111411' and store_name = '长沙二十八店' and material_code='1000155';


 SELECT 
       material_name,material_unit_code,material_unit_name,material_code,unit_denominator ,unit_molecule,material_base_unit_code,unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '20241113'
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    WHERE 
        ds =20241113
        and material_code='1000155' AND material_unit_code='V23';


--- 
WITH material_recommend AS 
(
    SELECT 
        DATEADD(TO_DATE('${today}','yyyymmdd'),CAST(GET_JSON_OBJECT(calc_log,'$.fc_inv.leading_time') AS int)+1,'dd') AS sale_date
        ,shopid,shopname,material_code,material_name,store_code,business_type,unitdenominator,unitmolecule
        ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,sourcecode AS source_code
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory') AS safe_inventory
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.divides') AS divides
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.safe_day') AS safe_day
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_short_sku') AS is_short_sku
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.expiration_date') AS expiration_date
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') AS trans_inventory_all
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today}', ".unsigned_inventory")),0) AS trans_inventory_today
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+1}', ".unsigned_inventory")),0) AS trans_inventory_tomorrow
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+2}', ".unsigned_inventory")),0) AS trans_inventory_t2
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+3}', ".unsigned_inventory")),0) AS trans_inventory_t3
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.real_calc_sell') AS real_calc_sell
        ,CONCAT('${today}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today}'),'$.forecast_qty'),','
        ,'${today+1}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+1}'),'$.forecast_qty'),','
        ,'${today+2}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+2}'),'$.forecast_qty'),','
        ,'${today+3}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+3}'),'$.forecast_qty'),','
        ,'${today+4}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+4}'),'$.forecast_qty'),','
        ,'${today+5}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+5}'),'$.forecast_qty'))
             AS forecast
        ,GET_JSON_OBJECT(calc_log,'$.real_inventory') AS real_inventory
        ,GET_JSON_OBJECT(calc_log,'$.receive') AS receive
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_beginning_inventory'),0) AS new_beginning_inventory
        ,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.non_daily_leading_time'),0) + NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt'),0) AS date_of_stocking
        ,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.non_daily_leading_time'),0) AS non_daily_leading_time
        ,NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt'),0) AS recent_order_forbid_date_cnt
        ,NVL(GET_JSON_OBJECT(calc_log,'$.deduct.inventory_level'),0) AS inventory_level
        ,NVL(GET_JSON_OBJECT(calc_log,'$.store_delivery_type'),"") AS store_delivery_type
        ,NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") AS order_type
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.hood_sign'),"false") AS hood_sign
        ,GET_JSON_OBJECT(calc_log,'$.str_deliver_date') AS deliver_date
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.residue') AS short_insurance_inventory
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.leading_time') AS leading_time
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.min_target_inventory') AS min_target_inventory
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.max_target_inventory') AS max_target_inventory
        ,GET_JSON_OBJECT(calc_log,'$.is_work_time') as is_thaw_time
        ,GET_JSON_OBJECT(calc_log,'$.is_chao_ma') as is_chao_ma
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today}'),'$.forecast_qty') as forecast_today
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+1}'),'$.forecast_qty') as forecast_tomorrow
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+2}'),'$.forecast_qty') as forecast_after_tomorrow
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+3}'),'$.forecast_qty') as forecast_today_4
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+4}'),'$.forecast_qty') as forecast_today_5
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+5}'),'$.forecast_qty') as forecast_today_6
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+6}'),'$.forecast_qty') as forecast_today_7
        ,NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.next_order_date'),0) AS next_order_date
        ,IF (GET_JSON_OBJECT(calc_log,'$.tgt_inv.order_forbid_date_list') LIKE IF(NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") = '早截单','%${today+1}%','%${today}%'),'否','是') AS is_order_day
        ,CASE WHEN status IN ('0','3') THEN '正常'
            WHEN sourcecode IS NULL OR sourcecode = '' THEN '蜀海不可开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_not_order_day') = 'true' THEN '配置今日不开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = 0 THEN '菜品未售卖'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = -1 THEN '缺失BOM数据'
            ELSE '替换物料的其他物料开货'
        END AS data_status
        ,IF (GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = 0,0,1) AS material_dish_status
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.sale_date_sale'),0) AS sale_date_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.calc_date_sale'),0) AS calc_date_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.tomorrow_sale'),0) AS tomorrow_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.after_tomorrow_sale'),0) AS after_tomorrow_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.yesterday_sale'),0) AS yesterday_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.calc_date_sale_log'),0) AS calc_date_sale_log
        ,GET_JSON_OBJECT(calc_log,'$.hood.hood_order_type') AS hood_order_type
        ,GET_JSON_OBJECT(calc_log,'$.hood.order_real_json') AS order_real_json
        ,GET_JSON_OBJECT(calc_log,'$.rslt_spec.min_quantity') AS min_quantity
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date') as final_date
    FROM 
        alg_prd.ads_material_recommend_num_di 
    WHERE
        ds = '20241114' and version like "2024111411%" and material_code= '1000155' and shopname = '长沙二十八店'
),
inventory AS 
    (SELECT 
        shop_id,material_code,available_stock,ds
    FROM 
        alg_prd.dwd_seal_stock_scm_inventory_df
    WHERE 
        ds = '20241114'
    )
SELECT 
NVL(i.available_stock,0),
    (NVL(a.trans_inventory_all,0) - NVL(a.trans_inventory_tomorrow,0) - NVL(a.trans_inventory_t2,0) - NVL(a.trans_inventory_t3,0)),
    IF(a.leading_time >= 2,NVL(a.trans_inventory_tomorrow,0),0) + IF(a.leading_time >= 3,NVL(a.trans_inventory_t2,0),0),
    IF(a.leading_time >= 1,a.calc_date_sale,0) ,
    IF(a.leading_time >= 1,a.tomorrow_sale,0) ,
    IF(a.leading_time >= 2,a.after_tomorrow_sale,0),
    leading_time
from material_recommend a
LEFT JOIN 
    inventory i 
ON  a.shopid = i.shop_id
AND a.material_code = i.material_code;


---
SELECT GREATEST(3, 1);

---- 

SELECT
  city_name,
  store_code,
  store_name,
  parent_category_name,
  parent_category_id,
  category_name,
  category_id,
  material_code,
  material_name,
  real_qty_last5,
  open_num_last7,
  forecast_qty_2,
  recommendnum,
  sorting_inventory,
  change_amount,
  sorting_inventory_last1,
  change_amount_last1,
  open_num_low,
  open_num_high,
  material_base_unit_code,
  material_base_unit_name,
  safe_inventory,
  surplus_available_stock,
  version,
    order_type
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2024111911' and material_code='3004774' and store_name='郑州十九店';


 select * from alg_prd.ads_algo_material_recommend_check_df WHERE ds= 2024112111 and store_name = '兰州八店' and  material_code = '4030780'; -- 40175


 select * from alg_prd.ads_algo_material_recommend_check_df WHERE ds= 2024112111 and store_name = '兰州八店' and  material_replace_code = '40175'; -- 40175


SELECT * from alg_prd.ads_material_recommend_num_di 
where ds='20241121' and version LIKE "2024112111%" 
and shopname = '南宁五店' and material_code='4049239';


SELECT * from alg_prd.ads_material_recommend_num_di 
where ds='20241117' and version LIKE "2024111711%" 
and shopname = '杭州十二店' and material_code='3001899';


SELECT * from alg_prd.ads_material_recommend_num_di 
where ds='20241011' and version LIKE "2024101111%" 
and shopname = '杭州十二店' and material_code='3001899';

SELECT * from alg_prd.ads_material_recommend_num_di 
where ds='20241120' and version LIKE "2024112011%" 
and shopname = '杭州十二店' and material_code='3001899';

--- 
SELECT sell_num_avg_begin_inventory
 FROM alg_prd_dev.ads_algo_material_recommend_check_df
 WHERE ds = '2024111111';

 SELECT a.store_code,a.material_code,a.sell_num_avg_begin_inventory,b.sell_num_avg_begin_inventory
 FROM alg_prd.ads_algo_material_recommend_check_df a 
 LEFT JOIN (SELECT store_code,material_code,sell_num_avg_begin_inventory
 FROM alg_prd_dev.ads_algo_material_recommend_check_df
 WHERE ds = '2024111111') b
 on a.store_code=b.store_code and a.material_code = b.material_code
 WHERE ds = '2024111111';


 select store_code,pos_store_id,sap_store_id,city_name,store_status_code FROM  cmdm.dim_pub_store_basic  WHERE ds = MAX_PT('cmdm.dim_pub_store_basic') and city_name in ('北京','南京');

 ---

 select * from alg_prd.ads_algo_material_recommend_check_df where ds = '2024120111' and store_name='兰州一店' and material_code= '3006709';


 SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df;

---
SELECT * from alg_prd_dev.dwd_material_relate_priority_df 
WHERE ds = 2024120111 and store_name = '兰州一店' and  materia_relate_id='674DF009EA3EC4EB00000000115F7000';

---
SELECT * from alg_prd_dev.dwd_material_relate_priority_df 
WHERE ds >= 2024120111 and store_name = '兰州一店' and  materia_relate_id='674DF009EA3EC4EB00000000115F7000';

---
SELECT 
        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
        ,priority
        ,DENSE_RANK() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn
    FROM 
        udi.src_aidish_pro_bom_stock_consume_df 
    WHERE 
        ds = MAX_PT ('udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N' and materia_relate_id='674DF009EA3EC4EB00000000115F7000';

-- 
SELECT * FROM alg_prd.ads_material_recommend_num_di WHERE ds = '20241130'  and shopname='兰州一店' and material_code= '3006709';

---
SELECT * FROM alg_prd.ads_material_recommend_num_di WHERE ds = '20241201'  and version like '2024120109%'and  shopname='兰州一店' and material_code= '3004872';
SELECT * FROM alg_prd.ads_material_recommend_num_di WHERE ds = '20241201'  and version like '2024120110%'and  shopname='兰州一店' and material_code= '3004872';
SELECT * FROM alg_prd.ads_material_recommend_num_di WHERE ds = '20241201'  and version like '2024120111%'and  shopname='兰州一店' and material_code= '3004872';
---


---
SELECT * FROM alg_prd.ads_material_recommend_num_di WHERE ds = '20241201'  and version like '2024120109%'and  shopname='兰州一店' and material_code= '3006709';
SELECT * FROM alg_prd.ads_material_recommend_num_di WHERE ds = '20241201'  and version like '2024120110%'and  shopname='兰州一店' and material_code= '3006709';
SELECT * FROM alg_prd.ads_material_recommend_num_di WHERE ds = '20241201'  and version like '2024120111%'and  shopname='兰州一店' and material_code= '3006709';
---
select * from udi.src_chain_scm_prediction_rule_df where ds = '20241201';


SELECT
*
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2024112911' and store_name ='抚州一店' and parent_category_name='酒水';


--
SELECT
*
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2024120211' and store_name ='湘潭一店' and material_code='4034850';

--

SELECT
*
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2024120211' and store_name ='北京三店' and material_code='4226411';

--
SELECT
*
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2024120211' and store_code = '101031';

--
select 
        pos_store_id,material_code,
        material_unit,inventory,trans_inventory,out_sale,residue
        from alg_prd.src_algo_material_inventory_df 
        where ds=20241205 and hs=10 and store_code = '101031' and material_code='4226411';


---
SELECT 
shop_id AS pos_store_id,
material_code,
available_stock AS inventory, --库存快照，8/12点库存
material_unit_code AS material_unit 
FROM alg_prd.dwd_seal_stock_scm_inventory_df 
where ds='20241205' and shop_code = '101031' and material_code='4226411';

-- 
SELECT 
store_code,shop_id AS pos_store_id,material_code,
NVL(onthewaynum,0) + NVL(onthewaynum_signfor,0) AS unsigne_inventory,
NVL(onthewaynum,0) AS unsigne_inventory_signfor,
onthewayunitcode AS material_unit,SUBSTR(REPLACE(onthewaydate,'-',''),1,8) AS delivery_date 
FROM alg_prd.dws_stock_opengoods_ontheway_material_replace_df
WHERE ds = '20241205';

--- 

SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024121011' and store_name='北京三店' and material_code in ('4701436','4226411');
--

SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024121011' and store_name='北京十九店' and material_code in ('4701436','4226411');


---
SELECT
real_inventory
FROM alg_prd.ads_algo_material_recommend_check_df a where ds = '2024121311';

---
SELECT
real_inventory,b.available_stock
FROM alg_prd.ads_algo_material_recommend_check_df a
left JOIN (SELECT 
        shop_name,material_code, available_stock
    FROM 
        alg_prd.src_seal_stock_scm_inventory_12_df
    WHERE 
        ds = '${today}'
    AND dr = 'N') b on a.store_name = b.shop_name AND a.material_code = b.material_code
WHERE ds = '2024121211';

---
SELECT 
        shop_id,material_code, available_stock
    FROM 
        alg_prd.src_seal_stock_scm_inventory_12_df
    WHERE 
        ds = '${today}'
    AND dr = 'N';




-- 冷冻
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024121212' and parent_category_name = '冷冻' and rule_value='【冷冻】异常（有替换物料异常）';

-- 
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024121212' and parent_category_name = '冷冻' and rule_value='【冷冻】异常（有替换物料异常）';


---
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024121213' and store_name = '海口八店' and material_code='4047443';

----
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024121213' and store_name = '福州二店' and material_code='4046984';

--
----
SELECT * FROM alg_prd_dev.ads_algo_material_recommend_check_df 
WHERE ds = '2024121213' and store_name = '福州七店' and material_code='4048084'; --version = 20241212131111


----
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024121411' and store_name = '温州三店' and material_code='3005058'; --version = 20241212131111

----
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024121411' and store_name = '湖州七店' and material_code='3005058'; --version = 20241212131111


----
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024121511' and store_name = '湖州七店' and material_code='3005058'; --version = 20241212131111

---
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024121511' and store_name = '温州三店' and material_code='3005058'; --version = 20241212131111


--
select * from udi.src_chain_scm_prediction_rule_df WHERE ds=MAX_PT('udi.src_chain_scm_prediction_rule_df');


--
SELECT DISTINCT json_base from alg_prd.dwd_algo_material_constraint_condition_di where hi=MAX_PT('alg_prd.dwd_algo_material_constraint_condition_di');