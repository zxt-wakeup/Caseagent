--odps sql 
--********************************************************************--
--创建时间:2024-10-16 13:39:39
--创建者:王旭-数据 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with blacksea as  
(
SELECT
  member_id,
--   number_status，,
  count(1) count_30days_blacksea,
  count(distinct store_name) store_30days_blacksea,
  sum(if (ds='${bizdate}',1,0)) count_1days_blacksea,
  count(distinct case when ds='${bizdate}' then  store_name end) store_1days_blacksea,
   sum(if (ds>='${bizdate7}',1,0)) count_7days_blacksea,
  count(distinct case when ds>='${bizdate7}' then  store_name end) store_7days_blacksea
 FROM uds.ads_trd_store_blacksea_row_num_details_di
 WHERE ds >= '${ds_30}' 
 and  number_status<>'-2'
 and member_id is not null
 group by  member_id
 )
 ,


--------------------整体排号--------------
normal as 
(
SELECT
  member_id,
  count(1) count_30days,
  count(distinct ds) countday_30days,
  count(distinct store_name) countstore_30days,
  count(distinct city_name ) countcity_30days,
  count(case when ds='${bizdate}' then 1 end ) count_1days,
--   count(distinct ds) 排号天数,
  count(distinct case when ds='${bizdate}' then store_name end) countstore_1days,
  count(distinct case when ds='${bizdate}' then city_name end ) countcity_1days,
    count(case when ds>='${bizdate7}' then 1 end ) count_7days,
   count(distinct case when ds>='${bizdate7}' then ds end) countday_7days,
  count(distinct case when ds>='${bizdate7}' then store_name end) countstore_7days,
  count(distinct case when ds>='${bizdate7}' then city_name end ) countcity_7days
 FROM edw_prd.dwd_trd_row_num_di a 
 left join 
 (
     
        SELECT store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds='${bizdate}'
   ) b 
   on a.store_code = b.store_code
 WHERE ds >= '${ds_30}' 
 and  member_id is not null
 and   number_status<>'-2'
group by  member_id
 )
,rslt as  
(
select
 a.member_id,
count_30days,
 countday_30days,
 countstore_30days,
countcity_30days,
count_1days,
countstore_1days,
countcity_1days,
  count_7days,
countday_7days,
 countstore_7days,
   countcity_7days,
  nvl(count_30days_blacksea,0) count_30days_blacksea,
  nvl(store_30days_blacksea,0) store_30days_blacksea,
  nvl(count_1days_blacksea,0) count_1days_blacksea,
   nvl( store_1days_blacksea,0) store_1days_blacksea,
  nvl(count_7days_blacksea,0) count_7days_blacksea,
    nvl(store_7days_blacksea,0) store_7days_blacksea
from  normal  a 
left join blacksea  b 
on a.member_id=b.member_id
where count_30days>0
)


-- select  *
-- from rslt



-- ------------------------构建特征表-------------------------------------------------------------------------------
INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_feature_queue_number_di
PARTITION (ds='${bizdate}',type='queue_number')

SELECT 
member_id
,CONCAT_WS("|",count_30days,--1
 countday_30days, --2
 countstore_30days,--3
countcity_30days, --4
count_1days, --5
countstore_1days,--6
countcity_1days,--7
  count_7days,--8
countday_7days, --9
 countstore_7days,--10
   countcity_7days, --11
  count_30days_blacksea,--12
 store_30days_blacksea,--13
 count_1days_blacksea,--14
   store_1days_blacksea,--15
 count_7days_blacksea,--16
   store_7days_blacksea--17
)
,"0" AS code
,"" AS rule_code
FROM 
rslt

-- select * from  alg_prd.dwd_anticheat_feature_mall_new_di
-- where ds='20240716'


-- drop table alg_prd_dev.dwd_anticheat_feature_mall_new_di

-- drop table alg_prd.dwd_anticheat_feature_mall_new_di
-- --建表


-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_anticheat_feature_queue_number_di(
-- 	 key STRING COMMENT '会员id',
-- 	 feature STRING COMMENT '特征数据',
-- 	 code STRING COMMENT '检测结果',
-- 	 rule_code STRING COMMENT '策略码'
	 
-- )PARTITIONED BY (ds STRING,type STRING) 









----数据重复修正
-- TRUNCATE TABLE alg_prd.ads_sellout_sealstock_index_di

-- ALTER TABLE alg_prd.ads_sellout_sealstock_index_di DROP PARTITION (ds=20240522);



-- /**
--  * 取消
--  */
-- CANCEL(-2),
-- /**
--  * 未激活
--  */
-- NOTACTIVE(-1),
-- /**
--  * 待叫
--  */
-- DIDNOTCALL(1),
-- /**
--  * 已叫
--  */
-- HASBEENCALL(2),
-- /**
--  * 过号
--  */
-- LEAVE(3),
-- /**
--  * 等待叫号
--  */
-- WAITYOURTURN(4),
-- /**
--  * 正在叫号
--  */
-- CALLING(5);