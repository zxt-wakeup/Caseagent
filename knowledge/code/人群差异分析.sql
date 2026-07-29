--odps sql 
--********************************************************************--
--创建时间:2025-11-21 10:35:15
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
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
            WHERE di.ds = ${today}
                AND di.id IN (1019944,
                                1019945,
                                1019948,
                                1019949,
                                1019951,
                                1019952)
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
    left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
    on a.mbr_id = b.mbr_id
    left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-2,'dd'),1,10),'-','')) c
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
--odps sql 
--********************************************************************--
--创建时间:2025-11-21 10:35:15
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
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
            WHERE di.ds = ${today}
                AND di.id IN (1019345,
                            1019346,
                            1019347,
                            1019349,
                            1019350,
                            1019351)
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
    left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
    on a.mbr_id = b.mbr_id
    left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-2,'dd'),1,10),'-','')) c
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
            WHERE di.ds = ${today}
                AND di.id IN (1019557,
                                1019558,
                                1019559,
                                1019560,
                                1019561,
                                1019562)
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
    left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
    on a.mbr_id = b.mbr_id
    left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-2,'dd'),1,10),'-','')) c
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
            WHERE di.ds = ${today}
                AND di.id IN (1020181,
                            1020182,
                            1020183,
                            1020184,
                            1020185,
                            1020186,
                            1020187,
                            1020188,
                            1020189,
                            1020190,
                            1020191,
                            1020192,
                            1020170,
                            1020171,
                            1019420)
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
    left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
    on a.mbr_id = b.mbr_id
    left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-2,'dd'),1,10),'-','')) c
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
            WHERE di.ds = ${today}
                AND di.id IN (1020181,
                            1020182,
                            1020183,
                            1020185,
                            1020186,
                            1020187,
                            1020189,
                            1020190,
                            1020191,
                            1020170,
                            1020171,
                            1019420)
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
    left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
    on a.mbr_id = b.mbr_id
    left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-2,'dd'),1,10),'-','')) c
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

--
  SELECT  
                di.id,
                di.mbr_id,
                di.ds
            FROM udi.ods_cdp_segmentations_detail_di_new di
            WHERE di.ds = 20251121 and id = '1020181';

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
                WHERE di.ds = 20251121
                    AND di.id IN (1020181,1020182,1020183,1020184,1020185,1020186,1020187,1020188,1020189,1020190,1020191,1020192,1020170,1020171,1019420,1020195,1020196,1020197,1020198,1020199,1020200,
                    1020193,1020194,1020275
,1020276,
1020273,
1020274)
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
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(20251121,'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(20251121,'yyyymmdd'),-2,'dd'),1,10),'-','')) c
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
                WHERE di.ds = 20251121
                    AND di.id IN ( 1020218, 1020219, 1020220, 1020221, 1020222, 1020223,
  1020224, 1020225, 1020226, 1020227, 1020228, 1020229,
  1020230, 1020231, 1020232, 1020233)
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
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(20251121,'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(20251121,'yyyymmdd'),-2,'dd'),1,10),'-','')) c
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
                WHERE di.ds = 20251121
                    AND di.id IN ( 1020218, 1020219, 1020220, 1020221, 1020222, 1020223,
  1020224, 1020225, 1020226, 1020227, 1020228, 1020229,
  1020230, 1020231, 1020232, 1020233)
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
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(20251121,'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(20251121,'yyyymmdd'),-2,'dd'),1,10),'-','')) c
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

----
---
WITH ai_sale_advertising_A0922 AS (
        SELECT  
            mbr_id,
            ds,
            'a1' as id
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
                WHERE di.ds = 20250821
                    AND di.id IN ( 1015850,
                                    1015851,
                                    1015852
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
            'a2' as id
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
                WHERE di.ds = 20250919
                    AND di.id IN (1017477,
                                    1017478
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
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(20251121,'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(20251121,'yyyymmdd'),-2,'dd'),1,10),'-','')) c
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
            WHERE ds > 20250801
        ) c ON a.mbr_id = c.mbr_id
        AND  TO_DATE(c.ds, 'yyyymmdd') = DATEADD(TO_DATE(a.ds, 'yyyymmdd'), -1, 'dd')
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
SELECT 
    a.*,
    ROUND(b.df_last_expense_time_avg, 3) AS 距离上次消费,
    ROUND(b.bill_count_avg, 3) AS 消费次数,
    ROUND(b.bill_count_3_avg, 3) AS 消费次数3,
    ROUND(b.bill_cycle_avg, 3) AS 消费周期,
    ROUND(b.if_silent_avg, 3) AS 是否沉默,
    ROUND(b.reduce_money_pro_avg, 3) AS 优惠金额占比,
    ROUND(b.average_reduce_money_avg, 3) AS 平均优惠金额,
    ROUND(b.one_year_consume_times_avg, 3) AS 一年消费次数,
    ROUND(b.one_year_avg_discount_avg, 3) AS 一年平均折扣,
    ROUND(b.six_month_consume_times_avg, 3) AS 六个月消费次数
FROM 
    table3 a 
LEFT JOIN 
    table2 b
ON 
    a.id = b.id;