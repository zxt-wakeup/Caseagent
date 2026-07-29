
WITH ai_sale_advertising_A0922 AS (
        SELECT  
            mbr_id,
            20251212 as ds,
            id
        FROM (
            SELECT  
                a.id,
                COALESCE(b.mbr_id, a.mbr_id) AS mbr_id, -- 优先取关联后的mbr_id
                a.ds
            FROM (
                SELECT  
                    di.id,
                    di.mbr_id,
                    di.ds
                FROM udi.ods_cdp_segmentations_detail_di_new di
                WHERE di.ds = 20260101
                    AND di.id IN (1021499,
                                1021500,
                                1021501,
                                1021502,
                                1021503,
                                1021504,
                                1021505,
                                1021506
                                    )
            ) a
            LEFT JOIN (
                SELECT  
                    mbr_id,
                    unionid
                FROM cmdm.dim_mbr_private_basic
                WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
                GROUP BY mbr_id, unionid -- 确保唯一性
            ) b ON a.mbr_id = b.unionid
        ) 
        GROUP BY mbr_id, ds, id
    ),
    table2 as (
        select a.id,if(b.bill_count>5,6,b.bill_count) AS bill_count_bins ,avg(b.df_last_expense_time) as df_last_expense_time_avg,avg(bill_count) as bill_count_avg ,
                    AVG(bill_count_3) as bill_count_3_avg,
                    avg(bill_cycle) as bill_cycle_avg,
                    avg(if_silent) as if_silent_avg,
                    avg(reduce_money_pro) as reduce_money_pro_avg,
                    avg(average_reduce_money) as average_reduce_money_avg, 
                    avg(one_year_consume_times) as one_year_consume_times_avg,
                    avg(one_year_avg_discount) as one_year_avg_discount_avg,
                    avg(six_month_consume_times) as six_month_consume_times_avg
        from ai_sale_advertising_A0922 a
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(20251212,'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(20251212,'yyyymmdd'),-2,'dd'),1,10),'-','')) c
        on a.mbr_id = c.mbr_id
        GROUP BY a.id,if(b.bill_count>5,6,b.bill_count)
    ), 
    table1 AS (
        SELECT  
            a.mbr_id,
            if(b.bill_count>5,6,b.bill_count) as bill_count_bins,
            a.ds,
            a.id,
            SUM(IF(c.mbr_id IS NOT NULL, 1, 0)) AS consume_times
        FROM ai_sale_advertising_A0922 a
        LEFT JOIN (
            SELECT *
            FROM edw_prd.dws_mbr_pos_bill_di
            WHERE ds > 20251001
        ) c ON a.mbr_id = c.mbr_id
        AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(a.ds, 'yyyymmdd') -- 发券日开始
        AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(a.ds, 'yyyymmdd'), 6, 'dd')
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(20251212,'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id
        GROUP BY a.mbr_id, a.ds, a.id,if(b.bill_count>5,6,b.bill_count)
    ),
    table3 as (
    SELECT  
        a.ds,
        a.id,
        a.bill_count_bins,
        SUM(consume_times) as consume_time,
        SUM(IF(consume_times != 0, 1, 0)) as consume_human,
        round(SUM(consume_times) / SUM(IF(consume_times != 0, 1, 0)),3) as 人均,
        COUNT(1) as 总人数,
        ROUND(SUM(consume_times) / COUNT(1), 6) as 召回率单,
        ROUND(SUM(IF(consume_times != 0, 1, 0)) / COUNT(1), 6) as 召回率人
    FROM table1 a
    GROUP BY a.ds, a.id,a.bill_count_bins)
    select a.*, b.df_last_expense_time_avg as 距离上次消费,
        b.bill_count_avg as 消费次数,
        b.bill_count_3_avg as 消费次数3,
        b.bill_cycle_avg as 消费周期,
        b.if_silent_avg as 是否沉默,
        b.reduce_money_pro_avg as 优惠金额占比,
        b.average_reduce_money_avg as 平均优惠金额,
        b.one_year_consume_times_avg as 一年消费次数,
        b.one_year_avg_discount_avg as 一年平均折扣,
        b.six_month_consume_times_avg as 六个月消费次数
    from table3 a 
    left join table2 b
    on a.id = b.id and a.bill_count_bins = b.bill_count_bins
    ;


----
--- 实验对照及后7天
WITH ai_sale_advertising_A0922 AS (
        SELECT  
            mbr_id,
            20251212 as ds,
            id
        FROM (
            SELECT  
                a.id,
                COALESCE(b.mbr_id, a.mbr_id) AS mbr_id, -- 优先取关联后的mbr_id
                a.ds
            FROM (
                SELECT  
                    di.id,
                    di.mbr_id,
                    di.ds
                FROM udi.ods_cdp_segmentations_detail_di_new di
                WHERE di.ds = 20260101
                    AND di.id IN (1021499,
                                1021500,
                                1021501,
                                1021502,
                                1021503,
                                1021504,
                                1021505,
                                1021506
                                    )
            ) a
            LEFT JOIN (
                SELECT  
                    mbr_id,
                    unionid
                FROM cmdm.dim_mbr_private_basic
                WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
                GROUP BY mbr_id, unionid -- 确保唯一性
            ) b ON a.mbr_id = b.unionid
        ) 
        GROUP BY mbr_id, ds, id
    ),
    table0 as (
        select id,ds,COUNT(1) as total_num from ai_sale_advertising_A0922
        GROUP BY id,ds
    ),
    table2 as (
        select a.id,a.ds,case when df_last_expense_time<30 then'0-30'
                        when df_last_expense_time<90 then '30-90'
                        when df_last_expense_time<180 then '90-180'
                        when df_last_expense_time<270 then '180-270'
                        when df_last_expense_time<365 then '270-365'
                        when df_last_expense_time>365 then '365+'
                        else  '其它'
                        end as bins,
                        count(1) as 总个数,
        
        avg(b.df_last_expense_time) as df_last_expense_time_avg,avg(bill_count) as bill_count_avg ,
                    AVG(bill_count_3) as bill_count_3_avg,
                    avg(bill_cycle) as bill_cycle_avg,
                    avg(if_silent) as if_silent_avg,
                    avg(reduce_money_pro) as reduce_money_pro_avg,
                    avg(average_reduce_money) as average_reduce_money_avg, 
                    avg(one_year_consume_times) as one_year_consume_times_avg,
                    avg(one_year_avg_discount) as one_year_avg_discount_avg,
                    avg(six_month_consume_times) as six_month_consume_times_avg
        from ai_sale_advertising_A0922 a
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds>20251101) b --取减去一天的
        on a.mbr_id = b.mbr_id  and b.ds = replace(SUBSTR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),-1,'dd'),1,10),'-','')
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds >20251101) c
        on a.mbr_id = c.mbr_id and c.ds = replace(SUBSTR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),-2,'dd'),1,10),'-','')
        GROUP BY a.id,bins,a.ds
    ), 
    table1 AS (
        SELECT  
            a.mbr_id,
            a.ds,
            a.id,
            case when df_last_expense_time<30 then'0-30'
                        when df_last_expense_time<90 then '30-90'
                        when df_last_expense_time<180 then '90-180'
                        when df_last_expense_time<270 then '180-270'
                        when df_last_expense_time<365 then '270-365'
                        when df_last_expense_time>365 then '365+'
                        else  '其它'
                        end as bins,
            SUM(IF(c.mbr_id IS NOT NULL, 1, 0)) AS consume_times
        FROM ai_sale_advertising_A0922 a
        LEFT JOIN (
            SELECT *
            FROM edw_prd.dws_mbr_pos_bill_di
            WHERE ds > 20250801
        ) c ON a.mbr_id = c.mbr_id
        -- AND TO_DATE(c.ds, 'yyyymmdd') = DATEADD(TO_DATE(a.ds, 'yyyymmdd'), -1, 'dd')
        AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(a.ds, 'yyyymmdd') -- 发券日开始
        AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(a.ds, 'yyyymmdd'), 6, 'dd')
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds>20251101) b --取减去一天的
        on a.mbr_id = b.mbr_id  and b.ds = replace(SUBSTR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),-1,'dd'),1,10),'-','')

        GROUP BY a.mbr_id, a.ds, a.id,bins
    ),
    table3 as (
    SELECT  
        a.ds,
        a.id,
        bins,
        SUM(consume_times) as consume_time,
        SUM(IF(consume_times != 0, 1, 0)) as consume_human,
        round(SUM(consume_times) / SUM(IF(consume_times != 0, 1, 0)),3) as 人均,
        COUNT(1) as 总人数,
        ROUND(SUM(consume_times) / COUNT(1), 6) as 召回率单,
        ROUND(SUM(IF(consume_times != 0, 1, 0)) / COUNT(1), 6) as 召回率人
    FROM table1 a
    GROUP BY a.ds, a.id,bins)
SELECT 
    a.*,round(b.总个数/c.total_num,4) as 人群包内占比,
    ROUND(b.df_last_expense_time_avg, 3) AS 距离上次消费,
    ROUND(b.bill_count_avg, 3) AS 消费次数,
    ROUND(b.bill_count_3_avg, 3) AS 消费次数3,
    ROUND(b.bill_cycle_avg, 3) AS 消费周期,
    ROUND(b.if_silent_avg, 3) AS 是否沉默,
    ROUND(b.reduce_money_pro_avg, 3) AS 优惠金额占比,
    ROUND(b.average_reduce_money_avg, 3) AS 平均优惠金额,
    ROUND(b.one_year_consume_times_avg, 3) AS 一年消费次数,
    ROUND(b.one_year_avg_discount_avg, 3) AS 一年平均折扣,
    ROUND(b.six_month_consume_times_avg, 3) AS 六个月消费次数,
    b.总个数,
    c.total_num
FROM 
    table3 a 
LEFT JOIN 
    table2 b
ON 
    a.id = b.id and a.bins = b.bins and a.ds = b.ds
left join table0 c
on a.id = c.id and a.ds = c.ds
order by  ROUND(b.df_last_expense_time_avg, 3) desc,a.id asc;

--- 加入bill——count

----
--- 实验对照及后7天
WITH ai_sale_advertising_A0922 AS (
        SELECT  
            mbr_id,
            20251212 as ds,
            id
        FROM (
            SELECT  
                a.id,
                COALESCE(b.mbr_id, a.mbr_id) AS mbr_id, -- 优先取关联后的mbr_id
                a.ds
            FROM (
                SELECT  
                    di.id,
                    di.mbr_id,
                    di.ds
                FROM udi.ods_cdp_segmentations_detail_di_new di
                WHERE di.ds = 20260101
                    AND di.id IN (1021499,
                                1021500,
                                1021501,
                                1021502,
                                1021503,
                                1021504,
                                1021505,
                                1021506
                                    )
            ) a
            LEFT JOIN (
                SELECT  
                    mbr_id,
                    unionid
                FROM cmdm.dim_mbr_private_basic
                WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
                GROUP BY mbr_id, unionid -- 确保唯一性
            ) b ON a.mbr_id = b.unionid
        ) 
        GROUP BY mbr_id, ds, id
    ),
    table0 as (
        select id,ds,COUNT(1) as total_num from ai_sale_advertising_A0922
        GROUP BY id,ds
    ),
    table2 as (
        select a.id,a.ds,case when df_last_expense_time<30 then'0-30'
                        when df_last_expense_time<90 then '30-90'
                        when df_last_expense_time<180 then '90-180'
                        when df_last_expense_time<270 then '180-270'
                        when df_last_expense_time<365 then '270-365'
                        when df_last_expense_time>365 then '365+'
                        else  '其它'
                        end as bins,
                        count(1) as 总个数,
        if(b.bill_count>5,6,b.bill_count) AS bill_count_bins,
        avg(b.df_last_expense_time) as df_last_expense_time_avg,avg(bill_count) as bill_count_avg ,
                    AVG(bill_count_3) as bill_count_3_avg,
                    avg(bill_cycle) as bill_cycle_avg,
                    avg(if_silent) as if_silent_avg,
                    avg(reduce_money_pro) as reduce_money_pro_avg,
                    avg(average_reduce_money) as average_reduce_money_avg, 
                    avg(one_year_consume_times) as one_year_consume_times_avg,
                    avg(one_year_avg_discount) as one_year_avg_discount_avg,
                    avg(six_month_consume_times) as six_month_consume_times_avg
        from ai_sale_advertising_A0922 a
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds>20251101) b --取减去一天的
        on a.mbr_id = b.mbr_id  and b.ds = replace(SUBSTR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),-1,'dd'),1,10),'-','')
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds >20251101) c
        on a.mbr_id = c.mbr_id and c.ds = replace(SUBSTR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),-2,'dd'),1,10),'-','')
        GROUP BY a.id,bins,a.ds,bill_count_bins
    ), 
    table1 AS (
        SELECT  
            a.mbr_id,
            a.ds,
            a.id,
                    if(b.bill_count>5,6,b.bill_count) AS bill_count_bins,

            case when df_last_expense_time<30 then'0-30'
                        when df_last_expense_time<90 then '30-90'
                        when df_last_expense_time<180 then '90-180'
                        when df_last_expense_time<270 then '180-270'
                        when df_last_expense_time<365 then '270-365'
                        when df_last_expense_time>365 then '365+'
                        else  '其它'
                        end as bins,
            SUM(IF(c.mbr_id IS NOT NULL, 1, 0)) AS consume_times
        FROM ai_sale_advertising_A0922 a
        LEFT JOIN (
            SELECT *
            FROM edw_prd.dws_mbr_pos_bill_di
            WHERE ds > 20250801
        ) c ON a.mbr_id = c.mbr_id
        -- AND TO_DATE(c.ds, 'yyyymmdd') = DATEADD(TO_DATE(a.ds, 'yyyymmdd'), -1, 'dd')
        AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(a.ds, 'yyyymmdd') -- 发券日开始
        AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(a.ds, 'yyyymmdd'), 6, 'dd')
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds>20251101) b --取减去一天的
        on a.mbr_id = b.mbr_id  and b.ds = replace(SUBSTR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),-1,'dd'),1,10),'-','')

        GROUP BY a.mbr_id, a.ds, a.id,bins,bill_count_bins
    ),
    table3 as (
    SELECT  
        a.ds,
        a.id,
        bins,
        bill_count_bins,
        SUM(consume_times) as consume_time,
        SUM(IF(consume_times != 0, 1, 0)) as consume_human,
        round(SUM(consume_times) / SUM(IF(consume_times != 0, 1, 0)),3) as 人均,
        COUNT(1) as 总人数,
        ROUND(SUM(consume_times) / COUNT(1), 6) as 召回率单,
        ROUND(SUM(IF(consume_times != 0, 1, 0)) / COUNT(1), 6) as 召回率人
    FROM table1 a
    GROUP BY a.ds, a.id,bins,bill_count_bins)
SELECT 
    a.*,round(b.总个数/c.total_num,4) as 人群包内占比,
    ROUND(b.df_last_expense_time_avg, 3) AS 距离上次消费,
    ROUND(b.bill_count_avg, 3) AS 消费次数,
    ROUND(b.bill_count_3_avg, 3) AS 消费次数3,
    ROUND(b.bill_cycle_avg, 3) AS 消费周期,
    ROUND(b.if_silent_avg, 3) AS 是否沉默,
    ROUND(b.reduce_money_pro_avg, 3) AS 优惠金额占比,
    ROUND(b.average_reduce_money_avg, 3) AS 平均优惠金额,
    ROUND(b.one_year_consume_times_avg, 3) AS 一年消费次数,
    ROUND(b.one_year_avg_discount_avg, 3) AS 一年平均折扣,
    ROUND(b.six_month_consume_times_avg, 3) AS 六个月消费次数,
    b.总个数,
    c.total_num
FROM 
    table3 a 
LEFT JOIN 
    table2 b
ON 
    a.id = b.id and a.bins = b.bins and a.ds = b.ds and a.bill_count_bins = b.bill_count_bins
left join table0 c
on a.id = c.id and a.ds = c.ds;


--- 多券组合效果
WITH ai_sale_advertising_A0922 AS (
        SELECT  
            mbr_id,
            ds,
            id
        FROM (
            SELECT  
                a.id,
                COALESCE(b.mbr_id, a.mbr_id) AS mbr_id, -- 优先取关联后的mbr_id
                a.ds
            FROM (
                SELECT  
                    di.id,
                    di.mbr_id,
                    di.ds
                FROM udi.ods_cdp_segmentations_detail_di_new di
                WHERE di.ds = 20251231
                    AND di.id IN (1021456,1021455,1021453,1021454)
            ) a
            LEFT JOIN (
                SELECT  
                    mbr_id,
                    unionid
                FROM cmdm.dim_mbr_private_basic
                WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
                GROUP BY mbr_id, unionid -- 确保唯一性
            ) b ON a.mbr_id = b.unionid
        ) 
        GROUP BY mbr_id, ds, id
    ),
    table2 as (
        select a.id,avg(b.df_last_expense_time) as df_last_expense_time_avg,avg(bill_count) as bill_count_avg ,
                    AVG(bill_count_3) as bill_count_3_avg,
                    avg(bill_cycle) as bill_cycle_avg,
                    avg(if_silent) as if_silent_avg,
                    avg(reduce_money_pro) as reduce_money_pro_avg,
                    avg(average_reduce_money) as average_reduce_money_avg, 
                    avg(one_year_consume_times) as one_year_consume_times_avg,
                    avg(one_year_avg_discount) as one_year_avg_discount_avg,
                    avg(six_month_consume_times) as six_month_consume_times_avg
        from ai_sale_advertising_A0922 a
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(20251231,'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(20251231,'yyyymmdd'),-2,'dd'),1,10),'-','')) c
        on a.mbr_id = c.mbr_id
        GROUP BY a.id
    ), 
    table1 AS (
        SELECT  
            a.mbr_id,
            a.ds,
            a.id,
            SUM(IF(c.mbr_id IS NOT NULL, 1, 0)) AS consume_times,
            AVG(actual_bill_money) as avg_account,
            AVG(discount_money) as discount_money
        FROM ai_sale_advertising_A0922 a
        LEFT JOIN (
            SELECT *
            FROM edw_prd.dws_mbr_pos_bill_di
            WHERE ds > 20250901
        ) c ON a.mbr_id = c.mbr_id
            AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(a.ds, 'yyyymmdd') -- 发券日开始
            AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(a.ds, 'yyyymmdd'), 6, 'dd')
        GROUP BY a.mbr_id, a.ds, a.id
    ),
    table3 as (
    SELECT  
        a.ds,
        a.id,
        SUM(consume_times) as consume_time,
        SUM(IF(consume_times != 0, 1, 0)) as consume_human,
        round(SUM(consume_times) / SUM(IF(consume_times != 0, 1, 0)),3) as 人均,
        COUNT(1) as 总人数,
        ROUND(SUM(consume_times) / COUNT(1), 6) as 召回率单,
        ROUND(SUM(IF(consume_times != 0, 1, 0)) / COUNT(1), 6) as 召回率人,
        AVG(avg_account) as avg_account,AVG(discount_money) as discount_money
    FROM table1 a
    GROUP BY a.ds, a.id)
    select a.*, b.df_last_expense_time_avg as 距离上次消费,
        b.bill_count_avg as 消费次数,
        b.bill_count_3_avg as 消费次数3,
        b.bill_cycle_avg as 消费周期,
        b.if_silent_avg as 是否沉默,
        b.reduce_money_pro_avg as 优惠金额占比,
        b.average_reduce_money_avg as 平均优惠金额,
        b.one_year_consume_times_avg as 一年消费次数,
        b.one_year_avg_discount_avg as 一年平均折扣,
        b.six_month_consume_times_avg as 六个月消费次数
    from table3 a 
    left join table2 b
    on a.id = b.id
    ;


------
SET odps.sql.hive.compatible = true;

WITH 
first_purchase_cohort AS (  -- 找出每个月的首单用户
    SELECT 
        mbr_id,
        SUBSTR(MIN(ds), 1, 6) AS cohort_month
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE 
		ds >= 0
		AND ds <= '20251229'
        AND mbr_id IS NOT NULL
        AND mbr_id != ''
        AND mbr_id != 'None'
    GROUP BY mbr_id
),

all_rn AS (  -- 所有消费记录
    SELECT 
        mbr_id,
        ds,
        SUBSTR(ds, 1, 6) AS month,
        account_money,
        bill_origin_money,
        reduce_money,
        ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY ds) AS rn
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 0
		AND ds <= '20251229'
        AND bill_origin_money > 0
),
first_purchase_details AS (  -- 首单记录
    SELECT 
        mbr_id,
        month AS cohort_month,
        account_money AS first_account_money,
        bill_origin_money AS first_bill_origin_money,
        reduce_money AS first_reduce_money
    FROM all_rn
    WHERE rn = 1 
),
all_registrations AS (  -- 每月新增注册会员
    SELECT
        TO_CHAR(TO_DATE(reg_time), 'yyyyMM') AS reg_month,
        mbr_id
    FROM cmdm.dim_mbr_basic
    WHERE 
		--ds = MAX_PT('cmdm.dim_mbr_basic')
		ds = '20251229'
        AND mbr_id IS NOT NULL
        AND mbr_id != ''
        AND mbr_id != 'None'
    GROUP BY TO_CHAR(TO_DATE(reg_time), 'yyyyMM'), mbr_id
),
monthly_distinct_buyers AS ( -- 每月有消费的会员
    SELECT
        SUBSTR(ds, 1, 6) AS dining_month,
        mbr_id
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 0
		AND ds <= '20251229'
        AND is_mbr_dining = 1
        AND mbr_id IS NOT NULL
        AND mbr_id != ''
        AND mbr_id != 'None'
    GROUP BY SUBSTR(ds, 1, 6), mbr_id
),
all_months AS (  -- 获取所有需要分析的月份
    SELECT DISTINCT cohort_month AS month
    FROM first_purchase_cohort
),
first_purchase_analysis AS (  -- 首单用户分析
    SELECT 
        f.cohort_month,
        COUNT(DISTINCT f.mbr_id) AS total_first_purchase_cnt,
        -- 首单消费指标
        ROUND(AVG(fp.first_account_money), 2) AS avg_first_account_money,
        ROUND(
            CASE 
                WHEN SUM(fp.first_bill_origin_money) > 0 
                THEN SUM(fp.first_account_money) * 100.0 / SUM(fp.first_bill_origin_money)
                ELSE 0 
            END, 2
        ) AS avg_first_discount_rate_percent,
        ROUND(AVG(fp.first_reduce_money), 2) AS avg_first_reduce_money,
        MAX(fp.first_account_money) AS max_first_account_money,
        MIN(CASE WHEN fp.first_account_money > 0 THEN fp.first_account_money END) AS min_first_account_money,
        SUM(fp.first_account_money) AS total_first_account_money
    FROM first_purchase_cohort f
    LEFT JOIN first_purchase_details fp 
        ON f.mbr_id = fp.mbr_id 
        AND f.cohort_month = fp.cohort_month
    GROUP BY f.cohort_month
),
registration_activation AS (  -- 注册用户分析
    SELECT 
        ar.reg_month,
        COUNT(DISTINCT ar.mbr_id) AS monthly_reg_cnt,
        COUNT(DISTINCT CASE 
            WHEN d.mbr_id IS NOT NULL AND ar.reg_month = d.dining_month 
            THEN ar.mbr_id 
        END) AS activated_in_same_month_cnt
    FROM all_registrations ar
    LEFT JOIN monthly_distinct_buyers d 
        ON ar.mbr_id = d.mbr_id
			AND ar.reg_month = d.dining_month
    GROUP BY ar.reg_month
),
monthly_stats AS (  -- 综合统计
    SELECT 
        am.month,
        -- 首单指标
        COALESCE(fp.total_first_purchase_cnt, 0) AS first_purchase_cnt,
        COALESCE(fp.avg_first_account_money, 0) AS avg_first_account_money,
        COALESCE(fp.avg_first_discount_rate_percent, 0) AS avg_first_discount_rate_percent,
        COALESCE(fp.avg_first_reduce_money, 0) AS avg_first_reduce_money,
        COALESCE(fp.total_first_account_money, 0) AS total_first_account_money,
        COALESCE(fp.max_first_account_money, 0) AS max_first_account_money,
        COALESCE(fp.min_first_account_money, 0) AS min_first_account_money,
        -- 注册用户指标
        COALESCE(ra.monthly_reg_cnt, 0) AS reg_cnt,
        COALESCE(ra.activated_in_same_month_cnt, 0) AS reg_activated_same_month_cnt
    FROM all_months am
    LEFT JOIN first_purchase_analysis fp 
        ON am.month = fp.cohort_month
    LEFT JOIN registration_activation ra 
        ON am.month = ra.reg_month
)

-- 最终输出
SELECT 
    CONCAT(SUBSTR(month, 1, 4), '年', SUBSTR(month, 5, 2), '月') AS 时间,
    month AS 月份编号,
    -- 首单用户分析
    first_purchase_cnt AS 月新增首单会员数,  
    -- 注册用户分析
    reg_cnt AS 月新增注册会员数,
    reg_activated_same_month_cnt AS 注册当月消费会员数,
    ROUND(
        CASE 
            WHEN reg_cnt = 0 THEN 0 
            ELSE reg_activated_same_month_cnt * 100.0 / reg_cnt 
        END, 2
    ) AS 注册当月激活率_百分比,

    -- 交叉分析
    ROUND(
        CASE 
            WHEN first_purchase_cnt = 0 THEN 0 
            ELSE reg_activated_same_month_cnt * 100.0 / first_purchase_cnt 
        END, 2
    ) AS 首单中当月注册激活占比_百分比,

    -- 首单消费分析
    avg_first_account_money AS 首单平均客单价,
    max_first_account_money AS 首单最高客单价,
    min_first_account_money AS 首单最低客单价,
    ROUND(100 - avg_first_discount_rate_percent, 2) AS 首单平均折扣率_百分比,
    avg_first_reduce_money AS 首单平均优惠额,
    total_first_account_money AS 首单总消费额
FROM monthly_stats
WHERE month IS NOT NULL
ORDER BY month DESC;