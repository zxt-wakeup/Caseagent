--odps sql 
--********************************************************************--
--创建时间:2023-07-26 18:17:45
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- 更新核查数据源表结构
ALTER TABLE alg_prd.ads_algo_material_recommend_check_df
-- ADD COLUMNS (date_of_stocking STRING  COMMENT '合计开货天数');
-- ADD COLUMNS (non_daily_leading_time STRING  COMMENT '非日配到货天数');
-- ADD COLUMNS (recent_order_forbid_date_cnt STRING  COMMENT '备货天数');
-- ADD COLUMNS (inventory_level STRING  COMMENT '库存水位线');
-- ADD COLUMNS (store_delivery_type STRING  COMMENT '门店类型');
-- ADD COLUMNS (order_type STRING  COMMENT '订货方式');
ADD COLUMNS (
non_daily_leading_time STRING  COMMENT '非日配到货天数',
recent_order_forbid_date_cnt STRING  COMMENT '备货天数',
inventory_level STRING  COMMENT '库存水位线',
store_delivery_type STRING  COMMENT '门店类型',
order_type STRING  COMMENT '订货方式'
)
;


desc alg_prd.ads_algo_material_recommend_check_df;

-- 更新ods
ALTER TABLE alg_prd.ods_feishu_material_recommend_check_di
-- ADD COLUMNS (is_short_sku DOUBLE COMMENT '是否短保品');
ADD COLUMNS (expiration_date DOUBLE COMMENT '保质期');

desc alg_prd.ods_feishu_material_recommend_check_di; 

-- 更新dwd
ALTER TABLE alg_prd.dwd_feishu_material_recommend_check_df
-- ADD COLUMNS (is_short_sku DOUBLE COMMENT '是否短保品');
ADD COLUMNS (expiration_date DOUBLE COMMENT '保质期');

desc alg_prd.dwd_feishu_material_recommend_check_df;




-- 更新核查数据源表结构
ALTER TABLE alg_prd_dev.ads_algo_material_recommend_check_df
ADD COLUMNS (hood_sign STRING  COMMENT '是否兜底策略');
-- ADD COLUMNS (expiration_date DOUBLE COMMENT '保质期');


ALTER TABLE alg_prd_dev.ads_algo_material_recommend_check_df DROP COLUMN is_short_sku;
ALTER TABLE alg_prd_dev.ads_algo_material_recommend_check_df DROP COLUMN expiration_date;

desc alg_prd_dev.ads_algo_material_recommend_check_df;

-- 更新ods
ALTER TABLE alg_prd_dev.ads_algo_material_recommend_check_df
-- ADD COLUMNS (date_of_stocking STRING  COMMENT '合计开货天数');
-- ADD COLUMNS (non_daily_leading_time STRING  COMMENT '非日配到货天数');
-- ADD COLUMNS (recent_order_forbid_date_cnt STRING  COMMENT '备货天数');
-- ADD COLUMNS (inventory_level STRING  COMMENT '库存水位线');
-- ADD COLUMNS (store_delivery_type STRING  COMMENT '门店类型');
-- ADD COLUMNS (order_type STRING  COMMENT '订货方式');
-- ADD COLUMNS (max_inventory_date STRING  COMMENT '盘点日期');
ADD COLUMNS (parent_category_name STRING  COMMENT '一级分类');

desc alg_prd_dev.ods_feishu_material_recommend_check_di; 

-- 更新dwd
ALTER TABLE alg_prd.ads_algo_material_recommend_check_df
ADD COLUMNS (
forecast_today STRING  COMMENT '今日预测',
forecast_tomorrow STRING  COMMENT '明日预测',
beginning_inventory STRING  COMMENT '期初库存'
)
;

desc alg_prd_dev.dwd_feishu_material_recommend_check_df;


select * FROM 
alg_prd.ads_algo_material_recommend_check_df
WHERE 
ds='20230802';

select *
FROM 
alg_prd_dev.src_feishu_material_recommend_check_di
WHERE 
ds='2023073114';

select * FROM 
alg_prd_dev.ods_feishu_material_recommend_check_di
WHERE 
hs='2023072718';

    

SELECT sheet_token
FROM (SELECT sheet_token
            ,row_number() OVER (PARTITION BY ds ORDER BY etl_time DESC) AS rn
        FROM alg_prd_dev.ads_algo_material_recommend_check_token_di
        WHERE ds = '20230731'
        AND type = '酒水'    
    )
WHERE rn = 1;


select * 
FROM 
alg_prd.ads_algo_material_recommend_check_df
WHERE 
ds='20230816'
limit 10;

SELECT CASE WHEN WEEKDAY(CAST('2023-08-17' AS DATETIME)) >= 0 AND WEEKDAY(CAST('2023-08-17' AS DATETIME)) <= 4 THEN '工作日'
    ELSE '休息日'
END AS workday_type;

SELECT WEEKDAY(CAST('20230817' AS DATETIME)) as WEEK_DAY;
select WEEKDAY(TO_DATE('20230817','yyyymmdd')) ;
select WEEKDAY(TO_DATE('20230819','yyyymmdd')) ;

select * from alg_prd.ads_algo_material_avg_dailysales_df WHERE ds='20230816' LIMIT 10;


select 
ds,
if (WEEKDAY(TO_DATE(ds,'yyyymmdd'))<4,sell_num_low,sell_num_hight) as order_date_sell_num,
if (WEEKDAY(CAST(DATE_ADD(TO_DATE(ds,'yyyymmdd'),-1) as DATETIME ))<4,sell_num_low,sell_num_hight) as yesterday_sell_num,
if (WEEKDAY(CAST(DATE_ADD(TO_DATE(ds,'yyyymmdd'),2) as DATETIME ))<4,sell_num_low,sell_num_hight) as sell_date_sell_num
from
alg_prd.ads_algo_material_recommend_check_df
where
ds='20230817';



SELECT *
FROM 
alg_prd.dwd_feishu_material_recommend_check_df
WHERE 
ds='20230914'
AND type = 'primers'
-- AND response_status = '200'
LIMIT 1000
;
 

SELECT *
 FROM 
 alg_prd.ods_feishu_material_recommend_check_di
 WHERE 
hs='2023091418'
and type='primers'
and check_status!='已核查'
LIMIT 1000;