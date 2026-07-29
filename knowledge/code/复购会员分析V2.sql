--odps sql 
--********************************************************************--
--创建时间:2023-08-01 16:15:25
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--DROP TABLE uat.c_xiao_dou_20230801;
--CREATE TABLE IF NOT EXISTS uat.c_xiao_dou_20230801 LIFECYCLE 1 AS 
SELECT COALESCE(t3.mbr_name,t3.nick_name) AS 顾客姓氏
        ,t3.mbr_mobile AS 顾客手机号码
        ,t1.会员id
        ,t1.首次消费门店
        ,t1.首次消费时间
        ,t2.复购消费门店
        ,t2.复购消费时间
FROM(
    -- 有过复购的会员
    SELECT mbr_id AS 会员id
            ,store_name AS 首次消费门店
            ,bill_time AS 首次消费时间
    FROM(
        SELECT mbr_id -- 会员id
                ,store_name
                ,bill_time
                ,ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY busi_date ASC) AS rn -- 消费顺序
                ,COUNT(pos_id) OVER(PARTITION BY mbr_id) AS total_chance -- 总消费次数
        FROM edw_prd.dwd_trd_pos_bill_di 
        WHERE ds BETWEEN '20230715' AND '20230731'
            AND pay_status = '2'
            AND store_name LIKE '北京%'
            AND mbr_id IS NOT NULL 
    )temp 
    WHERE total_chance >= 2
        AND rn = 1
)t1 
LEFT OUTER JOIN(
    -- 复购消费
    SELECT mbr_id AS 会员id
            ,store_name AS 复购消费门店
            ,bill_time AS 复购消费时间
    FROM(
        SELECT mbr_id -- 会员id
                ,store_name
                ,bill_time
                ,ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY busi_date ASC) AS rn -- 消费顺序
                ,COUNT(pos_id) OVER(PARTITION BY mbr_id) AS total_chance -- 总消费次数
        FROM edw_prd.dwd_trd_pos_bill_di 
        WHERE ds BETWEEN '20230715' AND '20230731'
            AND pay_status = '2'
            AND store_name LIKE '北京%'
            AND mbr_id IS NOT NULL 
    )temp 
    WHERE total_chance >= 2
        AND rn = 2    
)t2 
ON t1.会员id = t2.会员id
LEFT OUTER JOIN(
    SELECT *
    FROM cmdm.dim_mbr_basic 
    WHERE ds = '20230731'
)t3
ON t1.会员id = t3.mbr_id;