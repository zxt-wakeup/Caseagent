--odps sql 
--********************************************************************--
--创建时间:2023-11-13 15:50:54
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


select a.store_code,a.material_code,a.material_name,a.recommendnum,b.recommendnum,a.calc_log,b.calc_log
,nvl(GET_JSON_OBJECT(a.calc_log,'$.order_type'), 0) AS order_type
from
(select *
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds="20231129"
and version="20231129142921"
) a
join 
(select * 
FROM 
alg_prd.ads_material_recommend_num_di
WHERE 
ds="20231129"
and version="20231129132923"
) b
on a.store_code==b.store_code and a.material_code==b.material_code
WHERE 
a.recommendnum!=b.recommendnum
-- and nvl(GET_JSON_OBJECT(a.calc_log,'$.order_type'), 0)='水位线法'
-- a.material_code in ("4000451","4001896","4029209","4036093","4733325","4021653","4733327","4030197","4022576","4000351","4001081","4702932","4000710","4001018","4039133")
-- and a.shopname in ('沧州一店')
-- and a.store_code='104951'
limit 1000
;

;
SELECT *
FROM 
alg_prd.dwd_forecast_dish_psd_di
WHERE 
ds='20231124'
and biz_date='20231125'
LIMIT 10;

;
SELECT DISTINCT a.material_code,b.material_name,parent_category_name,parent_category_id
FROM 
udi.src_chain_scm_material_category_rel_df a
JOIN 
alg_prd.dwd_forecast_dish_psd_di b
on a.material_code=b.material_code
WHERE 
a.ds='20231125'
and b.ds='20231124'
and biz_date='20231125'
;




SELECT *
FROM 
alg_prd.ads_material_recommend_num_di  
WHERE 
ds='20231201'
-- and shopname='天津三店'
and material_code in ('1000198')
-- and version='20231122181657'
LIMIT 1000
;



SELECT * 
FROM 
alg_prd_dev.ads_material_recommend_num_di  
WHERE 
ds='20231129'
and shopname='天津二十五店'
-- and material_code='4027758'
-- and version='20231122183023'
LIMIT 1000
;

SELECT DISTINCT parent_category_name
FROM 
alg_prd.ads_algo_material_recommend_check_df
WHERE 
ds='2023112213'
;



SELECT *
FROM 
alg_prd.ads_algo_material_recommend_check_df
WHERE 
ds='2023112713'
and material_code='4028411'
and store_name='北京二十六店'
; 


	
SELECT *
FROM 
alg_prd.ads_algo_material_avg_dailysales_df
WHERE 
ds='20231124'
and shop_name='秦皇岛二店'
and material_code='4032489'
;

SELECT 
    shop_id
    ,a.material_code
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    AS busi_date
    ,IF (DATEDIFF(TO_DATE('20231124','yyyymmdd'),IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,change_time,dateadd(change_time,-1,'dd')))>=8,2,1) AS type
    ,ABS(ROUND(SUM(NVL((change_amount* b.unit_molecule) / b.unit_denominator,0)),2)) AS sale_quantity
    ,b.material_base_unit_name,b.material_base_unit_code
FROM udi.ods_chain_scm_material_change_record_df a 
LEFT JOIN 
    (SELECT 
        material_unit_code,material_code,unit_denominator,unit_molecule,material_base_unit_code,unit_name AS material_base_unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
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
        ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) b
ON a.material_unit_code = b.material_unit_code
AND a.material_code = b.material_code
WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
AND change_type = 'REDUCE_SALE' 
AND change_time 
BETWEEN CONCAT(TO_CHAR(TO_DATE('20231110','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
AND CONCAT(TO_CHAR(TO_DATE('20231124','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
GROUP BY 
    shop_id
    ,a.material_code
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    ,IF (DATEDIFF(TO_DATE('20231124','yyyymmdd'),IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,change_time,dateadd(change_time,-1,'dd')))>=8,2,1)  
    ,b.material_base_unit_name,b.material_base_unit_code
HAVING shop_id='FF8A76CFFC000000C00000000014B020' and a.material_code='4032489'
;

SELECT tmp.*, tmp.reduce_last1,
    if (is_thaw_time==1, if (tmp.reduce_last1>tmp.sell_num_avg_today, tmp.reduce_last1, tmp.sell_num_avg_today)+
    if (tmp.reduce_last1>tmp.sell_num_avg_tomorrow, tmp.reduce_last1, tmp.sell_num_avg_tomorrow)+
    if (tmp.reduce_last1>tmp.sell_num_avg_sellday, tmp.reduce_last1, tmp.sell_num_avg_sellday), 
    if (tmp.reduce_last1>tmp.sell_num_avg_today, tmp.reduce_last1, tmp.sell_num_avg_today)+
    if (tmp.reduce_last1>tmp.sell_num_avg_tomorrow, tmp.reduce_last1, tmp.sell_num_avg_tomorrow)) as sell_num2
FROM 
    alg_prd_dev.ads_algo_material_recommend_check_df tmp
WHERE 
    tmp.ds = '2023111516'
    AND tmp.parent_category_name = "冷冻"
;


SELECT a.*,b.day_of_week, if(b.day_of_week==1,a.add_last1,sell_num_low) as add_last1
FROM 
alg_prd_dev.ads_algo_material_recommend_check_df a
JOIN 
cmdm.dim_date_ya b
on SUBSTR(a.ds,1,8)=b.to_char(date_time,'yyyymmdd')
WHERE 
ds='2023111516'
;



SELECT 
*
 FROM 
(
    SELECT tmp.*,
        if (hour(current_timestamp()) < 19, 0.3, 0.8) as sell_rate,
        if (is_thaw_time==1, if (tmp.reduce_last2>tmp.sell_num_avg_today, tmp.reduce_last1, tmp.sell_num_avg_today)+
        if (tmp.reduce_last2>tmp.sell_num_avg_tomorrow, tmp.reduce_last1, tmp.sell_num_avg_tomorrow)+
        if (tmp.reduce_last2>tmp.sell_num_avg_sellday, tmp.reduce_last1, tmp.sell_num_avg_sellday), 
        if (tmp.reduce_last2>tmp.sell_num_avg_today, tmp.reduce_last1, tmp.sell_num_avg_today)+
        if (tmp.reduce_last2>tmp.sell_num_avg_tomorrow, tmp.reduce_last1, tmp.sell_num_avg_tomorrow)) as sell_num2,
        CASE 
            WHEN tmp.material_base_unit_name in ('包','袋') THEN 10 * tmp.spec_proportion
            WHEN  tmp.material_base_unit_name in ("千克") THEN 20 * tmp.spec_proportion
            ELSE 4 * tmp.spec_proportion
        END as delta1,
        CASE 
            WHEN tmp.material_base_unit_name in ('包','袋') THEN 5 * tmp.spec_proportion
            WHEN  tmp.material_base_unit_name in ("千克") THEN 10 * tmp.spec_proportion
            ELSE 2 * tmp.spec_proportion
        END as detla2
    FROM 
        (
            SELECT s.*
            ,if(b.day_of_week==1,s.reduce_last1,s.sell_num_low) as reduce_last2
            FROM 
            alg_prd_dev.ads_algo_material_recommend_check_df s
            JOIN 
            cmdm.dim_date_ya b
            on SUBSTR(s.ds,1,8)=b.to_char(date_time,'yyyymmdd')
            WHERE 
            s.ds = '2023111716'
            AND s.parent_category_name = "冷冻"
        ) tmp
    
    ) a
    ORDER BY 
store_name,material_replace_code,NVL(recommendnum,'-') DESC
;



SELECT *
FROM 
alg_prd_dev.ads_material_recommend_num_di 
WHERE 
ds='20231127'
-- and shopname in ("北京二十六店")
-- and material_code in ("4029209")
-- and 
-- NVL(GET_JSON_OBJECT(calc_log,'$.hood.hood_sign'),"false") ='true'
order by currentdate desc
LIMIT 1000
;

SELECT *
FROM 
alg_prd.src_algo_material_inspec_hood_df
WHERE 
ds='20231121'
and pos_store_id = '40EE68644A60DE50000163E06628F00F'
and material_code = '4029209'
;

SELECT 
*
FROM 
alg_prd.ads_algo_material_recommend_check_df
WHERE 
ds BETWEEN '2023111813' and '2023112013'
and store_name='北京二十六店'
and material_code='4030188'
-- and is_chao_ma=1
;


SELECT 
    shop_id,material_code,material_base_unit_code,TO_CHAR(change_time,'yyyymmdd')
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
BETWEEN CONCAT(TO_CHAR(TO_DATE('20231117','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
AND CONCAT(TO_CHAR(TO_DATE('20231120','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
GROUP BY 
    shop_id,material_code,material_base_unit_code,TO_CHAR(change_time,'yyyymmdd')
    ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
HAVING shop_id='C1335267BC000000A60000000016E000' and material_code in ('4018223', '4022105', '4006307', '4027104', '1012550', '4004104', '4030188', '4028968', '4018820', '4700060', '1000008', '4032398')

    ;

SELECT 
*
FROM 
alg_prd.dwd_dish_bom_deal_df
WHERE 
ds='20231120'
-- and material_code='4030188'
and dish_code in ('11010030','03010184')
and store_name='北京二十六店'
;


SELECT 
*
-- store_code,material_code
-- ,to_json(map_agg(orderdate,recommendnum)) as recomend
FROM 
alg_prd.ads_material_recommend_num_di 
WHERE 
ds BETWEEN '20231112' and '20231115'
-- and SUBSTR(currentdate,12,19) > '13:00:00'
-- and SUBSTR(currentdate,12,19) < '14:00:00'
and shopname='沧州一店'
-- and material_code='1013097'
-- GROUP by store_code, material_code
LIMIT 1000
;

SELECT *
FROM 
alg_prd_dev.ads_material_recommend_num_di 
WHERE 
ds = '20231123'
and shopname='沧州一店'
and material_code in ("4000451","4001896","4029209","4036093","4733325","4021653","4733327","4030197","4022576","4000351","4001081","4702932","4000710","4001018","4039133")
order by currentdate DESC 
LIMIT 100
;

select 
pr.id,
pr.name, -- 约束名称
pr.type,   --约束类型code
pr.unit,  --约束单位code
pr.supplier, --供应商
pr.area, --区域列表
pr.shop, --门店列表
pr.category, --物料分类列表
pr.temperature_range, --温区列表
pr.material, --物料列表
pr.exclude_material, --物料黑名单
pr.params, --约束参数
pr.condition_text, --约束条件
pr.condition_value,  --约束值
pr.priority,  --优先级
pr.shop_split
,pr.material_split,pr.create_time,pr.effect_time,pr.expiration_time,pr.dr
from udi.src_chain_scm_prediction_rule_df pr
WHERE 
ds = MAX_PT ('udi.src_chain_scm_prediction_rule_df')
and dr='N'
;




SELECT 
store_code, material_code
,to_json(map_agg(ds, CAST(nvl(real_order,0.0) AS STRING))) as recommend_list
,to_json(map_agg(ds, CAST(nvl(reduce_sale_out,0.0) AS STRING))) as sale_out_list
FROM 
alg_prd.ads_seal_stock_all_index_di
WHERE 
 ds BETWEEN '20231124' and '20231130'
--  and material_code='1000649'
--  and store_name='天津三十三店'
 and store_name='天津三店'
and material_code='1000198'
GROUP BY store_code, material_code
LIMIT 10
;

SELECT *
FROM 
alg_prd.src_algo_material_recommend_threshold_confirm_df
WHERE 
ds='20231117'
;


SELECT * FROm alg_prd.src_algo_material_inventory_df
WHERE ds = '20231119'
AND hs in (11,12,13)
AND store_code = '115116'
AND material_code = '3005350'
;

SELECT 
store_code, material_code, real_order, order_date_real_order, ds
-- *
FROM 
alg_prd.ads_seal_stock_all_index_di
WHERE 
ds BETWEEN  '20231118' and '20231120'
and store_name in ("唐山二店")
and material_code='4006307'
;


SELECT 
        a.customer_code,b.sap_product_code,order_data  
        ,cast(sum(nvl(b.real_ship_num*c.unit_molecule/c.unit_denominator,0))AS DOUBLE) as real_order         
    FROM 
        (SELECT  
            order_code,customer_code,TO_CHAR(create_time,'yyyymmdd') AS order_data
        FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '${bizdate}' AND hh = '23'
        AND order_status IN ('finish','process')
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${bizdate}' AND hh = '23'
        AND item_status IN ('ready','delivery','init')
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN 
        (SELECT * FROM edw_prd.dws_itm_scm_material_unit_conversion_df WHERE ds = '${bizdate}') c 
    ON b.sap_product_code = c.material_code AND b.unit_no = c.material_unit_code
    GROUP BY 
        a.customer_code,b.sap_product_code,order_data
    HAVING customer_code='0N50001063' and sap_product_code='4006307' and order_data in ('20231118','20231119')
;``

SELECT 
*
FROM 
alg_prd_dev.ads_material_recommend_num_di  
WHERE ds='20231120'
--  and material_code='1000649'
--  and store_code='104600'
 and shopname in ("天津三十三店")
 and material_code = '4000629'
ORDER by currentdate DESC 
LIMIT 10
;


SELECT 
if(store_codes is not null,store_codes,store_name) as shop_name,
if(material_codes is not null,material_codes,material_code) as material_code,
inventory_level, 
inventory_level_unit,
inventory_level_unit_code, 
order_num,
if(a.order_num_unit is not null, a.order_num_unit, b.order_num_unit) as order_num_unit,
if(order_type is not null, order_type, "inventory_level") as order_type,
if(a.order_num_unit_code is not null, a.order_num_unit_code, b.order_num_unit_code) as order_num_unit_code,
if(rule_sign is not null, rule_sign, 1) as rule_inventory_level_sign
FROM 
(
    SELECT *, 0 as rule_sign 
    FROM 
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