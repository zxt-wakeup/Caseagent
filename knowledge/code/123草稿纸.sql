---- 
select t,l,COUNT(1) from alg_prd_dev.hzy_feature_1112_union_sample GROUP BY t,l;

SELECT  b.coupon_end_stra,COUNT(1)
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
WHERE   b.ds = MAX_PT('alg_prd.oned_mbr_marketing_user_coupon_type')
and decrypt_mobile is not null
and EXISTS (SELECT 1 from udi.src_cdp_segmentations_detail_di_new d 
    where d.ds ='20241115' and s_id='1008118' and d.mbr_id=b.mbr_id)
    GROUP BY b.coupon_end_stra;