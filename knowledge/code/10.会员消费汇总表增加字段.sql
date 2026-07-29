--odps sql 
--********************************************************************--
--创建时间:2023-07-10 14:50:31
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE
;

SELECT  mbr_id
        ,COUNT(DISTINCT pos_id) AS num90
        ,SUM(actual_bill_money) AS bill_money_90
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-90,'dd'),'yyyymmdd') AND '${bizdate}'
GROUP BY mbr_id
LIMIT   1000
;

SELECT  TO_CHAR(DATEADD(TO_DATE(MAX_PT("edw_prd.dwd_trd_pos_bill_di"),'yyyymmdd'),-90,'dd'),'yyyymmdd')
        ,MAX_PT("edw_prd.dwd_trd_pos_bill_di")
;

SELECT  TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-90,'dd'),'yyyymmdd')
        ,'${bizdate}'
;

WITH tab AS 
(
    SELECT  mbr_id
            ,pos_id
            ,store_code
            ,actual_bill_money
            ,busi_table_cou
            ,person_cou
            ,bill_time
            ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_time ASC ) rn1
            ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_time DESC ) rn2
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds > 0
    AND     mbr_id IS NOT NULL
    AND     pay_status = '2'
    AND     (
                is_empl_dining = 0
                OR      discount_rate > 80
    )
)
,tb_90 AS 
(
    SELECT  mbr_id
            ,COUNT(DISTINCT pos_id) AS pos_num_90
            ,SUM(actual_bill_money) AS actual_bill_money_90
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-90,'dd'),'yyyymmdd') AND '${bizdate}'
    GROUP BY mbr_id
)
,tb_180 AS 
(
    SELECT  mbr_id
            ,COUNT(DISTINCT pos_id) AS pos_num_180
            ,SUM(actual_bill_money) AS actual_bill_money_180
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-180,'dd'),'yyyymmdd') AND '${bizdate}'
    GROUP BY mbr_id
)
,tb_360 AS 
(
    SELECT  mbr_id
            ,COUNT(DISTINCT pos_id) AS pos_num_360
            ,SUM(actual_bill_money) AS actual_bill_money_360
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-360,'dd'),'yyyymmdd') AND '${bizdate}'
    GROUP BY mbr_id
) 
INSERT OVERWRITE TABLE edw_prd.dws_mbr_bill_df PARTITION (ds = '${bizdate}')
SELECT  tab.mbr_id
        ,'${bizdate}' AS busi_date
        ,MAX(bill_time) AS last_bill_time
        ,SUM(busi_table_cou) AS table_num_td
        ,SUM(actual_bill_money) AS actual_amt_td
        ,COUNT(*) AS dinner_num_td
        ,MIN(bill_time) AS first_bill_time
        ,MAX(IF(rn1 = 1,store_code,NULL)) AS first_store
        ,MAX(IF(rn2 = 1,store_code,NULL)) AS last_store
        ,MAX(tb_90.pos_num_90) AS pos_num_90
        ,MAX(tb_90.actual_bill_money_90) AS actual_bill_money_90
        ,MAX(tb_180.pos_num_180) AS pos_num_180
        ,MAX(tb_180.actual_bill_money_180) AS actual_bill_money_180
        ,MAX(tb_360.pos_num_360) AS pos_num_360
        ,MAX(tb_360.actual_bill_money_360) AS actual_bill_money_360
FROM    tab
,       tb_90
,       tb_180
,       tb_360
WHERE   tab.mbr_id = tb_90.mbr_id
AND     tab.mbr_id = tb_180.mbr_id
AND     tab.mbr_id = tb_360.mbr_id
GROUP BY tab.mbr_id
;

SELECT  *
FROM    edw_prd.dws_mbr_bill_df
WHERE   ds = '${bizdate}'
AND     mbr_id IN ('0100000051188482','0100000053881722','0100000054128779','0100000054251916','0100000054320556','0100000054345573','0100000054445251','0100000054448530','0100000054525828','0100000054529552')
;

ALTER TABLE edw_prd.dws_mbr_bill_df ADD COLUMNS (pos_num_90 STRING COMMENT '近90天的订单数',actual_bill_money_90 DOUBLE COMMENT '近90天实付金额总数',pos_num_180 STRING COMMENT '近180天的订单数',actual_bill_money_180 DOUBLE COMMENT '近180天实付金额总数',pos_num_360 STRING COMMENT '近360天的订单数',actual_bill_money_360 DOUBLE COMMENT '近360天实付金额总数')
;

SELECT  ds
        ,COUNT(*)
FROM    edw_prd.dws_mbr_bill_df
WHERE   ds BETWEEN 20230618 AND 20230718
GROUP BY ds
ORDER BY ds
;

SELECT  *
FROM    edw_prd.dws_mbr_bill_df
WHERE   ds = 20230719
limit 10
;

WITH tab AS 
(
    SELECT  mbr_id
            ,pos_id
            ,store_code
            ,actual_bill_money
            ,busi_table_cou
            ,person_cou
            ,bill_time
            ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_time ASC ) rn1
            ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_time DESC ) rn2
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN 0 AND '${bizdate}'
    AND     mbr_id IS NOT NULL
    AND     mbr_id <> ''
    AND     pay_status = '2'
    AND     (
                is_empl_dining = 0
                OR      discount_rate > 80
    )
)
,tb_90 AS 
(
    SELECT  mbr_id
            ,COUNT(DISTINCT pos_id) AS pos_num_90
            ,SUM(actual_bill_money) AS actual_bill_money_90
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-90,'dd'),'yyyymmdd') AND '${bizdate}'
    GROUP BY mbr_id
)
,tb_180 AS 
(
    SELECT  mbr_id
            ,COUNT(DISTINCT pos_id) AS pos_num_180
            ,SUM(actual_bill_money) AS actual_bill_money_180
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-180,'dd'),'yyyymmdd') AND '${bizdate}'
    GROUP BY mbr_id
)
,tb_360 AS 
(
    SELECT  mbr_id
            ,COUNT(DISTINCT pos_id) AS pos_num_360
            ,SUM(actual_bill_money) AS actual_bill_money_360
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-360,'dd'),'yyyymmdd') AND '${bizdate}'
    GROUP BY mbr_id
)
SELECT  COUNT(*)
FROM    (
            SELECT  t.mbr_id
                    ,t.busi_date
                    ,t.last_bill_time
                    ,t.table_num_td
                    ,t.actual_amt_td
                    ,t.dinner_num_td
                    ,t.first_bill_time
                    ,t.first_store
                    ,t.last_store
                    ,NVL(MAX(tb_90.pos_num_90),0) AS pos_num_90
                    ,NVL(MAX(tb_90.actual_bill_money_90),0) AS actual_bill_money_90
                    ,NVL(MAX(tb_180.pos_num_180),0) AS pos_num_180
                    ,NVL(MAX(tb_180.actual_bill_money_180),0) AS actual_bill_money_180
                    ,NVL(MAX(tb_360.pos_num_360),0) AS pos_num_360
                    ,NVL(MAX(tb_360.actual_bill_money_360),0) AS actual_bill_money_360
            FROM    (
                        SELECT  mbr_id
                                ,'${bizdate}' AS busi_date
                                ,MAX(bill_time) AS last_bill_time
                                ,SUM(busi_table_cou) AS table_num_td
                                ,SUM(actual_bill_money) AS actual_amt_td
                                ,COUNT(*) AS dinner_num_td
                                ,MIN(bill_time) AS first_bill_time
                                ,MAX(IF(rn1 = 1,store_code,NULL)) AS first_store
                                ,MAX(IF(rn2 = 1,store_code,NULL)) AS last_store
                        FROM    tab
                        GROUP BY mbr_id
                    ) t
            LEFT JOIN tb_90
            ON      tab.mbr_id = tb_90.mbr_id
            LEFT JOIN tb_180
            ON      tab.mbr_id = tb_180.mbr_id
            LEFT JOIN tb_360
            ON      tab.mbr_id = tb_360.mbr_id
            GROUP BY t.mbr_id
        ) TT
;


SELECT  ds
        ,'A' AS conn_tag
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   SUBSTR(ds,1,6) = SUBSTR('${bizdate}',1,6)
GROUP BY ds
;