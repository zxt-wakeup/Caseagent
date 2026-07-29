
--- 
select parent_category_name,rule_value,COUNT(1) from alg_prd.ads_algo_material_recommend_check_df 
where ds = 2025020513 GROUP BY parent_category_name,rule_value;



--
select status,recommendnum,recommendnum_1 from alg_prd.ads_algo_material_recommend_check_df 
where ds = 2025020513;
--
select real_inventory from alg_prd.ads_algo_material_recommend_check_df 
where ds = 2025020513 GROUP BY real_inventory;
--- 
-- select status,COUNT(1) from alg_prd.ads_material_recommend_num_di 
-- where ds = 20250127  and version='20250127100000'  GROUP BY status;
---- 

--- 
select version from alg_prd.ads_algo_material_recommend_check_df 
where ds >= '2025020411' and data_id='5a4557e3-fc14-4337-8e1e-3ba6c19946a8';


---
INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds)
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
  '20250205130001',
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
WHERE ds = 2025020513;
---
SELECT 
    version
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025020513  GROUP BY version;

  -- 

select VERSION 
from  alg_prd_dev.ads_algo_material_recommend_check_df where ds = 2025012710 GROUP BY VERSION;

--
select version,ds from alg_prd_dev.ads_algo_material_recommend_check_df where ds = {ds} group by version,ds;
---
CREATE TABLE IF NOT EXISTS udi.src_chain_scm_receive_bill_detail_usefor_inventory_hf(
	id BIGINT COMMENT '主键id',
	 receive_bill_id STRING COMMENT '收货单号',
	 open_bill_id STRING COMMENT '采购单编号',
	 order_item_id BIGINT COMMENT '蜀海订单明细主键',
	 open_bill_status STRING COMMENT '采购单状态',
	 next_person STRING COMMENT '下单人',
	 open_bill_date DATETIME COMMENT '下单时间',
	 material_name STRING COMMENT '物料名称',
	 product_name_simple STRING COMMENT '物料名称简拼',
	 material_id STRING COMMENT '物料编号',
	 specific_type STRING COMMENT '规格',
	 specific_type_cpde STRING COMMENT '规格code',
	 unit_type STRING COMMENT '单位',
	 unit_type_code STRING COMMENT '单位code',
	 order_num DOUBLE COMMENT '订货数量',
	 deliver_num DOUBLE COMMENT '发货数量',
	 submit_deliver_num DOUBLE COMMENT '提交的发货数量',
	 deviation_limit STRING COMMENT '收货允差上限',
	 receive_num STRING COMMENT '收货数量',
	 manufacture_date STRING COMMENT '生产日期',
	 batch_num STRING COMMENT '批次号',
	 remark STRING COMMENT '备注',
	 abnormal_cause STRING COMMENT '差异原因',
	 abnormal_cause_image STRING COMMENT '差异图片地址',
	 rough_weight STRING COMMENT '毛重',
	 net_weight STRING COMMENT '去皮重量',
	 sweetness STRING COMMENT '甜度',
	 pesticide_residues STRING COMMENT '农残测试',
	 receive_user STRING COMMENT '接收人',
	 receive_time DATETIME COMMENT '接收时间',
	 pic_path STRING COMMENT '照片留存，json格式',
	 repeat_weight DOUBLE COMMENT '复秤重量',
	 receiving_status STRING COMMENT '收货状态 0未签收，1已签收',
	 sign_result STRING COMMENT '签收结果',
	 is_del STRING COMMENT '是否删除，N存在，Y删除',
	 create_time DATETIME COMMENT '创建时间',
	 update_time DATETIME COMMENT '修改时间',
	 quality_check_pic STRING COMMENT '质量抽检图片,list json格式',
	 repeat_weight_pic STRING COMMENT '复称图片,list json格式',
	 edit_status TINYINT COMMENT '0:可以编辑,1:不可以编辑',
	 seal_no STRING COMMENT '封条号',
	 order_type STRING COMMENT '订单类型枚举 常规订单：REGULAR_ORDER 补签:SUPPLEMENT_RETURN 大宗零库存:ZERO_STOCK 片区零库存:AREA_STOCK 直送:ZS',
	 sign_status STRING COMMENT '是否待签合同',
	 contract_id STRING COMMENT '合同id',
	 consignment_order_id STRING COMMENT '交货单id',
	 consignment_order_item_status STRING COMMENT '交货单明细状态',
	 consignment_order_status STRING COMMENT '交货单主表状态',
	 sku_id STRING COMMENT '商品编码(传回蜀海)',
	 cooperate_business_name STRING COMMENT '合作业务主体名称',
	 cooperate_business_id STRING COMMENT '合作业务主体编码',
	 cooperate_business_type STRING COMMENT '合作业务主体类型;5代表海雁工厂',
	 first_warn_time DATETIME COMMENT '首次报警时间',
	 exist_deliver_num_status TINYINT COMMENT '是否有发货数量，1:是,0:否',
	 synchronization_shu_hai_status TINYINT COMMENT '同步蜀海状态,0:未收货,1:未同步,2:已同步',
	 warn_times BIGINT COMMENT '同步蜀海次数',
	 quality_check_num DOUBLE COMMENT '质量抽检数量',
	 quality_check_unqualified_num DOUBLE COMMENT '质量抽检不合格数量',
	 manufacture_date_flag STRING COMMENT '生产日期是否一致  0:否 1:是',
	 submit_manufacture_date STRING COMMENT '提交的生产日期',
	 quality_check_flag STRING COMMENT '是否抽检,是:1,否:0',
	 repeat_weight_flag STRING COMMENT '是否复称,是:1,否:0',
	 sweetness_flag STRING COMMENT '是否检测甜度,是:1,否:0',
	 mul_product_date STRING COMMENT '生产日期是否必检 1必检，0，非必检'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='收货单明细表小时分区');


--
SELECT 
    rule_value,count(1)
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025020411 GROUP BY rule_value;


--- 
SELECT 
    version,status,count(1)
FROM alg_prd.ads_material_recommend_num_di
WHERE ds = 20250204 GROUP BY version,status;
---- 
SELECT 
    version,status,count(1)
FROM alg_prd.ads_material_recommend_num_di
WHERE ds = 20250204 GROUP BY version,status;


---
SELECT 
    *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025020510 and rule_value='【冷冻】异常（有替换物料异常）';


---
SELECT 
     *
FROM alg_prd.ads_material_recommend_num_di a
WHERE ds = 20250205 and version = '20250205100000'  and status = 1 and NVL(GET_JSON_OBJECT(calc_log,'$.parent_category_name'),"") ='冷冻'
and not EXISTS (SELECT 
    *
FROM alg_prd.ads_material_recommend_num_di b
WHERE ds = 20250202 and version = '20250202110000' and status=1 and a.material_code = b.material_code and a.store_code = b.store_code) limit 1000;


----
SELECT 
    *
FROM alg_prd.ads_material_recommend_num_di
WHERE ds = 20250202 and version = '20250202110000' and material_name like '%捞面面节%' and status=1;
-- 
select * from alg_prd.ads_forecast_dish_sale_data_fusion_di WHERE ds='';

---
SELECT *,NVL(GET_JSON_OBJECT(json_base,'$.store_code'),"") FROM alg_prd.dwd_algo_material_recommend_input_data_di 
WHERE hi=2025020510   limit 10;

--
CREATE table if not exists hzy_linshi_data_0123a as
select *
from alg_prd.ads_forecast_dish_sale_data_fusion_di 
WHERE ds='20250205' and store_code='101653' and material_code='4046115';

---
SELECT *
FROM alg_prd_dev.dwd_forecast_dish_sale_data_di
WHERE ds > 2025020401
AND store_code = '101653'
AND material_code = '4046115';
--- 
CREATE TABLE hzy_linshi11_shuj0205 as
SELECT *
FROM alg_prd.dwd_forecast_dish_sale_data_di
WHERE ds = 20250204;


---
select status,count(1) from 
 alg_prd.ads_material_recommend_num_di WHERE ds='result' GROUP BY status;


---
--- 
select * from alg_prd.ads_algo_material_recommend_check_df 
where ds = '2025020810' and store_name='慈溪一店' and material_name='土豆';

---
select status,COUNT(1) from alg_prd.ads_algo_material_recommend_check_df 
where ds = '2025020810' GROUP BY status;

---
---
select parent_category_name,status,COUNT(1) from alg_prd.ads_algo_material_recommend_check_df 
where ds = '2025020811' GROUP BY parent_category_name,status;

---
---
select parent_category_name,status,COUNT(1) from alg_prd.ads_algo_material_recommend_check_df 
where ds = '2025020812' GROUP BY parent_category_name,status;


---
select parent_category_name,status,COUNT(1) from alg_prd.ads_algo_material_recommend_check_df 
where ds = '2025020711' GROUP BY parent_category_name,status;

----
select parent_category_name,status,COUNT(1) from alg_prd.ads_algo_material_recommend_check_df 
where ds = '2025020611' GROUP BY parent_category_name,status;

---
select * from 
 alg_prd.ads_material_recommend_num_di WHERE ds=20250208 
        and version = '20250208110000' and material_code='3001899' and shopname='九江二店';

----
select *  FROM alg_prd_dev.dwd_material_relate_priority_df WHERE ds= 2025020811 and material_code='3001899' and store_name='九江二店';

---
select *  FROM alg_prd_dev.dwd_material_relate_priority_df WHERE ds= 2025020811 and dish_unicode in ('20013','20014') and store_name='九江二店';

----
SELECT version,store_code,material_code,1 AS recommend_flag 
FROM alg_prd.ads_material_recommend_num_di WHERE ds = '20250208' and material_code='3001899' and shopname='九江二店' GROUP BY version,store_code,material_code;
---
select * from alg_prd.ads_material_recommend_num_di where ds = '20250208' and shopname IN('九江二店','赣州二店','杭州三十三店') and material_code='3001899';


----
SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf AS a
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))

        AND  EXISTS(
                        SELECT 1
                        FROM alg_prd.dwd_algo_material_price_df AS b
                        WHERE b.ds = MAX_PT('alg_prd.dwd_algo_material_price_df') 
                        AND a.customer_code = b.customer_id
                        AND a.source_code = b.product_id
                    )     
    GROUP BY 
        customer_code,sap_code;
---

SELECT  
        pos_store_id,store_code ,sap_store_id,store_name, code,1 AS flag
    FROM    
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM    
            udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   
            ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND     
            hh = (SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b
    ON  a.sap_store_id = sap_code
    WHERE   
        ds = MAX_PT('cmdm.dim_pub_store_basic') and a.store_name='九江二店';