--odps sql 
--********************************************************************--
--创建时间:2026-02-04 16:38:40
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--
select store_name,material_code,material_name,change_amount,material_replace_code,shop_id,status
 from  argo_2_dev.dwd_algo_material_recommend_check_df
where ds= '2026020515' and store_code='131225'
ORDER BY store_name,material_replace_code,material_code
limit 1000;



---
set odps.sql.type.system.odps2 = true;
--
select store_name,material_code,material_name,change_amount,material_replace_code,shop_id,status,is_distribute
 from  argo_2_dev.dwd_algo_material_recommend_check_df
where ds= '2026020515' 
ORDER BY store_name,material_replace_code,material_code
limit 1000;
---
set odps.sql.type.system.odps2 = true;
--
select store_name,material_code,material_name,change_amount,material_replace_code,shop_id,status,is_distribute
 from  argo_2_dev.dwd_algo_material_recommend_check_df
where ds= '2026020515' 
ORDER BY store_name,material_replace_code,material_code
limit 1000;

---
set odps.sql.type.system.odps2 = true;
--
select AVG(recommendnum_1)
 from  argo_2.ads_algo_material_recommend_check_df
where ds= '2026020515' 
;



---
drop table if EXISTS uat.ai_gyl_test_0205;
CREATE TABLE IF NOT EXISTS uat.ai_gyl_test_0205 as 

WITH replace_material AS (
    SELECT
        material_code,
        MAX(material_group_id) AS material_replace_code
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
    GROUP BY material_code
),
daily_material_inventory AS (
    SELECT 
        a.shop_id,
        SUBSTR(REPLACE(a.inventory_date, '-', ''), 1, 8) AS inventory_date,
        a.material_code,
        SUM(CAST(a.change_amount AS DOUBLE)) AS daily_change_amount
    FROM udi.ods_chain_scm_inventory_count_details_df a
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
    GROUP BY 
        a.shop_id,
        SUBSTR(REPLACE(a.inventory_date, '-', ''), 1, 8),
        a.material_code
),
recent_two_inventory AS (
    SELECT 
        a.shop_id,
        a.material_code,
        a.inventory_date,
        a.daily_change_amount,
        ROW_NUMBER() OVER (
            PARTITION BY a.shop_id, a.material_code 
            ORDER BY a.inventory_date DESC
        ) AS inventory_rank
    FROM daily_material_inventory a
),
r2 as (
    select shop_id,material_code,inventory_date,daily_change_amount  from recent_two_inventory
    where inventory_rank <= 2
    ORDER BY shop_id,material_code,inventory_date
)
select a.store_code,a.store_name,a.material_code,a.material_name,material_base_unit_name,material_base_unit_code,a.change_amount 物料最终累积盘差,b.inventory_date 盘点日期,b.daily_change_amount as 当日盘差
 from  argo_2_dev.ads_algo_material_recommend_check_df a
 left join r2 b on a.shop_id = b.shop_id and a.material_code = b.material_code 
where a.ds= '2026020515';



---
select * from uat.ai_gyl_test_0205;

--- 


---
SELECT
  tenant_id,
  instance_id,
  package_item_code,
  package_item_name,
  package_item_class,
  package_item_class_name,
  package_item_class_rules,
  item_code,
  ipms_item_code,
  item_name,
  item_nums,
  state_date,
  ds
 FROM udi.src_yx_dws_biz_package_item_relation_f_di
 WHERE ds = '20260205';

 ---
 SELECT
  tenant_id,
  shop_code,
  shop_name,
  shop_alias,
  platform_shop_code,
  sap_shop_code,
  channel_code,
  channel_name,
  platform_item_name,
  item_type,
  item_code,
  sku_code,
  item_ipms_code,
  item_ipms_sku_code,
  shelf_status,
  state_date,
  ds
 FROM udi.src_yx_dws_biz_item_status_f_di
 WHERE ds = '20260205';


 ---
 select * from argo_2.ads_algo_gyl_base_organization_day_df 
 where ds=MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df');



 ---
 SELECT
  tenant_id,
  instance_id
 FROM udi.src_yx_dws_biz_package_item_relation_f_di
 WHERE ds = '20260205'
 GROUP BY tenant_id,instance_id;


 ---
  SELECT
  tenant_id,
channel_code,
channel_name
 FROM udi.src_yx_dws_biz_item_status_f_di
 WHERE ds = '20260205'
 GROUP BY tenant_id,channel_code,
channel_name;



----
SELECT
  stat_date,
  sale_date,
  organization_id,
  organization_name,
  shop_code,
  shop_name,
  parent_shop_code,
  parent_shop_name,
  item_name,
  item_code,
  sale_type,
  parent_item_name,
  parent_item_code,
  mkt_channel,
  sub_mkt_channel,
  product_line,
  item_type,
  item_type_name,
  sku_id,
  sku_name,
  sku_code,
  trade_no,
  order_code,
  order_channel,
  order_channel_name,
  total_amount,
  discount_amount,
  actaul_amount,
  discount_code,
  tenant_id,
  shop_type,
  shop_type_name,
  category_name,
  place_time,
  pay_time,
  send_time,
  delivery_time,
  end_time,
  performance_date,
  ipms_item_code,
  ipms_sku_code,
  performance_type,
  performance_type_name,
  order_status,
  order_status_name,
  quantity,
  dt,
  etl_time,
  shop_category_code,
  business_category_code,
  ds
 FROM udi.ods_yx_ads_mcht_item_sale_detail_di
 WHERE ds = '20260203';


 ---
 SELECT
  store_code,
  store_name,
    avg(recommendnum_1)
 FROM argo_2.dwd_algo_material_recommend_check_df
 WHERE ds = '2026020915' 
 GROUP BY store_code,store_name
 ORDER BY store_code;
  SELECT
  store_code,
  store_name,
   avg(recommendnum_1)
 FROM argo_2.dwd_algo_material_recommend_check_df
 WHERE ds = '2026020914' 
 GROUP BY store_code,store_name
 ORDER BY store_code;
 ---
  SELECT
status,COUNT(1)
 FROM argo_2.dwd_algo_material_recommend_check_df
 WHERE ds = '2026020915' GROUP BY status;
  SELECT
status,COUNT(1)
 FROM argo_2.dwd_algo_material_recommend_check_df
 WHERE ds = '2026020914' GROUP BY status;