--odps sql 
--********************************************************************--
--创建时间:2023-06-30 19:31:40
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

WITH store AS 
(
    SELECT  store_code
            ,province_name
    FROM    cmdm.dim_pub_store_basic
    WHERE   ds = '20230629'
    GROUP BY store_code
             ,province_name
)
,tmp0 AS 
(
    SELECT  SUBSTR(t1.ds,1,6) AS 月份
            ,t2.province_name
            ,t1.mbr_id
    FROM    edw_prd.dwd_trd_pos_bill_di t1
    LEFT JOIN store t2
    ON      t1.store_code = t2.store_code
    WHERE   SUBSTR(t1.ds,1,6) BETWEEN '202304' AND '202305'
    AND     t1.ds != '20230630'
    AND     t1.pay_status = '2'
    AND     t1.store_type = '大陆' -- AND (mbr_id IS NOT NULL OR mbr_id != '')
    AND     t1.sales_mode = 1 -- '堂吃'
    AND     t1.is_empl_dining = 0 -- 非员工餐
    AND     t1.busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单 
    GROUP BY SUBSTR(t1.ds,1,6)
             ,t2.province_name
             ,t1.mbr_id
)
,tb456_rs AS 
(
    -- 行转列
    -- 4月     →   4月 5月 6月
    -- 5月     →   
    -- 6月     →   
    SELECT  province_name
            ,MAX(CASE WHEN 月份 = '202304' THEN cnt ELSE 0 END) AS 4月消费会员数量
            ,MAX(CASE WHEN 月份 = '202305' THEN cnt ELSE 0 END) AS 5月消费会员数量
            ,MAX(CASE WHEN 月份 = '202306' THEN cnt ELSE 0 END) AS 6月消费会员数量
    FROM    (
                SELECT  月份
                        ,province_name
                        ,COUNT(DISTINCT mbr_id) AS cnt
                FROM    tmp0
                GROUP BY 月份
                         ,province_name
            ) tb456
    GROUP BY province_name
    ORDER BY province_name
)
,tb4 AS 
(
    SELECT  月份
            ,province_name
            ,mbr_id
    FROM    tmp0
    WHERE   月份 = '202304'
)
,tb5 AS 
(
    SELECT  月份
            ,province_name
            ,mbr_id
    FROM    tmp0
    WHERE   月份 = '202305'
)
,tb6 AS 
(
    SELECT  月份
            ,province_name
            ,mbr_id
    FROM    tmp0
    WHERE   月份 = '202306'
)
,tb6_5_rs AS 
(
    SELECT  tb6.province_name
            ,COUNT(DISTINCT tb6.mbr_id) AS 6月消费会员数量中多少在5月消费过
    FROM    tb6
    INNER JOIN tb5
    ON      tb6.mbr_id = tb5.mbr_id
    AND     tb6.province_name = tb5.province_name
    GROUP BY tb6.province_name
)
,tb6_4_rs AS 
(
    SELECT  '6-4' AS 月份
            ,tb6.province_name
            ,COUNT(DISTINCT tb6.mbr_id) AS 6月消费会员数量中多少在4月消费过
    FROM    tb6
    INNER JOIN tb4
    ON      tb6.mbr_id = tb4.mbr_id
    AND     tb6.province_name = tb4.province_name
    GROUP BY tb6.province_name
)
,tb5_4_rs AS 
(
    SELECT  '5-4' AS 月份
            ,tb5.province_name
            ,COUNT(DISTINCT tb5.mbr_id) AS 5月消费会员数量中多少在4月消费过
    FROM    tb5
    INNER JOIN tb4
    ON      tb5.mbr_id = tb4.mbr_id
    AND     tb5.province_name = tb4.province_name
    GROUP BY tb5.province_name
)
SELECT  tb456_rs.province_name
        ,tb456_rs.4月消费会员数量
        ,tb456_rs.5月消费会员数量
        ,tb5_4_rs.5月消费会员数量中多少在4月消费过
        ,tb456_rs.6月消费会员数量
        ,tb6_5_rs.6月消费会员数量中多少在5月消费过
        ,tb6_4_rs.6月消费会员数量中多少在4月消费过
FROM    tb456_rs
,       tb5_4_rs
,       tb6_4_rs
,       tb6_5_rs
WHERE   tb456_rs.province_name = tb5_4_rs.province_name
AND     tb456_rs.province_name = tb6_4_rs.province_name
AND     tb456_rs.province_name = tb6_5_rs.province_name
ORDER BY tb456_rs.province_name
;