--odps sql 
--********************************************************************--
--创建时间:2025-12-26 13:34:44
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
--- 距离上次消费
--修改test_lifecycle表，將生命週期設為50天。
ALTER TABLE alg_prd.ads_message_uplift_forecast_di set lifecycle 180;
select * from alg_prd.ads_message_uplift_forecast_di where ds=20251201;
--- 过滤50% 看下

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
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(20251212,'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(20251212,'yyyymmdd'),-2,'dd'),1,10),'-','')) c
        on a.mbr_id = c.mbr_id
        GROUP BY a.id
    ), 
    table1 AS (
        SELECT  
            a.mbr_id,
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
        ROUND(SUM(IF(consume_times != 0, 1, 0)) / COUNT(1), 6) as 召回率人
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
--- 
---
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
                WHERE di.ds = 20251212
                    AND di.id IN (1020871,
                            1020873,
                            1020874,
                            1020876,
                            1020878,
                            1020879,
                            1020881,
                            1020880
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
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(20251212,'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(20251212,'yyyymmdd'),-2,'dd'),1,10),'-','')) c
        on a.mbr_id = c.mbr_id
        GROUP BY a.id
    ), 
    table1 AS (
        SELECT  
            a.mbr_id,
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
        ROUND(SUM(IF(consume_times != 0, 1, 0)) / COUNT(1), 6) as 召回率人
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

--- 0808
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
                WHERE di.ds = 20250808
                    AND di.id IN (1015498,1015499,1015500,1015502,1015503,1015504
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
                union ALL 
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
                WHERE di.ds =  20250815
                    AND di.id IN (1015850,
                                1015851,
                                1015852,
                                1015854,
                                1015855,
                                1015856)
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
                    union ALL 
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
                WHERE di.ds =  20250919
                    AND di.id IN (1017477,
                                    1017478,
                                    1017480,
                                    1017481)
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

                        union ALL 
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
                WHERE di.ds =  20251114
                    AND di.id IN (1019944,
                                    1019945,
                                    1019948,
                                    1019949)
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
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds>20250801 and ds<20251115) b --取减去一天的
        on a.mbr_id = b.mbr_id  and b.ds = replace(SUBSTR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),-1,'dd'),1,10),'-','')
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds >20250801 and ds<20251115) c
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
        AND TO_DATE(c.ds, 'yyyymmdd') = DATEADD(TO_DATE(a.ds, 'yyyymmdd'), -1, 'dd')

        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds>20250801 and ds<20251115) b --取减去一天的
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
on a.id = c.id and a.ds = c.ds;


---
SELECT  avg(account_money/bill_origin_money)
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds > 0 and bill_origin_money>0;

--- 实验对照及后7天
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
                WHERE di.ds = 20251212
                    AND di.id IN (1020871,
                            1020873,
                            1020874,
                            1020876,
                            1020878,
                            1020879,
                            1020881,
                            1020880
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
on a.id = c.id and a.ds = c.ds;


----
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
                WHERE di.ds = 20251212
                    AND di.id IN (
                            1020876,
                            1020878,
                            1020879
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
    )
    SELECT COUNT(1) from ai_sale_advertising_A0922;

    ---

---
SELECT
 mbr_status_name,COUNT(1)
 FROM cmdm.dim_mbr_basic
 WHERE ds = '20260107' GROUP BY mbr_status_name;


 ----
 SET odps.sql.hive.compatible=true;

WITH 
member_consume AS (
    SELECT
        mbr_id,
        COUNT(1) AS consume_order_num,  -- 消费订单数（频次）
        MAX(ds) AS last_consume_time
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE
        ds >= '20251101'
        AND ds <= '20251130'
        AND mbr_id IS NOT NULL
        AND mbr_id != ''
        AND mbr_id != 'None'
    GROUP BY mbr_id 
),
table1 AS (
    SELECT 
        a.mbr_id,
        CASE
            WHEN COALESCE(mc.consume_order_num, 0) > 4 THEN '4单以上会员'
            WHEN (COALESCE(mc.consume_order_num, 0) >= 2 AND COALESCE(mc.consume_order_num, 0) <= 4) THEN '2~4单会员'
            WHEN COALESCE(mc.consume_order_num, 0) = 1 THEN '1单会员'
            ELSE '0单会员'
        END AS value_layer,
        ROUND(DATEDIFF(
            TO_DATE('20251130','yyyymmdd'),
            TO_DATE(last_consume_time,'yyyymmdd'),'dd'), 2
        ) AS diff_time
    FROM cmdm.dim_mbr_basic AS a
    RIGHT JOIN member_consume AS mc
        ON a.mbr_id = mc.mbr_id
    WHERE 
        a.ds = '20251207'
        AND a.mbr_id IS NOT NULL
        AND a.mbr_id != ''
        AND a.mbr_id != 'None'
		AND TO_CHAR(TO_DATE(reg_time), 'yyyyMM') = '202511'
		--AND (TO_DATE(a.reg_time) >= TO_DATE('2025-11-01', 'yyyy-MM-dd')
        --AND TO_DATE(a.reg_time) <= TO_DATE('2025-11-30', 'yyyy-MM-dd'))
),
-- 计算总体会员数量
total_members AS (
    SELECT COUNT(DISTINCT mbr_id) AS total_count
    FROM table1
    WHERE mbr_id IS NOT NULL
)

SELECT 
    a.value_layer AS 消费频次,

    -- 各时间段人数（按消费频次分组）
    SUM(IF(diff_time < 7, 1, 0)) AS 0_7_num,
    SUM(IF(diff_time >= 7 AND diff_time < 14, 1, 0)) AS 7_14_num,
    SUM(IF(diff_time >= 14 AND diff_time <= 30, 1, 0)) AS 14_30_num,

    -- 统计信息
    COUNT(1) AS 该分组会员数量,
    (SELECT total_count FROM total_members) AS 总体会员数量,

    -- 占总体比例
    ROUND(
        COUNT(1) * 100.0 / 
        (SELECT total_count FROM total_members), 
        2
    ) AS 该分组占总体比例_百分比

FROM table1 AS a
WHERE a.mbr_id IS NOT NULL
GROUP BY a.value_layer
ORDER BY 
    CASE a.value_layer
        WHEN '1单以上会员' THEN 1
        WHEN '2~4单会员' THEN 2
        WHEN '4单以上会员' THEN 5
        ELSE 6
    END;

---
SET odps.sql.hive.compatible=true;

WITH 
member_history_consume AS (
    SELECT
        mbr_id,
        COUNT(1) AS consume_order_num, 
        MAX(ds) AS last_consume_time 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE
		ds >= '20251101'
        AND ds <= '20251130'
        AND mbr_id IS NOT NULL
        AND mbr_id != ''
        AND mbr_id != 'None'
    GROUP BY mbr_id 
),
-- 召回分析：活动期间消费的会员
post_campaign_consume AS (
    SELECT
        mbr_id,
        MIN(ds) AS first_recall_time,    -- 首次召回消费时间
        COUNT(1) AS recall_consume_order_num 
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE
        ds >= '20251201'
        AND ds <= '20251207'
        AND mbr_id IS NOT NULL
        AND mbr_id != ''
        AND mbr_id != 'None'
    GROUP BY mbr_id 
),
table1 AS (
    SELECT 
        a.mbr_id,
        -- 消费频次分层（基于历史消费）
        CASE
            WHEN COALESCE(mhc.consume_order_num, 0) > 4 THEN '4单以上会员'
            WHEN (COALESCE(mhc.consume_order_num, 0) >= 2 AND COALESCE(mhc.consume_order_num, 0) <= 4) THEN '2~4单会员'
            WHEN COALESCE(mhc.consume_order_num, 0) = 1 THEN '1单会员'
            ELSE '0单会员'
        END AS value_layer,
		ROUND(DATEDIFF(
			TO_DATE(pcc.first_recall_time, 'yyyymmdd'),  -- 首次召回消费时间
			TO_DATE(mhc.last_consume_time, 'yyyymmdd'),  -- 历史最近消费时间
			'dd'), 2
		) AS silence_days_before_recall,

        -- 是否召回（活动期间有消费）
        CASE 
            WHEN pcc.mbr_id IS NOT NULL THEN 1 
            ELSE 0 
        END AS is_recalled
    FROM cmdm.dim_mbr_basic AS a
    LEFT JOIN member_history_consume AS mhc
        ON a.mbr_id = mhc.mbr_id
    LEFT JOIN post_campaign_consume AS pcc
        ON a.mbr_id = pcc.mbr_id
    WHERE 
        a.ds = '20251207'
        AND a.mbr_id IS NOT NULL
        AND a.mbr_id != ''
        AND a.mbr_id != 'None'
		AND TO_CHAR(TO_DATE(reg_time), 'yyyyMM') = '202511'
)

SELECT 
    a.value_layer AS 消费频次分层,
    SUM(IF(silence_days_before_recall < 7, 1, 0)) AS 7天内沉默人数,
    SUM(IF(silence_days_before_recall >= 7 AND silence_days_before_recall < 14, 1, 0)) AS 7_14天沉默人数,
    SUM(IF(silence_days_before_recall >= 14 AND silence_days_before_recall <= 30, 1, 0)) AS 14_30天沉默人数,
    COUNT(1) AS 召回会员数量,
	(SELECT COUNT(DISTINCT mbr_id) FROM table1) AS 总体会员数量

FROM table1 AS a
WHERE a.mbr_id IS NOT NULL
    AND is_recalled = 1  -- 仅分析召回会员
GROUP BY a.value_layer
ORDER BY 
    CASE a.value_layer
        WHEN '0单会员' THEN 1
        WHEN '1单会员' THEN 2
        WHEN '2-4单会员' THEN 3
        WHEN '4单以上会员' THEN 4
    END;