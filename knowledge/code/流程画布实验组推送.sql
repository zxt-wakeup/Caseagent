
-- 第一天加个特殊的 运行这个，后面修正
-- WITH table1 AS 
-- (
--     SELECT  mbr_id
--             ,coupon_type
--             ,'否' as is_send_coupon
--     FROM    volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df
--     WHERE   ds = '${bizdate-1}'
--     UNION ALL 
--     (select mbr_id,
--             end_coupon as coupon_type,
--             '是' as is_send_coupon
--             from alg_prd.hzy_mbr_user_new_end_experiment a
--             where a.ds  = '${bizdate}' and not EXISTS (SELECT 1  FROM    volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df b
--     WHERE   b.ds = '${bizdate-1}' and b.mbr_id = a.mbr_id)
-- )
-- UNION  ALL 
-- (select mbr_id,end_coupon,'是' as is_send_coupon
-- from alg_prd_dev.hzy_mbr_user_new_end_1128  b
-- where not EXISTS (SELECT 1  from alg_prd.hzy_mbr_user_new_end_experiment a
--             where a.ds  = '${bizdate}'and b.mbr_id = a.mbr_id))
-- )
-- INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df PARTITION (ds = '${bizdate}')
-- SELECT  *
-- FROM    table1 where coupon_type like "%菜品%";
-- --
-- select * from volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df
-- where ds = MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df');

-- select COUNT(1) from volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df 
-- where ds = MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df');


-- select coupon_type,COUNT(1)
-- from volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df 
-- where ds = MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df') GROUP BY coupon_type;
-- 流程画布对照组 三期1023
-- WITH table1 AS 
-- (
--     SELECT  mbr_id
--             ,coupon_type
--             ,'否' as is_send_coupon
--     FROM    volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df
--     WHERE   ds = '${bizdate-1}'
--     UNION ALL 
--     (select mbr_id,
--             end_coupon as coupon_type,
--             '是' as is_send_coupon
--             from alg_prd.hzy_mbr_user_new_end_experiment a
--             where a.ds  = '${bizdate}' and not EXISTS (SELECT 1  FROM    volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df b
--     WHERE   b.ds = '${bizdate-1}' and b.mbr_id = a.mbr_id)
-- )
-- )
-- INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df PARTITION (ds = '${bizdate}')
-- SELECT  *
-- FROM    table1;


-- SELECT * from volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df where ds = '${bizdate}';
-- WITH table1 AS 
-- (
--     SELECT  mbr_id
--             ,coupon_type
--             ,'否' as is_send_coupon
--     FROM    volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df
--     WHERE   ds = '${bizdate-1}'
--     UNION ALL 
--     (select mbr_id,
--  CASE  
--         WHEN RAND() < 0.05 THEN '(算法)菜品88折最高抵扣35元（120起用)'
--         WHEN RAND() < 0.10 THEN '(算法)菜品85折最高抵扣35元（120起用)'
--         WHEN RAND() < 0.15 THEN '(算法)菜品88折最高抵扣30元（120起用)'
--         WHEN RAND() < 0.20 THEN '(算法)菜品85折最高抵扣30元（120起用)'
--         WHEN RAND() < 0.25 THEN '(算法)89折最高抵扣30元（120起用)'
--         WHEN RAND() < 0.30 THEN '(算法)9折最高抵扣15元'
--         WHEN RAND() < 0.35 THEN '(算法)9折最高抵扣20元'
--         WHEN RAND() < 0.40 THEN '(算法)9折最高抵扣25元'
--         WHEN RAND() < 0.45 THEN '(算法)9折最高抵扣30元'
--         WHEN RAND() < 0.50 THEN '(算法)满100减10'
--         WHEN RAND() < 0.55 THEN '(算法)满150减15'
--         WHEN RAND() < 0.60 THEN '(算法)满200减15'
--         WHEN RAND() < 0.65 THEN '(算法)满200减20'
--         WHEN RAND() >= 0.65 THEN '(算法)满300减30'
--         ELSE '(算法)9折最高抵扣30元'
--             END AS coupon_type
--             ,'是' as is_send_coupon
--             from alg_prd.hzy_mbr_user_new_end_experiment a
--             where a.ds >0  and not EXISTS (SELECT 1  FROM    volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df b
--     WHERE   b.ds = '${bizdate-1}' and b.mbr_id = a.mbr_id)
-- )
-- )
-- INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df PARTITION (ds = '${bizdate}')
-- SELECT *
-- FROM    table1;


WITH table1 AS 
(
    SELECT  mbr_id
        ,coupon_type
        ,is_send_coupon
            from (
    SELECT  mbr_id
            ,coupon_type
            ,'否' as is_send_coupon
    FROM    volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df
    WHERE   ds = '${bizdate-1}') GROUP BY mbr_id,coupon_type,is_send_coupon
    UNION ALL 
    (select mbr_id,
            end_coupon as coupon_type,
            '是' as is_send_coupon
            from alg_prd.hzy_mbr_user_new_end_experiment a
            where a.ds  = '${bizdate}' and not EXISTS (SELECT 1  FROM    volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df b
    WHERE   b.ds = '${bizdate-1}' and b.mbr_id = a.mbr_id)
)
)
INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df PARTITION (ds = '${bizdate}')
SELECT  *
FROM    table1 
where coupon_type like "%菜品%";


select COUNT(DISTINCT mbr_id) from volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_experiment_df where ds='20241129';


