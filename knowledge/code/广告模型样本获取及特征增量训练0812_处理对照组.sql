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
-- 新增的特征 加上私域维度的
--- 

select * from edw_prd.dws_mbr_gmp_cdp_mapping_sum_df where ds='20250812';

--
select channel_type_map,COUNT(1)
from edw_prd.dws_mbr_gmp_cdp_mapping_sum_df where ds='20250812' GROUP BY channel_type_map;

--
select *,SUBSTR(分组,1,3) from alg_prd_dev.ai_sale_advertising_record WHERE ds='20250728dx';


--
SET odps.sql.type.system.odps2 = true;
drop table if EXISTS  uat.ai_sale_advertising_A0812;
CREATE TABLE uat.ai_sale_advertising_A0812 as 
SELECT 
    mbr_id,
    ds,id,过滤后人群包id,来源sheet,策略名称,分组
FROM (
    SELECT 
        a.id,
        COALESCE(b.mbr_id, a.mbr_id) AS mbr_id,  -- 优先取关联后的mbr_id
        a.ds,a.过滤后人群包id,a.来源sheet,a.策略名称,a.分组
    FROM (
        SELECT 
            di.id,
            di.mbr_id,
            di.ds,
            map.dst  -- 从映射表获取目标日期
            ,map.id as 过滤后人群包id
            ,map.来源sheet
            ,map.策略名称
            ,map.分组
        FROM uds.ads_cdp_segmentations_detail_di di
        JOIN (
            SELECT 过滤后人群包id as id, 发送时间 as dst,来源sheet,策略名称,分组
            FROM alg_prd_dev.ai_sale_advertising_record 
            WHERE ds = '20250728dx' and 过滤后人群包id not in (1013175,1013176,1013177,1013178,1012925,1012926,1012927) -- 指定映射表分区 --去掉过滤50%的人群包（如果该活动底下存在没过滤的）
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
    ds,id,过滤后人群包id,来源sheet,策略名称,分组;


--- 统计数量
select id,ds,COUNT(1),replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), 1) as STRING ),'-','') as use_date 
from uat.ai_sale_advertising_A0812 GROUP BY id,ds;
--- 统计数量
with table1 as (
select a.mbr_id,a.ds,a.id,use_date,sum(if(c.mbr_id is not null,1,0)) as consume_times,if(sum(if(c.mbr_id is not null,1,0))>0,1,0) as label
 from (select *,replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), 1) as STRING ),'-','') as use_date  from uat.ai_sale_advertising_A0812) a
    left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250401) c
    on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
        GROUP BY a.mbr_id,a.ds,a.id,use_date)

select label,COUNT(1)
from table1 where id  = '1014513' GROUP BY label;

-- ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812 采样70w 
--
DROP table if EXISTS uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812;
create table uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812 as
with table1 as (
select a.mbr_id,a.ds,a.id,use_date,策略名称,分组,sum(if(c.mbr_id is not null,1,0)) as consume_times,if(sum(if(c.mbr_id is not null,1,0))>0,1,0) as label
 from (select *,replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), 1) as STRING ),'-','') as use_date  from uat.ai_sale_advertising_A0812) a
    left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250401) c
    on a.mbr_id = c.mbr_id 
        and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
        and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
        GROUP BY a.mbr_id,a.ds,a.id,use_date,策略名称,分组),
table2_sample as (  -- 修改后的table2逻辑
    SELECT 
        ds,id,use_date,label,mbr_id,策略名称,分组,
        ROW_NUMBER() OVER(PARTITION BY label ORDER BY RAND()) AS rn
    FROM table1 where id  != '1014513'
),
-- label1 AS (
--     SELECT ds,id,use_date,label,mbr_id
--     FROM table2_sample
--     WHERE label = 1 AND rn <= 1400000
-- ),
-- label0 AS (
--     SELECT ds,id,use_date,label,mbr_id
--     FROM table2_sample
--     WHERE label = 0 AND rn <= 1400000
-- ),
table2 AS (  -- 最终合并结果
    SELECT * FROM table2_sample),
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
SELECT 策略名称,分组,a.mbr_id,a.id,a.label,        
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
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v2_1 d2 ON a.mbr_id = d2.mbr_id and d2.ds = a.use_date  and d2.ds in (select use_date from table2 GROUP BY use_date) 

;
--
drop table if exists uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_sample;
CREATE TABLE IF NOT EXISTS uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_sample as
WITH  table1 as(
    SELECT 策略名称,
  if(分组!='对照组','实验组','对照组') as 分组,
  mbr_id,
  id,
  label,
  mbr_level_name,
  avg_money,
  avg_reduce_money,
  reg_time,
  bill_count,
  account_money,
  bill_count_3,
  account_money_3,
  bill_cycle,
  dissipate_psd,
  if_silent,
  if_lower_price,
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
  if_awaken,
  reduce_money_book_pro,
  if_silent_1,
  if_silent_2,
  last_expense_time,
  last_m,
  last_q,
  last_dw,
  last_wk,
  df_last_expense_time,
  last_city,
  pro_id,
  most_fre_m,
  m_ar_times,
  most_freq_q,
  q_ar_times,
  most_freq_w,
  w_ar_times,
  avg_discount,
  avg_person,
  median_person,
  min_account,
  max_account,
  median_account,
  min_reduce,
  max_reduce,
  median_reduce,
  avg_discount_2,
  avg_per_discount_2,
  avg_per_account_2,
  usually_city,
  usually_city_times,
  is_qw,
  send_time_day,
  one_month_consume_times,
  one_month_avg_account,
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
  three_year_avg_discount FROM uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812
)
,
grouped_data AS (
  -- 按策略名称和分组统计数量
  SELECT 
    `策略名称`,
    `分组`,
    COUNT(*) as group_count
  FROM table1
  GROUP BY `策略名称`, `分组`
),

min_counts AS (
  -- 获取每个策略名称下各分组的最小数量
  SELECT 
    `策略名称`,
    MIN(group_count) as min_count
  FROM grouped_data
  GROUP BY `策略名称`
),

ranked_data AS (
  -- 为每个策略名称下的分组数据添加行号
  SELECT 
    *,
    ROW_NUMBER() OVER (PARTITION BY `策略名称`, `分组` ORDER BY RAND()) as rn
  FROM table1
)

-- 最终采样结果，确保每个策略名称下各分组数量一致
SELECT 
  t1.*
FROM ranked_data t1
JOIN min_counts t2 ON t1.`策略名称` = t2.`策略名称`
WHERE t1.rn <= t2.min_count;

-- 继续采样
drop table if exists uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_sample_sampling;
CREATE TABLE uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_sample_sampling AS
WITH strategy_group_check AS 
(
    -- 检查每个策略名称是否同时包含实验组和对照组
    SELECT  `策略名称`
            ,COUNT(DISTINCT `分组`) AS group_count
    FROM    uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_sample
    GROUP BY `策略名称`
    HAVING  COUNT(DISTINCT `分组`) = 2 -- 确保策略名称下同时存在实验组和对照组
)
,label_ratio AS 
(
    -- 计算每个策略名称下对照组和实验组中label为1的占比
    SELECT  `策略名称`
            ,MAX(CASE    WHEN `分组` = '对照组' THEN label_1_ratio ELSE 0 END) AS control_label_1_ratio
            ,MAX(CASE    WHEN `分组` = '实验组' THEN label_1_ratio ELSE 0 END) AS treatment_label_1_ratio
    FROM    (
                SELECT  `策略名称`
                        ,`分组`
                        ,SUM(CASE    WHEN label = 1 THEN 1 ELSE 0 END) * 1.0 / COUNT(*) AS label_1_ratio
                FROM    uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_sample
                WHERE   `分组` IN ('对照组','实验组')
                GROUP BY `策略名称`
                         ,`分组`
            ) t
    GROUP BY `策略名称`
)
,valid_strategies AS 
(
    -- 获取满足所有条件的策略名称
    SELECT  sgc.`策略名称`
    FROM    strategy_group_check sgc
    JOIN    label_ratio lr
    ON      sgc.`策略名称` = lr.`策略名称`
    -- WHERE   lr.control_label_1_ratio <= lr.treatment_label_1_ratio -- 对照组label为1的占比不大于实验组
) -- 最终查询，只保留满足条件的策略名称数据
,
table2 as(
SELECT CASE WHEN 分组='实验组' then 1
          ELSE 0     END AS treatment,
        t1.mbr_id
        ,t1.id
        ,t1.label
        ,t1.mbr_level_name
        ,t1.avg_money
        ,t1.avg_reduce_money
        ,t1.reg_time
        ,t1.bill_count
        ,t1.account_money
        ,t1.bill_count_3
        ,t1.account_money_3
        ,t1.bill_cycle
        ,t1.dissipate_psd
        ,t1.if_silent
        ,t1.if_lower_price
        ,t1.max_account_money
        ,t1.account_money_psd
        ,t1.dish_code
        ,t1.reduce_money
        ,t1.average_reduce_money
        ,t1.bill_pre_pro
        ,t1.reduce_money_pro
        ,t1.max_reduce_money
        ,t1.coupons_count
        ,t1.hx_pro
        ,t1.min_coupons
        ,t1.min_coupons_hx
        ,t1.min_coupons_hx_pro
        ,t1.max_coupons
        ,t1.max_coupons_hx
        ,t1.max_coupons_hx_pro
        ,t1.if_awaken
        ,t1.reduce_money_book_pro
        ,t1.if_silent_1
        ,t1.if_silent_2
        ,t1.last_expense_time
        ,t1.last_m
        ,t1.last_q
        ,t1.last_dw
        ,t1.last_wk
        ,t1.df_last_expense_time
        ,t1.last_city
        ,t1.pro_id
        ,t1.most_fre_m
        ,t1.m_ar_times
        ,t1.most_freq_q
        ,t1.q_ar_times
        ,t1.most_freq_w
        ,t1.w_ar_times
        ,t1.avg_discount
        ,t1.avg_person
        ,t1.median_person
        ,t1.min_account
        ,t1.max_account
        ,t1.median_account
        ,t1.min_reduce
        ,t1.max_reduce
        ,t1.median_reduce
        ,t1.avg_discount_2
        ,t1.avg_per_discount_2
        ,t1.avg_per_account_2
        ,t1.usually_city
        ,t1.usually_city_times
        ,t1.is_qw
        ,t1.send_time_day
        ,t1.one_month_consume_times
        ,t1.one_month_avg_account
        ,t1.one_m_avg_discount
        ,t1.three_month_consume_times
        ,t1.three_month_avg_account
        ,t1.three_m_avg_discount
        ,t1.six_month_consume_times
        ,t1.six_month_avg_account
        ,t1.six_m_avg_discount
        ,t1.one_year_consume_times
        ,t1.one_year_avg_account
        ,t1.one_year_avg_discount
        ,t1.two_year_consume_times
        ,t1.two_y_avg_account
        ,t1.two_y_avg_discount
        ,t1.three_year_consume_times
        ,t1.three_year_avg_account
        ,t1.three_year_avg_discount
FROM    uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_sample t1
JOIN    valid_strategies t2
ON      t1.`策略名称` = t2.`策略名称`)

,
table3 as(
select *,ROW_NUMBER() OVER (PARTITION BY label ORDER BY RAND()) as rank1 from table2
),
table4 as(
    select * from table3 where label=0 and rank1<=20000000
    union all
    select * from table3 where label=1 and rank1<=20000000
)
select * from table4
;
--
select count(1) from uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_sample_sampling;
-- ---
-- SELECT 策略名称,分组,COUNT(1) as 总数,sum(IF(label=1,1,0))/COUNT(1) AS 正率 
-- from uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_sample_sampling GROUP BY 策略名称,分组;
-- --
-- SELECT label,COUNT(1)
-- from uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_sample_sampling GROUP BY label;
-- ---



-- SELECT COUNT(1) from uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812;
-- SELECT COUNT(1) from uat.ai_sale_advertising_b_feature_0714_A;


-- ---
-- SELECT label,COUNT(1) from uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812 GROUP BY label; 
-- --
-- -- select mbr_id,COUNT(1) as one_year_consume_times,AVG(account_money) as one_year_avg_account 
-- -- from edw_prd.dws_mbr_pos_bill_di where ds>='${today_365}' and ds<'${today}' and account_money>0 and discount_rate>80 and is_empl_dining='0' and busi_table_cou>0 GROUP BY mbr_id;
-- -- select mbr_id,COUNT(1) as 3month_consume_times,AVG(account_money) as 3month_avg_account 
-- -- from edw_prd.dws_mbr_pos_bill_di where ds>='${today_90}' and ds<'${today}' and account_money>0 and discount_rate>80 and is_empl_dining='0' and busi_table_cou>0 GROUP BY mbr_id;
-- -- select mbr_id,COUNT(1) as month_consume_times,AVG(account_money) as month_avg_account 
-- -- from edw_prd.dws_mbr_pos_bill_di where ds>='${today_30}' and ds<'${today}' and account_money>0 and discount_rate>80 and is_empl_dining='0' and busi_table_cou>0 GROUP BY mbr_id;
-- -- select mbr_id,COUNT(1) as 6month_consume_times,AVG(account_money) as 6month_avg_account 
-- -- from edw_prd.dws_mbr_pos_bill_di where ds>='${today_180}' and ds<'${today}' and account_money>0 and discount_rate>80 and is_empl_dining='0' and busi_table_cou>0 GROUP BY mbr_id;

-- -- 加入验证数据
-- DROP table if EXISTS uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_valid;
-- create table uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_valid as
-- with table1 as (
-- select a.mbr_id,a.ds,a.id,use_date,sum(if(c.mbr_id is not null,1,0)) as consume_times,if(sum(if(c.mbr_id is not null,1,0))>0,1,0) as label
--  from (select *,replace(cast(date_sub(TO_DATE(ds,'YYYYMMDD'), 1) as STRING ),'-','') as use_date  from uat.ai_sale_advertising_A0812) a
--     left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250401) c
--     on a.mbr_id = c.mbr_id 
--         and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
--         and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
--         GROUP BY a.mbr_id,a.ds,a.id,use_date),
-- table2_sample as (  -- 修改后的table2逻辑
--     SELECT 
--         ds,id,use_date,label,mbr_id,
--         ROW_NUMBER() OVER(PARTITION BY label ORDER BY RAND()) AS rn
--     FROM table1 where id  = '1014513'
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
-- LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v2_1 d2 ON a.mbr_id = d2.mbr_id and d2.ds = a.use_date  and d2.ds in (select use_date from table2 GROUP BY use_date) 

-- ;


-- ---- 
-- SELECT * from uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812;
-- --
-- SELECT id,COUNT(1) from uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812 GROUP BY id;


-- --- uplift 使用同时获取对照组 实验组

-- select id,label,COUNT(1) from(
-- select a.mbr_id,a.ds,a.id,if(sum(if(c.mbr_id is not null,1,0))>0,1,0) as label FROM  uds.ads_cdp_segmentations_detail_di a
-- left JOIN (select * from edw_prd.dws_mbr_pos_bill_di where ds>20250401) c
--     on a.mbr_id = c.mbr_id 
--         and TO_DATE(c.ds,'yyyymmdd')>=TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
--         and  TO_DATE(c.ds,'yyyymmdd')<=DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
--  where (id='1014513' or id = '1014514') and a.ds = '20250704'
--  GROUP BY a.mbr_id,a.ds,a.id) GROUP BY id,label;

-- ----



-- ---
-- DROP table if EXISTS uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_valid;
-- create table uat.ai_sai_sale_advertising_b_feature_0812_Aale_advertising_A0812_valid as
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
-- LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v2_1 d2 ON a.mbr_id = d2.mbr_id and d2.ds = a.use_date  and d2.ds in (select use_date from table2 GROUP BY use_date) 

-- ;

SELECT
    a.filter_config_id AS config_id,
    a.file_name,
    b.algorithm_model_code,
    b.filter_method_type,
    b.filter_ratio,
    c.discount_condition_type,
    c.discount_condition_value,
    c.discount_value,
    c.coupon_type,
    a.batch_num
FROM
    udi.src_cdp_package_filter_queen a
LEFT JOIN
    udi.src_cdp_algorithm_filter_config b
ON
    a.filter_config_id = b.id
LEFT JOIN
    udi.src_cdp_coupon_rule_config c
ON
    a.filter_config_id = c.filter_config_id
WHERE
    a.ds = '2025081417'
    AND b.ds = '2025081417'
    AND c.ds = '2025081417'
    AND a.status = 0
    AND a.filter_date = CONCAT(
        SUBSTR('20250814', 1, 4),
        '-',
        SUBSTR('20250814', 5, 2),
        '-',
        SUBSTR('20250814', 7, 2)
    );