--odps sql 
--********************************************************************--
--创建时间:2023-06-12 17:27:09
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT 
    AVG(actual_bill_money),AVG(bill_origin_money)
    ,SUBSTR(ds,1,6)
    ,COUNT(pos_id) / COUNT(DISTINCT mbr_id)
    ,COUNT(pos_id), COUNT(DISTINCT mbr_id)
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE 
    ds >= '20230401'
AND 
    ds <= '20230601'
AND (INT(TO_CHAR(open_time,"hh")) >= 22 OR INT(TO_CHAR(open_time,"hh")) <= 7)
AND store_type = '大陆'
AND pay_status = '2'
AND actual_bill_money/bill_origin_money > 0.69
AND mbr_id is NOT NULL 
GROUP BY 
    SUBSTR(ds,1,6)
;