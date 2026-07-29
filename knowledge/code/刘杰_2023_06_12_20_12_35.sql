--odps sql 
--********************************************************************--
--创建时间:2023-06-12 20:12:40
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
            ds >= '20210101'
            AND ds <= '20230531'
            AND pay_status = '2'
            AND store_type = '大陆'
            AND (mbr_id IS NOT NULL OR mbr_id != '')
            AND sales_mode = 1  -- '堂吃'
            AND is_empl_dining = 0 -- 非员工餐
            AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
    )
,mbr AS 
    (SELECT 
        CASE WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') <= 18 THEN '18以下'
            WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') > 18 AND DATEDIFF (GETDATE(), birthday_solar,'yyyy') <= 24 THEN '18-24'
            WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') > 24 AND DATEDIFF (GETDATE(), birthday_solar,'yyyy') <= 35 THEN '24-35'
            WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') > 35 AND DATEDIFF (GETDATE(), birthday_solar,'yyyy') <= 45 THEN '35-45'
            WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') > 45 AND DATEDIFF (GETDATE(), birthday_solar,'yyyy') <= 60 THEN '45-60'
            WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') > 60 THEN '60以上'
        ELSE '没有年龄' 
        END type
        ,mbr_id
    FROM cmdm.dim_mbr_basic 
    WHERE ds = '20230611' 

    )
    							
SELECT 
    a.year
    ,a.type 年龄区间
    ,a.mbr_num 用户数
    ,ROUND(a.mbr_num / b.mbr_num  ,4) 用户占比
    ,ROUND(a.mbr_actual_bill_money ,2) 销售额
    ,ROUND(a.mbr_actual_bill_money / b.mbr_actual_bill_money ,4) 销售额占比
    ,ROUND(a.mbr_price ,2) 客单价
    ,a.pos_num 订单数
    ,ROUND(a.pos_num / b.pos_num ,4) 订单占比
FROM 
    (
    SELECT
        SUBSTR(ds,1,4) AS year 
        ,type
        ,COUNT(DISTINCT bill.mbr_id) mbr_num 
        ,SUM(actual_bill_money) mbr_actual_bill_money
        ,COUNT(pos_id) pos_num
        ,SUM(actual_bill_money) / SUM(person_cou) mbr_price
        ,'A' AS flag
    FROM
        mbr 
    INNER JOIN 
        bill 
    ON bill.mbr_id = mbr.mbr_id
    GROUP BY 
        SUBSTR(ds,1,4)
        ,type
    ) a 
LEFT JOIN 
    (SELECT SUBSTR(ds,1,4) AS year,SUM(actual_bill_money) mbr_actual_bill_money,COUNT(pos_id) pos_num,COUNT(DISTINCT bill.mbr_id) mbr_num FROM bill GROUP BY SUBSTR(ds,1,4)) b
ON a.year = b.year

;