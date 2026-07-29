-- 测试30家门店6.17~7.16（30天数据）			
-- 门店名称	门店营业桌数	消费会员数	消费会员桌数
-- 翻台率（考核）
-- 新消费会员人数	新消费会员桌数	新消费会员订单实收金额
-- 老消费会员人数	老消费会员桌数	老消费会员订单实收金额
SELECT  pos.store_name 门店名称
        ,SUM(busi_table_cou) 门店营业桌数
        ,COUNT(DISTINCT pos.mbr_id) 消费会员数
        ,SUM(IF(pos.mbr_id IS NOT NULL,busi_table_cou,0)) 消费会员桌数
        ,assess.buss_table_rate 翻台率
        ,COUNT(DISTINCT IF(mbr_label = 'new',pos.mbr_id,NULL)) 新消费会员人数
        ,SUM(IF(pos.mbr_id IS NOT NULL AND mbr_label = 'new',busi_table_cou,0)) 新消费会员桌数
        ,SUM(IF(mbr_label = 'new',pos.actual_bill_money,0)) 新消费会员订单实收金额
        ,COUNT(DISTINCT IF(mbr_label = 'old' OR mbr_bill.mbr_id IS NULL,pos.mbr_id,NULL)) 老消费会员人数
        ,SUM(IF(pos.mbr_id IS NOT NULL AND (mbr_label = 'old' OR mbr_bill.mbr_id IS NULL),busi_table_cou,0)) 老消费会员桌数
        ,SUM(IF(mbr_label = 'old',pos.actual_bill_money,0)) 老消费会员订单实收金额
FROM    (
            SELECT  mbr_id
                    ,pos_id
                    ,store_name
                    ,busi_table_cou
                    ,actual_bill_money
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds BETWEEN 20230617 AND 20230716
            AND     pay_status = 2
            AND     store_type = '大陆'
            AND     store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店')
        ) pos
LEFT JOIN   (
                SELECT  mbr_id
                        ,CASE   WHEN DATEDIFF(first_bill_time,TO_DATE('20230101','yyyymmdd'),'dd') >= 0 THEN 'new'
                                ELSE 'old'
                        END mbr_label
                FROM    edw_prd.dws_mbr_bill_df
                WHERE   ds = 20230816
            ) mbr_bill
ON      pos.mbr_id = mbr_bill.mbr_id
INNER JOIN  (
                SELECT  store_name
                        ,SUM(buss_table_assess) / SUM(tabs_num_mainland) buss_table_rate
                FROM    uds.ads_trd_assess_daily_report_mi
                WHERE   ms IN ('202307','202306')
                AND     adb_time BETWEEN 20230617 AND 20230716
                GROUP BY store_name
            ) assess
ON      pos.store_name = assess.store_name
GROUP BY pos.store_name
         ,buss_table_rate
;

-- 测试30家门店6.17~7.16（30天数据）	
-- 门店名称	门店桌数	门店归属会员数	消费1单	消费2单	消费3单	消费4单	消费5单	消费6单	消费7单	消费8单	消费9单及以上
SELECT  store_name 门店名称
        ,SUM(busi_table_num) 门店桌数
        ,belong_mbr_num 门店归属会员数
        ,SUM(IF(consu_num = 1,mbr_num,0)) 消费1单
        ,SUM(IF(consu_num = 2,mbr_num,0)) 消费2单
        ,SUM(IF(consu_num = 3,mbr_num,0)) 消费3单
        ,SUM(IF(consu_num = 4,mbr_num,0)) 消费4单
        ,SUM(IF(consu_num = 5,mbr_num,0)) 消费5单
        ,SUM(IF(consu_num = 6,mbr_num,0)) 消费6单
        ,SUM(IF(consu_num = 7,mbr_num,0)) 消费7单
        ,SUM(IF(consu_num = 8,mbr_num,0)) 消费8单
        ,SUM(IF(consu_num = '9单及以上',mbr_num,0)) 消费9单及以上
FROM    (
            SELECT  store_name
                    ,CASE   WHEN pos_num <= 8 THEN pos_num
                            WHEN pos_num >= 9 THEN '9单及以上'
                    END consu_num
                    ,COUNT(DISTINCT mbr_id) AS mbr_num
                    ,SUM(busi_table_num) busi_table_num
            FROM    (
                        SELECT  store_name
                                ,mbr_id
                                ,COUNT(DISTINCT pos_id) AS pos_num
                                ,SUM(busi_table_cou) busi_table_num
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds BETWEEN 20230617 AND 20230716
                        AND     pay_status = 2
                        AND     store_type = '大陆'
                        AND     store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店')
                        GROUP BY store_name
                                 ,mbr_id
                    ) t
            GROUP BY store_name
                     ,CASE   WHEN pos_num <= 8 THEN pos_num
                             WHEN pos_num >= 9 THEN '9单及以上'
                     END
        ) pos
LEFT JOIN   (
                SELECT  belong_store_name
                        ,COUNT(DISTINCT mbr_id) belong_mbr_num
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = 20230815
                AND     belong_store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店')
                GROUP BY belong_store_name
            ) belong
ON      pos.store_name = belong.belong_store_name
GROUP BY store_name
         ,belong_mbr_num
;



