-- 首单复购策略效果对比（23年消费1单）		
-- 	测试门店（30家）	对照门店（25家）
SELECT  mbr_id
        ,belong_store_name
        ,CASE   WHEN belong_store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店') THEN '30_store'
                WHEN belong_store_name IN ('北京十一店','北京六十六店','北京三十九店','北京四十店','北京八十五店','北京十六店','北京四十一店','北京三店','北京六十九店','北京五十一店','西安二十七店','西安新一店','西安二十四店','西安五十五店','西安八店','西安二十八店','西安四十八店','西安三十六店','西安四十店','西安二十三店','西安五十一店','西安三十七店','西安三十二店','西安五十二店','西安六十四店') THEN '25store'
        END store_type
FROM    edw_prd.dws_mbr_belong_df
WHERE   ds = '${bizdate}'
;

-- 消费1单用户数（截止7.24）
SELECT  mbr_id
        ,COUNT(DISTINCT pos_id) AS pos_num
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN 20230101 AND 20230724
AND     pay_status = 2
AND     sales_mode = 1
AND     busi_table_cou > 0
GROUP BY mbr_id
HAVING  pos_num = 1
;

-- 期间复购用户数（7.26~7.31）	
SELECT  mbr_id
        ,COUNT(DISTINCT pos_id) AS pos_num
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN 20230726 AND 20230731
AND     pay_status = 2
AND     sales_mode = 1
AND     busi_table_cou > 0
GROUP BY mbr_id
;

-- 复购率
SELECT  store_category
        ,1单用户数
        ,复购用户数
        ,复购用户数 / 1单用户数 复购率
FROM    (
            SELECT  store_category
                    ,COUNT(DISTINCT pos.mbr_id) 1单用户数
                    ,COUNT(DISTINCT pos_1.mbr_id) 复购用户数
            FROM    (
                        SELECT  store_category
                                ,t.mbr_id
                                ,COUNT(DISTINCT pos_id) AS pos_num
                        FROM    edw_prd.dwd_trd_pos_bill_di t
                        INNER JOIN  (
                                        SELECT  mbr_id
                                                ,CASE   WHEN belong_store_name IN ('西安六十九店','西安四十六店','西安二十店','西安十一店','西安七店','西安二十九店','西安五十三店','西安十二店','西安二十六店','西安二店','西安三十八店','西安六店','西安三十三店','西安四十一店','北京八十九店','北京八十店','北京六十店','北京二十六店','北京七十一店','北京四十五店','北京二十三店','北京九十八店','北京九十四店','北京十九店','北京五十四店','北京八十六店','北京三十二店','北京八十七店','北京七十四店','北京五十九店') THEN '30_store'
                                                        WHEN belong_store_name IN ('北京十一店','北京六十六店','北京三十九店','北京四十店','北京八十五店','北京十六店','北京四十一店','北京三店','北京六十九店','北京五十一店','西安二十七店','西安新一店','西安二十四店','西安五十五店','西安八店','西安二十八店','西安四十八店','西安三十六店','西安四十店','西安二十三店','西安五十一店','西安三十七店','西安三十二店','西安五十二店','西安六十四店') THEN '25_store'
                                                END store_category
                                        FROM    edw_prd.dws_mbr_belong_df
                                        WHERE   ds = 20230724
                                    ) store
                        ON      t.mbr_id = store.mbr_id
                        WHERE                           --ds BETWEEN 20230101 AND 20230724
ds BETWEEN 0 AND 20230724
                        AND     pay_status = 2
                        AND     store_type = '大陆'
                        GROUP BY store_category
                                 ,t.mbr_id
                        HAVING  pos_num = 1
                    ) pos
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,COUNT(DISTINCT pos_id) AS pos_num
                            FROM    edw_prd.dwd_trd_pos_bill_di
                            WHERE   ds BETWEEN 20230726 AND 20230731
                            AND     pay_status = 2
                            AND     store_type = '大陆'
                            GROUP BY mbr_id
                            HAVING  pos_num >= 1
                        ) pos_1
            ON      pos.mbr_id = pos_1.mbr_id
            GROUP BY store_category
        ) tt
;
