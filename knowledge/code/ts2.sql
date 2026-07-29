SELECT
    store_code, 
    data_id,
    NVL(business_type,'-'),
    NVL(IF(source_code='','-',source_code),'-'),
    NVL(status,'-'),
    NVL(version,'-'),
    '未核查',
    NVL(recommendnum_1,'-'),
    IF(recommendunit = '','-',recommendunit),
    NVL(deliver_date,''),
    '运营核查' AS primary_cause,
    '' AS secondary_cause,
    '' AS is_sell_out,
    '' AS notes,
    replace_material_status,
    store_name,
    NVL(shop_id,'-'),
    parent_category_name,
    a.material_code,
    material_name,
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
    NVL(round(open_num_low,2),'0'),
    NVL(round(open_num_high,2),'0'),
    NVL(trans_inventory_today,'0'),
    next_order_date,
    rule_value,
        is_order_day,
    sales_days,
    IF (is_thaw_time='1','是','否'),
    area,
    order_inspection,
    if_manual_buffer,
    spec_proportion,
    data_status,
    foc_rate,hood_order_type,order_real_json,final_date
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
            ,if(b.day_of_week==1,s.sell_num_low,s.reduce_last1) as reduce_last2
            FROM 
            alg_prd.ads_algo_material_recommend_check_df s
            JOIN 
            cmdm.dim_date_ya b
            on SUBSTR(s.ds,1,8)=b.to_char(date_time,'yyyymmdd')
            WHERE 
            s.ds = '${today}'
            AND s.parent_category_name = "冷冻"
            AND s.shop_id IN (SELECT  shop_id
        FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
        WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
        AND     config_id = 10062
        AND     dr = 'N')
            AND s.is_distribute = '是'
        ) tmp
) a;
-- ORDER BY store_name,material_replace_code,NVL(recommendnum,'-') DESC


-- 
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df  a



WHERE ds = '2024102013'
and status=2 and material_replace_code is not null
and not EXISTS (select 1 FROM alg_prd.ads_algo_material_recommend_check_df  b
WHERE b.ds = '2024102013' and b.STATUS!=2 and a.material_replace_code = b.material_replace_code
and a.store_code = b.store_code)
ORDER BY store_code,material_replace_code;

--
SELECT DISTINCT replace_material_status FROM alg_prd.ads_algo_material_recommend_check_df  a
WHERE ds = '2024102013'
and  material_replace_code is not null
and not EXISTS (select 1 FROM alg_prd.ads_algo_material_recommend_check_df  b
WHERE b.ds = '2024102013' and (b.STATUS=0 or b.STATUS =3) and a.material_replace_code = b.material_replace_code
and a.store_code = b.store_code);
-- 
SELECT replace_material_status,COUNT(1) FROM alg_prd.ads_algo_material_recommend_check_df  a
WHERE ds = '2024101913'
and status=2 and material_replace_code is not null
and not EXISTS (select 1 FROM alg_prd.ads_algo_material_recommend_check_df  b
WHERE b.ds = '2024101913' and b.STATUS!=2 and a.material_replace_code = b.material_replace_code)
GROUP BY replace_material_status;

--
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df  a
WHERE ds = '2024102013'
and status=2 and material_replace_code is not null
and not EXISTS (select 1 FROM alg_prd.ads_algo_material_recommend_check_df  b
WHERE b.ds = '2024102013' and b.STATUS!=2 and a.material_replace_code = b.material_replace_code)
ORDER BY store_code,material_replace_code;

--
-- SELECT * FROM alg_prd.ads_algo_material_recommend_check_df  a
-- WHERE ds = '2024102013'
-- and status=2 and material_replace_code is not null
-- and material_replace_code in 
-- ( select material_replace_code from (select material_replace_code,sum(if(status!=2,1,0)) as c1 
-- FROM alg_prd.ads_algo_material_recommend_check_df 
-- WHERE ds = '2024102013' GROUP BY ) where c1=0);

select DISTINCT version from alg_prd.ads_algo_material_recommend_check_df where ds = '2024102013';


SELECT
final_date,LENGTH(final_date)
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2024102413';


 --- 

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
 FROM alg_prd.src_feishu_extract_material_recommend_check_df
 WHERE hs = '2024102317' 
 AND type = 'experiment01'; 


 --- 
 DROP table if EXISTS alg_prd.src_inspected_seals_pull_back;
 CREATE TABLE IF NOT EXISTS alg_prd.src_inspected_seals_pull_back(
    business_type STRING,
    check_id STRING,
    check_status STRING,
    create_time STRING,
    data_id STRING,
    deliver_date STRING,
    recommendnum1 STRING,
    recommendunit STRING,
    remark STRING,
    source_code STRING,
    status STRING,
    update_time STRING,
    version STRING
) 
PARTITIONED BY (hs STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='海豹数据回抽');


 DROP table if EXISTS alg_prd_dev.src_inspected_seals_pull_back;
 CREATE TABLE IF NOT EXISTS alg_prd_dev.src_inspected_seals_pull_back(
    business_type STRING,
    check_id STRING,
    check_status STRING,
    create_time STRING,
    data_id STRING,
    deliver_date STRING,
    recommendnum1 STRING,
    recommendunit STRING,
    remark STRING,
    source_code STRING,
    status STRING,
    update_time STRING,
    version STRING
) 
PARTITIONED BY (hs STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='海豹数据回抽');


WITH today_check AS 
    (SELECT 
        b.parent_category_name,b.store_name,b.is_order_day,a.check_status,a.recommend,b.spec_proportion,b.recommendnum_1,b.category_name
        ,b.sell_num_low,b.sell_num_hight,a.status,a.data_id,b.material_code,a.deliver_date,a.bussiness_type,sell_num_avg_today
    FROM    
        (SELECT * FROM alg_prd.src_feishu_material_check_cutorder_di_monitor WHERE hs = '{todayhh}' AND type IN ('normal') ) a 
    LEFT JOIN 
        (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = '{today}') b   
    ON  a.data_id = b.data_id
    )
SELECT            COUNT(DISTINCT IF((a.is_order_day = '是' AND a.check_status = '未核查') 
                        or (a.is_order_day = '否' AND a.check_status = '已核查')
                    ,a.store_name,NULL)) 
        AS check_abnormal_store_nums from today_check;


-- alter table alg_prd_dev.dwd_seal_stock_extract_check_df_transfer drop if exists partition(hs=2024102417,type='experiment01');
alter table alg_prd_dev.dwd_scm_sales_order_task_forecast_hf_transfer drop if exists partition(ds=2024102417);

SELECT

  version

 FROM alg_prd_dev.dwd_scm_sales_order_task_forecast_hf_transfer
 WHERE ds = '2024102417';


 SELECT
  key,
  value,
  type
 FROM alg_prd_dev.alg_backflow_flag_transfer
 WHERE type = 'scm_sales_order_task_forecast';



 select * from alg_prd.ads_algo_feis_token_hi_early1h;


--- 
INSERT OVERWRITE table alg_prd.ads_algo_feis_token_hi_early1h PARTITION(hi)
SELECT
  folder_name,
  folder_token,
  sheet_name,
  sheet_token,
  etl_time,
  type,
  hi
 FROM alg_prd_dev.ads_algo_feis_token_hi_early1h
 WHERE hi >0;

 ---
 INSERT OVERWRITE table alg_prd.ads_algo_feis_token_hi_early1h PARTITION(hi)
SELECT
  folder_name,
  folder_token,
  sheet_name,
  sheet_token,
  etl_time,
  type,
  hi
 FROM alg_prd_dev.ads_algo_feis_token_hi_early1h
 WHERE hi >0;


 --- 
INSERT  INTO  alg_prd.src_feishu_material_check_cutorder_di_monitor PARTITION (hs,type)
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
  '2024102816',
  type
 FROM alg_prd_dev.src_feishu_material_check_cutorder_di_monitor
 WHERE hs = '2024102816' 
 AND type = 'vegetable';


 SELECT
  shop_name,
  category_name,
  ds
 FROM alg_prd.src_algo_material_recommend_cutoff_df
 WHERE ds = '20241024';

 SELECT
  shop_name,
  category_name,
  ds
 FROM alg_prd.src_algo_material_recommend_cutoff_df a
 WHERE ds = '20241025' and not EXISTS (SELECT 1 from alg_prd.src_algo_material_recommend_cutoff_df b
 WHERE b.ds = '20241024' and a.shop_name=b.shop_name and a.category_name = b.category_name);





CREATE TABLE IF NOT EXISTS alg_prd.de_seal_pushed_version_record(
  `version` STRING COMMENT '版本号',
  push_time STRING COMMENT '数据推送时间'
)
PARTITIONED BY (hs STRING, `type` STRING)
TBLPROPERTIES ('comment'='版本号记录');

CREATE TABLE IF NOT EXISTS alg_prd_dev.de_seal_pushed_version_record(
  `version` STRING COMMENT '版本号',
  push_time STRING COMMENT '数据推送时间'
)
PARTITIONED BY (hs STRING, `type` STRING)
TBLPROPERTIES ('comment'='版本号记录');

SELECT
  version,
  push_time,
  hs,
  type
 FROM alg_prd.de_seal_pushed_version_record
 WHERE hs = '20241023' 
 AND type = 'normal';