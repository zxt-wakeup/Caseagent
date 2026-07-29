INSERT OVERWRITE TABLE volce_cdp.ads_mbr_user_algo_new_di PARTITION (ds = '${bizdate}')
SELECT 会员编码
      ,折扣券
FROM uat.mbr_user_new_0617
WHERE 是否发券 = '1'
;