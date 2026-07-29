--- 组别A 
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
                WHERE di.ds = 20250808
                    AND di.id IN ( 1015502,
                                    1015503,
                                    1015504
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
                WHERE di.ds = 20251114
                    AND di.id IN (1019948,
                                    1019949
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
        on a.mbr_id = b.mbr_id and 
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
        AND TO_DATE(c.ds, 'yyyymmdd') = DATEADD(TO_DATE(a.ds, 'yyyymmdd'), -1, 'dd')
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

--- 0815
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
                WHERE di.ds = ${send_day}
                    AND di.id IN ( 1015850,1015851,1015852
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
                WHERE di.ds =  ${send_day}
                    AND di.id IN (1015854,1015855,1015856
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
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(${send_day},'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id  
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(${send_day},'yyyymmdd'),-2,'dd'),1,10),'-','')) c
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
        AND TO_DATE(c.ds, 'yyyymmdd') = DATEADD(TO_DATE(a.ds, 'yyyymmdd'), -1, 'dd')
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

    
--- 0919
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
                WHERE di.ds = ${send_day}
                    AND di.id IN (1017477,1017478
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
                WHERE di.ds =  ${send_day}
                    AND di.id IN (1017480,1017481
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
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(${send_day},'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id  
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(${send_day},'yyyymmdd'),-2,'dd'),1,10),'-','')) c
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
        AND TO_DATE(c.ds, 'yyyymmdd') = DATEADD(TO_DATE(a.ds, 'yyyymmdd'), -1, 'dd')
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


--
SELECT
  base_id,
  finder_uid,
  create_date,
  ds
 FROM udi.src_mbr_cdp_mds_idm_base_id_finder_uid_all_df
 WHERE ds = '20251221';


---
 SELECT  *
                            FROM    udi.ods_cdp_segmentations_detail_di_new di
                            WHERE   di.ds = 20241125
                            AND     di.id IN (1008333);
--



WITH ai_sale_advertising_A0922 AS 
(
    SELECT  mbr_id
            ,ds
            ,id
    FROM    (
                SELECT  a.id
                        ,COALESCE(b.mbr_id,a.mbr_id) AS mbr_id -- 优先取关联后的mbr_id
                        ,a.ds
                FROM    (
                            SELECT  di.id
                                    ,di.mbr_id
                                    ,di.ds
                            FROM    udi.ods_cdp_segmentations_detail_di_new di
                            WHERE   di.ds = 20241130
                            AND     di.id IN (1008204,1008333,1008205,1008334,1008206,1008335)
                        ) a
                LEFT JOIN   (
                                SELECT  mbr_id
                                        ,unionid
                                FROM    cmdm.dim_mbr_private_basic
                                WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                                GROUP BY mbr_id
                                         ,unionid -- 确保唯一性
                            ) b
                ON      a.mbr_id = b.unionid
            ) 
    GROUP BY mbr_id
             ,ds
             ,id
)
,ai_sale_advertising_A0922b AS 
(
    SELECT  ds
            ,id
            ,NVL(b.finder_uid,NULL) AS mbr_id
    FROM    ai_sale_advertising_A0922 a
    LEFT JOIN   (
                    SELECT  CAST(base_id AS STRING) AS base_id
                            ,finder_uid
                    FROM    udi.src_mbr_cdp_mds_idm_base_id_finder_uid_all_df
                    WHERE   ds = '${bizdate}'
                ) b
    ON      a.mbr_id = b.base_id -- 取关联后的mbr_id
)
    ,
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
        from ai_sale_advertising_A0922b a
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(20241118,'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(20241118,'yyyymmdd'),-2,'dd'),1,10),'-','')) c
        on a.mbr_id = c.mbr_id
        GROUP BY a.id
    ), 
    table1 AS (
        SELECT  
            a.mbr_id,
            a.ds,
            a.id,
            SUM(IF(c.mbr_id IS NOT NULL, 1, 0)) AS consume_times
        FROM ai_sale_advertising_A0922b a
        LEFT JOIN (
            SELECT *
            FROM edw_prd.dws_mbr_pos_bill_di
            WHERE ds > 20241101 and ds<20250101
        ) c ON a.mbr_id = c.mbr_id
            AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(20241118, 'yyyymmdd') -- 发券日开始
            AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(20241118, 'yyyymmdd'), 6, 'dd')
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

WITH ai_sale_advertising_A0922 AS 
(
    SELECT  mbr_id
            ,ds
            ,id
    FROM    (
                SELECT  a.id
                        ,COALESCE(b.mbr_id,a.mbr_id) AS mbr_id -- 优先取关联后的mbr_id
                        ,a.ds
                FROM    (
                            SELECT  di.id
                                    ,di.mbr_id
                                    ,di.ds
                            FROM    udi.ods_cdp_segmentations_detail_di_new di
                            WHERE   di.ds = 20241130
                            AND     di.id IN (1008415,
                                                1008416,
                                                1008418,
                                                1008447,
                                                1008450,
                                                1008419,
                                                1008448
                                                )
                        ) a
                LEFT JOIN   (
                                SELECT  mbr_id
                                        ,unionid
                                FROM    cmdm.dim_mbr_private_basic
                                WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                                GROUP BY mbr_id
                                         ,unionid -- 确保唯一性
                            ) b
                ON      a.mbr_id = b.unionid
            ) 
    GROUP BY mbr_id
             ,ds
             ,id
)
,ai_sale_advertising_A0922b AS 
(
    SELECT  ds
            ,id
            ,NVL(b.finder_uid,a.mbr_id) AS mbr_id
    FROM    ai_sale_advertising_A0922 a
    LEFT JOIN   (
                    SELECT  CAST(base_id AS STRING) AS base_id
                            ,finder_uid
                    FROM    udi.src_mbr_cdp_mds_idm_base_id_finder_uid_all_df
                    WHERE   ds = '${bizdate}'
                ) b
    ON      a.mbr_id = b.base_id -- 取关联后的mbr_id
)
    ,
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
        from ai_sale_advertising_A0922b a
        left JOIN (select * from alg_prd.ads_message_uplift_forecast_di where ds= replace(SUBSTR(DATEADD(TO_DATE(20241126,'yyyymmdd'),-1,'dd'),1,10),'-','') ) b --取减去一天的
        on a.mbr_id = b.mbr_id
        left JOIN (select * from alg_prd.dwd_mbr_marketing_model_feature_v2_1 where ds=replace(SUBSTR(DATEADD(TO_DATE(20241126,'yyyymmdd'),-2,'dd'),1,10),'-','')) c
        on a.mbr_id = c.mbr_id
        GROUP BY a.id
    ), 
    table1 AS (
        SELECT  
            a.mbr_id,
            a.ds,
            a.id,
            SUM(IF(c.mbr_id IS NOT NULL, 1, 0)) AS consume_times
        FROM ai_sale_advertising_A0922b a
        LEFT JOIN (
            SELECT *
            FROM edw_prd.dws_mbr_pos_bill_di
            WHERE ds > 20241101 and ds<20250101
        ) c ON a.mbr_id = c.mbr_id
            AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(20241126, 'yyyymmdd') -- 发券日开始
            AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(20241126, 'yyyymmdd'), 6, 'dd')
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