SELECT  months
        ,store_name
        ,COUNT(DISTINCT pos.mbr_id) AS 大学生会员用户数
        ,SUM(account_money) / COUNT(DISTINCT pos_id) AS 大学生用户交易桌均单价
        ,COUNT(DISTINCT pos_id) AS 大学生用户交易单量
FROM    (
            SELECT  DISTINCT SUBSTR(ds,1,6) AS months
                    ,store_name
                    ,mbr_id
                    ,pos_id
                    ,account_money
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   SUBSTR(ds,1,6) BETWEEN 202305 AND 202307
            AND     pay_status = 2
            AND     sales_mode = 1
            AND     busi_table_cou > 0 -- and store_type='大陆'
            AND     store_name LIKE '%北京%'
            AND     store_name IN ('北京一百零五店','北京六十五店','北京一百店','北京一百零三店','北京一百零二店','北京一百零八店','北京一百零四店','北京七十一店','北京七十七店','北京七十三店','北京七十九店','北京七十二店','北京七十五店','北京七十四店','北京七十店','北京三十三店','北京三十九店','北京三十二店','北京三十五店','北京三十八店','北京三十六店','北京三十店','北京三店','北京九十一店','北京九十三店','北京九十九店','北京九十二店','北京九十八店','北京九十四店','北京九十店','北京二十一店','北京二十七店','北京二十三店','北京二十八店','北京二十六店','北京二十四店','北京二店','北京五十一店','北京五十三店','北京五十九店','北京五十五店','北京五十八店','北京五十六店','北京五十四店','北京五十店','北京八十七店','北京八十三店','北京八十九店','北京八十二店','北京八十八店','北京八十六店','北京八十店','北京六十一店','北京六十七店','北京六十三店','北京六十九店','北京六十八店','北京六十六店','北京六十店','北京六店','北京十一店','北京十七店','北京十三店','北京十九店','北京十六店','北京十四店','北京四十一店','北京四十七店','北京四十三店','北京四十五店','北京四十店','北京新八店','北京新四店')
        ) pos
INNER JOIN  (
                SELECT  DISTINCT mbr_id
                FROM    uds.ads_cdp_mbr_basic_df
                WHERE   ds = 20230807
                AND     is_stu = '是'
            ) mbr
ON      pos.mbr_id = mbr.mbr_id
GROUP BY months
         ,store_name
;


