--odps sql 
--********************************************************************--
--创建时间:2025-07-09 19:25:14
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

--- 加入随机试验的样本数据
--- 
SELECT 
        di.id,
        COUNT(1)
        FROM udi.ods_cdp_segmentations_detail_di_new di
where di.ds='20250721' and id in (1014580,
1014584,
1014585,
1014586
) GROUP BY di.id;

--
SELECT
  策略名称,
  分组,
  发送时间,
  触达渠道,
  文案,
  过滤后人群包id,
  来源sheet,
  人群包id,
  是否经过过滤,
  ds
 FROM alg_prd_dev.ai_sale_advertising_record
 WHERE ds = '20250721qw' and 分组='实验组' and 触达渠道 not like '%短信%' and 人群包id!='nan';

--
SET odps.sql.type.system.odps2 = true;
drop table if EXISTS  uat.ai_sale_advertising_A0728_qw;
CREATE TABLE uat.ai_sale_advertising_A0728_qw as 
SELECT 
    mbr_id,
    ds,id,过滤后人群包id,来源sheet
FROM (
    SELECT 
        a.id,
        COALESCE(b.mbr_id, a.mbr_id) AS mbr_id,  -- 优先取关联后的mbr_id
        a.ds,a.过滤后人群包id,a.来源sheet
    FROM (
        SELECT 
            di.id,
            di.mbr_id,
            di.ds,
            map.dst  -- 从映射表获取目标日期
            ,map.id as 过滤后人群包id
            ,map.来源sheet
        FROM udi.ods_cdp_segmentations_detail_di_new di
        JOIN (
            SELECT 过滤后人群包id as id, 发送时间 as dst,来源sheet
            FROM alg_prd_dev.ai_sale_advertising_record 
            WHERE ds = '20250721qw' and 过滤后人群包id in (1014572,1014580,1014760,1014761)  and 触达渠道 not like '%短信%' and 人群包id!='nan'   -- 指定映射表分区
        ) map ON di.id = map.id AND di.ds = map.dst  -- 动态关联目标日期
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid  -- 确保唯一性
    ) b ON a.mbr_id = b.unionid
)
GROUP BY mbr_id,
    ds,id,过滤后人群包id,来源sheet;


--- 统计数量
select a.mbr_id,b.unionid,b.mbr_id as b1
 from uat.ai_sale_advertising_A0728_qw a 
left JOIN ( SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")) b 
        ON a.mbr_id = b.unionid where  b.unionid is not null  and a.mbr_id not like"oF%";
--
SELECT COUNT(1) FROM uat.ai_sale_advertising_A0728_qw;
--
 SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic") and unionid='oF_Z5jg-V1Y4A7AuYKm9lrEqd3TU';
---
select id,ds,COUNT(1),replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), 1) as STRING ),'-','') as use_date 
from uat.ai_sale_advertising_A0728_qw GROUP BY id,ds;
--- 统计数量
with table1 as (
select a.mbr_id,a.ds,a.id,use_date,sum(if(c.mbr_id is not null,1,0)) as consume_times,if(sum(if(c.mbr_id is not null,1,0))>0,1,0) as label
 from (select *,replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), 1) as STRING ),'-','') as use_date  from uat.ai_sale_advertising_A0728_qw) a
    left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250401) c
    on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
        GROUP BY a.mbr_id,a.ds,a.id,use_date)

select id,use_date,label,COUNT(1)
from table1  GROUP BY id,use_date,label;

-- ai_sale_advertising_b_feature_0728_A_qw 采样70w 
--
DROP table if EXISTS uat.ai_sale_advertising_b_feature_0728_A_qw;
create table uat.ai_sale_advertising_b_feature_0728_A_qw as
with table1 as (
select a.mbr_id,a.ds,a.id,use_date,sum(if(c.mbr_id is not null,1,0)) as consume_times,if(sum(if(c.mbr_id is not null,1,0))>0,1,0) as label
 from (select *,replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), 1) as STRING ),'-','') as use_date  from uat.ai_sale_advertising_A0728_qw) a
    left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250401) c
    on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
        GROUP BY a.mbr_id,a.ds,a.id,use_date),
table2_sample as (  -- 修改后的table2逻辑
    SELECT 
        ds,id,use_date,label,mbr_id,
        ROW_NUMBER() OVER(PARTITION BY label ORDER BY RAND()) AS rn
    FROM table1 
),

table2 AS (  -- 最终合并结果
    SELECT * FROM table2_sample
),
city as(
    SELECT
  city_name,max(area_city_id) as area_city_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20250315' GROUP BY city_name
),
pro as (
    SELECT
  province_name,max(pro_id) as pro_id
 FROM cmdm.dim_pub_store_basic
 WHERE ds = '20250315' and pro_id is not null GROUP BY province_name
)
SELECT a.mbr_id,a.id,a.label,        
                            case 
                                when c.mbr_level_name = '红海' then 1
                                when c.mbr_level_name = '银海' THEN  2
                                when c.mbr_level_name = '金海' THEN  3
                                when c.mbr_level_name = '黑海' THEN  4
                                else 5
                                END as mbr_level_name
    ,c.avg_money,c.avg_reduce_money, 
  reg_time,
  bill_count,
  account_money,
  bill_count_3,
  account_money_3,
  bill_cycle,
  dissipate_psd,
  if(if_silent='是',1,0) as if_silent,
  if(if_lower_price='是',1,0) as if_lower_price,
  max_account_money,
  account_money_psd,
  dish_code,
  reduce_money,
  average_reduce_money,
  bill_pre_pro,
  reduce_money_pro,
  max_reduce_money,
  coupons_count,
  hx_pro,
  min_coupons,
  min_coupons_hx,
  min_coupons_hx_pro,
  max_coupons,
  max_coupons_hx,
  max_coupons_hx_pro,
  if(if_awaken='是',1,0) as if_awaken,
  reduce_money_book_pro,
  if(if_silent_1='是',1,0) as if_silent_1,
  if(if_silent_2='是',1,0) as if_silent_2,
    d.last_expense_time,
  d.last_m,
  d.last_q,
  d.last_dw,
  d.last_wk,
  d.df_last_expense_time,
  b1.area_city_id as last_city,
  d1.pro_id,
  d.most_fre_m,
  d.m_ar_times,
  d.most_freq_q,
  d.q_ar_times,
  d.most_freq_w,
  d.w_ar_times,
  d.avg_discount,
  d.avg_person,
  d.median_person,
  d.min_account,
  d.max_account,
  d.median_account,
  d.min_reduce,
  d.max_reduce,
  d.median_reduce,
  d.avg_discount_2,
  d.avg_per_discount_2,
  d.avg_per_account_2,
  c1.area_city_id as usually_city,
  d.usually_city_times,
  d.is_qw,
  a.ds as send_time_day,
  d2.one_month_consume_times,
  d2.one_month_avg_account,
  one_m_avg_discount,
  three_month_consume_times,
  three_month_avg_account,
  three_m_avg_discount,
  six_month_consume_times,
  six_month_avg_account,
  six_m_avg_discount,
  one_year_consume_times,
  one_year_avg_account,
  one_year_avg_discount,
  two_year_consume_times,
  two_y_avg_account,
  two_y_avg_discount,
  three_year_consume_times,
  three_year_avg_account,
  d2.three_year_avg_discount
   from table2  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = a.use_date AND c.is_emp IS NULL  AND c.is_hkh = 0 and c.ds in (select use_date from table2 GROUP BY use_date)
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = a.use_date  and d.ds in (select use_date from table2 GROUP BY use_date) 
left join city b1 on d.city_name = b1.city_name
left join city c1 on d.usually_city = c1.city_name
left join pro d1 on d.province_name = d1.province_name
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v2_df d2 ON a.mbr_id = d2.mbr_id and d2.ds = a.use_date  and d2.ds in (select use_date from table2 GROUP BY use_date) 

;

--
SELECT COUNT(1) from uat.ai_sale_advertising_b_feature_0728_A_qw where mbr_id not like "oF%";

---
SELECT id,COUNT(1) from uat.ai_sale_advertising_b_feature_0728_A_qw GROUP BY id; 
--
-- select mbr_id,COUNT(1) as one_year_consume_times,AVG(account_money) as one_year_avg_account 
-- from edw_prd.dws_mbr_pos_bill_di where ds>='${today_365}' and ds<'${today}' and account_money>0 and discount_rate>80 and is_empl_dining='0' and busi_table_cou>0 GROUP BY mbr_id;
-- select mbr_id,COUNT(1) as 3month_consume_times,AVG(account_money) as 3month_avg_account 
-- from edw_prd.dws_mbr_pos_bill_di where ds>='${today_90}' and ds<'${today}' and account_money>0 and discount_rate>80 and is_empl_dining='0' and busi_table_cou>0 GROUP BY mbr_id;
-- select mbr_id,COUNT(1) as month_consume_times,AVG(account_money) as month_avg_account 
-- from edw_prd.dws_mbr_pos_bill_di where ds>='${today_30}' and ds<'${today}' and account_money>0 and discount_rate>80 and is_empl_dining='0' and busi_table_cou>0 GROUP BY mbr_id;
-- select mbr_id,COUNT(1) as 6month_consume_times,AVG(account_money) as 6month_avg_account 
-- from edw_prd.dws_mbr_pos_bill_di where ds>='${today_180}' and ds<'${today}' and account_money>0 and discount_rate>80 and is_empl_dining='0' and busi_table_cou>0 GROUP BY mbr_id;

-- -- 加入验证数据
-- DROP table if EXISTS uat.ai_sale_advertising_b_feature_0728_A_qw_valid;
-- create table uat.ai_sale_advertising_b_feature_0728_A_qw_valid as
-- with table1 as (
-- select a.mbr_id,a.ds,a.id,use_date,sum(if(c.mbr_id is not null,1,0)) as consume_times,if(sum(if(c.mbr_id is not null,1,0))>0,1,0) as label
--  from (select *,replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), 1) as STRING ),'-','') as use_date  from uat.ai_sale_advertising_A0728_qw) a
--     left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250401) c
--     on a.mbr_id = c.mbr_id 
--         and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
--         and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
--         GROUP BY a.mbr_id,a.ds,a.id,use_date),
-- table2_sample as (  -- 修改后的table2逻辑
--     SELECT 
--         ds,id,use_date,label,mbr_id,
--         ROW_NUMBER() OVER(PARTITION BY label ORDER BY RAND()) AS rn
--     FROM table1 where id  = '1014760'
-- ),
-- label1 AS (
--     SELECT ds,id,use_date,label,mbr_id
--     FROM table2_sample
--     WHERE label = 1 AND rn <= 1400000
-- ),
-- label0 AS (
--     SELECT ds,id,use_date,label,mbr_id
--     FROM table2_sample
--     WHERE label = 0 AND rn <= 1000000
-- ),
-- table2 AS (  -- 最终合并结果
--     SELECT * FROM label1
--     UNION ALL
--     SELECT * FROM label0
-- ),
-- city as(
--     SELECT
--   city_name,max(area_city_id) as area_city_id
--  FROM cmdm.dim_pub_store_basic
--  WHERE ds = '20250315' GROUP BY city_name
-- ),
-- pro as (
--     SELECT
--   province_name,max(pro_id) as pro_id
--  FROM cmdm.dim_pub_store_basic
--  WHERE ds = '20250315' and pro_id is not null GROUP BY province_name
-- )
-- SELECT a.mbr_id,a.id,a.label,        
--                             case 
--                                 when c.mbr_level_name = '红海' then 1
--                                 when c.mbr_level_name = '银海' THEN  2
--                                 when c.mbr_level_name = '金海' THEN  3
--                                 when c.mbr_level_name = '黑海' THEN  4
--                                 else 5
--                                 END as mbr_level_name
--     ,c.avg_money,c.avg_reduce_money, 
--   reg_time,
--   bill_count,
--   account_money,
--   bill_count_3,
--   account_money_3,
--   bill_cycle,
--   dissipate_psd,
--   if(if_silent='是',1,0) as if_silent,
--   if(if_lower_price='是',1,0) as if_lower_price,
--   max_account_money,
--   account_money_psd,
--   dish_code,
--   reduce_money,
--   average_reduce_money,
--   bill_pre_pro,
--   reduce_money_pro,
--   max_reduce_money,
--   coupons_count,
--   hx_pro,
--   min_coupons,
--   min_coupons_hx,
--   min_coupons_hx_pro,
--   max_coupons,
--   max_coupons_hx,
--   max_coupons_hx_pro,
--   if(if_awaken='是',1,0) as if_awaken,
--   reduce_money_book_pro,
--   if(if_silent_1='是',1,0) as if_silent_1,
--   if(if_silent_2='是',1,0) as if_silent_2,
--     d.last_expense_time,
--   d.last_m,
--   d.last_q,
--   d.last_dw,
--   d.last_wk,
--   d.df_last_expense_time,
--   b1.area_city_id as last_city,
--   d1.pro_id,
--   d.most_fre_m,
--   d.m_ar_times,
--   d.most_freq_q,
--   d.q_ar_times,
--   d.most_freq_w,
--   d.w_ar_times,
--   d.avg_discount,
--   d.avg_person,
--   d.median_person,
--   d.min_account,
--   d.max_account,
--   d.median_account,
--   d.min_reduce,
--   d.max_reduce,
--   d.median_reduce,
--   d.avg_discount_2,
--   d.avg_per_discount_2,
--   d.avg_per_account_2,
--   c1.area_city_id as usually_city,
--   d.usually_city_times,
--   d.is_qw,
--   a.ds as send_time_day,
--     d2.one_month_consume_times,
--   d2.one_month_avg_account,
--   one_m_avg_discount,
--   three_month_consume_times,
--   three_month_avg_account,
--   three_m_avg_discount,
--   six_month_consume_times,
--   six_month_avg_account,
--   six_m_avg_discount,
--   one_year_consume_times,
--   one_year_avg_account,
--   one_year_avg_discount,
--   two_year_consume_times,
--   two_y_avg_account,
--   two_y_avg_discount,
--   three_year_consume_times,
--   three_year_avg_account,
--   d2.three_year_avg_discount
--    from table2  a
-- left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = a.use_date AND c.is_emp IS NULL  AND c.is_hkh = 0 and c.ds in (select use_date from table2 GROUP BY use_date)
-- LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = a.use_date  and d.ds in (select use_date from table2 GROUP BY use_date) 
-- left join city b1 on d.city_name = b1.city_name
-- left join city c1 on d.usually_city = c1.city_name
-- left join pro d1 on d.province_name = d1.province_name
-- LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v2_df d2 ON a.mbr_id = d2.mbr_id and d2.ds = a.use_date  and d2.ds in (select use_date from table2 GROUP BY use_date) 

-- ;


-- -- ---- 
-- SELECT * from uat.ai_sale_advertising_b_feature_0728_A_qw_valid;
-- -- --
-- SELECT label,COUNT(1) from uat.ai_sale_advertising_b_feature_0728_A_qw_valid GROUP BY label;
-- ---

-- DROP table if EXISTS uat.ai_sale_advertising_b_feature_0722_qw_A_valid;
-- create table uat.ai_sale_advertising_b_feature_0722_qw_A_valid as
-- with table1 as (
-- select a.mbr_id,a.ds,a.id,use_date,sum(if(c.mbr_id is not null,1,0)) as consume_times,if(sum(if(c.mbr_id is not null,1,0))>0,1,0) as label
--  from (select *,replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), 1) as STRING ),'-','') as use_date  from uat.ai_sale_advertising_A0728_qw) a
--     left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250401) c
--     on a.mbr_id = c.mbr_id 
--         and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
--         and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
--         GROUP BY a.mbr_id,a.ds,a.id,use_date),
-- table2_sample as (  -- 修改后的table2逻辑
--     SELECT 
--         ds,id,use_date,label,mbr_id,
--         ROW_NUMBER() OVER(PARTITION BY label ORDER BY RAND()) AS rn
--     FROM table1 where id  = '1014572'
-- ),
-- label1 AS (
--     SELECT ds,id,use_date,label,mbr_id
--     FROM table2_sample
--     WHERE label = 1 AND rn <= 1400000
-- ),
-- label0 AS (
--     SELECT ds,id,use_date,label,mbr_id
--     FROM table2_sample
--     WHERE label = 0 AND rn <= 1000000
-- ),
-- table2 AS (  -- 最终合并结果
--     SELECT * FROM label1
--     UNION ALL
--     SELECT * FROM label0
-- ),
-- city as(
--     SELECT
--   city_name,max(area_city_id) as area_city_id
--  FROM cmdm.dim_pub_store_basic
--  WHERE ds = '20250315' GROUP BY city_name
-- ),
-- pro as (
--     SELECT
--   province_name,max(pro_id) as pro_id
--  FROM cmdm.dim_pub_store_basic
--  WHERE ds = '20250315' and pro_id is not null GROUP BY province_name
-- )
-- SELECT a.mbr_id,a.id,a.label,        
--                             case 
--                                 when c.mbr_level_name = '红海' then 1
--                                 when c.mbr_level_name = '银海' THEN  2
--                                 when c.mbr_level_name = '金海' THEN  3
--                                 when c.mbr_level_name = '黑海' THEN  4
--                                 else 5
--                                 END as mbr_level_name
--     ,c.avg_money,c.avg_reduce_money, 
--   reg_time,
--   bill_count,
--   account_money,
--   bill_count_3,
--   account_money_3,
--   bill_cycle,
--   dissipate_psd,
--   if(if_silent='是',1,0) as if_silent,
--   if(if_lower_price='是',1,0) as if_lower_price,
--   max_account_money,
--   account_money_psd,
--   dish_code,
--   reduce_money,
--   average_reduce_money,
--   bill_pre_pro,
--   reduce_money_pro,
--   max_reduce_money,
--   coupons_count,
--   hx_pro,
--   min_coupons,
--   min_coupons_hx,
--   min_coupons_hx_pro,
--   max_coupons,
--   max_coupons_hx,
--   max_coupons_hx_pro,
--   if(if_awaken='是',1,0) as if_awaken,
--   reduce_money_book_pro,
--   if(if_silent_1='是',1,0) as if_silent_1,
--   if(if_silent_2='是',1,0) as if_silent_2,
--     d.last_expense_time,
--   d.last_m,
--   d.last_q,
--   d.last_dw,
--   d.last_wk,
--   d.df_last_expense_time,
--   b1.area_city_id as last_city,
--   d1.pro_id,
--   d.most_fre_m,
--   d.m_ar_times,
--   d.most_freq_q,
--   d.q_ar_times,
--   d.most_freq_w,
--   d.w_ar_times,
--   d.avg_discount,
--   d.avg_person,
--   d.median_person,
--   d.min_account,
--   d.max_account,
--   d.median_account,
--   d.min_reduce,
--   d.max_reduce,
--   d.median_reduce,
--   d.avg_discount_2,
--   d.avg_per_discount_2,
--   d.avg_per_account_2,
--   c1.area_city_id as usually_city,
--   d.usually_city_times,
--   d.is_qw,
--   a.ds as send_time_day,
--     d2.one_month_consume_times,
--   d2.one_month_avg_account,
--   one_m_avg_discount,
--   three_month_consume_times,
--   three_month_avg_account,
--   three_m_avg_discount,
--   six_month_consume_times,
--   six_month_avg_account,
--   six_m_avg_discount,
--   one_year_consume_times,
--   one_year_avg_account,
--   one_year_avg_discount,
--   two_year_consume_times,
--   two_y_avg_account,
--   two_y_avg_discount,
--   three_year_consume_times,
--   three_year_avg_account,
--   d2.three_year_avg_discount
--    from table2  a
-- left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = a.use_date AND c.is_emp IS NULL  AND c.is_hkh = 0 and c.ds in (select use_date from table2 GROUP BY use_date)
-- LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = a.use_date  and d.ds in (select use_date from table2 GROUP BY use_date) 
-- left join city b1 on d.city_name = b1.city_name
-- left join city c1 on d.usually_city = c1.city_name
-- left join pro d1 on d.province_name = d1.province_name
-- LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v2_df d2 ON a.mbr_id = d2.mbr_id and d2.ds = a.use_date  and d2.ds in (select use_date from table2 GROUP BY use_date) 

-- ;

-- ---
-- SELECT label,COUNT(1) from uat.ai_sale_advertising_b_feature_0722_qw_A_valid GROUP BY label;
-- -- --- uplift 使用同时获取对照组 实验组

-- -- select id,label,COUNT(1) from(
-- select a.mbr_id,a.ds,a.id,if(sum(if(c.mbr_id is not null,1,0))>0,1,0) as label FROM  uds.ads_cdp_segmentations_detail_di a
-- left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250401) c
--     on a.mbr_id = c.mbr_id 
--         and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
--         and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
--  where (id='1014513' or id = '1014514') and a.ds = '20250704'
--  GROUP BY a.mbr_id,a.ds,a.id) GROUP BY id,label;

-- ----



-- ---
-- DROP table if EXISTS uat.ai_sale_advertising_b_feature_0718_A_valid;
-- create table uat.ai_sale_advertising_b_feature_0718_A_valid as
-- with table1 as (
--     select a.mbr_id,a.ds,a.id,if(sum(if(c.mbr_id is not null,1,0))>0,1,0) as label FROM  uds.ads_cdp_segmentations_detail_di a
-- left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250401) c
--     on a.mbr_id = c.mbr_id 
--         and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
--         and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
--  where (id='1014513' or id = '1014514') and a.ds = '20250704'
--  GROUP BY a.mbr_id,a.ds,a.id
-- ),
-- table2 AS (  -- 最终合并结果
--     SELECT *,'20250703' as use_date FROM table1

-- ),
-- city as(
--     SELECT
--   city_name,max(area_city_id) as area_city_id
--  FROM cmdm.dim_pub_store_basic
--  WHERE ds = '20250315' GROUP BY city_name
-- ),
-- pro as (
--     SELECT
--   province_name,max(pro_id) as pro_id
--  FROM cmdm.dim_pub_store_basic
--  WHERE ds = '20250315' and pro_id is not null GROUP BY province_name
-- )
-- SELECT a.mbr_id,a.id,a.label,        
--                             case 
--                                 when c.mbr_level_name = '红海' then 1
--                                 when c.mbr_level_name = '银海' THEN  2
--                                 when c.mbr_level_name = '金海' THEN  3
--                                 when c.mbr_level_name = '黑海' THEN  4
--                                 else 5
--                                 END as mbr_level_name
--     ,c.avg_money,c.avg_reduce_money, 
--   reg_time,
--   bill_count,
--   account_money,
--   bill_count_3,
--   account_money_3,
--   bill_cycle,
--   dissipate_psd,
--   if(if_silent='是',1,0) as if_silent,
--   if(if_lower_price='是',1,0) as if_lower_price,
--   max_account_money,
--   account_money_psd,
--   dish_code,
--   reduce_money,
--   average_reduce_money,
--   bill_pre_pro,
--   reduce_money_pro,
--   max_reduce_money,
--   coupons_count,
--   hx_pro,
--   min_coupons,
--   min_coupons_hx,
--   min_coupons_hx_pro,
--   max_coupons,
--   max_coupons_hx,
--   max_coupons_hx_pro,
--   if(if_awaken='是',1,0) as if_awaken,
--   reduce_money_book_pro,
--   if(if_silent_1='是',1,0) as if_silent_1,
--   if(if_silent_2='是',1,0) as if_silent_2,
--     d.last_expense_time,
--   d.last_m,
--   d.last_q,
--   d.last_dw,
--   d.last_wk,
--   d.df_last_expense_time,
--   b1.area_city_id as last_city,
--   d1.pro_id,
--   d.most_fre_m,
--   d.m_ar_times,
--   d.most_freq_q,
--   d.q_ar_times,
--   d.most_freq_w,
--   d.w_ar_times,
--   d.avg_discount,
--   d.avg_person,
--   d.median_person,
--   d.min_account,
--   d.max_account,
--   d.median_account,
--   d.min_reduce,
--   d.max_reduce,
--   d.median_reduce,
--   d.avg_discount_2,
--   d.avg_per_discount_2,
--   d.avg_per_account_2,
--   c1.area_city_id as usually_city,
--   d.usually_city_times,
--   d.is_qw,
--   a.ds as send_time_day,
--     d2.one_month_consume_times,
--   d2.one_month_avg_account,
--   one_m_avg_discount,
--   three_month_consume_times,
--   three_month_avg_account,
--   three_m_avg_discount,
--   six_month_consume_times,
--   six_month_avg_account,
--   six_m_avg_discount,
--   one_year_consume_times,
--   one_year_avg_account,
--   one_year_avg_discount,
--   two_year_consume_times,
--   two_y_avg_account,
--   two_y_avg_discount,
--   three_year_consume_times,
--   three_year_avg_account,
--   d2.three_year_avg_discount
--    from table2  a
-- left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = a.use_date AND c.is_emp IS NULL  AND c.is_hkh = 0 and c.ds in (select use_date from table2 GROUP BY use_date)
-- LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = a.use_date  and d.ds in (select use_date from table2 GROUP BY use_date) 
-- left join city b1 on d.city_name = b1.city_name
-- left join city c1 on d.usually_city = c1.city_name
-- left join pro d1 on d.province_name = d1.province_name
-- LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v2_df d2 ON a.mbr_id = d2.mbr_id and d2.ds = a.use_date  and d2.ds in (select use_date from table2 GROUP BY use_date) 

-- ;