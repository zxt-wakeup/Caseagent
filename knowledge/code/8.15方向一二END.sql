-------- 另一个脚本跑完的基础上跑这个。
--方向一 一倍标准差 长期 全部9折
-------- 方向一，当天的加入 是否发券 设置为是，否则为否。
------- 全量表



-- SELECT count(1) from alg_prd_dev.hzy_mbr_user_new_end_0815 where 实验对照=1;
----

INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_onestd_di PARTITION (ds = '${bizdate}')
SELECT 会员编码
      ,最终折扣券
      ,'是' as 是否发券
FROM alg_prd_dev.hzy_mbr_user_new_end_0815
where 实验对照 = 0
;



--方向二 优化券
INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_new_df PARTITION (ds = '${bizdate}')
SELECT 会员编码
      ,最终折扣券
FROM alg_prd_dev.hzy_mbr_user_new_end_0815
where 实验对照 = 1
;



--方向三 业务20%流量 优化券-- 一次性任务
-- INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_twentypb_di PARTITION (ds = '${bizdate}')
-- SELECT mbr_id
--       ,最终券
-- FROM alg_prd_dev.hzy_linshi1_0815_have_coupon
-- ;


SELECT * from volce_cdp.ads_algo_mbr_coupon_type_new_df WHERE ds=MAX_PT("volce_cdp.ads_algo_mbr_coupon_type_new_df");



--------- 8.13 号临时跑一次
-- INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_new_df PARTITION (ds = '${bizdate}')

-- select 会员编码,最终折扣券 from (
-- select 会员编码, case 
--         WHEN  最终折扣券='(算法)满100减10' then if(RAND()<0.5,'(算法)满100减8','(算法)满100减10')
--         WHEN  最终折扣券='(算法)满150减15' then if(RAND()<0.5,'(算法)满150减10','(算法)满150减15')
--         WHEN  最终折扣券='(算法)满300减30' then if(RAND()<0.5,'(算法)满300减20','(算法)满300减30')
--         WHEN  最终折扣券='(算法)满200减20' then if(RAND()<0.5,'(算法)满200减10','(算法)满200减20')

--         ELSE 最终折扣券 END  最终折扣券
-- from alg_prd_dev.hzy_mbr_user_new_end_0815 where 实验对照=1) ;

select DISTINCT coupon_type from volce_cdp.ads_algo_mbr_coupon_type_new_df where ds=MAX_PT("volce_cdp.ads_algo_mbr_coupon_type_new_df");

select DISTINCT 最终券 from  alg_prd_dev.hzy_linshi1_0815_have_coupon;


SELECT 
      distinct 最终折扣券
FROM alg_prd_dev.hzy_mbr_user_new_end_0815
where 实验对照 = 1