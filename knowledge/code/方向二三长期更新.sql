-- 插入cdp表 截至 完成 bizdate 为昨天为最新的
INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_twentypb_di PARTITION (ds = '${bizdate}')
SELECT mbr_id
      ,最终券
FROM alg_prd_dev.hzy_toward3_end;


--- bizdate为昨天的为最新的
INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_new_df PARTITION (ds = '${bizdate}')
SELECT 会员编码
      ,最终折扣券
FROM alg_prd_dev.hzy_mbr_user_new_end_0815
where 实验对照 = 1
;
