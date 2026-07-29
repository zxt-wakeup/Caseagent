
--- 
set odps.sql.hive.compatible=true;
create table hzy_toufang_linshi_0122 as
with table1 as (
SELECT   store_code,
  store_name,
  template_type,
  b_combined,
  COUNT(1) as 出现次数
   from(
SELECT
  store_code,
  store_name,
  table_type as 桌型,
  position,
  template_type,
  ds,
CONCAT_WS(',', COLLECT_SET(time_slot)) AS b_combined
 FROM edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds > '20241212' GROUP BY store_code,store_name,table_type,position,template_type,ds) WHERE store_name is not NULL 
 GROUP BY store_code,store_name,template_type,b_combined),

table2 as (
 SELECT   store_code,
  template_type,
  COUNT(1) as 出现次数
   from(
SELECT
  store_code,
  store_name,
  table_type as 桌型,
  position,
  template_type,
  ds,
CONCAT_WS(',', COLLECT_SET(time_slot)) AS b_combined
 FROM edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds > '20241212' GROUP BY store_code,store_name,table_type,position,template_type,ds) WHERE store_name is not NULL 
 GROUP BY store_code,template_type)

 SELECT a.*,b.出现次数 as 总出现次数,a.出现次数/b.出现次数 as 出现概率 from table1 a LEFT JOIN table2 b on a.store_code = b.store_code and a.template_type = b.template_type where a.template_type!=3;


--
SELECT store_name,template_type,COUNT(1) as 模板个数 
from hzy_toufang_linshi_0122 GROUP BY store_name,template_type;

 ---
 SELECT *
  FROM edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds > '20241212';