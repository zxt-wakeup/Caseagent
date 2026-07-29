--odps sql 
--********************************************************************--
--创建时间:2022-08-31 16:43:14
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

create table mars_test_temp LIFECYCLE 1 as 
SELECT *
FROM (
select 'aaa' as col1,'bbb' as col2,'ccc' as col3 union all 
select 'aaa' as col1,'bbb' as col2,'ccc' as col3 union all 
select 'aaa' as col1,'bbb' as col2,'ccc' as col3 union all 
select 'aaa' as col1,'bbb' as col2,'ccc' as col3  
)