--odps sql 
--********************************************************************--
--创建时间:2023-09-27 16:57:09
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



SELECT *
FROM 
udi.src_chain_scm_prediction_rule_df
WHERE 
ds='20231025'
;

SELECT 
a.shopname,
a.store_code,
a.material_code,
a.material_name,
a.recommendnum,b.recommendnum,
a.recommendunit,
a.recommendunitcode,
a.sourcecode,
b.sourcecode,
a.calc_log,b.calc_log
,NVL(GET_JSON_OBJECT(a.calc_log,'$.hood.hood_sign'),"false") AS hood_sign
-- COUNT (*)
FROM 
alg_prd_dev.ads_material_recommend_num_di a
LEFT JOIN 
alg_prd.ads_material_recommend_num_di b
on a.store_code=b.store_code AND 
a.material_code=b.material_code AND 
a.ds=b.ds
WHERE 
a.ds='20231106' and 
a.version='20231106165327' AND 
b.version='20231106162706' AND 
a.recommendnum!=b.recommendnum
-- and a.recommendnum!=0
-- and a.sourcecode==b.sourcecode
-- and a.shopname in ('北京八十二店','北京九十三店','北京七十五店')
-- and a.material_code in ('4034009','4034775')
LIMIT 1000
;




SELECT store_code,store_name,pos_store_id
FROM 
cmdm.dim_pub_store_basic 
WHERE 
ds='20231012'
-- and pos_store_id='4BFEC46227A7D4D8000163E32A492044'
-- and store_name LIKE "%天津%"
and store_code in ('100704','100983')
;



select
COUNT (*)
--  *,
--   GET_JSON_OBJECT(calc_log,'$.order_type')
from
alg_prd.ads_material_recommend_num_di
where
ds='20231114'
and VERSION ='20231114093619'
-- and shopname in ('北京八十二店','北京一百零三店','北京六十店','北京六十一店')
-- and shopname='唐山三店'
-- and store_code = '114891'
-- and material_code in ('4026798','4024178')
-- and GET_JSON_OBJECT(calc_log,'$.order_type')=='inventory_level'
-- order by currentdate desc
limit 1000
;

SELECT *
FROM 
alg_prd_dev.ads_algo_material_recommend_check_df
WHERE 
ds='2023111415'
LIMIT 10
;

SELECT *
FROM 
alg_prd.dwd_material_out_bound_df
WHERE 
ds='20231112'
LIMIT 10
;

SELECT *
FROM 
alg_prd.ads_stock_opengoods_ontheway_hh_df
WHERE 
ds='20231114'
;


SELECT *
FROM 
alg_prd.src_algo_material_inspec_hood_df
WHERE 
ds='20231103'
and pos_store_id='CA431F23E4000000800000000014005F'
and material_code='4733327'
;

SELECT 
    shop_id,material_code,avg_hight_dailysales,avg_low_dailysales,*
FROM 
    alg_prd.ads_algo_material_avg_dailysales_df 
WHERE 
    ds = '20231102'
    and shop_id='CA431F23E4000000800000000014005F'
and material_code='4733327'
;

SELECT *
FROM 
alg_prd.src_algo_material_inventory_df a
JOIN 
alg_prd_dev.src_algo_material_inventory_df b
on a.store_code=b.store_code
and a.material_code=b.material_code
and a.material_unit=b.material_unit
and a.ds=b.ds and a.hs=b.hs
WHERE 
a.ds='20231025' and a.hs='15' and b.hs='15'
and b.ds='20231025'
and a.residue!=b.residue
;

SELECT 
*
FROM 
alg_prd_dev.ads_algo_material_recommend_check_df
WHERE 
ds='2023111516'
LIMIT 10
;



SELECT
    shop_id,material_code,material_base_unit_code
    ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
    ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
FROM udi.ods_chain_scm_material_change_record_df a 
LEFT JOIN 
    (SELECT 
        material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df
    WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) b 
ON a.material_code = b.material AND a.material_unit_code = b.material_unit
WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
AND change_time                             
BETWEEN CONCAT(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-2,'dd'),'yyyy-mm-dd'),' ','08:00:00') 
AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
GROUP BY 
    shop_id,material_code,material_base_unit_code
    ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
;

SELECT *
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
shopname in ('北京一百零三店','北京二十六店')
and material_code in ('4031504')
and ds='20231111'
;

SELECT *
FROM 
alg_prd.src_algo_material_recommend_min_qty_df
WHERE 
ds='20231113'
;

SELECT DISTINCT parent_category_name
FROM 
alg_prd.ads_algo_material_recommend_check_df
WHERE 
ds='2023110913'
;



SELECT 
    shop_id,material_code,material_base_unit_code,change_time
    ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
    ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
FROM udi.ods_chain_scm_material_change_record_df a 
LEFT JOIN 
    (SELECT 
        material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df
    WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) b 
ON a.material_code = b.material AND a.material_unit_code = b.material_unit
WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
AND change_time                             
BETWEEN CONCAT(TO_CHAR(TO_DATE('20231113','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
AND CONCAT(TO_CHAR(TO_DATE('20231114','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
GROUP BY 
    shop_id,material_code,material_base_unit_code,change_time
    ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
;


SELECT *
FROM 
alg_prd.ads_forecast_dish_sale_data_fusion_di
-- alg_prd.ads_forecast_dish_sale_data_di
WHERE 
ds='20231112'
and store_code='100995'
and material_code='3005359'
;


SELECT DISTINCT material_base_unit_name
FROM 
alg_prd.ads_algo_material_recommend_check_df
WHERE 
ds='2023111213'
and parent_category_name='冷冻'
;

SELECT *
FROM 
alg_prd.ods_algo_material_recommend_threshold_df
WHERE 
ds='20231031'
;


SELECT 
*
FROM 
(
select 
-- COUNT (*)
*,
GET_JSON_OBJECT(calc_log,'$.ortools_info.or_model_sign') as or_model_sign,
GET_JSON_OBJECT(calc_log,'$.ortools_info.order_result_with_post') as order_result_with_post,
GET_JSON_OBJECT(calc_log,'$.ortools_info.order_result_with_minQty') as order_result_with_minQty
from
alg_prd.ads_material_recommend_num_di
where
ds='20231101'
-- and version='20231026132236'
-- and store_code='100644'
and shopname in ('北京九十三店')
and material_code in ('4026798')
order by currentdate desc
limit 1000
)
-- WHERE 
-- or_model_sign='True'
;

SELECT *
FROM 
alg_prd.src_algo_material_inventory_df
WHERE 
ds='20231022'
;



select *
from
cmdm.dim_pub_store_basic
where
ds='20231018'
and store_name like '%天津%'
;

create TABLE alg_prd_dev.src_algo_material_inventory_df like alg_prd.src_algo_material_inventory_df;

SELECT 
if(store_codes is not null, store_codes, store_name) as shop_name,
if(material_codes is not null, material_codes, material_code) as material_code,
inventory_level, 
inventory_level_unit,
inventory_level_unit_code, 
order_num,
if(a.order_num_unit is not null, a.order_num_unit, b.order_num_unit) as order_num_unit,
inventory_level_unit_code,
if(a.order_num_unit_code is not null, a.order_num_unit_code, b.order_num_unit_code) as order_num_unit_code,
if(rule_sign is not null, rule_sign, 1) as rule_sign,
if(order_type is not null, order_type, "inventory_level") as order_type
FROM 
(
    SELECT *, 0 as rule_sign FROM 
    alg_prd.src_algo_material_recommend_inventory_level_store_list_df 
    WHERE 
    ds = MAX_PT('alg_prd.src_algo_material_recommend_inventory_level_store_list_df') 
    and store_codes is not null
) a
full outer join
(
    SELECT *
    FROM 
    alg_prd.src_algo_material_recommend_inventory_level_store_list_confirm_df
    WHERE 
    ds=MAX_PT ('alg_prd.src_algo_material_recommend_inventory_level_store_list_confirm_df')
    and store_name is not null
) b
on
a.store_codes=b.store_name
and a.material_codes=b.material_code
;





SELECT *
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds='20231102'
and store_code='100959'
and material_code='4001896'
LIMIT 20
;

SELECT *
FROM 
alg_prd_dev.src_algo_material_inventory_df
WHERE 
ds='20231109'
;

SELECT 
* 
FROM alg_prd_dev.ads_forecast_dish_sale_data_fusion_di 
where ds='20231109'
limit 1000
;

SELECT *
FROM 
alg_prd.src_algo_material_inspec_hood_df 
WHERE 
ds='20231026'
and material_code='4024178'
;

SELECT *
FROM 
alg_prd.ads_algo_material_avg_dailysales_df
WHERE 
ds='20231026'
and material_code='4024178'
;

SELECT *
FROM 
udi.ods_chain_scm_material_change_record_df
WHERE 
ds='20231026'
and material_code='4024178'
;

SELECT 
    material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
FROM 
    alg_prd.dwd_jxc_scm_stock_material_unit_df
WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
and material_code='4024178'
and material_unit_code='BOT'
;

SELECT *
FROM 
alg_prd.src_algo_material_recommend_threshold_confirm_df
WHERE 
ds='20231027'
;


drop table IF EXISTS alg_prd.src_algo_material_recommend_storage_space_df;
CREATE TABLE alg_prd.src_algo_material_recommend_storage_space_df(
	store_name  STRING  COMMENT "门店编码",
	category_name  STRING  COMMENT "分类",
    material_code   STRING  COMMENT "物料编码",
    material_name   STRING  COMMENT "物料名",
    order_packaged_num   STRING  COMMENT "库房最多存整件数",
    order_packaged_unit_name   STRING  COMMENT "开货单位name",
    order_packaged_unit_code   STRING  COMMENT "开货单位code",
    order_unpackaged_num   STRING  COMMENT "酒水吧最多存量",
    order_unpackaged_unit_name   STRING  COMMENT "开货单位name",
    order_unpackaged_unit_code   STRING  COMMENT "开货单位code"
) 
PARTITIONED BY (
    ds STRING
    ) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='存储空间配置表');


SELECT *
FROM 
alg_prd.ods_algo_material_recommend_threshold_df_v2
WHERE 
ds='20231030'
and store_name in ('北京三十五店','北京三店','北京九十三店','北京十九店','北京五十一店','北京十一店')
and material_code='4001081'
;

INSERT OVERWRITE TABLE alg_prd.ods_algo_material_recommend_threshold_df_v2 PARTITION (ds = '20231030')
SELECT 
    if(a.store_name is not null,a.store_name,c.store_name) as store_name,
    category_name,
    if(a.material_code is not null,a.material_code,c.material_code) as material_code,
    if(a.material_name is not null,a.material_name,c.material_name) as material_name,
    (NVL(min_target_inventory,0) *unit_molecule) / unit_denominator as min_target_inventory,
    (NVL(max_target_inventory,0) *unit_molecule) / unit_denominator as max_target_inventory,
    if(b.unit_name is not null, b.unit_name, c.order_num_unit) as material_base_unit_name,
    if(b.material_base_unit_code is not null, b.material_base_unit_code, c.order_num_unit_code) as material_base_unit_code,
    if(rule_sign is not null, rule_sign, 1) as rule_target_inventory_sign
FROM 
    (SELECT 
        store_name,
        category_name,
        material_code,
        material_name,
        min_target_inventory,
        max_target_inventory,
        recommendunit,
        recommendunitcode
        , 0 as rule_sign 
    FROM alg_prd.src_algo_material_recommend_threshold_df
    WHERE ds = MAX_PT ("alg_prd.src_algo_material_recommend_threshold_df")
    and store_name is not null
    ) a 
LEFT JOIN 
    (SELECT 
        material_unit_code,material_code,unit_denominator ,unit_molecule,material_base_unit_code,unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = MAX_PT ('udi.ods_caiwu_t006a_df')
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    WHERE 
        ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) b  
ON a.material_code = b.material_code
AND a.recommendunitcode = b.material_unit_code
full outer join
(
    SELECT 
    *
    FROM 
    alg_prd.src_algo_material_recommend_threshold_confirm_df
    WHERE ds= MAX_PT ("alg_prd.src_algo_material_recommend_threshold_confirm_df")
    and store_name is not null
) c
on a.store_name=c.store_name
and a.material_code=c.material_code
and a.material_name=c.material_name
;


SELECT
    store_code, 
    store_name,
    NVL(shop_id,'-'),
    category_name,
    a.material_code,
    material_name,
    NVL(business_type,'-'),
    NVL(IF(source_code='','-',source_code),'-'),
    NVL(status,'-'),
    NVL(version,'-'),
    CASE 
        WHEN a.status = 1 THEN '异常（入参异常）'
        WHEN a.status = 2 THEN '正常（符合预期的错误）'
        WHEN a.status IN (0,3) AND (surplus_available_stock + trans_inventory_all + recommendnum) < (sell_num_hight * 3) THEN '异常（库存不足）'
        WHEN a.status IN (0,3) AND (surplus_available_stock + trans_inventory_all ) > (sell_num_hight * 4) AND recommendnum > 0 THEN '异常（库存充足不需要订货）'
        WHEN a.status IN (0,3) AND real_calc_sell > sell_num_hight THEN '异常（今日出库量过大）'
        ELSE '正常'
    END ,
    '未核查',
    NVL(recommendnum_1,'-'),
    IF(recommendunit = '','-',recommendunit),
    NVL(recommendnum,'-'),
    NVL(material_base_unit_name,'-'),

    NVL(surplus_available_stock,'0'),
    NVL(change_amount,'0'),
    
    NVL(real_calc_sell,'0'),
    NVL(receive,'0'),
    NVL(real_inventory,'0'),
    NVL(trans_inventory_all_real,'0'),

    NVL(trans_inventory_all,'0'),
    NVL(ROUND(sell_num_low,2),'0'),
    NVL(ROUND(sell_num_hight,2),'0'),
    NVL(max_qty,'-') AS max_30_sales,

    NVL(divides,'-'),
    NVL(safe_day,'0'),
    NVL(forecast,'-'),
    NVL(reduce_last1,'0'),
    NVL(is_short_sku,'false'),
    NVL(expiration_date,'-1'),
    NVL(deliver_date,''),
    NVL(short_insurance_inventory,'0')
FROM 
    alg_prd_dev.ads_algo_material_recommend_check_df AS a
WHERE 
    ds = '20231103'
AND a.store_name IN ('北京二十六店','北京一百零三店','北京六十一店','北京六十店','北京八十二店','天津六店','天津八店','天津二十四店','天津二十八店','天津三十店')
AND parent_category_name NOT IN ('酒水','火锅底料')
ORDER BY 
    store_name,material_replace_code,NVL(recommendnum,'-') DESC
        
;

SELECT 
*
FROM 
alg_prd.src_algo_material_recommend_short_black_df
WHERE 
ds='20231105'
;
