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



SELECT b.config_values_json,city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,material_code,material_name,real_qty_last5,open_num_last7,
            forecast_qty_2,recommendnum,sorting_inventory,change_amount,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,material_base_unit_code,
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
            ,data_status,replace_material_status
            ,CAST(b.priority AS INT) AS priority,b.value
        FROM 
            (SELECT
                *,'X' AS link_flag
            FROM 
                alg_prd.ads_algo_material_recommend_check_df
            WHERE 
                ds = '${todayhh}'
            ) a 
        LEFT JOIN 
            (SELECT 
                'X' AS link_flag
                ,GET_JSON_OBJECT(config_values_json,'$.formula') AS formula
                ,GET_JSON_OBJECT(config_values_json,'$.priority') AS priority
                ,GET_JSON_OBJECT(config_values_json,'$.value') AS value
                ,REPLACE(REPLACE(config_values_json,"('","['"),"')","']") AS config_values_json
            FROM alg_prd.src_scm_config_field_value_group_df
            WHERE ds = MAX_PT ('alg_prd.src_scm_config_field_value_group_df')
            AND module_type='order_goods_config'
            AND status = 0
            ) b
        ON  a.link_flag = b.link_flag;

--
SELECT status,COUNT(1) FROM alg_prd.ads_material_recommend_num_di a
where a.ds = '20241228' and a.version='20241228100000'
 GROUP BY status;
--
-- INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds)
-- SELECT 
--     *
-- FROM alg_prd.ads_algo_material_recommend_check_df
-- WHERE ds = 2024122810
-- ;


---
select rule_value,COUNT(1)
FROM alg_prd.ads_algo_material


_recommend_check_df
WHERE ds = 2024122810 GROUP BY rule_value;

--
select rule_value,COUNT(1) from alg_prd_dev.ads_algo_material_recommend_check_df 
where ds = 2024123111 GROUP BY rule_value;

--
select rule_value,COUNT(1) from alg_prd.ads_algo_material_recommend_check_df 
where ds = 2024123111 GROUP BY rule_value;

--
SELECT
  status,COUNT(1)
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025010111' GROUP BY status;

--
--
SELECT
  status,COUNT(1)
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025010111' GROUP BY status;

---
select a.store_code,a.material_code,a.trans_inventory_today,b.trans_inventory_today1 
                from alg_prd.ads_algo_material_recommend_check_df a 
    left JOIN (select store_code,material_code,sum(onthewaynum) trans_inventory_today1 
            from alg_prd.dws_stock_opengoods_ontheway_hh_df 
             where  ds = '${today}' AND hh = 8
    AND TO_CHAR(onthewaydate,'yyyymmdd') = '${today}'
    GROUP BY 
        store_code,material_code) b
    on a.store_code = b.store_code and a.material_code = b.material_code
    where ds = 2025010111 
               ; 
---

SELECT 
        a.store_code,a.material_code,SUM(onthewaynum) AS onthewaynum,sum(b.trans_inventory_today) as today  
    FROM 
        alg_prd.dws_stock_opengoods_ontheway_hh_df a 
        INNER  JOIN (select store_code,material_code,trans_inventory_today 
                from alg_prd.ads_algo_material_recommend_check_df where ds = 2025010111) b
            ON a.store_code = b.store_code and b.material_code=a.material_code
         WHERE ds = '${today}' 
    AND hh = 11
    AND TO_CHAR(onthewaydate,'yyyymmdd') = '${today}'
    GROUP BY 
        a.store_code,a.material_code;

--
SELECT * 
from alg_prd_dev.ads_algo_material_recommend_check_df 
where ds = 2025010118;

--
set odps.sql.type.system.odps2 = true;
SELECT 
    d.sap_code          -- sap门店编码
    ,d.short_name       -- 门店简称
    ,d.customer_code    -- 客户编码
    ,f.store_code       -- 门店编码 
    ,f.store_name AS shopName   -- 门店名称
    ,f.pos_store_id AS shopId   -- pos门店id
    ,d.sap_product_code AS material_code    -- 物料编码
    ,e.material_name                        -- 物料名称
    ,d.item_status
    ,d.delivery_date as onTheWayDate        -- 交货日期
    ,cast(nvl(d.real_ship_num*e.unit_molecule/e.unit_denominator,0)AS DOUBLE) as onTheWayNum  -- 在途数量
    ,e.material_base_unit_code AS onTheWayUnitCode  -- 在途物料基本单位编码
    ,e.unit_name AS onTheWayUnit            -- 在途物料基本单位名称
    ,GETDATE() AS currentDate               -- 当前时间
    ,to_char(GETDATE(),'yyyymmddhh') AS version     -- 数据版本
    ,GETDATE()
FROM (
    SELECT 
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.delivery_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
        ,b.item_status
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh>1
        -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
        -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
        ) a 
    INNER JOIN (
        SELECT  
            order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh>1
        -- AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) c 
    ON a.customer_code = c.code
    ) d 
LEFT JOIN (
    SELECT 
        DISTINCT 
        material_code               -- 物料编码
        ,material_name              -- 物料名称
        ,material_base_unit_code    -- 物料基本单位
        ,t2.unit_name               -- 物料基本单位名称
        ,material_unit_code         -- 物料开货单位编码
        ,unit_denominator           -- 开货单位转基本单位分母
        ,unit_molecule              -- 开货单位转基本单位分子
    FROM alg_prd.dwd_jxc_scm_stock_material_unit_df t1
    LEFT JOIN (
        SELECT 
            unit_code   -- 基本单位编码
            ,unit_name  -- 基本单位名称
        FROM (
            SELECT 
                unit_code,unit_name,ROW_NUMBER() OVER(PARTITION BY unit_code ORDER BY unit_name) AS rn  
            FROM (
                SELECT 
                    msehi AS unit_code -- 单位编码
                    ,mseht AS unit_name -- 单位名称
                FROM udi.ods_chain_t006a_df 
                WHERE ds = MAX_PT('udi.ods_chain_t006a_df')
                AND spras = '1'
                GROUP BY msehi,mseht
                )a
            )b
        WHERE rn=1
    ) t2 
    ON t1.material_base_unit_code = t2.unit_code
    WHERE ds=MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) e 
ON d.sap_product_code = e.material_code
AND d.unit_no = e.material_unit_code
INNER JOIN (
    SELECT 
        pos_store_id    -- pos门店id
        ,store_code     -- 门店编码
        ,store_name     -- 门店名称
        ,sap_store_id   -- sap门店id
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic ')
    ) f 
ON d.sap_code = f.sap_store_id
WHERE store_code = '111051' and material_code='4028514'
;

--- 
SELECT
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
 WHERE ds = '20250101' 
 AND hs = '11' and  store_code = '111051' and material_code='4028514';
 ----
select a.store_code,a.material_code,a.trans_inventory_today,b.trans_inventory,
nvl(GET_JSON_OBJECT(b.trans_inventory,'$.${today}.unsigned_inventory'),0)
                from alg_prd.ads_algo_material_recommend_check_df a 
    left JOIN (select * FROM alg_prd.src_algo_material_inventory_df
 WHERE ds = '20250101' 
 AND hs = '11') b
    on a.store_code = b.store_code and a.material_code = b.material_code
    where a.ds = 2025010111 
               ; 

 --- 
 SELECT 
        store_code,shopid,material_code,onthewaydate
    FROM 
        alg_prd.dws_stock_opengoods_ontheway_hh_df
    WHERE 
        ds = '${today}' and store_code = '111051' and material_code='4028514' and 
        hh>2;
----
 SELECT 
        store_code,shopid,material_code,onthewaydate
    FROM 
        alg_prd.dws_stock_opengoods_ontheway_hh_df
    WHERE 
        ds >=20241201 and store_code = '111051' and material_code='4028514' and 
        hh>0;
----
    SELECT 
        store_code,shopid,material_code,onthewaydate
    FROM 
        alg_prd.dws_stock_opengoods_signfor_hh_df
    WHERE 
        ds = '${today}' and store_code = '111051' and material_code='4028514'
    AND CAST(hh AS int) >= 8;

---
SELECT * FROM alg_prd.dws_stock_opengoods_ontheway_material_replace_df
        WHERE ds = 20250101 and store_code = '111051' and material_code='4028514';

---
select * from alg_prd_dev.ads_algo_material_recommend_check_df where ds = 2025010211 and store_code='107094';
select * from alg_prd.ads_algo_material_recommend_check_df where ds = 2025010211 and store_code = '107094';

--- 
SELECT  city_name,store_code
        ,store_name
        ,parent_category_name
        ,parent_category_id
        ,category_name
        ,category_id
        ,material_code
        ,material_name
        ,real_qty_last5
        ,open_num_last7
        ,forecast_qty_2
        ,recommendnum
        ,sorting_inventory
        ,change_amount
        ,sorting_inventory_last1
        ,change_amount_last1
        ,open_num_low
        ,open_num_high
        ,material_base_unit_code
        ,material_base_unit_name
        ,safe_inventory
        ,surplus_available_stock
        ,version
        ,business_type
        ,divides
        ,safe_day
        ,add_last1
        ,reduce_last1
        ,sell_num
        ,trans_inventory_all
        ,sell_num_low
        ,sell_num_hight
        ,safe_inventory_avg
        ,forecast_inventory_avg
        ,recommendnum_hc
        ,status
        ,real_calc_sell
        ,forecast
        ,recommendnum_1
        ,recommendunit
        ,max_qty
        ,shop_id
        ,source_code
        ,real_inventory
        ,receive
        ,trans_inventory_all_real
        ,trans_inventory_today
        ,trans_inventory_tomorrow
        ,material_replace_code
        ,is_short_sku
        ,expiration_date
        ,max_inventory_date
        ,date_of_stocking
        ,non_daily_leading_time
        ,recent_order_forbid_date_cnt
        ,inventory_level
        ,store_delivery_type
        ,order_type
        ,hood_sign
        ,deliver_date
        ,short_insurance_inventory
        ,leading_time
        ,sell_num_avg_today
        ,sell_num_avg_tomorrow
        ,sell_num_avg_after_tomorrow
        ,sell_num_avg_yesterday
        ,sell_num_avg_begin_inventory
        ,sell_num_avg_sellday
        ,trans_sell_num_avg
        ,spec_proportion
        ,real_order_num
        ,min_target_inventory
        ,max_target_inventory
        ,is_weekend
        ,redeuce_today
        ,is_thaw_time
        ,is_chao_ma
        ,forecast_today
        ,forecast_tomorrow
        ,forecast_after_tomorrow
        ,rule_value
        ,beginning_inventory
        ,uuid() as data_id
        ,next_order_date
        ,is_order_day
        ,sales_days
        ,is_open_gyl
        ,is_sale
        ,recommendunitcode
        ,turnover_day
        ,data_status
        ,replace_material_status
        ,area
        ,order_inspection
        ,is_distribute
        ,if_manual_buffer
        ,forecast_today_4
        ,forecast_today_5
        ,forecast_today_6
        ,forecast_today_7
        ,forecast_yesterday
        ,calc_date_sale_log
        ,foc_rate
        ,hood_order_type
        ,order_real_json
        ,min_quantity
        ,final_date
        ,limit_quantity_day
FROM    alg_prd.ads_algo_material_recommend_check_df
WHERE   ds = 2024122611 and store_name = '北京十七店'
GROUP BY city_name
            ,store_code
            ,store_name
            ,parent_category_name
            ,parent_category_id
            ,category_name
            ,category_id
            ,material_code
            ,material_name
            ,real_qty_last5
            ,open_num_last7
            ,forecast_qty_2
            ,recommendnum
            ,sorting_inventory
            ,change_amount
            ,sorting_inventory_last1
            ,change_amount_last1
            ,open_num_low
            ,open_num_high
            ,material_base_unit_code
            ,material_base_unit_name
            ,safe_inventory
            ,surplus_available_stock
            ,version
            ,business_type
            ,divides
            ,safe_day
            ,add_last1
            ,reduce_last1
            ,sell_num
            ,trans_inventory_all
            ,sell_num_low
            ,sell_num_hight
            ,safe_inventory_avg
            ,forecast_inventory_avg
            ,recommendnum_hc
            ,status
            ,real_calc_sell
            ,forecast
            ,recommendnum_1
            ,recommendunit
            ,max_qty
            ,shop_id
            ,source_code
            ,real_inventory
            ,receive
            ,trans_inventory_all_real
            ,trans_inventory_today
            ,trans_inventory_tomorrow
            ,material_replace_code
            ,is_short_sku
            ,expiration_date
            ,max_inventory_date
            ,date_of_stocking
            ,non_daily_leading_time
            ,recent_order_forbid_date_cnt
            ,inventory_level
            ,store_delivery_type
            ,order_type
            ,hood_sign
            ,deliver_date
            ,short_insurance_inventory
            ,leading_time
            ,sell_num_avg_today
            ,sell_num_avg_tomorrow
            ,sell_num_avg_after_tomorrow
            ,sell_num_avg_yesterday
            ,sell_num_avg_begin_inventory
            ,sell_num_avg_sellday
            ,trans_sell_num_avg
            ,spec_proportion
            ,real_order_num
            ,min_target_inventory
            ,max_target_inventory
            ,is_weekend
            ,redeuce_today
            ,is_thaw_time
            ,is_chao_ma
            ,forecast_today
            ,forecast_tomorrow
            ,forecast_after_tomorrow
            ,rule_value
            ,beginning_inventory
            ,next_order_date
            ,is_order_day
            ,sales_days
            ,is_open_gyl
            ,is_sale
            ,recommendunitcode
            ,turnover_day
            ,data_status
            ,replace_material_status
            ,area
            ,order_inspection
            ,is_distribute
            ,if_manual_buffer
            ,forecast_today_4
            ,forecast_today_5
            ,forecast_today_6
            ,forecast_today_7
            ,forecast_yesterday
            ,calc_date_sale_log
            ,foc_rate
            ,hood_order_type
            ,order_real_json
            ,min_quantity
            ,final_date
            ,limit_quantity_day
;
--- 
SELECT * 
FROM    alg_prd.ads_algo_material_recommend_check_df
WHERE   ds = 2024122611 and store_name = '北京十七店';


select * from alg_prd_dev.ads_algo_material_recommend_check_df WHERE ds = 2024122611 and store_name = '北京十七店';

--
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
  receive,
  trans_inventory_all_real,
  trans_inventory_today,
  trans_inventory_tomorrow,
  material_replace_code,
  is_short_sku,
  expiration_date,
  max_inventory_date,
  date_of_stocking,
  non_daily_leading_time,
  recent_order_forbid_date_cnt,
  inventory_level,
  store_delivery_type,
  order_type,
  hood_sign,
  deliver_date,
  short_insurance_inventory,
  leading_time,
  sell_num_avg_today,
  sell_num_avg_tomorrow,
  sell_num_avg_after_tomorrow,
  sell_num_avg_yesterday,
  sell_num_avg_begin_inventory,
  sell_num_avg_sellday,
  trans_sell_num_avg,
  spec_proportion,
  real_order_num,
  min_target_inventory,
  max_target_inventory,
  is_weekend,
  redeuce_today,
  is_thaw_time,
  is_chao_ma,
  forecast_today,
  forecast_tomorrow,
  forecast_after_tomorrow,
  rule_value,
  beginning_inventory,
  data_id,
  next_order_date,
  is_order_day,
  sales_days,
  is_open_gyl,
  is_sale,
  recommendunitcode,
  turnover_day,
  data_status,
  replace_material_status,
  area,
  order_inspection,
  is_distribute,
  if_manual_buffer,
  forecast_today_4,
  forecast_today_5,
  forecast_today_6,
  forecast_today_7,
  forecast_yesterday,
  calc_date_sale_log,
  foc_rate,
  hood_order_type,
  order_real_json,
  min_quantity,
  final_date,
  limit_quantity_day,
  ds
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025010220' limit 100;

 --
 select status,COUNT(1)
  FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025010220' GROUP BY status;

 --
  --
 select * 
  FROM alg_prd.ads_material_recommend_num_di
 WHERE ds = '20250102' and version = '20250102110000' and material_code = '4004104' and shopname='上海十八店';

 ---

select * from alg_prd.ads_material_recommend_num_di 
where ds = 20250101 and version = '20250101150000' 
and shopname='重庆一店' and material_code = '1000155';


--- 
select version,COUNT(1) from alg_prd.ads_material_recommend_num_di where ds= 20250103 GROUP BY version;

---
 select status,COUNT(1)
FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025010220' GROUP BY status;
---

---
 select COUNT(1)
FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025010111' and trans_inventory_all_real<trans_inventory_today ;




---
 select *
FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025010311' and store_name = '景德镇一店';
 
 
--
SELECT 
    * 
FROM 
    alg_prd.src_algo_material_inventory_df WHERE ds>=20250101
and store_code='121069' and material_code = '3009317' order BY ds,hs;


--
select * from alg_prd.src_seal_stock_scm_inventory_hour_df where ds>= 2025010108 and shop_code='121069' and material_code = '3009317';


--
select status,COUNT(1)
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025010411' GROUP BY status;
---
 
 
 --
 
select * from alg_prd.ads_material_recommend_num_di 
where ds = 20250101 and version = '20250101110000' 
and store_code='121069' and material_code = '3009317';

--
select * from  alg_prd.dwd_jxc_scm_stock_material_unit_df a;


--
SELECT   TO_CHAR(change_time, 'yyyyMMdd') AS formatted_date
 from  udi.ods_chain_scm_material_change_record_df a  WHERE ds =MAX_PT('udi.ods_chain_scm_material_change_record_df') and TO_CHAR(change_time, 'yyyyMMdd') = 20241231 limit 100;

--
SELECT avg(avg_hight_dailysales),avg(avg_low_dailysales),MEDIAN(avg_hight_dailysales) from alg_prd_dev.ads_algo_material_avg_dailysales_df WHERE ds=MAX_PT('alg_prd_dev.ads_algo_material_avg_dailysales_df');
SELECT avg(avg_hight_dailysales),avg(avg_low_dailysales),MEDIAN(avg_hight_dailysales)  from alg_prd.ads_algo_material_avg_dailysales_df WHERE ds=MAX_PT('alg_prd_dev.ads_algo_material_avg_dailysales_df') ;

SELECT *      FROM alg_prd.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ("alg_prd.dws_chain_scm_material_change_record_df");
--

SELECT * from alg_prd.ads_algo_material_avg_dailysales_fix_df WHERE  ds=MAX_PT('alg_prd.ads_algo_material_avg_dailysales_fix_df') and shop_name='上海八十二店';
SELECT * from alg_prd_dev.ads_algo_material_avg_dailysales_fix_df WHERE  ds=MAX_PT('alg_prd_dev.ads_algo_material_avg_dailysales_fix_df') and shop_name = '上海八十二店';

--
create table hzy_linshi_0103a as 
SELECT * from alg_prd.ads_algo_material_avg_dailysales_df where ds = MAX_PT('alg_prd.ads_algo_material_avg_dailysales_df');
--
SELECT MEDIAN(avg_dailysales_7),avg(avg_hight_dailysales),AVG(avg_low_dailysales) from hzy_linshi_0103a;
SELECT MEDIAN(avg_dailysales_7),avg(avg_hight_dailysales),AVG(avg_low_dailysales) from alg_prd.ads_algo_material_avg_dailysales_df WHERE ds= MAX_PT('alg_prd.ads_algo_material_avg_dailysales_df');
---
--
SELECT
  avg(avg_dailysales_7),
  avg(avg_hight_dailysales),
  avg(avg_low_dailysales)
 FROM alg_prd.ads_algo_material_avg_dailysales_df
 WHERE ds = '20250102';
 
 --
 SELECT
  avg(avg_dailysales_7),
  avg(avg_hight_dailysales),
  avg(avg_low_dailysales)
 FROM alg_prd.ads_algo_material_avg_dailysales_df
 WHERE ds = '20250101';

---
SELECT status,COUNT(1)
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025010511' GROUP BY status;

 
 ---
SELECT
  store_code,
  store_name
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20221230';

 --
select *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025010615' and store_name = '霞浦一店' and material_code='4049334';
--

select *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025010613' and store_name = '霞浦一店' and material_code='4049334' ;


---
select status,recent_order_forbid_date_cnt,count(1)
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025010613' and order_type = '早截单' group by status,recent_order_forbid_date_cnt ;


---
select status,recent_order_forbid_date_cnt,count(1)
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025010115' and order_type = '早截单' and is_distribute = '是' 
group by status,recent_order_forbid_date_cnt;



---
SELECT
  id,
  pos_store_id,
  a.store_code,
  sap_store_id,
  store_name,
  dish_code,
  bom_relate_id,
  bom_material_type,
  materia_relate_id,
  material_code,
  material_name,
  a.dish_unicode,
  priority,
  last_order_time,
  grounding_time,
  rn,
  dwd_material_relate_priority_df,
  sap_code_new,
  recommend_flag_new,
  a.ds,
  b.dish_name,b.forecast_qty
  ,b.adb_time
  ,b.ds as ds2
 FROM alg_prd.dwd_material_relate_priority_df a
 left JOIN (select dish_unicode,dish_name,store_code,forecast_qty,adb_time,ds from alg_prd.ads_forecast_dish_sale_evaluation_di where ds >= '20250108' and model = 'final' and adb_time > '20250110') b
 on a.dish_unicode = b.dish_unicode and a.store_code = b.store_code
 WHERE a.ds = '20250110' and a.store_name = '兰州八店' and a.material_code='4028515';



---
WITH st AS
 (SELECT a.store_code, a.store_name, b.city_id, 1 AS country
    FROM cmdm.dim_pub_store_basic_lite a
    LEFT JOIN udi.ods_supply_td_shop_df b
      ON b.ds = MAX_PT('udi.ods_supply_td_shop_df')
     AND b.store_name = a.store_name
   WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
     AND a.store_type = '大陆'),
st_ds AS
 (SELECT st.store_code,
         st.store_name,
         a.dish_code,
         a.bom_relate_id,
         1 AS prior
    FROM udi.src_aidish_pro_bom_area_df a
    JOIN st
      ON st.store_name = a.area_name
   WHERE a.ds = '${bizdate}'
     AND a.area_type = 3
     AND a.change_status = '1'
     AND a.dr = 'N'),
ct_ds AS
 (SELECT st.store_code,
         st.store_name,
         a.dish_code,
         a.bom_relate_id,
         2 AS prior
    FROM udi.src_aidish_pro_bom_area_df a
    JOIN st
      ON st.city_id = a.area_code
   WHERE a.ds = '${bizdate}'
     AND a.area_type = 2
     AND a.change_status = '1'
     AND a.dr = 'N'),
cnt_ds AS
 (SELECT st.store_code,
         st.store_name,
         a.dish_code,
         a.bom_relate_id,
         3 AS prior
    FROM udi.src_aidish_pro_bom_area_df a
    JOIN st
      ON st.country = IF(a.area_code = '', 1, 1)
   WHERE a.ds = '${bizdate}'
     AND a.area_type = 1
     AND a.change_status = '1'
     AND a.dr = 'N'),
ds_bom AS
 (SELECT tmp.store_code, tmp.store_name, tmp.dish_code, tmp.bom_relate_id
    FROM (SELECT t.store_code,
                 t.store_name,
                 t.dish_code,
                 t.bom_relate_id,
                 ROW_NUMBER() OVER(PARTITION BY t.store_code, t.store_name, t.dish_code ORDER BY t.prior) AS rn
            FROM (SELECT st_ds.store_code,
                         st_ds.store_name,
                         st_ds.dish_code,
                         st_ds.bom_relate_id,
                         st_ds.prior
                    FROM st_ds
                  UNION
                  SELECT ct_ds.store_code,
                         ct_ds.store_name,
                         ct_ds.dish_code,
                         ct_ds.bom_relate_id,
                         ct_ds.prior
                    FROM ct_ds
                  UNION
                  SELECT cnt_ds.store_code,
                         cnt_ds.store_name,
                         cnt_ds.dish_code,
                         cnt_ds.bom_relate_id,
                         cnt_ds.prior
                    FROM cnt_ds) t) tmp
   WHERE tmp.rn = 1)
SELECT a.store_code,
       a.store_name,
       c.dish_unicode,
       a.dish_code,
       d.dish_name,
       d.dish_type,
       d.dish_type_parent_name,
       d.dish_type_children_name,
       a.bom_relate_id,
       b.relate_id,
       b.bom_material_type,
       c.material_code,
       c.material_name,
       c.standard_name,
       c.priority
  FROM ds_bom a
 INNER JOIN udi.src_ipms_pro_bom_material_df b
    ON b.ds = '${bizdate}'
   AND b.dr = 'N'
   AND b.bom_relate_id = a.bom_relate_id
  LEFT JOIN udi.src_aidish_pro_bom_stock_consume_df c
    ON c.ds = b.ds
   AND c.materia_relate_id = b.relate_id
   AND c.status = 'Y'
   AND c.dr = 'N'
 INNER JOIN cmdm.dim_itm_dish d
    ON d.ds = '${bizdate}'
   AND d.is_sale = 'Y'
   AND d.is_delete = 'N'
   AND d.store_code = a.store_code
   AND d.dish_unicode = c.dish_unicode
 WHERE a.store_name = '兰州八店'
   AND c.material_code = '4042608';

   --

select YEAR(open_time),SUM(account_money)/(10000),sum(bill_origin_money)/10000,
SUM(account_money)/SUM(bill_origin_money) as 折扣率,COUNT(1)/10000 as 订单数 
from edw_prd.dws_mbr_pos_bill_di where ds>0 and account_money>0
 GROUP BY YEAR(open_time) ;

 ---
 SELECT
  status,COUNT(1)
 FROM alg_prd.ads_material_recommend_num_di
 WHERE ds = 'result' GROUP BY status;


 --
  SELECT
  status,COUNT(1)
 FROM alg_prd.ads_material_recommend_num_di
 WHERE ds = 'result' GROUP BY status;

 ---

 SELECT  FROM_UNIXTIME((UNIX_TIMESTAMP(NOW()) - 1800));



---- 
SELECT COUNT(1) from(
 SELECT
  id,
  shop_id,
  shop_name,
  shop_code,
  material_code,
  material_name,
  material_unit,
  material_unit_code,
  change_amount,
  old_amount,
  new_amount,
  change_type,
  change_type_name,
  change_time,
  extend_item_id,
  platform,
  create_time,
  update_time,
  etl_flag,
  etl_date,
  etl_time,
  dish_info,
  dish_num,
  surplus_available_stock,
  refund_lock_inventory,
  seal_order_lock_inventory,
  dish_id,
  dish_bom_detail_id,
  ds,
  ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY change_time DESC) AS rn
 FROM udi.src_chain_scm_material_change_record_hi
 WHERE ds = '20250112' and create_time<= (select cast(concat(substr(max(create_time),1,14),'00:00') as datetime) from udi.src_chain_scm_material_change_record_hi  WHERE ds = '20250112')) where rn=1;


--- 


 SELECT cast(concat(substr(max(create_time),1,14),'00:00') as datetime)
 from udi.src_chain_scm_material_change_record_hi
 WHERE ds = '20250112' limit 10;



--
SELECT MAX(create_time)
 from udi.src_chain_scm_material_change_record_hi
 WHERE ds = '20250112' and create_time<= (select cast(concat(substr(max(create_time),1,14),'00:00') as datetime) from udi.src_chain_scm_material_change_record_hi  WHERE ds = '20250112');




--
 SELECT
  store_old_code,
  store_old_name,
  store_new_code,
  store_new_name,
  is_use,
  use_date,
  lose_date,
  store_new_attribute,
  sap_new_code
 FROM udi.manual_feishu_jm_store_mapping;


--
 SELECT
  *
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20250113' and store_name='鹤山一店';

 --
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


----
select * from(
SELECT
  adb_time AS 业务日期
  ,store_name AS 门店名称
  ,count(1) as 总量
  ,time AS 时段
  ,capacity AS 桌型
  ,sum(if(empty_tab>0 and candidate>0,1,0)) as 空桌候补量
  ,sum(if(empty_tab>0 and candidate>0,1,0))/COUNT(1) as 空桌候补率
  ,sum(if(candidate_fail>0 and empty_tab>0,1,0))/COUNT(1) as 拒单候补率
 FROM alg_prd.dwd_put_in_foundation_di where ds = '20250101' and store_name='北京一百三十三店'
 GROUP BY adb_time
 ,store_name
 ,time
,capacity);

--- shop_name'] == '佛山八店'][df['material_code'].isin(['4047590']
select * from alg_prd.ads_material_recommend_num_di where ds = '20250115' and version='20250115110000' and shopname ='佛山八店' and material_code='4047590';


---
---
SELECT
  id,
  pos_store_id,
  a.store_code,
  sap_store_id,
  store_name,
  dish_code,
  bom_relate_id,
  bom_material_type,
  materia_relate_id,
  material_code,
  material_name,
  a.dish_unicode,
  priority,
  last_order_time,
  grounding_time,
  rn,
  dwd_material_relate_priority_df,
  sap_code_new,
  recommend_flag_new,
  a.ds,
  b.dish_name,b.forecast_qty
  ,b.adb_time
  ,b.ds as ds2
 FROM alg_prd.dwd_material_relate_priority_df a
 left JOIN (select dish_unicode,dish_name,store_code,forecast_qty,adb_time,ds from alg_prd.ads_forecast_dish_sale_evaluation_di where ds >= '20250108' and model = 'final' and adb_time > '20250110') b
 on a.dish_unicode = b.dish_unicode and a.store_code = b.store_code
 WHERE a.ds = '20250115' and a.store_name = '佛山八店' and a.material_code='4047590';

 --
 select *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025011615' and order_type = '早截单' and is_distribute = '是' and store_name='福州四店' and material_code='4033982';
;

--
SELECT shop_id
            ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
            ,material_code
            ,MAX(material_name) AS material_name
            ,IF(change_type IN ('ADD_ORDER_GOODS'),CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE),0) AS purchase_num
            ,IF(change_type IN ('REDUCE_SALE'),CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE),0) AS sales_num
            ,sum(IF(change_type IN ('REDUCE_SALE'),1,0)) as 销量量
            ,GETDATE() AS etl_time
        FROM udi.ods_chain_scm_material_change_record_df AS a
        LEFT JOIN 
            (SELECT 
                material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
            FROM 
                alg_prd.dwd_jxc_scm_stock_material_unit_df
            WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
            ) b 
        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
        WHERE ds = 20250113
        --AND IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')) = '${bizdate}'
        AND change_time                             
            BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
            AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        --AND shop_id = '480D739E96741771000163E32A492025'
        --AND material_code = '4733325'
        AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE')  and a.shop_name='西宁一店' and a.material_name like "%脆脆毛肚%"
        GROUP BY shop_id,material_code,change_type;


-- 蝴蝶虾case
SELECT
  id,
  pos_store_id,
  store_code,
  sap_store_id,
  store_name,
  dish_code,
  bom_relate_id,
  bom_material_type,
  materia_relate_id,
  material_code,
  material_name,
  dish_unicode,
  priority,
  last_order_time,
  grounding_time,
  rn,
  dwd_material_relate_priority_df,
  sap_code_new,
  recommend_flag_new,
  ds
 FROM alg_prd_dev.dwd_material_relate_priority_df
 WHERE ds='2025011423' and material_code='4047590' and dish_unicode='1009000' and store_name='佛山八店';


 ---
 select * from alg_prd.ads_material_recommend_num_di where ds >= '20250117' and shopname='鹤山一店' and material_code='4052025';
 ---
select * from alg_prd.ads_material_recommend_num_di where ds = '20250117' and shopname='兰州六店' and material_name='土豆';
  
  
--- 10点配置 未开货的case查询
  SELECT
  data_id,
  pos_store_id,
  material_code,
  order_date_source,
  order_date,
  etl_time,
  hs
 FROM alg_prd.ads_scm_order_freq_conf_df
 WHERE hs > '2025011708' and material_code='4052025' and pos_store_id='4CA38FD678A7D4D8000163E32A49205D';

--
SELECT  a.pos_store_id
            ,b.material_code
            ,a.date_time
            ,2 AS priority
            ,open_flag
            ,a.hs
    FROM    (
                SELECT  shop_id AS pos_store_id
                        ,date_time
                        ,open_flag
                        ,1 AS rel
                        ,hs
                FROM    alg_prd.src_scm_order_goods_shop_frequency_config_df AS a
                WHERE   hs > 2025011708
                AND STATUS = 1
            ) AS a
    LEFT JOIN   (
                    SELECT  material_code
                            ,1 AS rel
                    FROM    udi.ods_chain_scm_material_category_rel_df
                    WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                    AND parent_category_name <> '杂货'
                    GROUP BY material_code
                ) AS b
    ON      a.rel = b.rel where a.pos_store_id='4CA38FD678A7D4D8000163E32A49205D' and b.material_code='4052025';
 -- case0116 
 --
SELECT       shop_id
            ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
            ,material_code
            ,MAX(material_name) AS material_name
            ,IF(change_type IN ('ADD_ORDER_GOODS'),CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE),0) AS purchase_num
            ,IF(change_type IN ('REDUCE_SALE'),CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE),0) AS sales_num
            ,sum(IF(change_type IN ('REDUCE_SALE'),1,0)) as 销量量
            ,GETDATE() AS etl_time
        FROM udi.ods_chain_scm_material_change_record_df AS a
        LEFT JOIN 
            (SELECT 
                material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
            FROM 
                alg_prd.dwd_jxc_scm_stock_material_unit_df
            WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
            ) b 
        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
        WHERE ds = 20250115
        --AND IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')) = '${bizdate}'
        AND change_time                             
            BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
            AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        --AND shop_id = '480D739E96741771000163E32A492025'
        --AND material_code = '4733325'
        AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE')  and a.shop_name='福州四店' and a.material_name like "%黄色金针菇%"
        GROUP BY shop_id,material_code,change_type;
--
 --
SELECT       a.*
            ,IF(change_type IN ('ADD_ORDER_GOODS'),ABS(change_amount) * unit_molecule / unit_denominator,0) AS purchase_num1
            ,IF(change_type IN ('REDUCE_SALE'),ABS(change_amount) * unit_molecule / unit_denominator,0) AS sales_num1
            ,IF(change_type IN ('REDUCE_SALE'),1,0) as 销量量
            ,GETDATE() AS etl_time1
        FROM udi.ods_chain_scm_material_change_record_df AS a
        LEFT JOIN 
            (SELECT 
                material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
            FROM 
                alg_prd.dwd_jxc_scm_stock_material_unit_df
            WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
            ) b 
        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
        WHERE ds = 20250115
        --AND IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')) = '${bizdate}'
        AND change_time                             
            BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
            AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        --AND shop_id = '480D739E96741771000163E32A492025'
        --AND material_code = '4733325'
        AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE')  and a.shop_name='福州四店' and a.material_name like "%黄色金针菇%";
---
select store_code,store_name from alg_prd_dev.ads_algo_material_recommend_check_df where ds = 2025010912 GROUP BY store_code,store_name;
select store_code,store_name from alg_prd.ads_algo_material_recommend_check_df where ds = 2025010911 GROUP BY store_code,store_name;

---
WITH st AS
 (SELECT a.store_code, a.store_name, b.city_id, 1 AS country
    FROM cmdm.dim_pub_store_basic_lite a
    LEFT JOIN udi.ods_supply_td_shop_df b
      ON b.ds = MAX_PT('udi.ods_supply_td_shop_df')
     AND b.store_name = a.store_name
   WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
     AND a.store_type = '大陆'),
st_ds AS
 (SELECT st.store_code,
         st.store_name,
         a.dish_code,
         a.bom_relate_id,
         1 AS prior
    FROM udi.src_aidish_pro_bom_area_df a
    JOIN st
      ON st.store_name = a.area_name
   WHERE a.ds = '${bizdate}'
     AND a.area_type = 3
     AND a.change_status = '1'
     AND a.dr = 'N'),
ct_ds AS
 (SELECT st.store_code,
         st.store_name,
         a.dish_code,
         a.bom_relate_id,
         2 AS prior
    FROM udi.src_aidish_pro_bom_area_df a
    JOIN st
      ON st.city_id = a.area_code
   WHERE a.ds = '${bizdate}'
     AND a.area_type = 2
     AND a.change_status = '1'
     AND a.dr = 'N'),
cnt_ds AS
 (SELECT st.store_code,
         st.store_name,
         a.dish_code,
         a.bom_relate_id,
         3 AS prior
    FROM udi.src_aidish_pro_bom_area_df a
    JOIN st
      ON st.country = IF(a.area_code = '', 1, 1)
   WHERE a.ds = '${bizdate}'
     AND a.area_type = 1
     AND a.change_status = '1'
     AND a.dr = 'N'),
ds_bom AS
 (SELECT tmp.store_code, tmp.store_name, tmp.dish_code, tmp.bom_relate_id
    FROM (SELECT t.store_code,
                 t.store_name,
                 t.dish_code,
                 t.bom_relate_id,
                 ROW_NUMBER() OVER(PARTITION BY t.store_code, t.store_name, t.dish_code ORDER BY t.prior) AS rn
            FROM (SELECT st_ds.store_code,
                         st_ds.store_name,
                         st_ds.dish_code,
                         st_ds.bom_relate_id,
                         st_ds.prior
                    FROM st_ds
                  UNION
                  SELECT ct_ds.store_code,
                         ct_ds.store_name,
                         ct_ds.dish_code,
                         ct_ds.bom_relate_id,
                         ct_ds.prior
                    FROM ct_ds
                  UNION
                  SELECT cnt_ds.store_code,
                         cnt_ds.store_name,
                         cnt_ds.dish_code,
                         cnt_ds.bom_relate_id,
                         cnt_ds.prior
                    FROM cnt_ds) t) tmp
   WHERE tmp.rn = 1)
SELECT a.store_code,
       a.store_name,
       c.dish_unicode,
       a.dish_code,
       d.dish_name,
       d.dish_type,
       d.dish_type_parent_name,
       d.dish_type_children_name,
       a.bom_relate_id,
       b.relate_id,
       b.bom_material_type,
       c.material_code,
       c.material_name,
       c.standard_name,
       c.priority
  FROM ds_bom a
 INNER JOIN udi.src_ipms_pro_bom_material_df b
    ON b.ds = '${bizdate}'
   AND b.dr = 'N'
   AND b.bom_relate_id = a.bom_relate_id
  LEFT JOIN udi.src_aidish_pro_bom_stock_consume_df c
    ON c.ds = b.ds
   AND c.materia_relate_id = b.relate_id
   AND c.status = 'Y'
   AND c.dr = 'N'
 INNER JOIN cmdm.dim_itm_dish d
    ON d.ds = '${bizdate}'
   AND d.is_sale = 'Y'
   AND d.is_delete = 'N'
   AND d.store_code = a.store_code
   AND d.dish_unicode = c.dish_unicode
 WHERE a.store_name = '福州四店' and c.material_name like "%金针菇%"
;
--
-- 蝴蝶虾case
---
SELECT
  id,
  pos_store_id,
  a.store_code,
  sap_store_id,
  store_name,
  dish_code,
  bom_relate_id,
  bom_material_type,
  materia_relate_id,
  material_code,
  material_name,
  a.dish_unicode,
  priority,
  last_order_time,
  grounding_time,
  rn,
  dwd_material_relate_priority_df,
  sap_code_new,
  recommend_flag_new,
  a.ds,
  b.dish_name,b.forecast_qty
  ,b.adb_time
  ,b.ds as ds2
 FROM alg_prd.dwd_material_relate_priority_df a
 left JOIN (select dish_unicode,dish_name,store_code,forecast_qty,adb_time,ds from alg_prd.ads_forecast_dish_sale_evaluation_di where ds >= '20250108' and model = 'final' and adb_time > '20250110') b
 on a.dish_unicode = b.dish_unicode and a.store_code = b.store_code
 WHERE a.ds = '20250115' and a.store_name = '福州四店' and a.material_code='4033982';

 --
 select *  from udi.manual_feishu_jm_store_mapping;

 --
 select a.*,b.store_new_name as namenew from (
 select store_code,store_name from alg_prd_dev.ads_algo_material_recommend_check_df where ds = 2025010913 GROUP BY store_code,store_name) a 
 left join udi.manual_feishu_jm_store_mapping b on a.store_code = b.store_old_code;

 --- 

SELECT
  material_code,
  category_id,
  category_name,
  creator,
  create_time,
  last_modifier,
  last_modify_time,
  etl_flag,
  etl_date,
  etl_time,
  parent_category_id,
  parent_category_name,
  ds
 FROM udi.ods_chain_scm_material_category_rel_df
 WHERE ds > '20250111' and material_code = '4052025';  --shopname='鹤山一店' and material_code='4052025';



 --- 
 select status,parent_category_name,COUNT(1)  
 from alg_prd.ads_algo_material_recommend_check_df WHERE ds = 2025012011
  GROUP BY status,parent_category_name;
  
  
--
select status,p1,COUNT(1) 
from (
SELECT
*,NVL(GET_JSON_OBJECT(calc_log,'$.parent_category_name'),"") as p1
 FROM alg_prd.ads_material_recommend_num_di
 WHERE ds = 'result') GROUP BY status,p1;  

 --
 SELECT
*
 FROM alg_prd.ads_material_recommend_num_di
 WHERE ds = '20250121' and version = '20250121120000' and shopname='西安三十五店' and material_code='4032751';

 --
SELECT 
    *
FROM cmdm.dim_pub_store_basic 
WHERE ds = MAX_PT('cmdm.dim_pub_store_basic ') and store_name='西安三十五店';



---
SELECT 
        store_code,store_name,pos_store_id,sap_store_id,code AS customer_code,city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = '${today}' 
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '${today}') 
        ) b 
    ON a.sap_store_id = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic') and store_name='西安三十五店';


----
SELECT * FROM alg_prd.ads_material_recommend_num_di a
where a.ds = '20250121' and shopname='西安三十五店' and material_code='4032751';


---
select 
    a.*
from 
alg_prd_dev.ods_sealstock_gyl_t_customer_product_rel_hf a 
where
a.ds >=2025012108
and a.sap_code='4032751' and a.customer_code='0N50001220';
----

--- 40057
 select * 
 from alg_prd.ads_algo_material_recommend_check_df WHERE ds = 2025012211 and material_code='3001899' and store_name='天津三十四店';
 
 --
 select * 
 from alg_prd.ads_algo_material_recommend_check_df WHERE ds = 2025012211 and material_replace_code='40057' and store_name='天津三十四店';



----
SELECT * FROM alg_prd.ads_material_recommend_num_di a
where a.ds = '20250122' and shopname='北京九十二店' and material_code='3001899';



--
SELECT *
FROM alg_prd.ads_alg_materia_relate_di 
where ds >= '2025012210' 
and shopid='4846199C57741771000163E32A492034' 
and materia_relate_id='679B308193C495010000000001C3C000';


---
SELECT * from alg_prd_dev.dwd_material_relate_priority_df where ds >= '2025012011' AND 
store_name='北京九十二店' and material_code='3001899';


--
select user_type,COUNT(1) from alg_prd.oned_mbr_marketing_user_coupon_type 
where  ds=MAX_PT('alg_prd.oned_mbr_marketing_user_coupon_type') GROUP BY user_type;
--
----
SELECT * FROM alg_prd.ads_material_recommend_num_di a
where a.ds = '20250122' and shopname='北京九十二店' and material_code='3001899';


--
SELECT * from alg_prd.dwd_algo_material_strategy_optimize_di 
WHERE ds>=20250117 and store_name='运城一店' and material_code='4000629';

--- 
select * 
 from alg_prd.ads_algo_material_recommend_check_df 
 WHERE ds = 2025012011 and material_code='3001822' and store_name='太原八店';

--
----
SELECT * FROM alg_prd.ads_material_recommend_num_di a
where ds = '20250121' and shopname='西安二十店' and material_code='4025221';

---
create table hzy_linshi_data_0123 as 
SELECT * FROM alg_prd.dwd_algo_material_recommend_input_data_di WHERE hi = 2025012113;