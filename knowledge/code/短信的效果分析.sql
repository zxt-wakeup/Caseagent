-- 首先业务给的50万对比业务自留的50万，其次，
-- 1010362-----人工实验50w
-- 1010380-----算法15w 1010364取出来的
-- 1010363-----对照组
drop table if exists uat.intellgient_send_coupon_1;
create table uat.intellgient_send_coupon_1 as
WITH   experiment_50w as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM udi.src_cdp_segmentations_detail_di_new
        WHERE s_id IN (1010364) and ds =20250214
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
 touch_15w as (
    SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM udi.src_cdp_segmentations_detail_di_new
        WHERE s_id IN (1010380) and ds =20250215
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),
    
contrast_50w as (
        SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM udi.src_cdp_segmentations_detail_di_new
        WHERE s_id IN (1010363) and ds =20250214
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id),

business_experiment_50w as (
        SELECT mbr_id from(
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id
    FROM (
        SELECT id, mbr_id,ds
        FROM udi.src_cdp_segmentations_detail_di_new
        WHERE s_id IN (1010362) and ds =20250214
    ) a
    LEFT JOIN (
        SELECT mbr_id, unionid
        FROM cmdm.dim_mbr_private_basic
        WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
        GROUP BY mbr_id, unionid
    ) b ON a.mbr_id = b.unionid) GROUP BY mbr_id)
select mbr_id,'touch_15w' as source from touch_15w
union
select mbr_id,'exp_no_touch_35w' source from (select mbr_id from experiment_50w where mbr_id not in (select mbr_id from touch_15w))
UNION 
select mbr_id,'exp_50w' source from experiment_50w
union
select mbr_id,'contrast_50w' source from contrast_50w
union
select mbr_id,'business_experiment_50w' source from business_experiment_50w;

---
select source,count(1) from uat.intellgient_send_coupon_1 GROUP BY source;


-- 我们50万过滤之后的15万和业务对照50万按照我们模型过滤下看看
---
drop table uat.intellgient_send_coupon_feature_2;
CREATE table uat.intellgient_send_coupon_feature_2 as 
SELECT a.mbr_id,a.source,      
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
  d.city_name,
  d.province_name,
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
  d.usually_city,
  d.usually_city_times,
  d.is_qw,
  if(e1.mbr_id is not null,1,0) as if_consume_near_week
   from uat.intellgient_send_coupon_1  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds = ${bizdate}
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = ${bizdate}
left join (select mbr_id from edw_prd.dws_mbr_pos_bill_di WHERE ds>=20250214 and ds<=20250228 GROUP BY mbr_id) e1 on a.mbr_id = e1.mbr_id
where c.is_stu is null and c.is_emp is null and c.is_hkh=0;
---
select source,sum(if_consume_near_week)/COUNT(1) as 召回率 from uat.intellgient_send_coupon_feature_2 GROUP BY source;
--
select source,avg(reduce_money),avg(avg_reduce_money),avg(account_money),avg(bill_cycle),avg(bill_count) 
from uat.intellgient_send_coupon_feature_2 GROUP BY source;


---
SELECT 
    source AS source,
    -- 用户基础属性
    AVG(mbr_level_name)AS avg_mbr_level,
    ROUND(SUM(IF(mbr_level_name=1,1,0))/COUNT(1), 7) AS 红海占比,
    ROUND(SUM(IF(mbr_level_name=2,1,0))/COUNT(1), 7) AS 银海占比,
    ROUND(SUM(IF(mbr_level_name=3,1,0))/COUNT(1), 7) AS 金海占比,
    ROUND(SUM(IF(mbr_level_name=4,1,0))/COUNT(1), 7) AS 黑海占比,
    -- 消费能力特征
    ROUND(AVG(CAST(reg_time AS DOUBLE)), 3) AS 平均会员时长,
    ROUND(AVG(CAST(bill_count AS DOUBLE)), 3) AS 平均消费单数,
    ROUND(AVG(account_money), 3) AS 平均总消费金额,
    ROUND(AVG(avg_money), 3) AS 平均单价,
    -- 近期活跃特征
    ROUND(AVG(CAST(bill_count_3 AS DOUBLE)), 3) AS 近期消费单数,
    ROUND(AVG(account_money_3), 3) AS 近期平均消费金额,
    ROUND(AVG(IF_consume_near_week), 6) AS 发券后消费情况一周,
    -- 优惠敏感特征
    ROUND(AVG(reduce_money), 3) AS 平均优惠金额,
    ROUND(AVG(average_reduce_money), 3) AS 平均优惠占比,
    ROUND(AVG(hx_pro), 3) AS 平均券核销比例,
    -- 沉默风险特征
    ROUND(AVG(CASE WHEN if_silent = '是' THEN 1 ELSE 0 END), 3) AS 平均沉默率,
    ROUND(AVG(df_last_expense_time), 3) AS 平均距离上次消费天数,
    -- 发券核销特征
    ROUND(AVG(coupons_count), 3) AS 平均发券数量,
    ROUND(AVG(min_coupons_hx_pro), 3) AS 小券核销比例,
    ROUND(AVG(max_coupons_hx_pro), 3) AS 大全核销比例

FROM uat.intellgient_send_coupon_feature_2
GROUP BY source;

---
WITH mbr_gp AS (
    SELECT 
        source,
        COUNT(1) AS 总人数 
    FROM uat.intellgient_send_coupon_1 
    GROUP BY source
),
pos_bill AS (
    SELECT 
        a.source,
        c.总人数,
        ROUND(CAST(COUNT(DISTINCT b.mbr_id) AS DOUBLE), 3) AS 出单人数,  -- 去重计数后保留3位小数
        ROUND(CAST(SUM(IF(b.mbr_id IS NOT NULL, 1, 0)) AS DOUBLE), 3) AS 出单量,
        ROUND(SUM(actual_bill_money), 3) AS 总实收,
        ROUND(SUM(bill_origin_money - actual_bill_money), 3) AS 总优惠,
        ROUND(AVG(actual_bill_money), 3) AS 桌均实收,
        ROUND(AVG(bill_origin_money - actual_bill_money), 3) AS 桌均优惠,
        ROUND(AVG(actual_bill_money) / AVG(bill_origin_money - actual_bill_money), 3) AS 桌ROI,
        NULL AS 桌增量ROI,  -- 保持NULL原值
        ROUND(SUM(actual_bill_money) / c.总人数, 3) AS 人均实收,
        ROUND(SUM(bill_origin_money - actual_bill_money) / c.总人数, 3) AS 人均优惠,
        ROUND(
            (SUM(actual_bill_money) / c.总人数) / 
            (SUM(bill_origin_money - actual_bill_money) / c.总人数), 
            3
        ) AS 人ROI,
        NULL AS 人增量ROI,  -- 保持NULL原值
        round(COUNT(1) / c.总人数,6) AS 召回率,  -- 唯一不四舍五入的字段
        ROUND(500000 * (COUNT(1) / c.总人数), 3) AS 理论召回
    FROM uat.intellgient_send_coupon_1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b 
        ON a.mbr_id = b.mbr_id
    LEFT JOIN mbr_gp c 
        ON a.source = c.source
    WHERE 
        b.ds >= '20250214'  -- 明确日期字符串格式
        AND b.ds <= '20250228'  
        AND b.mbr_id IS NOT NULL  
    GROUP BY a.source, c.总人数
)
SELECT * FROM pos_bill;

select * from uat.intellgient_send_coupon_1;

--
WITH mbr1 as (
    SELECT
        mbr_id,
        mbr_type,
        phone_number,
        ds,
        'effect' as source
        FROM volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon
        WHERE ds = '20250106' 
),
mbr_gp AS (
    SELECT 
        'effect' as source,
        COUNT(1) AS 总人数 
    FROM mbr1
),
pos_bill AS (
    SELECT 
        a.source,
        c.总人数,
        ROUND(CAST(COUNT(DISTINCT b.mbr_id) AS DOUBLE), 3) AS 出单人数,  -- 去重计数后保留3位小数
        ROUND(CAST(SUM(IF(b.mbr_id IS NOT NULL, 1, 0)) AS DOUBLE), 3) AS 出单量,
        ROUND(SUM(actual_bill_money), 3) AS 总实收,
        ROUND(SUM(bill_origin_money - actual_bill_money), 3) AS 总优惠,
        ROUND(AVG(actual_bill_money), 3) AS 桌均实收,
        ROUND(AVG(bill_origin_money - actual_bill_money), 3) AS 桌均优惠,
        ROUND(AVG(actual_bill_money) / AVG(bill_origin_money - actual_bill_money), 3) AS 桌ROI,
        NULL AS 桌增量ROI,  -- 保持NULL原值
        ROUND(SUM(actual_bill_money) / c.总人数, 3) AS 人均实收,
        ROUND(SUM(bill_origin_money - actual_bill_money) / c.总人数, 3) AS 人均优惠,
        ROUND(
            (SUM(actual_bill_money) / c.总人数) / 
            (SUM(bill_origin_money - actual_bill_money) / c.总人数), 
            3
        ) AS 人ROI,
        NULL AS 人增量ROI,  -- 保持NULL原值
        round(COUNT(1) / c.总人数,6) AS 召回率,  -- 唯一不四舍五入的字段
        ROUND(500000 * (COUNT(1) / c.总人数), 3) AS 理论召回
    FROM mbr1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b 
        ON a.mbr_id = b.mbr_id
    LEFT JOIN mbr_gp c 
        ON a.source = c.source
    WHERE 
        b.ds >= '20250214'  -- 明确日期字符串格式
        AND b.ds <= '20250228'  
        AND b.mbr_id IS NOT NULL  
    GROUP BY a.source, c.总人数
)
SELECT * FROM pos_bill;



--- 看下1.7号的特征分布
drop table uat.intellgient_send_coupon_feature_0107;
CREATE table uat.intellgient_send_coupon_feature_0107 as 
SELECT a.mbr_id,a.source,      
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
  d.city_name,
  d.province_name,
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
  d.usually_city,
  d.usually_city_times,
  d.is_qw,
  if(e1.mbr_id is not null,1,0) as if_consume_near_week
   from (select mbr_id,
                mbr_type,
                phone_number,
                ds,
                'effect' as source
                FROM volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon
                WHERE ds = '20250106' )  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id and c.ds =20250106
LEFT JOIN alg_prd.dwd_mbr_marketing_model_feature_v1_df d ON a.mbr_id = d.mbr_id and d.ds = 20250106
left join (select mbr_id from edw_prd.dws_mbr_pos_bill_di WHERE ds>=20250108 and ds<=20250122 GROUP BY mbr_id) e1 on a.mbr_id = e1.mbr_id
where c.is_stu is null and c.is_emp is null and c.is_hkh=0;
---
-- select source,sum(if_consume_near_week)/COUNT(1) as 召回率 from uat.intellgient_send_coupon_feature_0107 GROUP BY source;
-- --
-- select source,avg(reduce_money),avg(avg_reduce_money),avg(account_money),avg(bill_cycle),avg(bill_count) 
-- from uat.intellgient_send_coupon_feature_0107 GROUP BY source;


---
SELECT 
    source AS source,
    -- 用户基础属性
    ROUND(SUM(IF(mbr_level_name=1,1,0))/COUNT(1), 7) AS 红海占比,
    ROUND(SUM(IF(mbr_level_name=2,1,0))/COUNT(1), 7) AS 银海占比,
    ROUND(SUM(IF(mbr_level_name=3,1,0))/COUNT(1), 7) AS 金海占比,
    ROUND(SUM(IF(mbr_level_name=4,1,0))/COUNT(1), 7) AS 黑海占比,
    -- 消费能力特征
    ROUND(AVG(CAST(reg_time AS DOUBLE)), 3) AS 平均会员时长,
    ROUND(AVG(CAST(bill_count AS DOUBLE)), 3) AS 平均消费单数,
    ROUND(AVG(account_money), 3) AS 平均总消费金额,
    ROUND(AVG(avg_money), 3) AS 平均单价,
    -- 近期活跃特征
    ROUND(AVG(CAST(bill_count_3 AS DOUBLE)), 3) AS 近期消费单数,
    ROUND(AVG(account_money_3), 3) AS 近期平均消费金额,
    ROUND(AVG(IF_consume_near_week), 6) AS 发券后消费情况一周,
    -- 优惠敏感特征
    ROUND(AVG(reduce_money), 3) AS 平均优惠金额,
    ROUND(AVG(average_reduce_money), 3) AS 平均优惠占比,
    ROUND(AVG(hx_pro), 3) AS 平均券核销比例,
    -- 沉默风险特征
    ROUND(AVG(CASE WHEN if_silent = '是' THEN 1 ELSE 0 END), 3) AS 平均沉默率,
    ROUND(AVG(df_last_expense_time), 3) AS 平均距离上次消费天数,
    -- 发券核销特征
    ROUND(AVG(coupons_count), 3) AS 平均发券数量,
    ROUND(AVG(min_coupons_hx_pro), 3) AS 小券核销比例,
    ROUND(AVG(max_coupons_hx_pro), 3) AS 大全核销比例

FROM uat.intellgient_send_coupon_feature_0107
GROUP BY source;

---
WITH mbr_gp AS (
    SELECT 
        source,
        COUNT(1) AS 总人数 
    FROM uat.intellgient_send_coupon_1 
    GROUP BY source
),
pos_bill AS (
    SELECT 
        a.source,
        c.总人数,
        ROUND(CAST(COUNT(DISTINCT b.mbr_id) AS DOUBLE), 3) AS 出单人数,  -- 去重计数后保留3位小数
        ROUND(CAST(SUM(IF(b.mbr_id IS NOT NULL, 1, 0)) AS DOUBLE), 3) AS 出单量,
        ROUND(SUM(actual_bill_money), 3) AS 总实收,
        ROUND(SUM(bill_origin_money - actual_bill_money), 3) AS 总优惠,
        ROUND(AVG(actual_bill_money), 3) AS 桌均实收,
        ROUND(AVG(bill_origin_money - actual_bill_money), 3) AS 桌均优惠,
        ROUND(AVG(actual_bill_money) / AVG(bill_origin_money - actual_bill_money), 3) AS 桌ROI,
        NULL AS 桌增量ROI,  -- 保持NULL原值
        ROUND(SUM(actual_bill_money) / c.总人数, 3) AS 人均实收,
        ROUND(SUM(bill_origin_money - actual_bill_money) / c.总人数, 3) AS 人均优惠,
        ROUND(
            (SUM(actual_bill_money) / c.总人数) / 
            (SUM(bill_origin_money - actual_bill_money) / c.总人数), 
            3
        ) AS 人ROI,
        NULL AS 人增量ROI,  -- 保持NULL原值
        round(COUNT(1) / c.总人数,6) AS 召回率,  -- 唯一不四舍五入的字段
        ROUND(500000 * (COUNT(1) / c.总人数), 3) AS 理论召回
    FROM uat.intellgient_send_coupon_1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b 
        ON a.mbr_id = b.mbr_id
    LEFT JOIN mbr_gp c 
        ON a.source = c.source
    WHERE 
        b.ds >= '20250214'  -- 明确日期字符串格式
        AND b.ds <= '20250228'  
        AND b.mbr_id IS NOT NULL  
    GROUP BY a.source, c.总人数
)
SELECT * FROM pos_bill;

select * from uat.intellgient_send_coupon_1;

--
WITH mbr1 as (
    SELECT
        mbr_id,
        mbr_type,
        phone_number,
        ds,
        'effect' as source
        FROM volce_cdp.ads_algo_mbr_coupon_type_p3_message_coupon
        WHERE ds = '20250106' 
),
mbr_gp AS (
    SELECT 
        'effect' as source,
        COUNT(1) AS 总人数 
    FROM mbr1
),
pos_bill AS (
    SELECT 
        a.source,
        c.总人数,
        ROUND(CAST(COUNT(DISTINCT b.mbr_id) AS DOUBLE), 3) AS 出单人数,  -- 去重计数后保留3位小数
        ROUND(CAST(SUM(IF(b.mbr_id IS NOT NULL, 1, 0)) AS DOUBLE), 3) AS 出单量,
        ROUND(SUM(actual_bill_money), 3) AS 总实收,
        ROUND(SUM(bill_origin_money - actual_bill_money), 3) AS 总优惠,
        ROUND(AVG(actual_bill_money), 3) AS 桌均实收,
        ROUND(AVG(bill_origin_money - actual_bill_money), 3) AS 桌均优惠,
        ROUND(AVG(actual_bill_money) / AVG(bill_origin_money - actual_bill_money), 3) AS 桌ROI,
        NULL AS 桌增量ROI,  -- 保持NULL原值
        ROUND(SUM(actual_bill_money) / c.总人数, 3) AS 人均实收,
        ROUND(SUM(bill_origin_money - actual_bill_money) / c.总人数, 3) AS 人均优惠,
        ROUND(
            (SUM(actual_bill_money) / c.总人数) / 
            (SUM(bill_origin_money - actual_bill_money) / c.总人数), 
            3
        ) AS 人ROI,
        NULL AS 人增量ROI,  -- 保持NULL原值
        round(COUNT(1) / c.总人数,6) AS 召回率,  -- 唯一不四舍五入的字段
        ROUND(500000 * (COUNT(1) / c.总人数), 3) AS 理论召回
    FROM mbr1 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b 
        ON a.mbr_id = b.mbr_id
    LEFT JOIN mbr_gp c 
        ON a.source = c.source
    WHERE 
        b.ds >= '20250214'  -- 明确日期字符串格式
        AND b.ds <= '20250228'  
        AND b.mbr_id IS NOT NULL  
    GROUP BY a.source, c.总人数
)
SELECT * FROM pos_bill;