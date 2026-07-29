SELECT * FROM alg_prd_dev.pos_filed_2023 LIMIT 100;


SELECT COUNT(1) FROM   alg_prd_dev.pos_filed_2023;


SELECT
  CAST(会员id AS STRING ) 会员id,
  积分失败订单数,
  crm中的订单条数,
  pos表中的订单条数
 FROM alg_prd_dev.tmp_wl_jifenshibai_1221




SELECT COUNT(1) FROM   alg_prd_dev.tmp_wl_jifenshibai_1221;


drop table alg_prd_dev.tmp_wl_jifenshibai_1221;
-- 积分失败
CREATE TABLE alg_prd_dev.tmp_wl_jifenshibai_1221
LIFECYCLE 1 AS
SELECT t1.会员ID
,t1.积分失败订单数
,t2.CRM中的订单条数
,t3.pos表中的订单条数
FROM 
(
SELECT customer_key 会员ID,COUNT(DISTINCT expense_id) 积分失败订单数
FROM    alg_prd_dev.pos_filed_2023
GROUP BY customer_key
)t1
LEFT JOIN 
(
                SELECT  customer_key 会员ID
                        ,COUNT(DISTINCT expense_id)  CRM中的订单条数
                FROM    udi.ods_trade_order_main_di
                WHERE   ds = MAX_PT('udi.ods_trade_order_main_di')
                AND     country IN ('CN')
                AND     TO_CHAR(create_date,'yyyy')=2023
                GROUP BY customer_key
)t2
ON t1.会员ID = t2.会员ID
LEFT JOIN 
(
            SELECT  mbr_id 会员ID
                    ,COUNT(DISTINCT pos_id) pos表中的订单条数
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds BETWEEN 20221231 AND 20240101
            AND     TO_CHAR(bill_time,'yyyy') = '2023'
            AND     mbr_id IS NOT NULL
            AND     mbr_id != ''
            AND     store_type = '大陆'
            AND     pay_status = 2
            GROUP BY mbr_id
)t3
ON t1.会员ID = t3.会员ID
;



SELECT * FROM alg_prd_dev.tmp_wl_jifenshibai_1221 LIMIT 1000;