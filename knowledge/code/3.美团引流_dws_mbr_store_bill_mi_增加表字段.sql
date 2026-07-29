DROP TABLE IF EXISTS alg_prd_dev.dws_mbr_store_bill_mi_tmp_0811;
CREATE TABLE alg_prd_dev.dws_mbr_store_bill_mi_tmp_0811
LIFECYCLE 10 AS
SELECT  main.mbr_id -- 会员id
        ,main.store_code -- 会员消费门店
        ,'${month}' AS adb_month -- 月份
        ,main.bill_cou --当月消费次数
        ,main.bill_money --当月消费金额
        ,main.bill_table_num --当月消费桌数
        ,main.bill_pernon_cou --当月就餐人数
        ,main.last_bill_time --当月最后一次就餐时间
        ,(
                    CASE   WHEN total.mbr_id IS NOT NULL THEN 'N'
                            ELSE 'Y'
                    END
        ) AS is_new_mbr -- 是否拉新
        ,(
                    CASE   WHEN store.mbr_id IS NOT NULL THEN 'Y'
                            ELSE 'N'
                    END
        ) AS is_repeat_mbr -- 是否复购
        ,t_call.is_activating_mbr -- 是否促活
        ,t_call.is_recall_mbr -- 是否召回
FROM    (
            SELECT  mbr_id AS mbr_id --会员ID
                    ,store_code AS store_code --消费门店编码
                    ,COUNT(*) AS bill_cou --当月消费次数
                    ,SUM(actual_bill_money) AS bill_money --当月消费金额
                    ,SUM(busi_table_cou) AS bill_table_num --当月消费桌数
                    ,SUM(person_cou) AS bill_pernon_cou --当月就餐人数
                    ,MAX(bill_time) AS last_bill_time --当月最后一次就餐时间
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   SUBSTR(ds,1,6) = '${month}'
            AND     (
                        mbr_id IS NOT NULL
                        AND     mbr_id != ''
            )
            AND     pay_status = '2'
            AND     (
                        is_empl_dining = 0
                        OR      discount_rate > 80
            )
            GROUP BY mbr_id
                     ,store_code
        ) main
LEFT OUTER JOIN (
                    -- 会员历史消费情况
                    SELECT  mbr_id
                    FROM    edw_prd.dws_mbr_store_bill_mi
                    WHERE   ms < '${month}'
                    GROUP BY mbr_id
                ) total
ON      main.mbr_id = total.mbr_id
LEFT OUTER JOIN (
                    -- 会员历史消费情况
                    SELECT  mbr_id
                            ,store_code
                    FROM    edw_prd.dws_mbr_store_bill_mi
                    WHERE   ms = TO_CHAR(DATEADD(TO_DATE('${month}','yyyymm'),-1,'mm'),'yyyymm')
                    GROUP BY mbr_id
                             ,store_code
                ) store
ON      main.mbr_id = store.mbr_id
AND     main.store_code = store.store_code
LEFT OUTER JOIN (
                    SELECT  t1.mbr_id -- 会员id
                            ,(
                                        CASE   WHEN DATEADD(last_busi_date,90,'dd') < this_busi_date
                                                    AND DATEADD(last_busi_date,180,'dd') >= this_busi_date THEN 'Y'
                                                ELSE 'N'
                                        END
                            ) AS is_activating_mbr -- 是否促活用户:会员当月第一次消费时间，往前推90天无消费，180天有消费
                            ,(
                                        CASE   WHEN DATEADD(last_busi_date,365,'dd') < this_busi_date THEN 'Y'
                                                ELSE 'N'
                                        END
                            ) AS is_recall_mbr -- 是否召回用户: 会员近12月无消费，180天有消费
                    FROM    (
                                SELECT  mbr_id -- 会员id
                                        ,MIN(busi_date) AS this_busi_date -- 会员本月第一次消费时间         
                                FROM    edw_prd.dwd_trd_pos_bill_di
                                WHERE   SUBSTR(ds,1,6) = '${month}'
                                AND     pay_status = '2' -- 支付方式
                                AND     (
                                            is_empl_dining = 0
                                            OR      discount_rate > 80
                                ) -- 剔除员工餐
                                AND     (
                                            mbr_id IS NOT NULL
                                            AND     mbr_id != ''
                                )
                                GROUP BY mbr_id
                            ) t1
                    LEFT OUTER JOIN (
                                        -- 获取会员近12个月的账单消费
                                        SELECT  mbr_id -- 会员id
                                                ,MAX(busi_date) AS last_busi_date -- 会员非本月最新一次消费时间
                                        FROM    edw_prd.dwd_trd_pos_bill_di
                                        WHERE   SUBSTR(ds,1,6) BETWEEN TO_CHAR(DATEADD(TO_DATE('${month}','yyyymm'),-12,'mm'),'yyyymm') AND TO_CHAR(DATEADD(TO_DATE('${month}','yyyymm'),-1,'mm'),'yyyymm')
                                        AND     pay_status = '2' -- 支付方式
                                        AND     (
                                                    is_empl_dining = 0
                                                    OR      discount_rate > 80
                                        ) -- 剔除员工餐
                                        AND     (
                                                    mbr_id IS NOT NULL
                                                    AND     mbr_id != ''
                                        )
                                        GROUP BY mbr_id
                                    ) t2
                    ON      t1.mbr_id = t2.mbr_id
                ) t_call
ON      main.mbr_id = t_call.mbr_id
;

SELECT  *
FROM    alg_prd_dev.dws_mbr_store_bill_mi_tmp_0811
where is_new_mbr = 'Y'
;

-- 然后看拉新，促活，召回是不是满足
SELECT  DISTINCT mbr_id
        ,ds
        ,bill_time
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN 20220701 AND 20230731
AND     pay_status = '2'
AND     store_type = '大陆' -- AND (mbr_id IS NOT NULL OR mbr_id != '')
AND     sales_mode = 1 -- '堂吃'
AND     is_empl_dining = 0 -- 非员工餐
AND     busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
AND     mbr_id IN ('0100000054460832','0100000054614890','0100000054633057')
ORDER BY mbr_id,ds,bill_time
;

-- 拉新 √
-- 复购 √
-- 促活 √
-- 召回 √

-- 测试环境加召回字段
ALTER TABLE edw_prd_dev.dws_mbr_store_bill_mi ADD COLUMNS (is_recall_mbr STRING COMMENT '是否召回(Y是N否)')
;

ALTER TABLE edw_prd_dev.dws_mbr_store_bill_mi CHANGE COLUMN is_recall_mbr backup DOUBLE COMMENT '备用字段'
;

ALTER TABLE edw_prd_dev.dws_mbr_store_bill_mi CHANGE backup backup DOUBLE AFTER is_recall_mbr
;





Alter table edw_prd_dev.dws_mbr_store_bill_mi replace columns(is_recall_mbr string);

Alter table edw_prd_dev.dws_mbr_store_bill_mi replace columns(
    mbr_id            STRING COMMENT '会员ID',
    store_code        STRING COMMENT '消费门店编码',
    cur_mon           STRING COMMENT '月份',
    bill_cou          BIGINT COMMENT '当月消费次数',
    bill_money        DOUBLE COMMENT '当月消费金额',
    bill_table_num    BIGINT COMMENT '当月消费桌数',
    bill_pernon_cou   BIGINT COMMENT '当月就餐人数',
    last_bill_time    DATETIME COMMENT '当月当前门店最后一次就餐时间',
    is_new_mbr        STRING COMMENT '是否拉新(Y是N否)',
    is_repeat_mbr     STRING COMMENT '是否复购(Y是N否)',
    is_activating_mbr STRING COMMENT '是否促活(Y是N否)',
    is_recall_mbr     STRING COMMENT '是否召回'
);


select * from edw_prd.dws_mbr_store_bill_mi where ms = 202308 limit 10;


-- alter table edw_prd.dws_mbr_store_bill_mi CHANGE COLUMN is_new_mbr is_new_mbr STRING COMMENT '是否拉新(Y是N否)';
-- alter table edw_prd.dws_mbr_store_bill_mi CHANGE COLUMN is_repeat_mbr is_repeat_mbr STRING COMMENT '是否复购(Y是N否)';
alter table edw_prd.dws_mbr_store_bill_mi CHANGE COLUMN is_activating_mbr is_activating_mbr STRING COMMENT '是否促活(Y是N否):会员当月第一次消费时间，往前推90天无消费，180天有消费';
alter table edw_prd.dws_mbr_store_bill_mi CHANGE COLUMN is_recall_mbr is_recall_mbr STRING COMMENT '是否召回(Y是N否):会员近12月无消费，本月有消费';