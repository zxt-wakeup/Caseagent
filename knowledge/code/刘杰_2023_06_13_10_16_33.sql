--odps sql 
--********************************************************************--
--创建时间:2023-06-13 10:16:36
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH bill AS 
    (SELECT *
        FROM edw_prd.dwd_trd_pos_bill_di
        WHERE 
            ds >= 0
            AND ds <= '20230531'
            AND pay_status = '2'
            AND store_type = '大陆'
            AND (mbr_id IS NOT NULL OR mbr_id != '')
            AND sales_mode = 1  -- '堂吃'
            AND is_empl_dining = 0 -- 非员工餐
            AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
    )
,mbr1 AS 
    (SELECT 
        SUBSTR(ds,1,4) AS year,mbr_id
        ,IF(COUNT(pos_id) >= 5 ,'5+',COUNT(pos_id)) type 
    FROM bill 
    WHERE ds >= '20210101'
    GROUP BY 
        SUBSTR(ds,1,4) 
        ,mbr_id
    )
,mbr2 AS 
    (SELECT
        year 
        ,mbr1.mbr_id
        ,mbr1.type
        ,SUM(IF(bill.mbr_id IS NULL,0,1)) new_flag
    FROM 
        mbr1
    LEFT JOIN 
        bill 
    ON  mbr1.mbr_id = bill.mbr_id
    AND mbr1.year > SUBSTR(bill.ds,1,4)
    GROUP BY 
        year 
        ,mbr1.mbr_id
        ,mbr1.type
    )
									
SELECT 
    a.year
    ,a.type 年龄区间
    ,a.mbr_num 用户数
    ,ROUND(a.mbr_num / b.mbr_num  ,4) 用户占比
    ,ROUND(a.mbr_actual_bill_money ,2) 销售额
    ,ROUND(a.mbr_actual_bill_money / b.mbr_actual_bill_money ,4) 销售额占比
    ,ROUND(a.mbr_price ,2) 客单价
    ,new_mbr_num 新会员消费数
    ,ROUND(a.new_mbr_num / b.mbr_num ,4) 新会员消费数占比
    ,ROUND(a.new_mbr_money ,2) 新会员销售额
    ,ROUND(a.new_mbr_money / b.mbr_actual_bill_money ,4) 新会员销售额占比
    ,ROUND(a.new_mbr_money / a.new_mbr_person ,4) 新会员客单价
    ,old_mbr_num 老会员消费数
    ,ROUND(a.old_mbr_num / b.mbr_num ,4) 老会员消费数占比
    ,ROUND(a.old_mbr_money ,2) 老会员销售额
    ,ROUND(a.old_mbr_money / b.mbr_actual_bill_money ,4) 老会员销售额占比
    ,ROUND(a.old_mbr_money / a.old_mbr_person ,4) 老会员客单价
FROM 
    (
    SELECT
        mbr.year 
        ,type
        ,COUNT(DISTINCT bill.mbr_id) mbr_num 
        ,SUM(actual_bill_money) mbr_actual_bill_money
        ,COUNT(DISTINCT IF(new_flag = 0,bill.mbr_id,NULL)) new_mbr_num
        ,SUM( IF(new_flag = 0,bill.actual_bill_money,0)) new_mbr_money
        ,SUM( IF(new_flag = 0,bill.person_cou,0)) new_mbr_person
        ,COUNT(DISTINCT IF(new_flag >= 1,bill.mbr_id,NULL)) old_mbr_num
        ,SUM( IF(new_flag >= 1,bill.actual_bill_money,0)) old_mbr_money
        ,SUM( IF(new_flag >= 1,bill.person_cou,0)) old_mbr_person
        ,COUNT(pos_id) pos_num
        ,SUM(actual_bill_money) / SUM(person_cou) mbr_price
    FROM
        mbr2 AS mbr
    INNER JOIN 
        bill 
    ON bill.mbr_id = mbr.mbr_id
    AND mbr.year = SUBSTR(bill.ds,1,4)
    GROUP BY 
        mbr.year
        ,type
    ) a 
LEFT JOIN 
    (SELECT SUBSTR(ds,1,4) AS year,SUM(actual_bill_money) mbr_actual_bill_money,COUNT(pos_id) pos_num,COUNT(DISTINCT bill.mbr_id) mbr_num FROM bill GROUP BY SUBSTR(ds,1,4)) b
ON a.year = b.year

;