-- 流程画布对照组 三期1023
WITH table1 AS 
(
    SELECT  mbr_id
            ,coupon_type
            ,'否' as is_send_coupon
    FROM    volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_contrast_df
    WHERE   ds = '${bizdate-1}'
    UNION ALL 
    (select mbr_id,
            end_coupon as coupon_type,
            '是' as is_send_coupon
            from alg_prd.hzy_mbr_user_new_end_contrast a
            where a.ds  = '${bizdate}' and not EXISTS (SELECT 1  FROM    volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_contrast_df b
    WHERE   b.ds = '${bizdate-1}' and b.mbr_id = a.mbr_id)
)
)
INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_contrast_df PARTITION (ds = '${bizdate}')
SELECT  *
FROM    table1;



-- 流程画布对照组 三期1023
-- WITH table1 AS 
-- (
--     SELECT  mbr_id
--             ,case when coupon_type='(算法)满200减20' and RAND()>0.5 then '(算法)满200减15'
--             ELSE coupon_type
--             end as coupon_type
--             ,'是' as is_send_coupon
--     FROM    volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_contrast_df
--     WHERE   ds > 0
-- )
-- INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_contrast_df PARTITION (ds = '${bizdate}')
-- SELECT  *
-- FROM    table1;


-- SELECT DISTINCT coupon_type from volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_contrast_df where ds=MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_normal_push_contrast_df');

