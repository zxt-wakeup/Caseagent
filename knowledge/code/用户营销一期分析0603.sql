--用户的完单量分布，四海用户数量分布，出单周期分布，标准差分布
--比如看一个用户，几天出一单，出单周期算的对不对，标准差对不对
--是否沉默标签统计，以及标签打的对不对核验，主要拿一些中高频的用户case验证下
--客单价按照50元一档统计下分布
--同样，优惠占比 优惠金额 的数据也看下，用券的数据抽一下发券和核销看看


---验证会员是否有重复
SELECT mbr_id
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds='${bizdate}'
--AND bill_count >= 1
group by mbr_id HAVING COUNT(1) > 1
;

--1.用户完单量分布
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(bill_count >= 1 AND bill_count < 3,1,0)) AS "1~3单"
      ,SUM(IF(bill_count >= 3 AND bill_count < 5,1,0)) AS "3~5单"
      ,SUM(IF(bill_count >= 5 AND bill_count < 10,1,0)) AS "5~10单"
      ,SUM(IF(bill_count >= 10 AND bill_count < 20,1,0)) AS "10~12单"
      ,SUM(IF(bill_count >= 20 AND bill_count < 30,1,0)) AS "20~30单"
      ,SUM(IF(bill_count >= 30 AND bill_count < 50,1,0)) AS "30~50单"
      ,SUM(IF(bill_count >= 50 ,1,0)) AS "50单以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;

--2.出单周期分布
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(bill_cycle < 7,1,0)) AS "1周以内"
      ,SUM(IF(bill_cycle >= 7 AND bill_cycle < 14,1,0)) AS "1~2周"
      ,SUM(IF(bill_cycle >= 14 AND bill_cycle < 28,1,0)) AS "2~4周"
      ,SUM(IF(bill_cycle >= 28 AND bill_cycle < 60,1,0)) AS "1~2月"
      ,SUM(IF(bill_cycle >= 60 AND bill_cycle < 90,1,0)) AS "2~3月"
      ,SUM(IF(bill_cycle >= 90 AND bill_cycle < 180,1,0)) AS "3~6月"
      ,SUM(IF(bill_cycle >= 180 ,1,0)) AS "半年及以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;

--3.消费时间标准差分布
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(NVL(dissipate_psd,0) = 0,1,0)) AS "0"
      ,SUM(IF(dissipate_psd > 0  AND dissipate_psd < 7,1,0)) AS "1周以内"
      ,SUM(IF(dissipate_psd >= 7  AND dissipate_psd < 14,1,0)) AS "1~2周"
      ,SUM(IF(dissipate_psd >= 14 AND dissipate_psd < 28,1,0)) AS "2~4周"
      ,SUM(IF(dissipate_psd >= 28 AND dissipate_psd < 60,1,0)) AS "1~2月"
      ,SUM(IF(dissipate_psd >= 60 AND dissipate_psd < 90,1,0)) AS "2~3月"
      ,SUM(IF(dissipate_psd >= 90 AND dissipate_psd < 180,1,0)) AS "3~6月"
      ,SUM(IF(dissipate_psd >= 180 ,1,0)) AS "半年及以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;

---4.平均客单价
SELECT mbr_level_name AS "会员等级" 
      ,SUM(IF(avg_money < 50,1,0)) AS "50以内"
      ,SUM(IF(avg_money >= 50  AND avg_money < 100,1,0)) AS "50~100"
      ,SUM(IF(avg_money >= 100 AND avg_money < 150,1,0)) AS "100~150"
      ,SUM(IF(avg_money >= 150 AND avg_money < 200,1,0)) AS "150~200"
      ,SUM(IF(avg_money >= 200 AND avg_money < 250,1,0)) AS "200~250"
      ,SUM(IF(avg_money >= 250 AND avg_money < 300,1,0)) AS "250~300"
      ,SUM(IF(avg_money >= 300 AND avg_money < 350,1,0)) AS "300~350"
      ,SUM(IF(avg_money >= 350 AND avg_money < 400,1,0)) AS "350~400"
      ,SUM(IF(avg_money >= 400 AND avg_money < 450,1,0)) AS "400~450"
      ,SUM(IF(avg_money >= 450 AND avg_money < 500,1,0)) AS "450~500"
      ,SUM(IF(avg_money >= 500 AND avg_money < 550,1,0)) AS "500~550"
      ,SUM(IF(avg_money >= 550 AND avg_money < 600,1,0)) AS "550~600"
      ,SUM(IF(avg_money >= 600 AND avg_money < 650,1,0)) AS "600~650"
      ,SUM(IF(avg_money >= 650 AND avg_money < 700,1,0)) AS "650~700"
      ,SUM(IF(avg_money >= 700 AND avg_money < 750,1,0)) AS "700~750"
      ,SUM(IF(avg_money >= 750 AND avg_money < 800,1,0)) AS "750~800"
      ,SUM(IF(avg_money >= 800 ,1,0)) AS "800及以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;

--5.平均优惠占比
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(NVL(average_reduce_money,0) = 0,1,0)) AS "0"
      ,SUM(IF(average_reduce_money > 0   AND average_reduce_money < 0.03,1,0)) AS "0~3%"
      ,SUM(IF(average_reduce_money >= 0.03  AND average_reduce_money < 0.05,1,0)) AS "3%~5%"
      ,SUM(IF(average_reduce_money >= 0.05 AND average_reduce_money < 0.1,1,0)) AS "5~10%"
      ,SUM(IF(average_reduce_money >= 0.1 AND average_reduce_money < 0.15,1,0)) AS "10~15%"
      ,SUM(IF(average_reduce_money >= 0.15 AND average_reduce_money < 0.2,1,0)) AS "15~20%"
      ,SUM(IF(average_reduce_money >= 0.2 AND average_reduce_money < 0.25,1,0)) AS "20~25%"
      ,SUM(IF(average_reduce_money >= 0.25 AND average_reduce_money < 0.3,1,0)) AS "25~30%"
      ,SUM(IF(average_reduce_money >= 0.3 ,1,0)) AS "30%及以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
; 

--6.平均优惠金额  
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(NVL(avg_reduce_money,0) = 0,1,0)) AS "0"
      ,SUM(IF(avg_reduce_money > 0   AND avg_reduce_money < 5,1,0)) AS "0~5"
      ,SUM(IF(avg_reduce_money >= 5  AND avg_reduce_money < 10,1,0)) AS "5~10"
      ,SUM(IF(avg_reduce_money >= 10 AND avg_reduce_money < 20,1,0)) AS "10~20"
      ,SUM(IF(avg_reduce_money >= 20 AND avg_reduce_money < 30,1,0)) AS "20~30"
      ,SUM(IF(avg_reduce_money >= 30 AND avg_reduce_money < 40,1,0)) AS "30~40"
      ,SUM(IF(avg_reduce_money >= 40 AND avg_reduce_money < 50,1,0)) AS "50~50"
      ,SUM(IF(avg_reduce_money >= 50 AND avg_reduce_money < 60,1,0)) AS "50~60"
      ,SUM(IF(avg_reduce_money >= 60 AND avg_reduce_money < 70,1,0)) AS "60~70"
      ,SUM(IF(avg_reduce_money >= 70 AND avg_reduce_money < 80,1,0)) AS "70~80"
      ,SUM(IF(avg_reduce_money >= 80 AND avg_reduce_money < 90,1,0)) AS "80~90"
      ,SUM(IF(avg_reduce_money >= 90 AND avg_reduce_money < 100,1,0)) AS "90~100"
      ,SUM(IF(avg_reduce_money >= 100 ,1,0)) AS "100及以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
; 

--7.优惠订单中平均优惠占比 
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(NVL(reduce_money_pro,0) = 0,1,0)) AS "0"
      ,SUM(IF(reduce_money_pro > 0   AND reduce_money_pro < 0.03,1,0)) AS "0~3%"
      ,SUM(IF(reduce_money_pro >= 0.03  AND reduce_money_pro < 0.05,1,0)) AS "3%~5%"
      ,SUM(IF(reduce_money_pro >= 0.05 AND reduce_money_pro < 0.1,1,0)) AS "5~10%"
      ,SUM(IF(reduce_money_pro >= 0.1 AND reduce_money_pro < 0.15,1,0)) AS "10~15%"
      ,SUM(IF(reduce_money_pro >= 0.15 AND reduce_money_pro < 0.2,1,0)) AS "15~20%"
      ,SUM(IF(reduce_money_pro >= 0.2 AND reduce_money_pro < 0.25,1,0)) AS "20~25%"
      ,SUM(IF(reduce_money_pro >= 0.25 AND reduce_money_pro < 0.3,1,0)) AS "25~30%"
      ,SUM(IF(reduce_money_pro >= 0.3 AND reduce_money_pro < 0.35,1,0)) AS "30~35%"
      ,SUM(IF(reduce_money_pro >= 0.35 AND reduce_money_pro < 0.4,1,0)) AS "35~40%"
      ,SUM(IF(reduce_money_pro >= 0.4 AND reduce_money_pro < 0.45,1,0)) AS "40~45%"
      ,SUM(IF(reduce_money_pro >= 0.45 AND reduce_money_pro < 0.5,1,0)) AS "45~50%"
      ,SUM(IF(reduce_money_pro >= 0.5 ,1,0)) AS "50%及以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
; 

--8.发券数量
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(NVL(coupons_count,0) = 0,1,0)) AS "0"
      ,SUM(IF(coupons_count >= 1  AND coupons_count < 5,1,0)) AS "1~5次"
      ,SUM(IF(coupons_count >= 5  AND coupons_count < 10,1,0)) AS "5~10次"
      ,SUM(IF(coupons_count >= 10 AND coupons_count < 15,1,0)) AS "10~15次"
      ,SUM(IF(coupons_count >= 15 AND coupons_count < 20,1,0)) AS "15~20次"
      ,SUM(IF(coupons_count >= 20 AND coupons_count < 25,1,0)) AS "20~25次"
      ,SUM(IF(coupons_count >= 25 AND coupons_count < 30,1,0)) AS "25~30次"
      ,SUM(IF(coupons_count >= 30 AND coupons_count < 35,1,0)) AS "30~35次"
      ,SUM(IF(coupons_count >= 35 AND coupons_count < 40,1,0)) AS "35~40次"
      ,SUM(IF(coupons_count >= 40 AND coupons_count < 45,1,0)) AS "40~45次"
      ,SUM(IF(coupons_count >= 45 AND coupons_count < 50,1,0)) AS "45~50次"
      ,SUM(IF(coupons_count >= 50 ,1,0)) AS "50次及以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;

--9.核销次数
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(NVL(is_hx,0) = 0,1,0)) AS "0"
      ,SUM(IF(is_hx >= 1  AND is_hx < 5,1,0)) AS "1~5次"
      ,SUM(IF(is_hx >= 5  AND is_hx < 10,1,0)) AS "5~10次"
      ,SUM(IF(is_hx >= 10 AND is_hx < 15,1,0)) AS "10~15次"
      ,SUM(IF(is_hx >= 15 AND is_hx < 20,1,0)) AS "15~20次"
      ,SUM(IF(is_hx >= 20 AND is_hx < 25,1,0)) AS "20~25次"
      ,SUM(IF(is_hx >= 25 AND is_hx < 30,1,0)) AS "25~30次"
      ,SUM(IF(is_hx >= 30 AND is_hx < 35,1,0)) AS "30~35次"
      ,SUM(IF(is_hx >= 35 AND is_hx < 40,1,0)) AS "35~40次"
      ,SUM(IF(is_hx >= 40 AND is_hx < 45,1,0)) AS "40~45次"
      ,SUM(IF(is_hx >= 45 AND is_hx < 50,1,0)) AS "45~50次"
      ,SUM(IF(is_hx >= 50 ,1,0)) AS "50次及以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;

--10.券核销比例
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(NVL(hx_pro,0) = 0,1,0)) AS "0"
      ,SUM(IF(hx_pro > 0   AND hx_pro < 0.03,1,0)) AS "0~3%"
      ,SUM(IF(hx_pro >= 0.03  AND hx_pro < 0.05,1,0)) AS "3%~5%"
      ,SUM(IF(hx_pro >= 0.05 AND hx_pro < 0.1,1,0)) AS "5~10%"
      ,SUM(IF(hx_pro >= 0.1 AND hx_pro < 0.15,1,0)) AS "10~15%"
      ,SUM(IF(hx_pro >= 0.15 AND hx_pro < 0.2,1,0)) AS "15~20%"
      ,SUM(IF(hx_pro >= 0.2 AND hx_pro < 0.25,1,0)) AS "20~25%"
      ,SUM(IF(hx_pro >= 0.25 AND hx_pro < 0.3,1,0)) AS "25~30%"
      ,SUM(IF(hx_pro >= 0.3 AND hx_pro < 0.35,1,0)) AS "30~35%"
      ,SUM(IF(hx_pro >= 0.35 AND hx_pro < 0.4,1,0)) AS "35~40%"
      ,SUM(IF(hx_pro >= 0.4 AND hx_pro < 0.45,1,0)) AS "40~45%"
      ,SUM(IF(hx_pro >= 0.45 AND hx_pro < 0.5,1,0)) AS "45~50%"
      ,SUM(IF(hx_pro >= 0.5 AND hx_pro < 0.55,1,0)) AS "50~55%"
      ,SUM(IF(hx_pro >= 0.55 AND hx_pro < 0.6,1,0)) AS "55~60%"
      ,SUM(IF(hx_pro >= 0.6 AND hx_pro < 0.65,1,0)) AS "60~65%"
      ,SUM(IF(hx_pro >= 0.65 AND hx_pro < 0.7,1,0)) AS "65~70%"
      ,SUM(IF(hx_pro >= 0.7 AND hx_pro < 0.75,1,0)) AS "70~75%"
      ,SUM(IF(hx_pro >= 0.75 AND hx_pro < 0.8,1,0)) AS "75~80%"
      ,SUM(IF(hx_pro >= 0.8 ,1,0)) AS "80%及以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;


--11.小券核销比例(<=20)
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(NVL(min_coupons_hx_pro,0) = 0,1,0)) AS "0"
      ,SUM(IF(min_coupons_hx_pro > 0   AND min_coupons_hx_pro < 0.03,1,0)) AS "0~3%"
      ,SUM(IF(min_coupons_hx_pro >= 0.03  AND min_coupons_hx_pro < 0.05,1,0)) AS "3%~5%"
      ,SUM(IF(min_coupons_hx_pro >= 0.05 AND min_coupons_hx_pro < 0.1,1,0)) AS "5~10%"
      ,SUM(IF(min_coupons_hx_pro >= 0.1 AND min_coupons_hx_pro < 0.15,1,0)) AS "10~15%"
      ,SUM(IF(min_coupons_hx_pro >= 0.15 AND min_coupons_hx_pro < 0.2,1,0)) AS "15~20%"
      ,SUM(IF(min_coupons_hx_pro >= 0.2 AND min_coupons_hx_pro < 0.25,1,0)) AS "20~25%"
      ,SUM(IF(min_coupons_hx_pro >= 0.25 AND min_coupons_hx_pro < 0.3,1,0)) AS "25~30%"
      ,SUM(IF(min_coupons_hx_pro >= 0.3 AND min_coupons_hx_pro < 0.35,1,0)) AS "30~35%"
      ,SUM(IF(min_coupons_hx_pro >= 0.35 AND min_coupons_hx_pro < 0.4,1,0)) AS "35~40%"
      ,SUM(IF(min_coupons_hx_pro >= 0.4 AND min_coupons_hx_pro < 0.45,1,0)) AS "40~45%"
      ,SUM(IF(min_coupons_hx_pro >= 0.45 AND min_coupons_hx_pro < 0.5,1,0)) AS "45~50%"
      ,SUM(IF(min_coupons_hx_pro >= 0.5 AND min_coupons_hx_pro < 0.55,1,0)) AS "50~55%"
      ,SUM(IF(min_coupons_hx_pro >= 0.55 AND min_coupons_hx_pro < 0.6,1,0)) AS "55~60%"
      ,SUM(IF(min_coupons_hx_pro >= 0.6 AND min_coupons_hx_pro < 0.65,1,0)) AS "60~65%"
      ,SUM(IF(min_coupons_hx_pro >= 0.65 AND min_coupons_hx_pro < 0.7,1,0)) AS "65~70%"
      ,SUM(IF(min_coupons_hx_pro >= 0.7 AND min_coupons_hx_pro < 0.75,1,0)) AS "70~75%"
      ,SUM(IF(min_coupons_hx_pro >= 0.75 AND min_coupons_hx_pro < 0.8,1,0)) AS "75~80%"
      ,SUM(IF(min_coupons_hx_pro >= 0.8 ,1,0)) AS "80%及以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;

--12.大券核销比例(>20)
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(NVL(max_coupons_hx_pro,0) = 0,1,0)) AS "0"
      ,SUM(IF(max_coupons_hx_pro > 0   AND max_coupons_hx_pro < 0.03,1,0)) AS "0~3%"
      ,SUM(IF(max_coupons_hx_pro >= 0.03  AND max_coupons_hx_pro < 0.05,1,0)) AS "3%~5%"
      ,SUM(IF(max_coupons_hx_pro >= 0.05 AND max_coupons_hx_pro < 0.1,1,0)) AS "5~10%"
      ,SUM(IF(max_coupons_hx_pro >= 0.1 AND max_coupons_hx_pro < 0.15,1,0)) AS "10~15%"
      ,SUM(IF(max_coupons_hx_pro >= 0.15 AND max_coupons_hx_pro < 0.2,1,0)) AS "15~20%"
      ,SUM(IF(max_coupons_hx_pro >= 0.2 AND max_coupons_hx_pro < 0.25,1,0)) AS "20~25%"
      ,SUM(IF(max_coupons_hx_pro >= 0.25 AND max_coupons_hx_pro < 0.3,1,0)) AS "25~30%"
      ,SUM(IF(max_coupons_hx_pro >= 0.3 AND max_coupons_hx_pro < 0.35,1,0)) AS "30~35%"
      ,SUM(IF(max_coupons_hx_pro >= 0.35 AND max_coupons_hx_pro < 0.4,1,0)) AS "35~40%"
      ,SUM(IF(max_coupons_hx_pro >= 0.4 AND max_coupons_hx_pro < 0.45,1,0)) AS "40~45%"
      ,SUM(IF(max_coupons_hx_pro >= 0.45 AND max_coupons_hx_pro < 0.5,1,0)) AS "45~50%"
      ,SUM(IF(max_coupons_hx_pro >= 0.5 AND max_coupons_hx_pro < 0.55,1,0)) AS "50~55%"
      ,SUM(IF(max_coupons_hx_pro >= 0.55 AND max_coupons_hx_pro < 0.6,1,0)) AS "55~60%"
      ,SUM(IF(max_coupons_hx_pro >= 0.6 AND max_coupons_hx_pro < 0.65,1,0)) AS "60~65%"
      ,SUM(IF(max_coupons_hx_pro >= 0.65 AND max_coupons_hx_pro < 0.7,1,0)) AS "65~70%"
      ,SUM(IF(max_coupons_hx_pro >= 0.7 AND max_coupons_hx_pro < 0.75,1,0)) AS "70~75%"
      ,SUM(IF(max_coupons_hx_pro >= 0.75 AND max_coupons_hx_pro < 0.8,1,0)) AS "75~80%"
      ,SUM(IF(max_coupons_hx_pro >= 0.8 ,1,0)) AS "80%及以上"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;
--13.是否券唤醒出单
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(if_awaken = '是',1,0)) AS "是"
      ,SUM(IF(if_awaken = '否',1,0)) AS "否"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;

--14.是否沉默
SELECT mbr_level_name AS "会员等级"
      ,SUM(IF(if_silent = '是',1,0)) AS "是"
      ,SUM(IF(if_silent = '否',1,0)) AS "否"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;


-----抽数据验证沉默用户
--抽取会员0300000055997320
--最近消费距今时间31天，出单周期为15天，标准差为5，规格为出单周期+3倍标准差为15+15=30<最近消费距今时间31天 判断为沉默用户

SELECT *
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
  AND mbr_level_name = '黑海'
  AND if_silent = '是'
;


SELECT *
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= '${bizdate_1095}' 
    AND mbr_id = '0300000055997320'

----黑海会员下单过少排查
SELECT *
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count <= 3
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
  AND mbr_level_name = '黑海'
;


---4.平均客单价 客单价低于50元的黑海
SELECT *
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
  AND mbr_level_name = '黑海' 
  AND avg_money < 50
;


SELECT *
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= '${bizdate_1095}' 
    AND mbr_id = '1-2931384034'


SELECT *
                    FROM edw_prd.dwd_trd_order_di
                    WHERE ds >= '${bizdate_1095}'
                    AND dish_type = '1'
                    AND dish_price > 0
                    AND dish_name NOT LIKE '%自选%'
                    AND mbr_id = '1-2931384034'
                    AND dish_code IS NOT NULL
                    ;

SELECT *
FROM alg_prd.ads_shuhai_hpp_spu_info_df
where ds=20240603
  AND type='new'
;


----------------------------------标签分析-------------------------------------------------
DROP TABLE uat.user_0605;
CREATE TABLE uat.user_0605 AS 
WITH tj AS (
        SELECT mbr_id
              ,SUM(bill_count_date) AS bill_count_date          --完单量
              ,SUM(account_money_date) AS account_money_date    --消费金额
              ,SUM(reduce_money_date) AS reduce_money_date      --优惠金额
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds >= 20240507
            AND ds <= 20240513
            --AND if_coupons = '有券'
            GROUP BY mbr_id
)
,yq AS (
    SELECT mbr_id 
          ,MAX(if_coupons) AS if_coupons
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds >= 20240507
            AND ds <= 20240513
            --AND if_coupons = '有券'
            GROUP BY mbr_id
)
,cm AS (
    SELECT mbr_id,if_silent_1,if_silent_2,if_silent    
  ,is_stu
  ,is_emp 
  ,is_hkh
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = 20240506 
)
SELECT  a.mbr_level_name AS "会员等级"
        ,cm.if_silent_1 AS "是否沉默（一倍标准差）"
        ,cm.if_silent_2 AS "是否沉默（两倍标准差）"
        ,cm.if_silent AS "是否沉默（三倍标准差）"
        ,silent AS "沉默分级"
        ,CASE WHEN a.bill_count = 1 THEN '1单'
              WHEN a.bill_count = 2 THEN '2单'
              WHEN a.bill_count = 3 THEN '3~5单'
              WHEN a.bill_count = 4 THEN '5~10单'
              WHEN a.bill_count = 5 THEN '10~20单'
              WHEN a.bill_count = 6 THEN '20单及以上'
            ELSE NULL END 
        AS "完单分组"
        ,CASE WHEN a.account_money = 1 THEN '200以内'
              WHEN a.account_money = 2 THEN '200~500'
              WHEN a.account_money = 3 THEN '500~1000'
              WHEN a.account_money = 4 THEN '1000~5000'
              WHEN a.account_money = 5 THEN '5000~10000'
              WHEN a.account_money = 6 THEN '10000及以上'
            ELSE NULL END 
        AS "消费金额分组"
        ,CASE WHEN a.reg_time = 1 THEN '3个月以内'
              WHEN a.reg_time = 2 THEN '3~6个月'
              WHEN a.reg_time = 3 THEN '6~12个月'
              WHEN a.reg_time = 4 THEN '1~2年'
              WHEN a.reg_time = 5 THEN '2~3年'
              WHEN a.reg_time = 6 THEN '3年及以上'
            ELSE NULL END 
        AS "会员时长分组"
        ,CASE WHEN a.avg_money = 1 THEN '100以内'
              WHEN a.avg_money = 2 THEN '100~150'
              WHEN a.avg_money = 3 THEN '150~200'
              WHEN a.avg_money = 4 THEN '200~300'
              WHEN a.avg_money = 5 THEN '300~500'
              WHEN a.avg_money = 6 THEN '500及以上'
            ELSE NULL END 
        AS "平均单价分组"
        --,CASE WHEN a.account_money_psd = 1 THEN '100以内'
        --      WHEN a.account_money_psd = 2 THEN '100~150'
        --      WHEN a.account_money_psd = 3 THEN '150~200'
        --      WHEN a.account_money_psd = 4 THEN '200~300'
        --      WHEN a.account_money_psd = 5 THEN '300~500'
        --      WHEN a.account_money_psd = 6 THEN '500及以上'
        --    ELSE NULL END 
        --AS "平均单价标准差分组" 
        ,CASE WHEN a.average_pro_zb = 1 THEN '前1/3'
              WHEN a.average_pro_zb = 2 THEN '中1/3'
              WHEN a.average_pro_zb = 3 THEN '后1/3'
            ELSE NULL END 
        AS "优惠权重分组" 
        ,yq.if_coupons AS "是否有券"
        ,COUNT(1) AS "人群数量"
        ,SUM(tj.bill_count_date) AS "完单量"          --完单量
        ,SUM(tj.bill_count_date)/COUNT(1) AS "人均完单量"          --完单量        
        ,COUNT(IF(tj.bill_count_date = 0 ,NULL ,tj.bill_count_date)) AS "完单会员"          --完单量
        ,SUM(tj.account_money_date) AS "消费金额"    --消费金额
        ,SUM(tj.account_money_date)/COUNT(1) AS "人均消费金额"    --消费金额
        ,SUM(tj.reduce_money_date) AS "优惠金额"      --优惠金额
        ,SUM(tj.reduce_money_date)/COUNT(1) AS "人均优惠金额"      --优惠金额
        ,COUNT(IF(tj.reduce_money_date = 0 ,NULL ,tj.reduce_money_date)) AS "优惠单数"      --优惠金额
FROM alg_prd.dws_mbr_marketing_df AS a 
LEFT JOIN yq
       ON a.mbr_id = yq.mbr_id  
LEFT JOIN tj
       ON a.mbr_id = tj.mbr_id
LEFT JOIN cm
       ON a.mbr_id = cm.mbr_id
WHERE a.ds = 20240506
  AND a.bill_count IN ('1','2','3','4','5','6')
  AND a.account_money IN ('1','2','3','4','5','6')
  AND a.reg_time IN ('1','2','3','4','5','6')
  AND a.avg_money IN ('1','2','3','4','5','6')
  AND a.account_money_psd IN ('1','2','3','4','5','6')
  AND a.average_pro_zb IN ('1','2','3','4','5','6')
  AND yq.if_coupons IN ('有券','无券')
  AND cm.is_stu IS NULL 
  AND cm.is_emp IS NULL 
  AND cm.is_hkh = 0
GROUP BY a.bill_count         --完单分组
        ,a.account_money      --消费金额分组
        ,a.reg_time           --会员时长分组
        ,a.avg_money          --平均单价分组
        --,a.account_money_psd  --平均单价标准差分组
        ,a.average_pro_zb     --优惠权重分组
        ,yq.if_coupons
        ,a.mbr_level_name
        ,cm.if_silent_1
        ,cm.if_silent_2
        ,cm.if_silent
        ,cm.silent
;



SELECT SUM(人群数量)
FROM uat.user_0605 AS a 
;



SELECT COUNT(1)
FROM alg_prd.dws_mbr_marketing_df AS a
WHERE ds = 20240506
;
-----------------------------------------------------
--出一个简单的分析结果：
--    对用户数据有一个初步的认知，输出一个报告
--    1、用户基础数据分布
--        比如现有的会员数量，各个会员等级的数量及占比
--        不同会员等级中，发券和不发券的用户占比
--    2、用户标签分档数据是否显著
--    3、用户分群是否有收益，以及对应的用户量
--        对比各群体发券不发券的出单，消费，优惠数据，最好能与历史同时间窗口做一下增量对比
--    4、不同沉默口径上对应的用户量，以及用户在有券没券上的增量差异，以及自然回流差异，以及对应的优惠成本，带来的单量，这个能不能往四象限上靠拢
--    5、最终确定的用户群，过滤掉不可触达的之后，还有多少用户量
--    需要关注的两个点：
--        1、优惠敏感的判断是否有明显的区分度
--        2、标签组合之后的群体，哪些是有明显差异的


--    1、现有的会员数量，各个会员等级的数量及占比
SELECT mbr_level_name AS "会员等级"
      ,COUNT(1) AS "会员数量"
FROM alg_prd.dwd_mbr_marketing_df 
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;
--    2、不同会员等级中，发券和不发券的用户占比
WITH
yq AS (
    SELECT mbr_id 
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds >= 20240507
            AND ds <= 20240513
            AND if_coupons = '有券'
            GROUP BY mbr_id
)
,coupons_lifespan AS (
    SELECT mbr_id,COUNT(1) sl
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
  AND template_type = '满减券'
  AND is_hx = 'Y'
  AND REPLACE(SUBSTR(verifi_time,1,10),'-','') IN ('20240507','20240508','20240509','20240510','20240511','20240512','20240513')
  --AND mbr_id = 'n-7786489'
  GROUP BY mbr_id
)
SELECT mbr_level_name AS "会员等级"
      ,COUNT(1) AS "会员数量"
      ,SUM(IF(yq.mbr_id IS NOT NULL,1,0)) AS "有券"
      ,SUM(IF(yq.mbr_id IS NULL,1,0)) AS "无券"
      ,SUM(IF(coupons_lifespan.mbr_id IS NOT NULL,1,0)) AS "核销人数"
FROM alg_prd.dwd_mbr_marketing_df AS a  
LEFT JOIN yq
       ON a.mbr_id = yq.mbr_id
LEFT JOIN coupons_lifespan
       ON a.mbr_id = coupons_lifespan.mbr_id
WHERE ds = '${bizdate}'
AND bill_count >= 1
  AND is_stu IS NULL 
  AND is_emp IS NULL 
  AND is_hkh = 0
GROUP BY mbr_level_name
;

--    3、对比各群体发券不发券的出单，消费，优惠数据，最好能与历史同时间窗口做一下增量对比
WITH tj AS (
        SELECT mbr_id
              ,SUM(bill_count_date) AS bill_count_date          --完单量
              ,SUM(account_money_date) AS account_money_date    --消费金额
              ,SUM(reduce_money_date) AS reduce_money_date      --优惠金额
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds >= 20240507
            AND ds <= 20240513
            --AND if_coupons = '有券'
            GROUP BY mbr_id
)
,yq AS (
    SELECT mbr_id 
          ,MAX(if_coupons) AS if_coupons
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds >= 20240507
            AND ds <= 20240513
            --AND if_coupons = '有券'
            GROUP BY mbr_id
)
,cm AS (
    SELECT mbr_id,if_silent_1,if_silent_2,if_silent
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = 20240506 
)
SELECT  a.mbr_level_name AS "会员等级"
        ,CASE WHEN a.bill_count = 1 THEN '1单'
              WHEN a.bill_count = 2 THEN '2单'
              WHEN a.bill_count = 3 THEN '3~5单'
              WHEN a.bill_count = 4 THEN '5~10单'
              WHEN a.bill_count = 5 THEN '10~20单'
              WHEN a.bill_count = 6 THEN '20单及以上'
            ELSE NULL END 
        AS "完单分组"
        ,CASE WHEN a.average_pro_zb = 1 THEN '前1/3'
              WHEN a.average_pro_zb = 2 THEN '中1/3'
              WHEN a.average_pro_zb = 3 THEN '后1/3'
            ELSE NULL END 
        AS "优惠权重分组" 
        ,silent AS "沉默分级"
        ,CASE WHEN a.avg_money = 1 THEN '100以内'
              WHEN a.avg_money = 2 THEN '100~150'
              WHEN a.avg_money = 3 THEN '150~200'
              WHEN a.avg_money = 4 THEN '200~300'
              WHEN a.avg_money = 5 THEN '300~500'
              WHEN a.avg_money = 6 THEN '500及以上'
            ELSE NULL END 
        AS "平均单价分组"
        ,CASE WHEN a.reg_time = 1 THEN '3个月以内'
              WHEN a.reg_time = 2 THEN '3~6个月'
              WHEN a.reg_time = 3 THEN '6~12个月'
              WHEN a.reg_time = 4 THEN '1~2年'
              WHEN a.reg_time = 5 THEN '2~3年'
              WHEN a.reg_time = 6 THEN '3年及以上'
            ELSE NULL END 
        AS "会员时长分组"
        ,SUM(IF(yq.if_coupons = '有券',tj.bill_count_date,0))/SUM(IF(yq.if_coupons = '有券',1,0)) AS "有券人均完单量"
        ,SUM(IF(yq.if_coupons = '无券',tj.bill_count_date,0))/SUM(IF(yq.if_coupons = '无券',1,0)) AS "无券人均完单量" 
        ,SUM(IF(yq.if_coupons = '有券',1,0)) AS "有券"   
        ,SUM(IF(yq.if_coupons = '无券',1,0)) AS "无券"
FROM alg_prd.dws_mbr_marketing_df AS a 
LEFT JOIN yq
       ON a.mbr_id = yq.mbr_id  
LEFT JOIN tj
       ON a.mbr_id = tj.mbr_id
LEFT JOIN cm
       ON a.mbr_id = cm.mbr_id
WHERE a.ds = 20240506
  AND a.bill_count IN ('1','2','3','4','5','6')
  AND a.account_money IN ('1','2','3','4','5','6')
  AND a.reg_time IN ('1','2','3','4','5','6')
  AND a.avg_money IN ('1','2','3','4','5','6')
  AND a.account_money_psd IN ('1','2','3','4','5','6')
  AND a.average_pro_zb IN ('1','2','3','4','5','6')
  --AND yq.if_coupons IN ('有券','无券')
GROUP BY a.mbr_level_name        
        ,a.bill_count         --完单分组
        ,a.average_pro_zb     --优惠权重分组
        ,a.avg_money          --平均单价分组
        ,cm.silent
        ,a.reg_time
;
