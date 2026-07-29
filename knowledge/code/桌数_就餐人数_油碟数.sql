--odps sql 
--********************************************************************--
--创建时间:2025-03-08 01:11:01
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--3.10~3.20
SELECT 
store_name,
busi_table_cou,
person_cou,
small_powder_cou,
create_time,
TO_CHAR(DATEADD(create_time, 8 * 3600,'ss'), 'yyyymmdd') AS stat_ds
FROM 
edw_prd.dwd_trd_pos_bill_di
WHERE ds BETWEEN '20250309' AND '20250320'
and store_name='北京八十二店' AND pay_status=2 
-- and small_powder_cou>person_cou and account_money<=0;

SELECT 
    store_name,
    SUM(busi_table_cou) AS busi_table_cou,
    SUM(person_cou) AS person_cou,
    SUM(small_powder_cou) AS small_powder_cou,
    TO_CHAR(DATEADD(create_time, 8 * 3600,'ss'), 'yyyymmdd') AS stat_ds
FROM 
    edw_prd.dwd_trd_pos_bill_di
WHERE 
    ds BETWEEN '20250309' AND '20250320' AND 
    create_time >= TO_DATE('2025-03-09 16:00:00', 'yyyy-mm-dd hh:mi:ss') 
    AND create_time < TO_DATE('2025-03-20 16:00:00', 'yyyy-mm-dd hh:mi:ss')
    AND pay_status=2
    AND store_name = '北京八十二店'
GROUP BY 
    store_name,
    TO_CHAR(DATEADD(create_time, 8 * 3600,'ss'), 'yyyymmdd')
ORDER BY 
    stat_ds;

SELECT * 
from edw_prd.dwd_trd_pos_bill_di
WHERE 
    ds BETWEEN '20250303' AND '20250309' 
    and pay_status=1