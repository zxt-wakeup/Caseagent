SELECT main.mbr_mobile AS 会员手机号
        -- ,(CASE 
        --         WHEN bill.mbr_id IS NOT NULL THEN '是'
        --         ELSE '否'
        --     END) AS 是否到店
        -- ,(CASE 
        --         WHEN bill.mbr_id IS NOT NULL THEN bill.bill_time 
        --         ELSE NULL
        --     END) AS 到店日期
        ,(CASE 
                WHEN coupon.mbr_id IS NOT NULL THEN '是'
                ELSE '否'
            END) AS 是否核销
        ,(CASE 
                WHEN coupon.mbr_id IS NOT NULL THEN coupon.verifi_time
                ELSE NULL
            END) AS 核销日期
FROM(
    SELECT *
    FROM cmdm.dim_mbr_basic 
    WHERE ds = '${bizdate}'
        AND mbr_status_code = '0'
)main 
INNER JOIN(
    SELECT mbr_mobile
            ,template_id
            ,CONCAT('20230',REPLACE(REPLACE(assess_date,'月',''),'日','')) AS assess_date
    FROM udi_dev.manual_coupon_hx_data
    WHERE ds = '20230820_all'
)t_limit
ON main.mbr_mobile = t_limit.mbr_mobile
-- LEFT OUTER JOIN(
--     SELECT mbr_id
--             ,TO_CHAR(bill_time,'yyyymmdd') AS bill_time
--     FROM edw_prd.dwd_trd_pos_bill_di 
--     WHERE ds >= '20230723'
--         AND pay_status = '2'
--         AND store_type = '大陆'
--         AND TO_CHAR(bill_time,'yyyymmdd') = '${bizdate}'
--     GROUP BY mbr_id
--             ,TO_CHAR(bill_time,'yyyymmdd')
-- )bill 
-- ON main.mbr_id = bill.mbr_id
LEFT OUTER JOIN(
    SELECT mbr_id
            ,template_id
            ,MAX(verifi_time) AS verifi_time
    FROM edw_prd.dwd_mbr_new_coupon_record_df 
    WHERE ds = '${bizdate}'
        AND is_hx = 'Y'
        AND template_id IN ('h471383379772411904')
    GROUP BY mbr_id
            ,template_id
)coupon 
ON main.mbr_id = coupon.mbr_id;
