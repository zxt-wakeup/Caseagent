--odps sql 
--********************************************************************--
--创建时间:2023-07-25 10:21:21
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select 
m.store_code, m.material_code,
to_json(map_agg(m.biz_date,m.qty_dict)) AS qty,
to_json(map_agg(m.biz_date,m.std_dict)) AS stddev,
to_json(map_agg(m.biz_date,m.fc_list)) AS fc_list
FROM 
(
select 
a.store_code, a.material_code, a.biz_date, a.forecast_qty, a.stock_unit as stock_unit1, b.stock_unit as stock_unit2, b.sale_avg, b.sale_standard,
CONCAT('{"material_unit":"', a.stock_unit, '", "qty":"', a.forecast_qty, '"}') AS qty_dict,
CONCAT('[', a.forecast_qty,',',b.sale_standard,']') AS fc_list,
CONCAT('{"material_unit":"', b.stock_unit, '", "qty":"', b.sale_standard, '"}') AS std_dict
FROM 
alg_prd.ads_forecast_dish_sale_data_di as a
join
alg_prd.dwd_forecast_dish_psd_di as b
on a.biz_date = b.biz_date and
a.store_code=b.store_code and a.material_code=b.material_code
where a.ds='20230801'
and b.ds=MAX_PT ('alg_prd.dwd_forecast_dish_psd_di')
and a.biz_date>='20230801'
and a.store_code='106147'
and a.material_code='4226411'
limit 10
) m
GROUP BY m.store_code, m.material_code;


SELECT *
FROM 
alg_prd.ads_forecast_dish_sale_data_di 
WHERE 
ds='20230801'
and store_code='106147'
and material_code='4226411'
LIMIT 10;

select
-- store_code,material_code,recommendnum,version,status
*
from
alg_prd.ads_material_recommend_num_di
where
ds='20230922'
and store_code='109368'
-- and shopname in ("北京八十二店","北京六十一店")
-- and material_code='1002112'
and version = '20230922141750'
order by currentdate DESC 
limit 100;

select
*
-- store_code,material_code,recommendnum,version,status
from
alg_prd.ads_material_recommend_num_di
where
ds='20230914'
and shopname in ('西安二十八店','北京三店','西安二十三店')
and material_code in ('4026989','4001694')
and version='20230914151130'
limit 10;

select
date_time,month_of_year
from
cmdm.dim_date_ya;

select 
*, nvl(GET_JSON_OBJECT(calc_log,'$.order_type'), 0) AS order_type
-- DISTINCT version
FROM 
alg_prd.ads_material_recommend_num_di 
WHERE 
ds='20230911'
and store_code='104951'
;

select a.store_code,a.material_code,a.material_name,a.recommendnum,b.recommendnum,a.calc_log,b.calc_log
,nvl(GET_JSON_OBJECT(a.calc_log,'$.order_type'), 0) AS order_type
from
(select *
FROM 
alg_prd_dev.ads_material_recommend_num_di
WHERE 
ds="20230911"
and version="20231122143811"
) a
join 
(select * 
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds="20230911"
and version="20230911171818"
) b
on a.store_code==b.store_code and a.material_code==b.material_code
WHERE a.recommendnum!=b.recommendnum
-- and a.store_code='104951'
limit 1000;
-- WHERE a.recommendnum==b.recommendnum and a.recommendnum!=0;


SELECT *
FROM 
;

select 
m.store_code, m.material_code,
to_json(map_agg(m.biz_date,m.fc_list)) AS fc_list
FROM 
(
select 
a.store_code as store_code, a.material_code as material_code, a.biz_date, a.forecast_qty, a.stock_unit as stock_unit1, b.stock_unit as stock_unit2, b.sale_avg, b.sale_standard,
CONCAT('[', a.forecast_qty,',',b.sale_standard,']') AS fc_list
FROM 
alg_prd.ads_forecast_dish_sale_data_di as a
left join  
(
select * FROM 
(
select * 
,ROW_NUMBER() OVER(PARTITION BY store_code,material_code,biz_date ORDER BY etl_time DESC) as rn 
from
alg_prd.dwd_forecast_dish_psd_di
where
ds BETWEEN TO_CHAR(DATEADD(TO_DATE("20230807",'yyyyMMdd'),-7,'dd'),'yyyyMMdd') and '20230807'
and biz_date>= '20230807' 
and store_code='121958'
and material_code='3722317'
) tmp
where  rn=1
) as b
on a.biz_date = b.biz_date and
a.store_code=b.store_code and a.material_code=b.material_code
where a.ds=MAX_PT ('alg_prd.ads_forecast_dish_sale_data_di')
and a.biz_date>= '20230807'
and a.store_code='121958'
and a.material_code='3722317'
) m
GROUP BY m.store_code, m.material_code;


-- 查询预测
SELECT *
FROM 
alg_prd.ads_forecast_dish_sale_data_di
WHERE 
ds BETWEEN '20230801' and '20230807'
and store_code='100644'
-- and material_code='4035667'
and material_name='雪花勇闯天涯（500ML*12瓶/件）'
and biz_date>='20230807';



select 
m.store_code, m.material_code,
to_json(map_agg(m.biz_date,m.fc_list)) AS fc_list
FROM 
(
select 
a.store_code as store_code, a.material_code as material_code, a.biz_date, a.forecast_qty, a.stock_unit as stock_unit1, b.stock_unit as stock_unit2, b.sale_avg, b.sale_standard,
CONCAT('[', a.forecast_qty,',',NVL(b.sale_standard,0),']') AS fc_list
FROM 
alg_prd.ads_forecast_dish_sale_data_di as a
left join  
(
select * FROM 
(
select * 
,ROW_NUMBER() OVER(PARTITION BY store_code,material_code,biz_date ORDER BY etl_time DESC) as rn 
from
alg_prd.dwd_forecast_dish_psd_di
where
ds BETWEEN TO_CHAR(DATEADD(TO_DATE('20230807','yyyyMMdd'),-7,'dd'),'yyyyMMdd') and '20230807'
and biz_date>= '20230807' 
) tmp
where  rn=1
) as b
on a.biz_date = b.biz_date and
a.store_code=b.store_code and a.material_code=b.material_code
where a.ds=MAX_PT ('alg_prd.ads_forecast_dish_sale_data_di')
and a.biz_date>= '20230807'
and a.store_code='121958'
and a.material_code='3722317'
) m
GROUP BY m.store_code, m.material_code;


;


;

select 
*
-- DISTINCT version, currentdate 
from
alg_prd_dev.ads_material_recommend_num_di  
WHERE
ds = '20230914'
and store_code='104951'
and version='20230914105529'
-- and material_code in ('4021653')
-- and recommendnum>0
LIMIT 1000;


select * 
FROM 
cmdm.dim_pub_store_basic
WHERE
ds='20230807'
-- and store_code='108056'
and store_name in ('宝鸡一店',"鄂尔多斯一店","赤峰一店","呼和浩特一店","哈尔滨三店","哈尔滨一店","长春六店","哈尔滨四店")
;



SELECT *
FROM
alg_prd.src_algo_material_recommend_inventory_level_store_list_df
WHERE ds='20230911'
;

-- 提速菜品状态
select 
store_code,
material_code,
Collect_list(TO_JSON(dish_status_tmp))
FROM (
select 
store_code,
material_code,
CONCAT('{"dish_unicode":"', dish_unicode, '", "is_sale":"', is_sale,  '", "is_delete":"', is_delete, '"}') AS dish_status_tmp
from
alg_prd.dwd_dish_status_df
where
ds=max_pt('alg_prd.dwd_dish_status_df')
and store_code='121958'
and material_code in ('4031504')
) tmps
GROUP BY store_code, material_code 
limit 10;

select shop_id AS pos_store_id,material_code,is_abc 
FROM alg_prd.dwd_algo_material_grading_wi 
WHERE ws = MAX_PT('alg_prd.dwd_algo_material_grading_wi')
group by shop_id, material_code
limit 10;


SELECT
 DISTINCT parent_category_name
FROM
udi.src_chain_scm_material_category_rel_df
WHERE ds=MAX_PT ('udi.src_chain_scm_material_category_rel_df');

SELECT *
FROM 
alg_prd.ads_forecast_dish_sale_data_fusion_di
WHERE 
ds='20230814'

;
-- LIMIT 10;


SELECT *
FROM 
alg_prd.dwd_forecast_dish_psd_di
WHERE 
ds='20230816'
-- and  
;

select *,GET_JSON_OBJECT(calc_log,'$.fc_inv.non_daily_leading_time') AS non_daily_leading_time
FROM 
alg_prd_dev.ads_material_recommend_num_di
WHERE 
ds='20230918'
-- and material_code='3001899'
and store_code='104951'
and material_code='4001896'
-- and version='20230913152132'
-- and GET_JSON_OBJECT(calc_log,'$.fc_inv.non_daily_leading_time')!=NONE 
limit 10;

select *
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds='20230913'
and material_code='4001896'
and store_code='105329'
-- and version='20230913170659'
-- order by currentdate DESC 
limit 1000;

SELECT *
FROM 
alg_prd_dev.ads_algo_material_recommend_check_df
WHERE 
ds='20230913'
and date_of_stocking >3
LIMIT 10;

SELECT *
FROM 
alg_prd.alg_prd.src_algo_material_recommend_inventory_level_store_list_df
WHERE 
ds='20230913'
and store_codes = '西安二十八店';


SELECT *
FROM 
alg_prd.ads_supply_scm_material_safe_day_view_df
WHERE 
ds='20230910'
and material_code='3001899'
;

-- 对比前后两版跑数结果
select a.store_code,a.shopname,a.material_code,a.material_name,a.recommendnum,b.recommendnum,a.calc_log,b.calc_log
from
(select *
FROM 
alg_prd_dev.ads_material_recommend_num_di
WHERE 
ds="20230913"
and version="20230913170659"
) a
join 
(select *
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds="20230913"
and version="20230913162018"
-- and material_code in ('4031504','4031502','4000455','4034012','4029180')
) b
on a.shopid==b.shopid and a.material_code==b.material_code
WHERE a.recommendnum!=b.recommendnum
-- and a.recommendnum!=0
limit 1000;

select
-- store_code,material_code,recommendnum,version,status
-- count(*)
*
-- DISTINCT  version
from
alg_prd.ads_material_recommend_num_di
-- alg_prd_dev.ads_material_recommend_num_di
where
ds='20230821'
and shopname = '北京二十六店'
and material_code in ('4226411','4701436')
-- and material_code in ('4031504')--,'4031502','4000455','4034012','4029180')
limit 20;


select
 orderdate,
 store_code,
 material_code,
 GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list') AS forecast,
 recommendnum, --策略开货推荐数
 status -- 开货状态
 from
 alg_prd.ads_material_recommend_num_di
 WHERE 
 ds='20230820'
 LIMIT 10
 ;

 select shop_id AS pos_store_id,
 material_code,
 is_abc as divides 
 FROM alg_prd.dwd_algo_material_grading_wi 
 WHERE ws = MAX_PT('alg_prd.dwd_algo_material_grading_wi')
 limit 10;


 select
 store_code,
 material_code,
 dish_unicode,
 is_sale,
 is_delete,
 ds
 from
 alg_prd.dwd_dish_status_df
 where
 ds = MAX_PT('alg_prd.dwd_dish_status_df')
 LIMIT 10;

 SELECT count(*)
 FROM 
 (SELECT 
 store_code, material_code 
 from alg_prd.dwd_dish_status_df 
 WHERE ds='20230820');


 SELECT *
 FROM 
 udi.ods_chain_scm_outbound_detail_hi
 WHERE 
 ds='20230820'
 LIMIT 10;

 SELECT *
 FROM 
 udi.src_chain_scm_material_category_rel_df
 WHERE 
 ds='20230820'
 LIMIT 10;


 SELECT 
*
FROM 
alg_prd.ads_forecast_dish_sale_data_fusion_di
WHERE 
ds='20230821'
and store_code='101139'
and material_code='4025626'
limit 10;


select 
a.store_code as store_code, a.material_code as material_code, a.biz_date, a.forecast_qty,
    b.sale_avg, b.sale_standard,c.parent_category_name
FROM 
alg_prd.ads_forecast_dish_sale_data_di as a
left join  
(
select * FROM 
(
select * 
,ROW_NUMBER() OVER(PARTITION BY store_code,material_code,biz_date ORDER BY etl_time DESC) as rn 
from
alg_prd.dwd_forecast_dish_psd_di
where
ds BETWEEN TO_CHAR(DATEADD(TO_DATE('20230821','yyyyMMdd'),-7,'dd'),'yyyyMMdd') and '{ds}'
and biz_date>= '20230821' 
) tmp
where  rn=1
) as b
on a.biz_date = b.biz_date and
a.store_code=b.store_code and a.material_code=b.material_code
left join
(SELECT
        material_code,category_name,parent_category_name,category_id,parent_category_id
FROM
udi.src_chain_scm_material_category_rel_df
WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')) c
on a.material_code = c.material_code
where a.ds=MAX_PT ('alg_prd.ads_forecast_dish_sale_data_di')
and a.biz_date>= '20230821'
and a.store_code='101139'
and a.material_code='4025626'
;



-- 对比前后两版跑数结果
select a.store_code,a.material_code,a.material_name,a.recommendnum,b.recommendnum,a.calc_log,b.calc_log
from
(select *
FROM 
alg_prd_dev.ads_material_recommend_num_di
WHERE 
ds="20230818"
and version="20230818161451"
) a
join 
(select *
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds="20230818"
and version="20230818141926"
-- and material_code in ('4031504','4031502','4000455','4034012','4029180')
) b
on a.shopid==b.shopid and a.material_code==b.material_code
WHERE a.recommendnum!=b.recommendnum
-- and a.recommendnum!=0
limit 1000;



select COUNT (*)
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds="20230826"
and recommendnum>=0
and version='20230826141801'
-- and version="20230818161357"
;
select DISTINCT version
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds="20230826"
limit 10;


select store_code 
FROM 
cmdm.dim_pub_store_basic
WHERE
ds='20230807'
and store_name in ("北京二十八店","北京二十七店")
limit 10;




select 
 store_code,
 sap_store_id
 FROM 
 cmdm.dim_pub_store_basic
 WHERE 
 ds='20230826'
 and store_code='112734'
 LIMIT 10;

SELECT 
sap_code,
short_name,
sap_product_code,
unit_no,
item_status,
order_status,
delivery_date,
real_ship_num,
order_date,
create_date,
create_time
FROM (
    SELECT  
        order_code      -- 订单编码
        ,customer_code  -- 顾客编码
        ,delivery_date  -- 交货日期
        ,order_status
    FROM udi.ods_supc_gyl_t_hi_order_hh_df 
    WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
    AND CAST(hh as INT)= (SELECT MAX(CAST (hh as INT )) 
    FROM udi.ods_supc_gyl_t_hi_order_hh_df 
    WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
    -- AND order_status in ('finish','process')
    ) a 
INNER JOIN (
    SELECT  
        order_code          -- 订单编码
        ,sap_product_code   -- 物料编码
        ,item_status        -- 物料状态
        ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
        ,unit_no            -- 物料开货单位编码
        ,TO_CHAR(create_time,'yyyymmdd') as order_date
        ,create_time
        ,IF(CAST(SUBSTR(create_time,12,2) AS BIGINT ) >=8,TO_CHAR(create_time,'yyyymmdd'),TO_CHAR(dateadd(create_time,-1,'dd'),'yyyymmdd'))  AS create_date 
    FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
    WHERE  ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df ')
    AND CAST(hh as INT)= (SELECT MAX(CAST (hh as INT )) 
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df 
    WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
    -- AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
    -- AND TO_CHAR(create_time,'yyyymmdd') = '${today}'
    ) b 
ON a.order_code = b.order_code
INNER JOIN (
    SELECT  
        code            -- 顾客编码
        ,sap_code       -- sap门店编码
        ,short_name     -- 门店简称
        ,level          -- 门店级别
    FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
    WHERE  ds=MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
    AND CAST(hh as INT)= (SELECT MAX(CAST (hh as INT )) 
    FROM udi.ods_supc_gyl_t_base_organization_hh_df 
    WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df'))
    ) c 
ON a.customer_code = c.code
WHERE 
sap_product_code='4025252' and
 sap_code='4509' and 
 order_date>='20230820'
limit 1000;



SELECT * FROM 
alg_prd.ads_algo_material_inventory_turnover_analysis_di
WHERE 
ds='20230826'
and recommendnum>0
and store_code='112734'
LIMIT 1000;






SELECT *
FROM 
(SELECT store_code,material_code,max(recommend_num) FROM 
alg_prd.ads_algo_sales_order_item_df
WHERE ds='20230826'
and recommend_num>=0
GROUP BY store_code,material_code) a
LEFT JOIN 
(SELECT store_code,material_code,recommendnum FROM 
alg_prd_dev.ads_algo_material_inventory_turnover_analysis_di
WHERE ds='20230826'
) b
on a.store_code=b.store_code and a.material_code=b.material_code
;


SELECT * FROM 
cmdm.dim_pub_store_basic 
WHERE ds='20230826'
-- and recommend_num>0
and store_code='100656';

select
 *
 from
 alg_prd.ads_algo_material_category_turnover_di
 WHERE 
 ds='20230826'
 and shop_name='北京六店'
 and material_code='4226411';

SELECT 
    shop_id,material_code,material_name,available_stock,material_unit
FROM 
    udi.src_seal_stock_scm_inventory_hf
WHERE 
    ds = '20230826'
AND surplus_available_stock > 0
AND shop_id='C13352BCF0000000A60000000016E000'
AND material_code='4226411';


SELECT * FROM 
alg_prd.ads_algo_material_inventory_turnover_analysis_di
WHERE 
recommendnum>=0
and real_ship_num!=-1
and ds BETWEEN '20230801' and '20230807';

SELECT COUNT (*)
FROM 
alg_prd.src_sealstock_scm_sales_order_item_df
WHERE 
ds='20230826'
LIMIT 10;

SELECT *
from
alg_prd.ads_algo_material_inventory_turnover_analysis_di
where
ds='20230826'
--  ds between '20230801' and '20230809'
and store_name='北京六店'
and parent_category_name = '酒水'
and material_code='4000351'
and total_reduce_sale_num_today>0
limit 10;



SELECT 
DISTINCT biz_date
from
alg_prd.ads_forecast_dish_sale_data_di 
where
ds = '20230801'
;


select
*
from
alg_prd.dwd_forecast_hh_dish_classify_features_di
where
ds='20230809'
and busi_date='20230809'
and time_slot==12
and store_code='100632'
LIMIT 100;


SELECT COUNT (*)
FROM 
alg_prd.dwd_forecast_material_classify_features_di_v1
WHERE 
ds='20230809'
and daytime='20230726'
-- and lag14=0
LIMIT 10;

select
COUNT (*)
from
alg_prd.dwd_forecast_material_classify_features_di_v1
where
ds='20230809'
-- and store_code='120177'
-- and material_code='3000666'
and lag14==0
and daytime='20230726'
LIMIT 100;

SELECT shop_id,shop_name,material_code,material_name
FROM 
udi.ods_chain_scm_material_change_record_df
WHERE 
ds='20230808'
LIMIT 10
;



SELECT 
a.customer_code,b.sap_store_id
FROM 
(select code,sap_code AS sap_store_id FROM 
udi.src_gyl_t_base_organization_df
WHERE 
ds = MAX_PT ('udi.src_gyl_t_base_organization_df')
) b
LEFT JOIN 
(SELECT 
customer_code
FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
GROUP BY 
customer_code
) a
ON a.customer_code = b.code 
;

SELECT 
COUNT (*)
FROM (
SELECT 
    shop_id,material_code
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    AS busi_date
    ,SUM(NVL(change_amount,0))
FROM udi.ods_chain_scm_material_change_record_df a 
WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
AND change_time 
BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
AND change_amount!=0
GROUP BY shop_id,material_code
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
);

select
store_code,
material_code,
forecast_qty,
biz_date
from
-- alg_prd.ads_forecast_material_sale_data_di_v1
alg_prd.dws_forecast_material_sale_result_di
where
ds between '202308011' and '20230811'
and store_code='122167'
and material_code='3003027'
order by biz_date

limit 10;

SELECT * FROM 
alg_prd.dwd_forecast_material_classify_features_di_v1
WHERE ds='20230809'
LIMIT 10;


SELECT *
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds='20230906'
and store_code='114891'
and material_code='4000629'
LIMIT 10;

SELECT 
    shopid,shopname,material_code,material_name,store_code,business_type
    ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,sourcecode AS source_code
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory') AS safe_inventory
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.divides') AS divides
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.safe_day') AS safe_day
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_short_sku') AS is_short_sku
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.expiration_date') AS expiration_date
    ,GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') AS trans_inventory_all
    ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today}', ".unsigned_inventory")),0) AS trans_inventory_today
    ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+1}', ".unsigned_inventory")),0) AS trans_inventory_tomorrow
    ,GET_JSON_OBJECT(calc_log,'$.fc_inv.real_calc_sell') AS real_calc_sell
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list') AS forecast
    ,GET_JSON_OBJECT(calc_log,'$.real_inventory') AS real_inventory
    ,GET_JSON_OBJECT(calc_log,'$.receive') AS receive
FROM 
    alg_prd.ads_material_recommend_num_di 
WHERE
    ds = 'result'
    and store_code='114891'
    and material_code='4000629'
LIMIT 10;

SELECT *
FROM 
alg_prd.ads_algo_material_recommend_check_df
WHERE 
ds='20230906'
-- and store_code='114891'
-- and material_code='4000629'
-- and expiration_date='true'
-- LIMIT 10
;

SELECT * 
FROM 
alg_prd.ads_supply_scm_material_safe_day_view_df
WHERE ds='20230902'
LIMIT 10;


SELECT a.*,b.safe_day
FROM 
alg_prd.dws_material_sale_df a
JOIN 
alg_prd.ads_supply_scm_material_safe_day_view_df b
on a.material_code=b.material_code and a.ds=b.ds
WHERE 
a.ds='20230902'
;  


SELECT 
-- DISTINCT VERSION 
*
FROM 
alg_prd_dev.ads_material_recommend_num_di
WHERE 
ds='20230905'
-- and store_code='104951'
and version='20230905181258'
-- and material_code='4032408'
-- and version='20230901182334'
LIMIT 1000;


SELECT 
*
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds = '20230901'
and substr(currentdate,12, 19) >='14:00:00'
and substr(currentdate,12, 19) >='15:00:00'
LIMIT 10
;

SELECT *
FROM alg_prd.src_seal_stock_scm_inventory_12_df
WHERE ds >='20230906' and ds<='20230907'
and shop_code='ZCH00607'
and material_code='4000184'
LIMIT 10
;


SELECT 
material_code,category_name,parent_category_name,category_id,parent_category_id
FROM 
udi.src_chain_scm_material_category_rel_df
WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    ;

-- 对比前后两版跑数结果
select a.parent_category_name,a.store_code,a.material_code,a.material_name,a.recommendnum,b.recommendnum,a.calc_log,b.calc_log
from
(select k.*,j.parent_category_name
FROM 
alg_prd_dev.ads_material_recommend_num_di k
JOIN 
udi.src_chain_scm_material_category_rel_df j
on k.material_code==j.material_code
WHERE 
k.ds="20230904"
and j.ds=MAX_PT('udi.src_chain_scm_material_category_rel_df')
and version="20230904165657"
) a
join 
(select *
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds="20230904"
and version="20230904161706"
-- and material_code in ('4031504','4031502','4000455','4034012','4029180')
) b
on a.shopid==b.shopid and a.material_code==b.material_code
WHERE a.recommendnum!=b.recommendnum
-- and a.recommendnum!=0
limit 1000;



select * 
FROM 
alg_prd_dev.ads_material_recommend_num_di
WHERE 
ds>="20230907"
and shopname='宝鸡一店'
and material_code in ('4018326','4001896')
and version in ('20230907161014','20230907163123')
-- and version="20230818161357"
;

SELECT *
FROM 
alg_prd.ads_algo_material_recommend_check_df
WHERE 
ds='20230907'
and material_code='4026688'
;


SELECT 
    material_unit_code,material_code,unit_denominator,unit_molecule,material_base_unit_code,unit_name AS material_base_unit_name 
FROM 
    edw_prd.dws_itm_scm_material_unit_conversion_df a 
LEFT JOIN 
    (SELECT 
        msehi AS unit_code -- 单位编码
        ,MAX(mseht) AS unit_name -- 单位名称
    FROM udi.ods_caiwu_t006a_df 
    WHERE ds = MAX_PT('udi.ods_caiwu_t006a_df')
    AND spras = '1'
    GROUP BY msehi
    ) b 
ON  a.material_base_unit_code = b.unit_code
WHERE 
    ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')

;

SELECT *
FROM 
alg_prd.ads_stock_opengoods_ontheway_hh_v2_df
WHERE 
ds='20230907'
and shopname='北京八十二店'
and material_code='4026688'
;

SELECT 
*
FROM 
alg_prd.dwd_forecast_material_classify_features_di_v1
WHERE 
ds='20230907'
LIMIT 10
;

SELECT
*
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds='20230912'
-- and store_code in ('104333','115096','114891')
-- and version='20230911103613'
-- and store_code= '117746' --'112332'
-- and material_code='4001896'
and shopname in ('西安三十三店')
and material_name='小郎酒45度（100ML*24瓶/件）'
LIMIT 10
;

SELECT *
FROM 
alg_prd.src_algo_material_recommend_inventory_level_store_list_df
WHERE 
ds='20230912'
-- and store_codes='117746'
LIMIT 1000
;

SELECT *
FROM 
alg_prd.dws_stock_opengoods_ontheway_hh_df
WHERE 
ds='20230907'
and store_code='114891'
and material_code='4026688'
AND onthewaydate >= DATEADD(TO_DATE(${today},'yyyymmdd'),-2,'dd')
LIMIT 10
;

SELECT 
sap_code          -- sap门店编码
,short_name       -- 门店简称
,customer_code    -- 客户编码
,sap_product_code AS material_code    -- 物料编码
,delivery_date as onTheWayDate 
,real_ship_num       -- 交货日期
FROM (
SELECT 
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.delivery_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        AND order_status = 'process'   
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
        AND hh=${hour}
        AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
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
    ) 
    WHERE short_name='1182-海底捞北京八十二店'
    -- and sap_product_code='4026688'
    ;

SELECT 
    sap_code,
    b.order_code,
    short_name,
    sap_product_code,
    b.unit_no,
    item_status,
    real_ship_num,
    order_date,
    TO_CHAR(d.receive_time,'yyyymmdd') as receive_time
FROM 
( SELECT  
    order_code      -- 订单编码
    ,customer_code  -- 顾客编码
    ,delivery_date  -- 交货日期
FROM udi.ods_supc_gyl_t_hi_order_hh_df 
WHERE ds='20230907'
AND hh='17'
-- AND order_status = 'process'   
) a 
INNER JOIN (
    SELECT  
        order_code          -- 订单编码
        ,sap_product_code   -- 物料编码
        ,item_status        -- 物料状态
        ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
        ,unit_no            -- 物料开货单位编码
    FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
    WHERE  ds='20230907'
    AND hh='17'
    ) b 
ON a.order_code = b.order_code
INNER JOIN (
    SELECT  
        code            -- 顾客编码
        ,sap_code       -- sap门店编码
        ,short_name     -- 门店简称
        ,level          -- 门店级别
    FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
    WHERE  ds='20230907'
    AND hh='17'
    ) c 
ON a.customer_code = c.code
WHERE 
-- ds = '20230907'
short_name="1182-海底捞北京八十二店"
and sap_product_code = '4026688'

;
SELECT *
FROM 
alg_prd.src_algo_material_recommend_inventory_level_store_list_df
WHERE 
ds='20230905'
;


SELECT *
FROM 
alg_prd.ads_algo_material_recommend_check_df
WHERE 
ds='20230907'
and store_name='北京八十二店'
-- and material_code='4026688'
-- LIMIT 10
;

SELECT *
FROM 
alg_prd_dev.ads_algo_material_recommend_check_token_di
WHERE 
ds='20230905'
LIMIT 10
;

SELECT *
FROM 
alg_prd_dev.ods_feishu_material_recommend_check_di
WHERE 
hs='2023090518'
and type='full_category'
LIMIT 10;


SELECT *
FROM 
alg_prd_dev.dwd_feishu_material_recommend_check_df
WHERE 
ds='20230905' and 
type='full_category' and 
version='20230905151824'
;


SELECT 
    shopid,shopname,material_code,material_name,store_code,business_type
    ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,sourcecode AS source_code
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory') AS safe_inventory
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.divides') AS divides
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.safe_day') AS safe_day
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_short_sku') AS is_short_sku
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.expiration_date') AS expiration_date
    ,GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') AS trans_inventory_all
    ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today}', ".unsigned_inventory")),0) AS trans_inventory_today
    ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+1}', ".unsigned_inventory")),0) AS trans_inventory_tomorrow
    ,GET_JSON_OBJECT(calc_log,'$.fc_inv.real_calc_sell') AS real_calc_sell
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list') AS forecast
    ,GET_JSON_OBJECT(calc_log,'$.real_inventory') AS real_inventory
    ,GET_JSON_OBJECT(calc_log,'$.receive') AS receive
    ,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.non_daily_leading_time'),0) + NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt'),0) AS date_of_stocking
    ,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.non_daily_leading_time'),0) AS non_daily_leading_time
    ,NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt'),0) AS recent_order_forbid_date_cnt
    ,NVL(GET_JSON_OBJECT(calc_log,'$.deduct.inventory_level'),0) AS inventory_level
    ,NVL(GET_JSON_OBJECT(calc_log,'$.store_delivery_type'),"") AS store_delivery_type
    ,NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") AS order_type

FROM 
    alg_prd.ads_material_recommend_num_di 
WHERE
    ds = 'result'
    ;



create table  alg_prd_dev.ods_feishu_material_recommend_check_di_v1
LIKE alg_prd.ods_feishu_material_recommend_check_di
;

SELECT 
COUNT (*)
FROM 
alg_prd.ads_algo_material_category_turnover_di
WHERE 
ds='20230913'
and parent_category_name in ("酒水","冷冻","果蔬","保鲜","常温","成品菜","火锅底料")
;