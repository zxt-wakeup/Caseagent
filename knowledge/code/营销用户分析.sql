--odps sql 
--********************************************************************--
--创建时间:2024-07-14 22:49:22
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- with  userid1  as (SELECT  distinct mbr_id from edw_prd.dws_mbr_pos_bill_di 
-- where ds<=20240625 and ds>= replace(cast(date_sub(to_date('2024-06-25'),365) as STRING),'-',''))
-- ;

WITH user_id AS (
    SELECT DISTINCT mbr_id as mbr_id
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds <= '20240625'
      AND ds >= REPLACE(CAST(DATE_SUB(TO_DATE('2024-06-25', 'yyyy-MM-dd'), 64) AS STRING), '-', '')
)
-- 这里可以添加基于 user_id CTE 的其他查询
SELECT  mbr_id from user_id
;
SELECT count(1) from user_id
;
SELECT mbr_id,ds, REPLACE(CAST(DATE_SUB(TO_DATE('2024-06-25', 'yyyy-MM-dd'), 64) AS STRING), '-', '')
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds <= '20240625'
;

SELECT  MAX(ds)
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds <= '20240625'
;