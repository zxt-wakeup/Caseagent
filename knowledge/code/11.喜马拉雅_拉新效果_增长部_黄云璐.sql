-- 手机号	会员等级	领取时间	核销时间	核销券名称	是否为新用户	核销券前6个月消费次数	核销券后6个月消费次数
DROP TABLE IF EXISTS alg_prd_dev.result_tmp_ximalaya_hyl_1008
;

CREATE TABLE alg_prd_dev.result_tmp_ximalaya_hyl_1008
LIFECYCLE 1 AS
SELECT  dim_mbr.mbr_mobile 手机号
        ,dim_mbr.mbr_level_name 会员等级
        ,new_coupon.start_time 领取时间
        ,new_coupon.verifi_time 核销时间
        ,new_coupon.benefit_name 核销券名称
        ,CASE   WHEN DATEDIFF(new_coupon.verifi_time,dim_mbr.reg_time) >= 1
                    AND DATEDIFF(new_coupon.verifi_time,mbr_bill.first_bill_time) = 0 THEN '历史注册现在首单(历史注册，喜马拉雅首单)'
                WHEN DATEDIFF(new_coupon.verifi_time,dim_mbr.reg_time) = 0
                    AND DATEDIFF(new_coupon.verifi_time,mbr_bill.first_bill_time) = 0 THEN '新注册新首单（新注册，喜马拉雅首单），领取当天'
                ELSE '否（非喜马拉雅首单）'
        END 是否为新用户
        ,COUNT(DISTINCT 
              IF(DATEDIFF(new_coupon.verifi_time,pos_his.bill_time) BETWEEN 1 AND 180,pos_his.pos_id,NULL)
        ) AS 核销券前6个月消费次数
        ,COUNT(DISTINCT 
              IF(DATEDIFF(pos_his.bill_time,new_coupon.verifi_time) BETWEEN 1 AND 180,pos_his.pos_id,NULL)
        ) AS 核销券后6个月消费次数
FROM    (
            SELECT  *
            FROM    edw_prd.dwd_mbr_new_coupon_record_df
            WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
            AND     remark LIKE '%喜马拉雅%'
        ) new_coupon
INNER JOIN  (
                SELECT  *
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds > 0
            ) pos
ON      new_coupon.check_code = pos.pos_id
INNER JOIN  (
                SELECT  mbr_id
                        ,mbr_mobile
                        ,mbr_level_name
                        ,reg_time
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = MAX_PT('cmdm.dim_mbr_basic') --AND     mbr_status_code = 0
            ) dim_mbr
ON      pos.mbr_id = dim_mbr.mbr_id
INNER JOIN  (
                SELECT  mbr_id
                        ,first_bill_time
                FROM    edw_prd.dws_mbr_bill_df
                WHERE   ds = MAX_PT('edw_prd.dws_mbr_bill_df')
            ) mbr_bill
ON      mbr_bill.mbr_id = dim_mbr.mbr_id
INNER JOIN  (
                SELECT  *
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds > 0
            ) pos_his
ON      pos.mbr_id = pos_his.mbr_id
GROUP BY dim_mbr.mbr_mobile
         ,dim_mbr.mbr_level_name
         ,new_coupon.start_time
         ,new_coupon.verifi_time
         ,new_coupon.benefit_name
         ,CASE   WHEN DATEDIFF(new_coupon.verifi_time,dim_mbr.reg_time) >= 1
                     AND DATEDIFF(new_coupon.verifi_time,mbr_bill.first_bill_time) = 0 THEN '历史注册现在首单(历史注册，喜马拉雅首单)'
                 WHEN DATEDIFF(new_coupon.verifi_time,dim_mbr.reg_time) = 0
                     AND DATEDIFF(new_coupon.verifi_time,mbr_bill.first_bill_time) = 0 THEN '新注册新首单（新注册，喜马拉雅首单），领取当天'
                 ELSE '否（非喜马拉雅首单）'
         END
;

SELECT  *
FROM    alg_prd_dev.result_tmp_ximalaya_hyl_1008
;

SELECT  COUNT(1)
FROM    alg_prd_dev.result_tmp_ximalaya_hyl_1008
;

-- SELECT  手机号
--         ,COUNT(1) AS cnt
-- FROM    alg_prd_dev.result_tmp_ximalaya_hyl_1008
-- GROUP BY 手机号
-- HAVING  cnt > 1
-- ;


-- SELECT * FROM alg_prd_dev.result_tmp_ximalaya_hyl_1008 WHERE 手机号='18890009093';
-- -- test
-- SELECT  DISTINCT remark
--         ,activity_id
--         ,activity_type
--         ,activity_status
--         ,sys_name
--         ,activity_create_time
--         ,benefit_type
--         ,template_id
--         ,benefit_name
--         ,template_note
--         ,template_type
--         ,template_remark
--         ,template_product
--         ,template_store
--         ,template_creator
--         ,template_create_time
--         ,template_status
--         ,template_efftive_time
--         ,cdp_id
--         ,activity_parent_type
--         ,template_name
--         ,ds
-- FROM    edw_prd.dwd_mbr_new_coupon_record_df
-- WHERE   ds = '${bizdate}'
-- AND     remark LIKE '%喜马拉雅%'
-- ;