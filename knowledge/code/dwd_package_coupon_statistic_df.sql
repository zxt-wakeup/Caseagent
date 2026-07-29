--odps sql 
--********************************************************************--
--创建时间:2026-06-09 16:06:43
--创建者:黄泽艺-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--
-- drop table if exists alg_prd.dwd_package_coupon_statistic_df;
-- CREATE TABLE IF NOT EXISTS alg_prd.dwd_package_coupon_statistic_df(
--     dish_code STRING COMMENT '菜品编码',

--     coupon_template_cnt BIGINT COMMENT '关联券模板数量',

--     purchase_today BIGINT COMMENT '当日领券数',
--     verify_today BIGINT COMMENT '当日核销数',
--     purchase_today_verified BIGINT COMMENT '当日领取且最终已核销数量',

--     purchase_yesterday BIGINT COMMENT '昨日领券数',
--     verify_yesterday BIGINT COMMENT '昨日核销数',
--     purchase_yesterday_verified BIGINT COMMENT '昨日领取且最终已核销数量',

--     purchase_2d_ago BIGINT COMMENT '前两日领券数',
--     verify_2d_ago BIGINT COMMENT '前两日核销数',
--     purchase_2d_ago_verified BIGINT COMMENT '前两日领取且最终已核销数量',

--     purchase_3d BIGINT COMMENT '近三日领券数',
--     verify_3d BIGINT COMMENT '近三日核销数',
--     purchase_3d_verified BIGINT COMMENT '近三日领取且最终已核销数量',

--     total_verify BIGINT COMMENT '累计核销数量',
--     total_unverify BIGINT COMMENT '累计未核销数量',
--     total_purchase BIGINT COMMENT '累计领取数量',

--     dish_verify_rate DOUBLE COMMENT '菜品整体核销率',

--     today_verify_purchase_ratio DOUBLE COMMENT '当日核销领取比',
--     yesterday_verify_purchase_ratio DOUBLE COMMENT '昨日核销领取比',
--     verify_purchase_ratio_2d_ago DOUBLE COMMENT '前两日核销领取比',
--     verify_purchase_ratio_3d DOUBLE COMMENT '近三日核销领取比',

--     purchase_today_final_verify_rate DOUBLE COMMENT '当日领取券最终核销率',
--     purchase_yesterday_final_verify_rate DOUBLE COMMENT '昨日领取券最终核销率',
--     purchase_2d_ago_final_verify_rate DOUBLE COMMENT '前两日领取券最终核销率',
--     purchase_3d_final_verify_rate DOUBLE COMMENT '近三日领取券最终核销率',

--     max_coupon_verify_rate DOUBLE COMMENT '券模板最大核销率',
--     min_coupon_verify_rate DOUBLE COMMENT '券模板最小核销率',
--     avg_coupon_verify_rate DOUBLE COMMENT '券模板平均核销率',

--     purchase_today_share DOUBLE COMMENT '当日领取占比',
--     verify_today_share DOUBLE COMMENT '当日核销占比',

--     purchase_yesterday_share DOUBLE COMMENT '昨日领取占比',
--     verify_yesterday_share DOUBLE COMMENT '昨日核销占比',

--     purchase_2d_ago_share DOUBLE COMMENT '前两日领取占比',
--     verify_2d_ago_share DOUBLE COMMENT '前两日核销占比',

--     purchase_3d_share DOUBLE COMMENT '近三日领取占比',
--     verify_3d_share DOUBLE COMMENT '近三日核销占比',

--     total_purchase_share DOUBLE COMMENT '累计领取占比',
--     total_verify_share DOUBLE COMMENT '累计核销占比',

--     purchase_today_yesterday_diff BIGINT COMMENT '当日较昨日领取增量',
--     verify_today_yesterday_diff BIGINT COMMENT '当日较昨日核销增量',

--     purchase_today_yesterday_growth DOUBLE COMMENT '当日较昨日领取增长率',
--     verify_today_yesterday_growth DOUBLE COMMENT '当日较昨日核销增长率',

--     purchase_yesterday_2d_growth DOUBLE COMMENT '昨日较前两日领取增长率',
--     verify_yesterday_2d_growth DOUBLE COMMENT '昨日较前两日核销增长率'
-- )
-- COMMENT '套餐券信息统计表'
-- PARTITIONED BY (
--     ds STRING COMMENT '统计日期'
-- )
-- STORED AS aliorc
-- TBLPROPERTIES (
--     'comment'='套餐券信息统计表'
-- );
-- --


INSERT OVERWRITE TABLE  alg_prd.dwd_package_coupon_statistic_df PARTITION(ds = ${bizdate})

with product_dish_map as (
    select distinct
        out_id,
        dish_code,
        ds
    from alg_prd.ads_mbr_marketing_dy_product_info_alg_df
    where ds = ${bizdate}
      and template_type = '兑换券'
      and dish_code is not null
),
coupon_base as (
    select
        template_id,
        replace(substr(dateadd(send_time, -8, 'hh'), 1, 10), '-', '') as purchase_day,
        replace(substr(dateadd(verifi_time, -8, 'hh'), 1, 10), '-', '') as verify_day,
        send_time,
        verifi_time,
        ds,
        is_hx
    from edw_prd.dwd_mbr_new_coupon_record_df a
    where ds = ${bizdate}
      and coupon_name = '单品减至券' and EXISTS (select 1 from product_dish_map b where a.template_id = b.out_id)
),
coupon_agg as (
    select
        template_id,
        ds,

        sum(if(purchase_day = ds, 1, 0)) as purchase_today,
        sum(if(verify_day = ds, 1, 0)) as verify_today,
        sum(if(purchase_day = ds and is_hx = 'Y', 1, 0)) as purchase_today_verified,

        sum(if(purchase_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), 1, 0)) as purchase_yesterday,
        sum(if(verify_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), 1, 0)) as verify_yesterday,
        sum(if(purchase_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd') and is_hx = 'Y', 1, 0)) as purchase_yesterday_verified,

        sum(if(purchase_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), 1, 0)) as purchase_2d_ago,
        sum(if(verify_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), 1, 0)) as verify_2d_ago,
        sum(if(purchase_day = to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd') and is_hx = 'Y', 1, 0)) as purchase_2d_ago_verified,

        sum(if(purchase_day between to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd') and ds, 1, 0)) as purchase_3d,
        sum(if(verify_day between to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd') and ds, 1, 0)) as verify_3d,
        sum(if(purchase_day between to_char(dateadd(to_date(ds, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd') and ds and is_hx = 'Y', 1, 0)) as purchase_3d_verified,

        sum(if(is_hx = 'Y', 1, 0)) as count_veri,
        sum(if(is_hx = 'N', 1, 0)) as count_no_veri,
        count(1) as total_purchase
    from coupon_base
    group by template_id, ds
),
dish_coupon as (
    select
        m.dish_code,
        c.template_id,
        c.ds,

        c.purchase_today,
        c.verify_today,
        c.purchase_today_verified,

        c.purchase_yesterday,
        c.verify_yesterday,
        c.purchase_yesterday_verified,

        c.purchase_2d_ago,
        c.verify_2d_ago,
        c.purchase_2d_ago_verified,

        c.purchase_3d,
        c.verify_3d,
        c.purchase_3d_verified,

        c.count_veri,
        c.count_no_veri,
        c.total_purchase,
        round(c.count_veri / nullif(c.total_purchase, 0), 4) as coupon_verify_rate
    from coupon_agg c
    left join product_dish_map m
      on c.template_id = m.out_id
     and c.ds = m.ds
),
dish_agg as (
    select
        dish_code,
        ds,
        count(distinct template_id) as coupon_template_cnt,

        sum(purchase_today) as purchase_today,
        sum(verify_today) as verify_today,
        sum(purchase_today_verified) as purchase_today_verified,

        sum(purchase_yesterday) as purchase_yesterday,
        sum(verify_yesterday) as verify_yesterday,
        sum(purchase_yesterday_verified) as purchase_yesterday_verified,

        sum(purchase_2d_ago) as purchase_2d_ago,
        sum(verify_2d_ago) as verify_2d_ago,
        sum(purchase_2d_ago_verified) as purchase_2d_ago_verified,

        sum(purchase_3d) as purchase_3d,
        sum(verify_3d) as verify_3d,
        sum(purchase_3d_verified) as purchase_3d_verified,

        sum(count_veri) as total_verify,
        sum(count_no_veri) as total_unverify,
        sum(total_purchase) as total_purchase,

        round(sum(count_veri) / nullif(sum(total_purchase), 0), 4) as dish_verify_rate,

        round(sum(verify_today) / nullif(sum(purchase_today), 0), 4) as today_verify_purchase_ratio,
        round(sum(verify_yesterday) / nullif(sum(purchase_yesterday), 0), 4) as yesterday_verify_purchase_ratio,
        round(sum(verify_2d_ago) / nullif(sum(purchase_2d_ago), 0), 4) as verify_purchase_ratio_2d_ago,
        round(sum(verify_3d) / nullif(sum(purchase_3d), 0), 4) as verify_purchase_ratio_3d,

        round(sum(purchase_today_verified) / nullif(sum(purchase_today), 0), 4) as purchase_today_final_verify_rate,
        round(sum(purchase_yesterday_verified) / nullif(sum(purchase_yesterday), 0), 4) as purchase_yesterday_final_verify_rate,
        round(sum(purchase_2d_ago_verified) / nullif(sum(purchase_2d_ago), 0), 4) as purchase_2d_ago_final_verify_rate,
        round(sum(purchase_3d_verified) / nullif(sum(purchase_3d), 0), 4) as purchase_3d_final_verify_rate,

        max(coupon_verify_rate) as max_coupon_verify_rate,
        min(coupon_verify_rate) as min_coupon_verify_rate,
        round(avg(coupon_verify_rate), 4) as avg_coupon_verify_rate
    from dish_coupon
    group by dish_code, ds
),
overall_agg as (
    select
        ds,

        sum(purchase_today) as overall_purchase_today,
        sum(verify_today) as overall_verify_today,

        sum(purchase_yesterday) as overall_purchase_yesterday,
        sum(verify_yesterday) as overall_verify_yesterday,

        sum(purchase_2d_ago) as overall_purchase_2d_ago,
        sum(verify_2d_ago) as overall_verify_2d_ago,

        sum(purchase_3d) as overall_purchase_3d,
        sum(verify_3d) as overall_verify_3d,

        sum(total_purchase) as overall_total_purchase,
        sum(total_verify) as overall_total_verify
    from dish_agg
    group by ds
)
select
     dish_code,
    coupon_template_cnt,
    purchase_today,
    verify_today,
    purchase_today_verified,
    purchase_yesterday,
    verify_yesterday,
    purchase_yesterday_verified,
    purchase_2d_ago,
    verify_2d_ago,
    purchase_2d_ago_verified,
    purchase_3d,
    verify_3d,
    purchase_3d_verified,
    total_verify,
    total_unverify,
    total_purchase,
    dish_verify_rate,
    today_verify_purchase_ratio,
    yesterday_verify_purchase_ratio,
    verify_purchase_ratio_2d_ago,
    verify_purchase_ratio_3d,
    purchase_today_final_verify_rate,
    purchase_yesterday_final_verify_rate,
    purchase_2d_ago_final_verify_rate,
    purchase_3d_final_verify_rate,
    max_coupon_verify_rate,
    min_coupon_verify_rate,
    avg_coupon_verify_rate,

    round(d.purchase_today / nullif(o.overall_purchase_today, 0), 4) as purchase_today_share,
    round(d.verify_today / nullif(o.overall_verify_today, 0), 4) as verify_today_share,

    round(d.purchase_yesterday / nullif(o.overall_purchase_yesterday, 0), 4) as purchase_yesterday_share,
    round(d.verify_yesterday / nullif(o.overall_verify_yesterday, 0), 4) as verify_yesterday_share,

    round(d.purchase_2d_ago / nullif(o.overall_purchase_2d_ago, 0), 4) as purchase_2d_ago_share,
    round(d.verify_2d_ago / nullif(o.overall_verify_2d_ago, 0), 4) as verify_2d_ago_share,

    round(d.purchase_3d / nullif(o.overall_purchase_3d, 0), 4) as purchase_3d_share,
    round(d.verify_3d / nullif(o.overall_verify_3d, 0), 4) as verify_3d_share,

    round(d.total_purchase / nullif(o.overall_total_purchase, 0), 4) as total_purchase_share,
    round(d.total_verify / nullif(o.overall_total_verify, 0), 4) as total_verify_share,

    d.purchase_today - d.purchase_yesterday as purchase_today_yesterday_diff,
    d.verify_today - d.verify_yesterday as verify_today_yesterday_diff,

    round(d.purchase_today / nullif(d.purchase_yesterday, 0) - 1, 4) as purchase_today_yesterday_growth,
    round(d.verify_today / nullif(d.verify_yesterday, 0) - 1, 4) as verify_today_yesterday_growth,

    round(d.purchase_yesterday / nullif(d.purchase_2d_ago, 0) - 1, 4) as purchase_yesterday_2d_growth,
    round(d.verify_yesterday / nullif(d.verify_2d_ago, 0) - 1, 4) as verify_yesterday_2d_growth

from dish_agg d
left join overall_agg o
  on d.ds = o.ds
order by d.total_purchase desc
;

-- ---
-- SELECT
--   dish_code,
--   coupon_template_cnt,
--   purchase_today,
--   verify_today,
--   purchase_today_verified,
--   purchase_yesterday,
--   verify_yesterday,
--   purchase_yesterday_verified,
--   purchase_2d_ago,
--   verify_2d_ago,
--   purchase_2d_ago_verified,
--   purchase_3d,
--   verify_3d,
--   purchase_3d_verified,
--   total_verify,
--   total_unverify,
--   total_purchase,
--   dish_verify_rate,
--   today_verify_purchase_ratio,
--   yesterday_verify_purchase_ratio,
--   verify_purchase_ratio_2d_ago,
--   verify_purchase_ratio_3d,
--   purchase_today_final_verify_rate,
--   purchase_yesterday_final_verify_rate,
--   purchase_2d_ago_final_verify_rate,
--   purchase_3d_final_verify_rate,
--   max_coupon_verify_rate,
--   min_coupon_verify_rate,
--   avg_coupon_verify_rate,
--   purchase_today_share,
--   verify_today_share,
--   purchase_yesterday_share,
--   verify_yesterday_share,
--   purchase_2d_ago_share,
--   verify_2d_ago_share,
--   purchase_3d_share,
--   verify_3d_share,
--   total_purchase_share,
--   total_verify_share,
--   purchase_today_yesterday_diff,
--   verify_today_yesterday_diff,
--   purchase_today_yesterday_growth,
--   verify_today_yesterday_growth,
--   purchase_yesterday_2d_growth,
--   verify_yesterday_2d_growth,
--   ds
--  FROM alg_prd.dwd_package_coupon_statistic_df
--  WHERE ds = '20260608';