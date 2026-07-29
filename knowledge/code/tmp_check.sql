SELECT  *
FROM    alg_prd_dev.2023_annual_1231_all_crm
WHERE   省份排名 IS NULL
;

SELECT  COUNT (DISTINCT 会员id)
FROM    uat.c_xiao_dou_20231218_01
WHERE    特殊节日均消费会员数=1
;




-- 结果无NULL
SELECT  IF(本年消费金额 = 0 ,'未消费人数','有消费人数') AS data_type
        ,COUNT(*) AS 表总数
        ,MIN(注册时间) AS 最小_注册时间
        ,MAX(注册时间) AS 最大_注册时间
        ,COUNT(IF(注册时间 = '' OR 注册时间 IS NULL,会员id,NULL)) AS 注册时间_为空人数
        ,MIN(第多少位会员) AS 最小_第多少位会员
        ,MAX(第多少位会员) AS 最大_第多少位会员
        ,COUNT(IF(第多少位会员 = '' OR 第多少位会员 IS NULL,会员id,NULL)) AS 第多少位会员_为空人数
        ,MIN(陪伴天数) AS 最小_陪伴天数
        ,MAX(陪伴天数) AS 最大_陪伴天数
        ,COUNT(IF(陪伴天数 = 0 OR 陪伴天数 IS NULL,会员id,NULL)) AS 陪伴天数_为空人数
        ,CAST(MIN(本年消费次数) AS STRING) AS 最小_本年消费次数
        ,CAST(MAX(本年消费次数) AS STRING) AS 最大_本年消费次数
        ,COUNT(IF(本年消费次数 IS NULL,会员id,NULL)) AS 本年消费次数_为空人数
        ,COUNT(IF(本年消费次数 = 0,会员id,NULL)) AS 本年消费次数_为0人数
        ,MIN(历史消费金额) AS 最小_历史消费金额
        ,MAX(历史消费金额) AS 最大_历史消费金额
        ,COUNT(IF(历史消费金额 IS NULL,会员id,NULL)) AS 历史消费金额_为空人数
        ,COUNT(IF(历史消费金额 = 0,会员id,NULL)) AS 历史消费金额_为0人数
        ,MIN(本年消费金额) AS 最小_本年消费金额
        ,MAX(本年消费金额) AS 最大_本年消费金额
        ,COUNT(IF(本年消费金额 IS NULL,会员id,NULL)) AS 本年消费金额_为空人数
        ,COUNT(IF(本年消费金额 = 0,会员id,NULL)) AS 本年消费金额_为0人数
        ,COUNT(IF(归属省份 IS NULL,会员id,NULL)) AS 归属省份_为空人数
        ,COUNT(IF(归属城市 IS NULL,会员id,NULL)) AS 归属城市_为空人数
        ,MIN(全国排名) AS 最小_全国排名
        ,MAX(全国排名) AS 最大_全国排名
        ,COUNT(IF(全国排名 IS NULL,会员id,NULL)) AS 全国排名_为空人数
        ,MIN(省份排名) AS 最小_省份排名
        ,MAX(省份排名) AS 最大_省份排名
        ,COUNT(IF(省份排名 IS NULL,会员id,NULL)) AS 省份排名_为空人数
        ,MIN(城市排名) AS 最小_城市排名
        ,MAX(城市排名) AS 最大_城市排名
        ,COUNT(IF(城市排名 IS NULL,会员id,NULL)) AS 城市排名_为空人数
        ,MIN(CAST(REPLACE(全国打败比例,'%','') AS DOUBLE)) AS 最小_全国打败比例
        ,MAX(CAST(REPLACE(全国打败比例,'%','') AS DOUBLE)) AS 最大_全国打败比例
        ,COUNT(IF(全国打败比例 IS NULL,会员id,NULL)) AS 全国打败比例为空
        ,CAST(MIN(平均就餐人数) AS STRING) AS 最小_平均就餐人数
        ,CAST(MAX(平均就餐人数) AS STRING) AS 最大_平均就餐人数
        ,COUNT(IF(平均就餐人数 IS NULL,会员id,NULL)) AS 平均就餐人数_为空人数
        ,COUNT(IF(平均就餐人数 = 0,会员id,NULL)) AS 平均就餐人数_为0人数
        ,CAST(MIN(消费省份数) AS STRING) AS 最小_消费省份数
        ,CAST(MAX(消费省份数) AS STRING) AS 最大_消费省份数
        ,COUNT(IF(消费省份数 IS NULL,会员id,NULL)) AS 消费省份数_为空人数
        ,COUNT(IF(消费省份数 = 0,会员id,NULL)) AS 消费省份数_为0人数
        ,MIN(海底捞有门店的省份数) AS 最小_海底捞有门店的省份数
        ,MAX(海底捞有门店的省份数) AS 最大_海底捞有门店的省份数
        ,COUNT(IF(海底捞有门店的省份数 IS NULL,会员id,NULL)) AS 海底捞有门店的省份数_为空人数
        ,COUNT(IF(海底捞有门店的省份数 = 0,会员id,NULL)) AS 海底捞有门店的省份数_为0人数
        ,MIN(CAST(REPLACE(有门店省份占比,'%','') AS DOUBLE)) AS 最小_有门店省份占比
        ,MAX(CAST(REPLACE(有门店省份占比,'%','') AS DOUBLE)) AS 最大_有门店省份占比
        ,COUNT(IF(有门店省份占比 IS NULL,会员id,NULL)) AS 有门店省份占比_为空人数
        ,COUNT(IF(有门店省份占比 = 0,会员id,NULL)) AS 有门店省份占比_为0人数
        ,CAST(MIN(消费城市数) AS STRING) AS 最小_消费城市数
        ,CAST(MAX(消费城市数) AS STRING) AS 最大_消费城市数
        ,COUNT(IF(消费城市数 IS NULL,会员id,NULL)) AS 消费城市数_为空人数
        ,COUNT(IF(消费城市数 = 0,会员id,NULL)) AS 消费城市数_为0人数
        ,CAST(MIN(消费门店数) AS STRING) AS 最小_消费门店数
        ,CAST(MAX(消费门店数) AS STRING) AS 最大_消费门店数
        ,COUNT(IF(消费门店数 IS NULL,会员id,NULL)) AS 消费门店数_为空人数
        ,COUNT(IF(消费门店数 = 0,会员id,NULL)) AS 消费门店数_为0人数
        ,CAST(MIN(最多消费门店名) AS STRING) AS 最小_最多消费门店名
        ,CAST(MAX(最多消费门店名) AS STRING) AS 最大_最多消费门店名
        ,COUNT(IF(最多消费门店名 IS NULL,会员id,NULL)) AS 最多消费门店名_为空人数
        ,MIN(最高一次消费金额) AS 最小_最高一次消费金额
        ,MAX(最高一次消费金额) AS 最大_最高一次消费金额
        ,COUNT(IF(最高一次消费金额 IS NULL,会员id,NULL)) AS 最高一次消费金额_为空人数
        ,COUNT(IF(最高一次消费金额 = 0,会员id,NULL)) AS 最高一次消费金额_为0人数
        ,CAST(MIN(最晚消费时间) AS STRING) AS 最小_最晚消费时间
        ,CAST(MAX(最晚消费时间) AS STRING) AS 最大_最晚消费时间
        ,COUNT(IF(最晚消费时间 IS NULL,会员id,NULL)) AS 最晚消费时间_为空人数
        ,CAST(MIN(最晚消费时间段) AS STRING) AS 最小_最晚消费时间段
        ,CAST(MAX(最晚消费时间段) AS STRING) AS 最大_最晚消费时间段
        ,COUNT(IF(最晚消费时间段 IS NULL,会员id,NULL)) AS 最晚消费时间段_为空人数
        ,CAST(MIN(消费时间段内的消费次数) AS STRING) AS 最小_消费时间段内的消费次数
        ,CAST(MAX(消费时间段内的消费次数) AS STRING) AS 最大_消费时间段内的消费次数
        ,COUNT(IF(消费时间段内的消费次数 IS NULL,会员id,NULL)) AS 消费时间段内的消费次数_为空人数
        ,COUNT(IF(消费时间段内的消费次数 = 0,会员id,NULL)) AS 消费时间段内的消费次数_为0人数
        ,COUNT(IF(特殊节日均消费会员数 = 1,会员id,NULL)) AS 特殊节日均消费会员数
        ,MIN(会员生日消费人数) AS 最小_会员生日消费人数
        ,MAX(会员生日消费人数) AS 最大_会员生日消费人数
        ,COUNT(IF(会员生日消费人数 IS NULL,会员id,NULL)) AS 会员生日消费人数_为空人数
        ,COUNT(IF(会员生日消费人数 = 0,会员id,NULL)) AS 会员生日消费人数_为0人数
        ,CAST(MIN(第一季度最爱菜品) AS STRING) AS 最小_第一季度最爱菜品
        ,CAST(MAX(第一季度最爱菜品) AS STRING) AS 最大_第一季度最爱菜品
        ,COUNT(IF(第一季度最爱菜品 = '' OR 第一季度最爱菜品 IS NULL,会员id,NULL)) AS 第一季度最爱菜品_为空人数
        ,CAST(MIN(第二季度最爱菜品) AS STRING) AS 最小_第二季度最爱菜品
        ,CAST(MAX(第二季度最爱菜品) AS STRING) AS 最大_第二季度最爱菜品
        ,COUNT(IF(第二季度最爱菜品 = '' OR 第二季度最爱菜品 IS NULL,会员id,NULL)) AS 第二季度最爱菜品_为空人数
        ,CAST(MIN(第三季度最爱菜品) AS STRING) AS 最小_第三季度最爱菜品
        ,CAST(MAX(第三季度最爱菜品) AS STRING) AS 最大_第三季度最爱菜品
        ,COUNT(IF(第三季度最爱菜品 = '' OR 第三季度最爱菜品 IS NULL,会员id,NULL)) AS 第三季度最爱菜品_为空人数
        ,CAST(MIN(第四季度最爱菜品) AS STRING) AS 最小_第四季度最爱菜品
        ,CAST(MAX(第四季度最爱菜品) AS STRING) AS 最大_第四季度最爱菜品
        ,COUNT(IF(第四季度最爱菜品 = '' OR 第四季度最爱菜品 IS NULL,会员id,NULL)) AS 第四季度最爱菜品_为空人数
        ,CAST(MIN(全年最爱菜品) AS STRING) AS 最小_全年最爱菜品
        ,CAST(MAX(全年最爱菜品) AS STRING) AS 最大_全年最爱菜品
        ,COUNT(IF(全年最爱菜品 = '' OR 全年最爱菜品 IS NULL,会员id,NULL)) AS 全年最爱菜品_为空人数
        ,CAST(MIN(全年最爱菜品的消费次数) AS STRING) AS 最小_全年最爱菜品的消费次数
        ,CAST(MAX(全年最爱菜品的消费次数) AS STRING) AS 最大_全年最爱菜品的消费次数
        ,COUNT(IF(全年最爱菜品的消费次数 IS NULL,会员id,NULL)) AS 全年最爱菜品的消费次数_为空人数
        ,COUNT(IF(全年最爱菜品的消费次数 = 0,会员id,NULL)) AS 全年最爱菜品的消费次数_为0人数
        ,CAST(MIN(新品尝鲜过的前五) AS STRING) AS 最小_新品尝鲜过的前五
        ,CAST(MAX(新品尝鲜过的前五) AS STRING) AS 最大_新品尝鲜过的前五
        ,COUNT(IF(新品尝鲜过的前五 = '' OR 新品尝鲜过的前五 IS NULL,会员id,NULL)) AS 新品尝鲜过的前五_为空人数
        ,MIN(平均账单金额) AS 最小_平均账单金额
        ,MAX(平均账单金额) AS 最大_平均账单金额
        ,COUNT(IF(平均账单金额 IS NULL,会员id,NULL)) AS 平均账单金额_为空人数
        ,COUNT(IF(平均账单金额 = 0,会员id,NULL)) AS 平均账单金额_为0人数
FROM    alg_prd_dev.2023_annual_1231_all_crm
GROUP BY IF(本年消费金额 = 0 ,'未消费人数','有消费人数')
;






SELECT  MIN(全国排名)
        ,MAX(全国排名)
FROM    alg_prd_dev.2023_annual_1231_all_crm_new
;

SELECT  *
FROM    alg_prd_dev.2023_annual_1231_all_crm
WHERE   本年消费次数 > 0
;

SELECT  COUNT(*) AS cnt
FROM    uat.c_xiao_dou_20231218_01
WHERE   本年消费次数 > 0
AND     历史消费金额 = 0
;

SELECT  COUNT(*) AS cnt
FROM    uat.c_xiao_dou_20231218_01
WHERE   本年消费次数 > 0
AND     本年消费金额 IS NULL
;

SELECT  COUNT(*) AS cnt
FROM    uat.c_xiao_dou_20231218_01
WHERE   特殊节日均消费会员数 = 1
;

SELECT  会员ID AS data_type
        ,COUNT(*) AS cnt
FROM    uat.c_xiao_dou_20231218_01
GROUP BY 会员ID
HAVING  cnt >= 2
;

SELECT  第多少位会员 AS data_type
        ,COUNT(*) AS cnt
FROM    uat.c_xiao_dou_20231218_01
GROUP BY 第多少位会员
HAVING  cnt >= 2
;

-- 菜品
SELECT  第一季度最爱菜品
        ,COUNT(会员ID) AS cnt
FROM    uat.c_xiao_dou_20231218_01
GROUP BY 第一季度最爱菜品
ORDER BY cnt DESC
;

SELECT  第二季度最爱菜品
        ,COUNT(会员ID) AS cnt
FROM    uat.c_xiao_dou_20231218_01
GROUP BY 第二季度最爱菜品
ORDER BY cnt DESC
;

SELECT  第三季度最爱菜品
        ,COUNT(会员ID) AS cnt
FROM    uat.c_xiao_dou_20231218_01
GROUP BY 第三季度最爱菜品
ORDER BY cnt DESC
;

SELECT  第四季度最爱菜品
        ,COUNT(会员ID) AS cnt
FROM    uat.c_xiao_dou_20231218_01
GROUP BY 第四季度最爱菜品
ORDER BY cnt DESC
;

SELECT  全年最爱菜品
        ,COUNT(会员ID) AS cnt
FROM    uat.c_xiao_dou_20231218_01
GROUP BY 全年最爱菜品
ORDER BY cnt DESC
;

SELECT  DISTINCT 特殊节日均消费会员数
FROM    uat.c_xiao_dou_20231218_01
;

-- 23年就餐次数<0 & 有消费金额
SELECT  *
FROM    alg_prd_dev.2023_annual_1231_all_crm_new
WHERE   本年消费次数 <= 0
AND     本年消费金额 != 0
;

SELECT  COUNT(1)
FROM    alg_prd_dev.2023_annual_1231_all_crm_new
WHERE   本年消费金额 IS NULL
;

SELECT  *
FROM    udi.ods_trade_order_main_di
WHERE   ds = '${bizdate}'
AND     country IN ('CN')
AND     customer_key = 'n-27727269'
;

SELECT  *
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds > 0
AND     mbr_id = 'n-27727269'
;

SELECT  *
FROM    cmdm.dim_mbr_basic
WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
AND     mbr_id = '01000000052972842'
;




-- 员工人数
SELECT  COUNT(DISTINCT 会员id)
FROM    uat.c_xiao_dou_20231218_01 t1
INNER JOIN  (
                SELECT  mbr_id -- 会员ID
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                AND     mbr_status_name IN ('有效','潜在','禁用','作废')
                AND     is_emp = 'Y'
            ) t2
ON      t1.会员id = t2.mbr_id
;



SELECT  COUNT(1)
FROM    alg_prd_dev.2023_annual_1231_all_crm
WHERE   本年消费金额 > 0
AND     全国排名 IS NULL
;



SELECT * 
FROM    alg_prd_dev.2023_annual_1231_all_crm
WHERE   本年消费金额 > 0 AND 全国排名 IS NOT NULL  AND 会员ID='n-41343087'
ORDER BY 全国排名;


SELECT * 
FROM uat.c_xiao_dou_20231218_01
WHERE 特殊节日均消费会员数=1;


SELECT  *
FROM    cmdm.dim_mbr_basic
WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
AND     mbr_id in ('n-70885383829824','n-72116088380000')
;


SELECT  最晚消费时间段
        ,SUM(消费时间段内的消费次数)
FROM    uat.c_xiao_dou_20231218_01
GROUP BY 最晚消费时间段
;


SELECT  *
FROM    udi.ods_trade_order_main_di
WHERE   ds = 20231220 AND customer_key='n-41343087'
;
