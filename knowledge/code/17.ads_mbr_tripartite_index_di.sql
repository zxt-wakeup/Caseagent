SELECT  DISTINCT ds
FROM    uds_dev.ads_mbr_tripartite_coupon_di
WHERE   ds >= 0 and channel not in ('美团','抖音','支付宝','支付宝团购','支付宝学生团购')
;


SELECT  DISTINCT channel
FROM    uds.ads_mbr_tripartite_coupon_di
WHERE   ds in ('20230517','20230519','20230523')
;