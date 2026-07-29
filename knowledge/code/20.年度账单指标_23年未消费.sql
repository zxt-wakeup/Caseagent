select COUNT(1)
from alg_prd_dev.2023_annual_1231
where 消费金额_实收 > 累计实付金额
;






-- 验证
SELECT  会员ID
        ,count(1) cnt
FROM    alg_prd_dev.2023_annual_noconsume_1231
GROUP BY 会员ID
HAVING  cnt > 1
;

SELECT  COUNT(1)
FROM    alg_prd_dev.2023_annual_noconsume_1231
;

SELECT  *
FROM    alg_prd_dev.2023_annual_noconsume_1231
;



SELECT  新年签
        ,COUNT(1) AS cnt
FROM    alg_prd_dev.2023_annual_noconsume_1231
GROUP BY 新年签
ORDER BY 新年签
;

DROP TABLE IF EXISTS alg_prd_dev.2023_annual_noconsume_1231 ;

CREATE TABLE alg_prd_dev.2023_annual_noconsume_1231 LIFECYCLE 1 AS WITH pos_tb AS 
(
    SELECT * FROM edw_prd.dwd_trd_pos_bill_di WHERE ds BETWEEN 20221231 AND 20240101 AND TO_CHAR(busi_date,'yyyy') = '2023' AND mbr_id IS NOT NULL AND mbr_id != '' AND store_type = '大陆' AND pay_status = 2 AND sales_mode = 1 AND busi_table_cou > 0
)    -- 会员id	注册时间	第多少位会员	陪伴天数	
-- 消费次数（仅堂食）	消费金额（实收）	全国排名	省份排名	城市排名	全国打败比例	累计实付金额	平均就餐人数	消费省份数	
-- 海底捞有门店的省份数	有门店省份占比	消费城市数	消费门店数	
-- 最多消费门店名	最高一次消费金额	最晚消费时间	最晚消费时间段	
-- 消费时间段内的消费次数	情人节、520、七夕均消费会员数	会员生日消费人数	--是否生日消费	
-- 第一季度最爱菜品	第二季度最爱菜品	第三季度最爱菜品	第四季度最爱菜品	全年最爱菜品	全年最爱菜品的消费次数	新品尝鲜过的top5	'23年未消费'
-- 新年签	平均账单金额
SELECT  dim_mbr.mbr_id 会员ID
        ,dim_mbr.reg_time 注册时间
        ,dim_mbr.reg_rank 第多少位会员
        ,dim_mbr.diff_days 陪伴天数
        ,'23年未消费' 2023年消费次数_仅堂食
        ,'23年未消费' 消费金额_实收
        ,'23年未消费' 全国排名
        ,'23年未消费' 省份
        ,'23年未消费' 省份排名
        ,'23年未消费' 城市
        ,'23年未消费' 城市排名
        ,'23年未消费' 全国打败比例
        ,total_receipt_amt 累计实付金额
        ,'23年未消费' 平均就餐人数
        ,'23年未消费' 消费省份数
        ,hdl_province_num 海底捞有门店的省份数
        ,'23年未消费' 有门店省份占比
        ,'23年未消费' 消费城市数
        ,'23年未消费' 消费门店数
        ,'23年未消费' 最多消费门店名
        ,'23年未消费' 最高一次消费金额
        ,'23年未消费' 最晚消费时间
        ,'23年未消费' 最晚消费时间段
        ,'23年未消费' 消费时间段内的消费次数
        ,情人节_520_七夕均消费会员数
        ,会员生日消费人数
        ,'23年未消费' 第一季度最爱菜品
        ,'23年未消费' 第二季度最爱菜品
        ,'23年未消费' 第三季度最爱菜品
        ,'23年未消费' 第四季度最爱菜品
        ,'23年未消费' 全年最爱菜品
        ,most_tb.most_dish_num 全年最爱菜品的消费次数
        ,most_tb.top5 新品尝鲜过的top5
        ,CAST (( NVL(SUBSTR(dim_mbr.mbr_id,-1),0) % 5) +1 AS INT ) 新年签
        ,'23年未消费' 平均账单金额
FROM    (
            SELECT  'A' id
                    ,dim_mbr.mbr_id
                    ,mbr_mobile
                    ,mbr_level_name
                    ,app_pnp_name
                    ,reg_time
                    ,ROW_NUMBER() OVER (ORDER BY reg_time ASC ) AS reg_rank
                    ,DATEDIFF(TO_DATE('20231231','yyyymmdd'),reg_time) AS diff_days
            FROM    (
                        SELECT  mbr_id
                                ,mbr_mobile
                                ,mbr_level_name
                                ,app_pnp_name
                                ,NVL(reg_time,create_time) AS reg_time
                        FROM    cmdm.dim_mbr_basic t1
                        WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                        AND     mbr_status_code = 0    --AND     reg_time IS NOT NULL
                    ) dim_mbr
            LEFT JOIN (
                          SELECT  DISTINCT mbr_id
                          FROM    pos_tb
                      ) pos
            ON      dim_mbr.mbr_id = pos.mbr_id
            WHERE   pos.mbr_id IS NULL
        ) dim_mbr
LEFT JOIN wl_1123_most_tb most_tb
ON      dim_mbr.mbr_id = most_tb.mbr_id LEFT
JOIN    (
            SELECT  customer_key AS mbr_id
                    ,SUM(receipt_amt) AS total_receipt_amt
            FROM    udi.ods_trade_order_main_di
            WHERE   ds = MAX_PT('udi.ods_trade_order_main_di')
            GROUP BY customer_key
        ) total_receipt_amt
ON      dim_mbr.mbr_id = total_receipt_amt.mbr_id
LEFT JOIN (
              -- 海底捞有门店的省份数
              SELECT  'A' id
                      ,COUNT(DISTINCT province_name) hdl_province_num
              FROM    cmdm.dim_pub_store_basic
              WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
              AND     store_status_name = '营业'
              AND     country_name = '中国'
          ) hdl_province_num
ON      dim_mbr.id = hdl_province_num.id
;











