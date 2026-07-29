--odps sql 
--********************************************************************--
--创建时间:2024-07-10 07:59:51
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-----原始实验对照 前后7天完单情况
SELECT ds
      ,COUNT(1) AS "会员数量"
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(account_money_date) AS "当天消费金额"
      ,SUM(reduce_money_date) AS "当天优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds <= 20240620
      AND b.ds >= 20240610
GROUP BY 是否发券,ds
;


--- 实验组
--1. 最终触发实验组（10万）
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        --,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额 
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额

    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)


SELECT  COUNT(DISTINCT 会员编码) AS "会员数量" 
      ,SUM(bill_count_date) AS "当天完单量"
      ,SUM(c.bill_origin_money_date) AS "当天应收消费金额"
      ,SUM(c.account_money_date) AS "当天实收消费金额"
      ,SUM(c.reduce_money_date) AS "当天优惠金额"
      ,SUM(c.coupon_money_date) + SUM(c.reduce_money_date) AS "总优惠金额"
FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds 
WHERE EXISTS(SELECT 1 
            FROM volce_cdp.ads_cdp_mbr_message_push_record_df AS c
            WHERE ds = 20240620
            --AND activity_name LIKE '%算法%'
            --AND activity_name NOT LIKE '%测试%'
            AND status = '1'
            AND a.会员编码 = c.member_id
            AND activity_id IN ('11554','11556','11558','11560','11562','11564','11566','11569','11571','11573','11575')
            --GROUP BY activity_name
            )
  AND NOT EXISTS (SELECT 1
                  FROM uat.mbr_user_gl_0617_new AS c
                  WHERE a.会员编码 = c.mbr_id
                  )
GROUP BY 是否发券
;

SELECT mbr_id,COUNT(1) as 完单量,SUM(account_money) as 总共实收金额,SUM(reduce_money)+sum(coupon_money) as 总共优惠金额 ,sum(account_money) /(SUM(reduce_money)+sum(coupon_money)) as roi from edw_prd.dws_mbr_pos_bill_di where ds>=20240617 GROUP BY mbr_id
;



--- 圈选人群 去除大学生、内部员工。
SELECT * from alg_prd.dwd_mbr_marketing_df where ds = 20240625 and mbr_level_name='黑海' and  is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0;


-- 再625号的时候，有满减券，并且该满减券有效期大于625号。
SELECT DISTINCT mbr_id as mbr_id
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT("edw_prd.dwd_mbr_new_coupon_record_df")
  AND template_type = '满减券'
  --AND is_hx = 'Y'
  AND REPLACE(SUBSTR(effective_end_time,1,10),'-','') >= 20240613 -- 有效期大于
  AND REPLACE(SUBSTR(send_time,1,10),'-','') <= 20240612 -- 有效期大于

  --AND mbr_id = 'n-7786489'
；


-- 近七天触达过 近七天 send过并且 status为1
select member_id from volce_cdp.ads_cdp_mbr_message_push_record_df 
where ds = 20240625 and REPLACE(send_time,'-','') >= '20240618' and status=1
;

-- 最后一次消费时间在64天内 -- 2524w用户
SELECT  distinct mbr_id from edw_prd.dws_mbr_pos_bill_di 
where ds<=20240613 and ds>= replace(cast(date_sub(to_date('2024-06-13'),64) as STRING),'-','')
;

-- 字串
SELECT concat(
    substring('20240625', 1, 4),
    '-',
    substring('20240625', 5, 2),
    '-',
    substring('20240625', 7, 2)
) AS formatted_date;

-- 
WITH temp1 AS (
  SELECT open_time
  FROM edw_prd.dws_mbr_pos_bill_di
  WHERE ds = '20240630'
)
select   to_date("20240631") AS original_date  from temp1;
--- 
select to_date('2016-08-16') ;
SELECT date_sub(to_date('2016-08-16'), 64) ;
;
SELECT
  CASE
    WHEN date_sub(to_date('2016-08-16'), 64) < to_date('2016-08-01') THEN 1
    ELSE 0
  END AS result, date_sub(to_date('2016-08-16'), 64) ,to_date('2016-08-01');
;

SELECT benefit_name,count(1) as 数据量
FROM edw_prd.dwd_mbr_new_coupon_record_df
where ds = 20240614 and activity_status='进行中' GROUP BY benefit_name;
-- 


--2. 所有对照组人群(7万)
WITH 
u_va_date AS (
    SELECT ds,mbr_id
        --,COUNT(1) AS bill_count_date  --当天完单量
        ,SUM(account_money) AS account_money_date --当天实收消费金额
        ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
        ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额
        ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额

    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20240617
    AND account_money > 0
    GROUP BY ds,mbr_id
)
SELECT COUNT(DISTINCT 会员编码) AS "会员数量"

FROM uat.mbr_user_new_0617 AS a 
LEFT JOIN alg_prd.dwd_mbr_marketing_df AS b
       ON a.会员编码 = b.mbr_id
      AND b.ds >= 20240617
LEFT JOIN u_va_date AS c
       ON a.会员编码 = c.mbr_id
      AND b.ds = c.ds 
      AND 是否发券 = '0'
where 是否发券='0'
;

SELECT  mbr_id,
  mbr_level_name,bill_pre_pro as 优惠订单占比, 	
reduce_money_book_pro as 优惠金额占比 
from alg_prd.dwd_mbr_marketing_df where ds = 20240701 and reduce_money_pro IS  NOT  NULL ;

SELECT *,RANK() OVER (ORDER BY 优惠敏感度 ASC ) as 优惠敏感度排名,RANK() OVER (ORDER BY 优惠敏感度 ASC ) / (select count(DISTINCT mbr_id) FROM alg_prd.dwd_mbr_marketing_df  WHERE ds = 20240701 AND reduce_money_pro IS NOT NULL)  as 优惠敏感度排名分位数 from (
SELECT 
  mbr_id,
  mbr_level_name,
  bill_pre_pro as 优惠订单占比,
  reduce_money_book_pro as 优惠金额占比,
  -- 计算 bill_pre_pro 的排名
  RANK() OVER (ORDER BY bill_pre_pro DESC) as bill_pre_pro_rank,
  -- 计算 reduce_money_book_pro 的排名
  RANK() OVER (ORDER BY reduce_money_book_pro DESC) as reduce_money_book_pro_rank,
  -- 两个排名的和
  RANK() OVER (ORDER BY bill_pre_pro DESC) + RANK() OVER (ORDER BY reduce_money_book_pro DESC) as 优惠敏感度
FROM 
  alg_prd.dwd_mbr_marketing_df 
WHERE 
  ds = 20240701 
  AND reduce_money_pro IS NOT NULL);


select count(DISTINCT mbr_id) FROM alg_prd.dwd_mbr_marketing_df  WHERE ds = 20240701 AND reduce_money_pro IS NOT NULL;

SELECT max(优惠敏感度排名),AVG(优惠敏感度排名)，PERCENTILE(优惠敏感度排名,0.3) from (
SELECT *,RANK() OVER (ORDER BY 优惠敏感度 ASC ) as 优惠敏感度排名 from (
SELECT 
  mbr_id,
  mbr_level_name,
  bill_pre_pro as 优惠订单占比,
  reduce_money_book_pro as 优惠金额占比,
  -- 计算 bill_pre_pro 的排名
  RANK() OVER (ORDER BY bill_pre_pro DESC) as bill_pre_pro_rank,
  -- 计算 reduce_money_book_pro 的排名
  RANK() OVER (ORDER BY reduce_money_book_pro DESC) as reduce_money_book_pro_rank,
  -- 两个排名的和
  RANK() OVER (ORDER BY bill_pre_pro DESC) + RANK() OVER (ORDER BY reduce_money_book_pro DESC) as 优惠敏感度
FROM 
  alg_prd.dwd_mbr_marketing_df 
WHERE 
  ds = 20240701 
));

SELECT COUNT(distinct mbr_id)  FROM 
  alg_prd.dwd_mbr_marketing_df 
WHERE 
  ds = 20240701 and bill_count>0;


  SELECT *,RANK() OVER (ORDER BY 优惠敏感度 ASC ) as 优惠敏感度排名 from (
SELECT 
  mbr_id,
  mbr_level_name,
  bill_pre_pro as 优惠订单占比,
  reduce_money_book_pro as 优惠金额占比,
  -- 计算 bill_pre_pro 的排名
  RANK() OVER (ORDER BY bill_pre_pro DESC) as bill_pre_pro_rank,
  -- 计算 reduce_money_book_pro 的排名
  RANK() OVER (ORDER BY reduce_money_book_pro DESC) as reduce_money_book_pro_rank,
  -- 两个排名的和
  RANK() OVER (ORDER BY bill_pre_pro DESC) + RANK() OVER (ORDER BY reduce_money_book_pro DESC) as 优惠敏感度
FROM 
  alg_prd.dwd_mbr_marketing_df 
WHERE 
  ds = 20240613 -- 修改为圈选时的情况d 
  AND bill_count>0);

-- 统计
    SELECT ds,mbr_id,
    COUNT(1) AS bill_count_date  --当天完单量
    ,SUM(account_money) AS account_money_date --当天实收消费金额
    ,SUM(reduce_money) AS reduce_money_date   --当天优惠金额
    ,SUM(bill_origin_money) AS bill_origin_money_date   --当天原始金额 
    ,SUM(coupon_money) AS coupon_money_date   --当天券优惠金额

FROM edw_prd.dws_mbr_pos_bill_di
WHERE ds >= 20240617 and ds<20240701
AND account_money > 0;


CREATE table business_target_package as 
SELECT aa.*,c.mbr_level_name from(
SELECT b.mbr_id,'实验组' as group_type FROM(SELECT  a.id,a.mbr_id FROM uds.ads_cdp_segmentations_detail_di a WHERE  a.id IN 
(
'1004566',
'1004603',
'1004702',
'1004568',
'1004604',
'1004703',
'1004570',
'1004605',
'1004704',
'1004572',
'1004606',
'1004705'
) and  ds=20240717 ) a
LEFT JOIN   
(select mbr_id,unionid
from 
cmdm.dim_mbr_private_basic
where ds = '20240703'---全量表
group by  mbr_id,unionid
) b on a.mbr_id = b.unionid
where b.mbr_id is not NULL 
UNION ALL 
SELECT b.mbr_id ,'对照组' as group_type FROM(SELECT  a.id,a.mbr_id FROM uds.ads_cdp_segmentations_detail_di a WHERE  a.id IN 
(
'1004556',
'1004569',
'1004571',
'1004573'
) and  ds=20240717 ) a
LEFT JOIN   
(select mbr_id,unionid
from 
cmdm.dim_mbr_private_basic
where ds = '20240703'---全量表
group by  mbr_id,unionid
) b on a.mbr_id = b.unionid
where b.mbr_id is not NULL ) aa
LEFT JOIN   (select mbr_id,mbr_level_name from alg_prd.dwd_mbr_marketing_df where ds=20240614) c on aa.mbr_id = c.mbr_id 
;


select mbr_level_name,avg(bill_count_3),avg(bill_cycle),max(bill_cycle),MEDIAN(bill_cycle) from  alg_prd.dwd_mbr_marketing_df d where d.ds=20240616 and bill_count_3>1 GROUP BY mbr_level_name;

-- 字符串

select trans_inventory_tomorrow from alg_prd.ads_algo_material_recommend_check_df where ds=MAX_PT("alg_prd.ads_algo_material_recommend_check_df") and length(trans_inventory_tomorrow)==18;
--- 

---- 
select GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date')  from   alg_prd.ads_material_recommend_num_di  WHERE ds = 'result';


ALTER TABLE alg_prd.ads_algo_material_recommend_check_df ADD COLUMNS (final_date string);
ALTER TABLE alg_prd_dev.ads_algo_material_recommend_check_df ADD COLUMNS (final_date string);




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
 WHERE ds = '2024101717';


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
  ds
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = '2024101720' limit 1;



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
            CASE 
                WHEN a.status = 1 THEN '异常（入参异常）'
                WHEN a.status = 2 THEN '正常（符合预期的错误）'
                WHEN a.status IN (0,3) AND real_calc_sell > sell_num_hight THEN '异常（今日出库量过大）'
                WHEN a.status IN (0,3) AND a.divides = 'A' AND recommendnum > 0 AND ((real_inventory + trans_inventory_today + trans_inventory_tomorrow) > (sell_num_hight * 6) or (real_inventory + trans_inventory_today + trans_inventory_tomorrow) <= (sell_num_hight * 6) AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow) > (max_qty * 3)) THEN '异常（库存充足不需要订货）'
                WHEN a.status IN (0,3) AND a.divides IN ('B','C') AND recommendnum > 0 AND ((real_inventory + trans_inventory_today + trans_inventory_tomorrow) > (sell_num_hight * 5) or (real_inventory + trans_inventory_today + trans_inventory_tomorrow) <= (sell_num_hight * 5) AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow) > (max_qty * 3)) THEN '异常（库存充足不需要订货）'
                WHEN a.status IN (0,3) AND a.divides = 'A' AND (real_inventory + trans_inventory_tomorrow + trans_inventory_today ) > (sell_num_hight * 4) AND recommendnum > 0 AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow + recommendnum) > (sell_num_hight * 6) THEN '异常（推荐异常高需拦截）'
                WHEN a.status IN (0,3) AND a.divides IN ('B','C') AND (real_inventory + trans_inventory_tomorrow + trans_inventory_today ) > (sell_num_hight * 3) AND recommendnum > 0 AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow + recommendnum) > (sell_num_hight * 6) THEN '异常（推荐异常高需拦截）'
                WHEN a.status IN (0,3) AND a.divides = 'A' AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow + recommendnum) < (sell_num_hight * 5) THEN '异常（库存不足）'
                WHEN a.status IN (0,3) AND a.divides IN ('B','C') AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow + recommendnum) < (sell_num_hight * 4) THEN '异常（库存不足）'
                WHEN a.status IN (0,3) AND (real_inventory + trans_inventory_today + trans_inventory_tomorrow + recommendnum) < (max_qty * 3) THEN '正常（加量评估）'
                WHEN a.status IN (0,3) AND (real_inventory) < (sell_num_hight) THEN '异常（今日缺货预警）'
                WHEN a.status IN (0,3) AND (real_inventory + trans_inventory_today) < (sell_num_hight * 2) THEN '异常（明日缺货预警）'
                ELSE '正常'
            END ,
            store_name,
            NVL(shop_id,'-'),
            replace_material_status,
            order_type,
            inventory_level,
            parent_category_name,
            category_name,
            a.material_code,
            material_name,
            NVL(recommendnum,'-'),
            NVL(material_base_unit_name,'-'),
            NVL(surplus_available_stock,'0'),
            NVL(change_amount,'0'),
            NVL(max_inventory_date,'0'),
            NVL(real_calc_sell,'0'),
            NVL(receive,'0'),
            NVL(real_inventory,'0'),
            NVL(trans_inventory_today,'0'),
            NVL(trans_inventory_tomorrow,'0'),
            NVL(trans_inventory_all_real,'0'),
            NVL(trans_inventory_all,'0'),
            NVL(ROUND(sell_num_low,2),'0'),
            NVL(ROUND(sell_num_hight,2),'0'),
            NVL(max_qty,'-') AS max_30_sales,
            NVL(divides,'-'),
            NVL(safe_day,'0'),
            NVL(forecast,'-'),
            NVL(ROUND(reduce_last1, 2),'0'),
            next_order_date,
            rule_value,
            is_order_day,
            sales_days,
            data_status,
            area,
            order_inspection,
            if_manual_buffer,
            foc_rate,min_quantity,final_date
            FROM 
            alg_prd.ads_algo_material_recommend_check_df AS a
            WHERE 
            ds = '${todayhh}'
            AND a.shop_id IN (SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
                WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     config_id = 10062
                AND     dr = 'N')
            AND parent_category_name IN ('酒水')
            AND is_distribute = '是'
            ORDER BY 
            store_name,material_replace_code,NVL(recommendnum,'-') DESC;



SELECT
json_base
 FROM alg_prd.dwd_algo_material_recommend_input_data_di
 WHERE hi = '2024101915' limit 5;


 SELECT
  DISTINCT version
 FROM alg_prd.ads_material_recommend_num_di
 WHERE ds = 'result';



 SELECT
version,count(1)
 FROM alg_prd.ads_material_recommend_num_di
 WHERE ds = '20241018'
 GROUP BY version;


 select shop_id,material_code,COUNT(1) from alg_prd.ads_algo_material_recommend_check_df  where ds=2024102215 GROUP BY shop_id,material_code
 HAVING COUNT(1)=1;


----
select * from alg_prd.ads_openstore_material_df where hs;

--
select STATUS ,COUNT(1) 
from alg_prd.ads_algo_material_recommend_check_df  
WHERE ds=2025030811 GROUP BY status;


---
SELECT store_name,COUNT(1) from(
SELECT
     
    adb_time,
  store_code,
  store_name,
  time,
  capacity,
  xs_tfl,
  limit_tfl,
  tfl_dif,
  ds  
 FROM alg_prd.ads_put_in_foundation_di
 WHERE ds = '20250309') GROUP BY store_name;
 ---
 SELECT
  store_code,
  store_name,
  day_category,
  time_slot,
  combined_value,
  capacity,
  xs_tfl_recommend,
  total_table,
  ds
 FROM alg_prd.ads_aggregate_put_in_foundation_di
 WHERE ds = '20250309' and store_name='中山七店';