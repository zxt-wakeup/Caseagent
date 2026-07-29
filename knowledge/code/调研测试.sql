--odps sql 
--********************************************************************--
--创建时间:2023-06-28 08:57:24
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=ltv_test.py;
CREATE  table ltv_test1 as 
select transform(*) using 'python ltv_test.py' as 
mbr_id,ds,store_code,last_date_span,p1,p2,p3,p4,p5,o1,o2,o3,o4,o5,a1,a2,a3,a4,a5,v1,v2,v3,v4,v5
from (
select mbr_id,store_code,bill_origin_money,actual_bill_money,datediff(bill_time,to_date("20100101","yyyymmdd"),"dd"),ds
 from edw_prd.dwd_trd_pos_bill_di
WHERE ds = '20230626'
AND mbr_id IS NOT NULL
AND pay_status = '2'
and is_empl_dining=0 and store_type='大陆' and busi_table_cou>0
distribute by  mbr_id sort by mbr_id,bill_time) a

-- with base as (select mbr_id,store_code,bill_origin_money,actual_bill_money,datediff(bill_time,to_date("20100101","yyyymmdd"),"dd") as date_no,ds,bill_time from edw_prd.dwd_trd_pos_bill_di
-- WHERE ds > '20230301'
-- AND mbr_id IS NOT NULL
-- AND pay_status = '2'
-- and is_empl_dining=0 and store_type='大陆' and busi_table_cou>0
-- ),
-- f as (
-- select * from
-- (
--   select mbr_id,count(1) as cnt from base group by mbr_id
-- ) a where cnt>2
-- )
-- select transform(*) using 'python ltv_test.py' as 
-- mbr_id,ds,store_code,last_date_span,p1,p2,p3,p4,p5,o1,o2,o3,o4,o5,a1,a2,a3,a4,a5,v1,v2,v3,v4,v5
-- from (
-- select base.* from base join f on base.mbr_id = f.mbr_id
-- distribute by  mbr_id sort by bill_time
-- )a