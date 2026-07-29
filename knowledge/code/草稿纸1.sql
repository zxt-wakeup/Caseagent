

----
select * from alg_prd.ads_algo_material_recommend_check_df
 WHERE ds='2025060411' and store_name='南京十三店' and material_code='4054597';

 
--- 看下有没有另一个物料code
select * from alg_prd.ads_algo_material_recommend_check_df
 WHERE ds>'2025050111' and store_name='南京十三店' and material_code='4052919';

 --

 select * from alg_prd.ads_algo_material_recommend_check_df
 WHERE ds='2025060311' and store_name='南京十三店' and material_replace_code='60009';



 --
 SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM    alg_prd.src_jxc_scm_material_group_relation_df
    WHERE   ds = 20250603
    AND     dr = 'N' and material_code='4054597';


---
 SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM    alg_prd.src_jxc_scm_material_group_relation_df
    WHERE   ds = 20250602
    AND     dr = 'N' and material_group_id='60009';


----
SELECT a.recommendnum_1 as a1,b.recommendnum_1 as b1,a.recommendnum_hc as h1,b.recommendnum_hc as h2  from alg_prd_dev.ads_algo_material_recommend_check_df a
left JOIN alg_prd.ads_algo_material_recommend_check_df b
ON a.shop_id = b.shop_id and a.material_code = b.material_code
where a.ds='2025060411'  and b.ds='2025060411'
and a.recommendnum_1=b.recommendnum_1
;


----
---
CREATE TABLE IF NOT EXISTS uat.ai_order_resign_result_valid_hand1 LIFECYCLE 3 as
SELECT 
    category_name,
    data_id AS 主键,
    business_type AS 是否直送,
    source_code AS 蜀海sku,
    status AS 状态码,
    -- check_status AS 核查状态,
    recommendnum_1 AS 最终值,
    recommendunit AS 推荐单位,
    deliver_date AS 预计交货日期,
    store_name AS 门店名称,
    material_code AS 物料编码,
    material_name AS 物料名称,
    replace_material_status AS 替换物料数据集状态,
    recommendnum AS 基本单位推荐开货数量,
    material_base_unit_name AS 基本单位名称,
    surplus_available_stock AS 计算时库存,
    real_inventory AS 实时库存,
    trans_inventory_all_real AS 实时在途,
    trans_inventory_all AS 在途库存,
    sell_num_low AS 低峰日均销,
    sell_num_hight AS 高峰日均销,
    max_qty AS 近30天最大日销,
    reduce_last1 AS 昨日销量,
    open_num_low AS 低峰日均开货量,
    open_num_high AS 高峰日均开货量,
    trans_inventory_today AS 今日在途,
    next_order_date AS 下个开货日,
    rule_value AS 新核查结果,
    is_order_day AS 今日是否开货,
    sales_days AS 备货天数,
    is_thaw_time AS 是否解冻品,
    data_status AS 数据状态,
    final_date AS 实际可用日期,
    order_type AS 订货方式,
    recommendnum_hc
FROM alg_prd_dev.ads_algo_material_recommend_check_df 
WHERE ds = '2025060411' and is_distribute='是' and parent_category_name='冷冻';



---
SELECT
  a.id,
  module_type_id,
  module_type,
  config_values_json,
  effect_time,
  failure_time,
  status,
  create_time,
  update_time,
  config_id,
  priority,
  config_view_json,
  b.id as id2,
  ds,
  GET_JSON_OBJECT(config_values_json,'$.value') AS value
 FROM alg_prd.src_scm_config_field_value_group_df a
 left JOIN (SELECT
                id,
                config_group_id
            FROM alg_prd.src_scm_check_tools_config_df
            WHERE ds = '20250603') b on a.id = b.config_group_id
 WHERE ds = '20250603'     AND module_type='order_goods_config'
            AND status = 0;

---

SELECT
  id,
  config_group_id,
  config_name,
  config_type,
  config_desc,
  config_level,
  parent_category_list,
  category_list,
  shop_id_list,
  material_code_list,
  create_time,
  update_time,
  create_name,
  update_name,
  dr,
  ds
 FROM alg_prd.src_scm_check_tools_config_df
 WHERE ds = '20250603';


 ----
 SELECT rule_value,COUNT(1) 
 from alg_prd_dev.ads_algo_material_recommend_check_df  where ds=2025060415 GROUP BY rule_value;


 ----
 SELECT rule_value,COUNT(1) from alg_prd.ads_algo_material_recommend_check_df
  where ds='2025060511' GROUP BY rule_value;

----
 SELECT * from alg_prd.ads_algo_material_recommend_check_df
  where ds='2025060511' and store_name='捞萌西安品牌一店';

----
select * from alg_prd.ads_material_recommend_num_di 
where ds='20250605' and version='20250605110000' and store_code='110682' and material_code='4030188';
----

SELECT * FROM alg_prd.dwd_strategy_inputdata_merge_di where ds= 2025060511 and store_code='110682' and material_code='4030188';

---
select * from alg_prd.ads_algo_material_recommend_check_df 
WHERE ds='2025060311' and store_name='大连二店';


---
select * from  alg_prd.dws_chain_algo_next_frequency_forecast_df 
where ds='20250602' and store_code='104230';


--
select * from alg_prd.ads_material_recommend_num_di 
where ds='20250605' and version='20250605110000' and shopname='武汉二店' and material_code='3004565';

---
SELECT
  sell_num_avg_begin_inventory
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025060511' and store_name='武汉二店' and material_code='3004565';

 --- date_type_list
 select date_type_list from alg_prd.dwd_strategy_inputdata_merge_di
 where ds='2025060511' and shop_name='武汉二店' and material_code='3004565';


 ---
 select *  FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2025060711' and store_name='北京七十五店' and material_code='4018787'; 


 ---
select       *,NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.next_order_date'),0) AS next_order_date
 from 
alg_prd.dwd_algo_material_recommend_input_data_di 
where hi='2025060711' and json_base like "%北京七十五店%" and json_base like "%4018787%";






---ods_forecast_dish_sale_ratio_statistics_di 
select * from alg_prd.ods_forecast_dish_sale_ratio_statistics_di 
where store_code='110682' and dish_unicode='1008762' and ds='20250604';

---
select * from alg_prd.ods_forecast_dish_sale_ratio_statistics_di 
where store_code='110682' and dish_unicode='1008762' and ds='20250521';



---
SELECT
  data_id,
  store_code,
  adb_time,
  data_time,
  dish_unicode,
  dish_code,
  dish_name,
  dish_type_children_code,
  dish_type_children_name,
  forecast_qty,
  real_qty,
  version,
  source,
  model_name,
  etl_time,
  calc_log,
  calc_date,
  ds,
  model,
  calc_date_t
 FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
 WHERE ds = '20250607' 
 AND model = 'final' 
 AND calc_date_t = '0' and dish_unicode='1008762' and store_code='110682'; 
 
 

 --
 SELECT
  store_code,
  dish_unicode,
  forecast_date,
  forecast_qty,
  calc_log,
  version,
  source,
  ds
 FROM alg_prd.dws_forecast_dish_sale_result_di
 WHERE ds = '20250604' and dish_unicode='1008762' and store_code='110682';


 ---
 SELECT * from alg_prd.dws_stock_opengoods_ontheway_material_replace_df
 where ds='2025060911' 
 ;



 --
  select a.store_code,a.material_code,a.material_replace_code,a.trans_inventory_all_real,b.onthewaynum,real_inventory,trans_inventory_all  
  FROM alg_prd.ads_algo_material_recommend_check_df a 
  LEFT JOIN uat.ai_order_resign_result_valid_hand2 b 
  on a.store_code = b.store_code and a.material_code = b.material_code
 WHERE ds = '2025060911';


---
select trans_inventory_all_real,store_code,material_code,material_replace_code,real_inventory,trans_inventory_all,
    surplus_available_stock
from  alg_prd.ads_algo_material_recommend_check_df a where ds='2025060911' and material_replace_code='40028'
and store_code='120227';
---


SELECT * from alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df WHERE ds='20250609'
and shop_code = '120227';


---
 drop TABLE if exists uat.ai_order_resign_result_valid_hand2;
CREATE table uat.ai_order_resign_result_valid_hand2 LIFECYCLE 2 AS
SELECT 
        store_code,material_code,SUM(onthewaynum) AS onthewaynum  
    FROM 
        alg_prd.dws_stock_opengoods_ontheway_material_replace_df WHERE ds = '${todayhh}' 
    AND TO_CHAR(onthewaydate,'yyyymmdd') >= '${today-6}'
    GROUP BY 
        store_code,material_code;

--
SELECT 
        store_code,material_code,SUM(onthewaynum) AS onthewaynum  
    FROM 
        alg_prd.dws_stock_goods_ontheway_snapshot_hh_df WHERE ds = '${today}' 
    AND hh = '${hh}'
    AND TO_CHAR(onthewaydate,'yyyymmdd') >= '${today-6}'
    GROUP BY 
        store_code,material_code;

---


---
SELECT 
        *
    FROM 
        alg_prd.dws_stock_goods_ontheway_snapshot_hh_df WHERE ds = '${today}' 
    AND hh = '${hh}' and store_code='120227' and material_code='4022322'
    AND TO_CHAR(onthewaydate,'yyyymmdd') >= '${today-6}'
;


---
select trans_inventory_all_real，store_code,material_replace_code 
from  alg_prd.ads_algo_material_recommend_check_df a where ds='2025060911'and store_code='120227'
GROUP BY trans_inventory_all_real，store_code,material_replace_code;

---
---
select trans_inventory_all_real,store_code,material_code,material_replace_code,real_inventory,trans_inventory_all,
    surplus_available_stock
from  alg_prd.ads_algo_material_recommend_check_df a where ds='2025060911' and material_replace_code='40028'
and store_code='120227';

---

SELECT * from alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df WHERE ds='20250609'
and shop_code = '120227';
--
SELECT * from alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df WHERE ds='20250609'
and shop_code = '120227';


---
SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,material_name
    FROM    alg_prd.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N' and material_code in ('4218600','4005804','4022322');


---
SELECT * from alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df WHERE ds='20250609'
and shop_code = '120227' and material_code in ('4218600','4005804','4022322');




---
select trans_inventory_all_real,store_code,material_code,material_base_unit_name,material_replace_code,real_inventory,trans_inventory_all,
    surplus_available_stock
from  alg_prd.ads_algo_material_recommend_check_df a where ds='2025060911' and material_replace_code='40028'
and store_code='120227';
---


---

  select a.store_code,a.material_code,a.material_replace_code,a.material_base_unit_name,a.trans_inventory_all_real,b.onthewaynum,real_inventory,trans_inventory_all  
  FROM alg_prd.ads_algo_material_recommend_check_df a 
  LEFT JOIN uat.ai_order_resign_result_valid_hand2 b 
  on a.store_code = b.store_code and a.material_code = b.material_code
 WHERE ds = '2025060911' and material_base_unit_name is not NULL and a.trans_inventory_all_real!=b.onthewaynum;


--- 库存的数据判断
SELECT
  shop_code,
  shop_id,
  material_code,
  material_unit_code,
  surplus_available_stock,
  available_stock,
  ds
 FROM alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_hf
 WHERE ds = '2025061011';


---
  select a.store_code,a.material_code,a.material_replace_code,a.material_base_unit_name,a.real_inventory,b.available_stock
  FROM alg_prd.ads_algo_material_recommend_check_df a 
  LEFT JOIN (SELECT
                c.shop_code,
                c.shop_id,
                material_code,
                material_unit_code,
                surplus_available_stock,
                available_stock,
               c1.store_code
                FROM alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_hf c
                left join  cmdm.dim_pub_store_basic c1 on c.shop_id = c1.pos_store_id
                WHERE c.ds = '2025061011' and c1.ds='20250608') b 
  on a.store_code = b.store_code and a.material_code = b.material_code
 WHERE ds = '2025061011' and material_base_unit_name is not NULL and abs(real_inventory - available_stock)>0.02;



----
select * 
  FROM alg_prd.ads_algo_material_recommend_check_df a 
  where a.ds='2025061011' and a.store_code='114891' and material_replace_code='40374';

---
SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,material_name
    FROM    alg_prd.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N' and material_group_id='40374';

----
SELECT
    c.shop_code,
    c.shop_id,
    material_code,
    material_unit_code,
    surplus_available_stock,
    available_stock,
    c1.store_code
    FROM alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_hf c
    left join  cmdm.dim_pub_store_basic c1 on c.shop_id = c1.pos_store_id
    WHERE c.ds = '2025061011' and c1.ds='20250608' and c1.store_code='114891'
    and material_code in ('4040843',
                            '4042109',
                            '3013572',
                            '3023992',
                            '3009110',
                            '3025466','4054322');


----
select a.store_code,a.material_code,a.real_inventory,b.real_inventory,a.trans_inventory_all_real,b.trans_inventory_all_real,a.receive,b.receive 
from alg_prd_dev.ads_algo_material_recommend_check_df a 
left join alg_prd.ads_algo_material_recommend_check_df b on a.shop_id=b.shop_id and a.material_code=b.material_code
where a.ds='2025061111' and b.ds='2025061111' and a.material_base_unit_name is not NULL 
and a.receive - b.receive>0.1;

---
---
drop table if exists uat.ai_order_resign_result_valid_hand3;
CREATE TABLE IF NOT EXISTS uat.ai_order_resign_result_valid_hand3 LIFECYCLE 3 as
SELECT 
    category_name,
    data_id AS 主键,
    business_type AS 是否直送,
    source_code AS 蜀海sku,
    status AS 状态码,
    -- check_status AS 核查状态,
    recommendnum_1 AS 最终值,
    recommendunit AS 推荐单位,
    deliver_date AS 预计交货日期,
    store_name AS 门店名称,
    material_code AS 物料编码,
    material_name AS 物料名称,
    replace_material_status AS 替换物料数据集状态,
    recommendnum AS 基本单位推荐开货数量,
    material_base_unit_name AS 基本单位名称,
    surplus_available_stock AS 计算时库存,
    real_inventory AS 实时库存,
    trans_inventory_all_real AS 实时在途,
    trans_inventory_all AS 在途库存,
    sell_num_low AS 低峰日均销,
    sell_num_hight AS 高峰日均销,
    max_qty AS 近30天最大日销,
    reduce_last1 AS 昨日销量,
    open_num_low AS 低峰日均开货量,
    open_num_high AS 高峰日均开货量,
    trans_inventory_today AS 今日在途,
    next_order_date AS 下个开货日,
    rule_value AS 新核查结果,
    is_order_day AS 今日是否开货,
    sales_days AS 备货天数,
    is_thaw_time AS 是否解冻品,
    data_status AS 数据状态,
    final_date AS 实际可用日期,
    order_type AS 订货方式
FROM alg_prd_dev.ads_algo_material_recommend_check_df 
WHERE ds = '2025061111' and is_distribute='是' and parent_category_name='酒水';



----
SELECT a.source_code as a1,b.source_code as b1
from alg_prd_dev.ads_algo_material_recommend_check_df a 
left join alg_prd.ads_algo_material_recommend_check_df  b on a.store_code=b.store_code and a.material_code = b.material_code
where a.ds='2025061215' and b.ds='2025061215' and nvl(if(b.source_code='',null,b.source_code),1) = nvl(a.source_code,1);


----
select * from  
alg_prd.ads_algo_material_recommend_check_df
where  ds='2025061111'  
and source_code='4050985001' 
and store_name='众乐汇厦门品牌一店' and store_code='115146' and material_code='4050985';
;
---

SELECT * from alg_prd.ads_material_recommend_num_di 
where ds='20250611' and version='20250611110000' and material_code='4050985' and store_code='115146';



--
select spec from alg_prd.dwd_strategy_inputdata_merge_di where ds='2025061111'
and material_code='4050985' and store_code='115146';


---
select store_code,sap_store_id,store_name,pos_store_id,store_status_code,city_name
FROM cmdm.dim_pub_store_basic WHERE ds = max_pt('cmdm.dim_pub_store_basic') and store_code='115146';



--
SELECT   a.pos_store_id
        ,b.code
        ,b.sap_code
        ,a.store_code
        ,a.store_name
FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
           ON s.lose_date IS NULL
          AND a.store_code = s.store_old_code
LEFT JOIN   (
                SELECT  code
                        ,sap_code
                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                WHERE   ds = '${bizdate}'
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                            WHERE   ds = '${bizdate}'
                        ) 
            ) b
ON      NVL(s.sap_new_code,a.sap_store_id) = sap_code
WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic') and store_code='115146';

---

select 
        b.sap_code AS sap_store_id,
        a.sap_code AS material_code,
        a.source_code,
        a.unit_name,
        a.unit_code,
        NVL(min_quantity,0) AS min_quantity,
        a.business_type,
        sku_properties,
        NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.storageModeLabel'),"") AS storage_mode_label,
        NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.jiqDay'),"") AS jiqDay,
        a.tag,
        a.sku_type,
        a.storage_type,
        a.status,
        a.customer_code
    from 
    alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf a 
    inner join 
    udi.src_gyl_t_base_organization_df b 
    ON a.customer_code = b.code 
    inner join 
    udi.gyl_t_product_sku_3 c 
    on a.source_code = c.source_code  
    where
    a.ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
    AND b.ds = MAX_PT('udi.src_gyl_t_base_organization_df')
    AND c.ds = MAX_PT('udi.gyl_t_product_sku_3')
    AND c.conversion_sku_id is not null
    and b.sap_code='R040' and a.sap_code='4050985';

----



----
select * from  udi.src_gyl_t_base_organization_df 
where ds='20250611' and code ='0N50002597';
--



---
select * from  udi.src_gyl_t_base_organization_df 
where ds='20250611' and code ='0N50000929';




----
select a.store_code,a.shop_name,a.spec as a1,b.spec as b1 from alg_prd_dev.dwd_strategy_inputdata_sealstock_normal_remake a 
left JOIN alg_prd.dwd_strategy_inputdata_sealstock_normal_remake b on a.store_code=b.store_code and a.material_code=b.material_code
where a.ds='2025061218' and b.ds='2025061218' and a.spec=b.spec;
---



---
SELECT source_code
from alg_prd.ads_algo_material_recommend_check_df a
WHERE ds='2025061220';

---
select max(lENGTH(calc_date_sale_log))
from alg_prd.ads_algo_material_recommend_check_df where ds>2025050111;



---
INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds)
SELECT 
    *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025061815;