--odps sql 
--********************************************************************--
--创建时间:2025-05-19 16:01:18
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT 
  rule_code,count(DISTINCT member_id)
FROM alg_prd.ads_alg_anticheat_crm_black_record_df t1 
LEFT JOIN (
    SELECT mbr_id, busi_date,
        replace(SUBSTRING(busi_date,1,10),'-','') AS busi_dt,
        count(distinct pos_id) AS pos_cnt,
        sum(discount_money) AS discount_money
        FROM edw_prd.dwt_mbr_discount_money_detail_mi_analysis
        WHERE ms >= '202501'  -- 确保包含 2024-12
        AND mbr_id IS NOT NULL
        AND (
        one_discount_type = '门店行为优惠'  -- 门店手动优惠
        OR (one_discount_type = '公司行为优惠' AND two_discount_type = '捞币兑换')  -- 积分券
        OR (one_discount_type = '公司行为优惠' AND two_discount_type NOT IN ('会员权益', '其他', '私域', '精准投放', '捞币兑换', '其他'))  -- 现金券
        OR (one_discount_type = '公司行为优惠' AND two_discount_type IN ('会员权益', '其他', '私域', '精准投放'))  -- 权益券
        )
        GROUP BY mbr_id, busi_date, replace(SUBSTRING(busi_date,1,10),'-','')
)
WHERE ds = '${bizdate}' AND rule_code in (
    'fr100140','fr100141','fr100142','fr100143','fr100144',
    'fr100139'
)
GROUP BY rule_code



SELECT 
    code,gmt_create,
    TO_CHAR(gmt_create,'yyyymmdd') dt,
    count(DISTINCT member_id)
FROM udi.src_crm_black_record_df 
WHERE ds = '${bizdate}' AND code in (
    'fr100140','fr100141','fr100142','fr100143',
    'fr100139'
) GROUP BY code,TO_CHAR(gmt_create,'yyyymmdd')

SELECT key
FROM 
alg_prd.dws_anticheat_rule_hi t1 
LEFT ANTI JOIN 
(select *  from udi.src_crm_black_record_df
WHERE ds = '${bizdate}' and TO_CHAR(expire_time,'yyyymmdd')>'20250424' and TO_CHAR(gmt_create,'yyyymmdd')<'20250424'
and code like '%fr%'
) t2 ON t1.key=t2.member_id 
WHERE t1.ds >= '20250301' and t1.ds<'20250521' and hh=24 and t1.type="mbr" and rule_code='fr100141' and execute_code=3
GROUP BY t1.key



WITH black as (
    SELECT 
        member_id,gmt_create,
        code,
        TO_CHAR(gmt_create,'yyyymmdd') gmt_dt,
        DATEDIFF(expire_time,gmt_create) AS ban_days
    FROM udi.src_crm_black_record_df 
    WHERE ds = '${bizdate}' AND code in (
        'fr100140','fr100141','fr100142','fr100143',
        'fr100139'
    ) 
)
,mbr_bill as (
    SELECT mbr_id, busi_date,
    replace(SUBSTRING(busi_date,1,10),'-','') AS busi_dt,
    count(distinct pos_id) AS pos_cnt,
    sum(discount_money) AS discount_money
    FROM edw_prd.dwt_mbr_discount_money_detail_mi_analysis
    WHERE ms >= '202405'  -- 确保包含 2024-12
    AND mbr_id IS NOT NULL
    AND (
    one_discount_type = '门店行为优惠'  -- 门店手动优惠
    OR (one_discount_type = '公司行为优惠' AND two_discount_type = '捞币兑换')  -- 积分券
    OR (one_discount_type = '公司行为优惠' AND two_discount_type NOT IN ('会员权益', '其他', '私域', '精准投放', '捞币兑换', '其他'))  -- 现金券
    OR (one_discount_type = '公司行为优惠' AND two_discount_type IN ('会员权益', '其他', '私域', '精准投放'))  -- 权益券
    )
    GROUP BY mbr_id, busi_date, replace(SUBSTRING(busi_date,1,10),'-','')
)
SELECT 
    code,gmt_dt,
    COUNT(DISTINCT member_id) user_cnt,
    sum(t2.discount_money) discount_money
FROM black t1 
LEFT JOIN mbr_bill AS t2
ON t1.member_id = t2.mbr_id
AND t1.gmt_dt >= t2.busi_dt
AND t2.busi_date >= dateadd(t1.gmt_create,-t1.ban_days,'dd')
GROUP BY code,gmt_dt








--黑产_月_黑产止损_普通会员
WITH
    day_detail      as (
        select
        to_date(cur_day,'yyyy-mm-dd') as cur_day
        , case
        when week_day >= 4 then week_day -4
        else week_day+3
        end week_end_2

        from cmdm.dim_pub_day
        where ys <= 2025 and ys >=2024
    ),
    2025_day_detail as (
        select to_char(cur_day, 'yyyymmdd') cur_day
        ,      week_end_2
        ,      concat(
            case when to_char(cur_day, 'yyyymmdd') between 20240101 and 20240104 then 20240101
                 else  to_char(dateadd(cur_day, 0 - week_end_2, 'dd'), 'yyyymmdd') end,'-',
            to_char(dateadd(cur_day, 6 - week_end_2, 'dd'), 'yyyymmdd')) as date_range
        from day_detail

    ),
    fj              AS
    (
        select  t1.*
        ,t2.date_range as gmt_month
        from
        (SELECT  type, code, member_id AS mbr_id, gmt_create, expire_time,
                 if(replace(SUBSTRING(expire_time,1,10),'-','')='20991231',1,0) AS is_permanent_ban,
                 DATEDIFF(expire_time,gmt_create) AS ban_days
        FROM udi.src_crm_black_record_df
        WHERE ds='${bizdate}'
        AND (code like '%crm_freeze%' OR code like 'fr%')
        AND if(replace(SUBSTRING(expire_time,1,10),'-','')='20991231',1,0) = 0
        AND replace(SUBSTRING(gmt_create,1,10),'-','') >= '20241227'
        ) AS t1
        LEFT JOIN
        (
            select *,replace(cur_day,'-','') AS dt from
            2025_day_detail
        ) AS t2
        ON t2.dt=replace(SUBSTRING(gmt_create,1,10),'-','')
    ),

    mbr_fj AS
    (
        SELECT mbr_id, code, gmt_month,
        concat_ws(',', collect_list(code)) AS code_list,
        min(gmt_create) AS gmt_create,
        max(expire_time) AS expire_time,
        collect_list(gmt_create) AS gmt_create_list,
        collect_list(expire_time) AS expire_time_list
        FROM fj
        GROUP BY mbr_id, code, gmt_month
    ),
    mbr_fj_data AS
    (
        SELECT mbr_id,
        CASE
            WHEN code like '%crm_freeze%' THEN '人工封禁'
            WHEN code like 'fr%' THEN '系统封禁'
            END AS fj_type,
        code, gmt_month,
        replace(SUBSTRING(gmt_create,1,10),'-','') AS gmt_dt,
        gmt_create, expire_time,
        DATEDIFF(expire_time,gmt_create) AS ban_days
        FROM mbr_fj
    ),
    mbr_bill AS
    (
        SELECT mbr_id, busi_date,
        replace(SUBSTRING(busi_date,1,10),'-','') AS busi_dt,
        count(distinct pos_id) AS pos_cnt,
        sum(discount_money) AS discount_money
        FROM edw_prd.dwt_mbr_discount_money_detail_mi_analysis
        WHERE ms >= '202312'  -- 确保包含 2024-12
        AND ms <= '202501'  -- 确保包含 2025-01
        AND mbr_id IS NOT NULL
        AND (
        one_discount_type = '门店行为优惠'  -- 门店手动优惠
        OR (one_discount_type = '公司行为优惠' AND two_discount_type = '捞币兑换')  -- 积分券
        OR (one_discount_type = '公司行为优惠' AND two_discount_type NOT IN ('会员权益', '其他', '私域', '精准投放', '捞币兑换', '其他'))  -- 现金券
        OR (one_discount_type = '公司行为优惠' AND two_discount_type IN ('会员权益', '其他', '私域', '精准投放'))  -- 权益券
        )
        GROUP BY mbr_id, busi_date, replace(SUBSTRING(busi_date,1,10),'-','')
    ),
    mbr_hc_sum AS
    (
        SELECT t1.gmt_month, t1.mbr_id, t1.fj_type, t1.gmt_dt,
        dateadd(t1.gmt_create,-t1.ban_days,'dd') AS fj_gmt_n_dt,
        t1.gmt_create, t1.expire_time, t1.ban_days,
        t2.busi_dt, t2.busi_date, t2.pos_cnt, t2.discount_money
        FROM mbr_fj_data AS t1
        LEFT JOIN mbr_bill AS t2
        ON t1.mbr_id = t2.mbr_id
        AND t1.gmt_dt >= t2.busi_dt
        AND t2.busi_date >= dateadd(t1.gmt_create,-t1.ban_days,'dd')
--        AND t1.gmt_dt <= '20250116'  -- 避免丢失 1 月 10 日之后的数据
    )
SELECT gmt_month AS 月份,
       fj_type AS 封禁类型,
       count(distinct mbr_id) AS 封禁用户数,
       sum(pos_cnt) AS 封禁用户被冻结前订单总数,
       sum(discount_money) AS 封禁用户总止损金额
FROM mbr_hc_sum
GROUP BY gmt_month, fj_type;