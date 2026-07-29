

-- 20250221 推送
INSERT OVERWRITE table volce_cdp.ads_mbr_user_algo_new_di PARTITION (ds='${bizdate}')
SELECT  b.mbr_id
        ,b.user_type
        ,c.decrypt_mobile
FROM    alg_prd.oned_mbr_marketing_user_coupon_type b
left JOIN (SELECT   ds
            ,mbr_id
        ,reg_time --注册时间
        ,mbr_mobile --注册渠道(参考枚举值)
        ,encrypt_decrypt(mbr_mobile,'decrypt') AS  decrypt_mobile-- 解密
        ,mbr_level_name
FROM    cmdm.dim_mbr_basic --会员基础信息表
WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
AND     mbr_country = 'CN') c
on b.mbr_id = c.mbr_id
WHERE   b.ds = '20250221'
and decrypt_mobile is not null
and EXISTS (SELECT 1 from udi.src_cdp_segmentations_detail_di_new d 
    where d.ds ='20250221' and s_id='1010618' and d.mbr_id=b.mbr_id);
--

---
SELECT  COUNT(1)
FROM    alg_prd.ads_mbr_marketing_user_coupon_type_record_uplift b
left JOIN (SELECT   ds
            ,mbr_id
        ,reg_time --注册时间
        ,mbr_mobile --注册渠道(参考枚举值)
        ,encrypt_decrypt(mbr_mobile,'decrypt') AS  decrypt_mobile-- 解密
        ,mbr_level_name
FROM    cmdm.dim_mbr_basic --会员基础信息表
WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
AND     mbr_country = 'CN') c
on b.mbr_id = c.mbr_id
WHERE   b.ds = '20250214_high'
and decrypt_mobile is not null
and EXISTS (SELECT 1 from udi.src_cdp_segmentations_detail_di_new d 
    where d.ds ='20250214' and s_id='1010364' and d.mbr_id=b.mbr_id);