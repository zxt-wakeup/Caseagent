--odps sql 
--********************************************************************--
--创建时间:2024-08-08 23:53:25
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;



    ---- 6月1期
DROP TABLE hzy_ai_help_sale0809;
CREATE table hzy_ai_help_sale0809 as 
with table0 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h585863874434994176' as 券id,'20240605' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004392') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月1期
table1 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h585863874434994176' as 券id,'20240605' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004434') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月1期
table2 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'300-35' 券类型,'h585866035854155776' as 券id,'20240605' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004396') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月1期
table3 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'300-35' 券类型,'h585866035854155776' as 券id,'20240605' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004436') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月2期
table4 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h589121065488625664' as 券id,'20240614' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004568') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月2期
table5 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h589121065488625664' as 券id,'20240614' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004604') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月2期
table6 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h589121065488625664' as 券id,'20240614' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004703') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月2期
table7 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129256251301888' as 券id,'20240614' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004570') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月2期
table8 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129256251301888' as 券id,'20240614' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004605') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月2期
table9 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129256251301888' as 券id,'20240614' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004704') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月2期
table10 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129385742602240' as 券id,'20240614' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004572') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月2期
table11 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129385742602240' as 券id,'20240614' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004606') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月2期
table12 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129385742602240' as 券id,'20240614' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004705') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月3期
table13 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h593489617898393600' as 券id,'20240626' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004746') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月3期
table14 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h593492936827445248' as 券id,'20240626' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004749') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 6月3期
table15 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h593493052514738176' as 券id,'20240626' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004752') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月1期
table16 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'300-35' 券类型,'h596338119938527232' as 券id,'20240703' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004913') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月1期
table17 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'300-35' 券类型,'h596338119938527232' as 券id,'20240703' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004967') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月1期
table18 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h596340881425862656' as 券id,'20240703' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004915') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月1期
table19 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h596340881425862656' as 券id,'20240703' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004968') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月1期
table20 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h596341454991368192' as 券id,'20240703' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004917') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月1期
table21 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h596341454991368192' as 券id,'20240703' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004969') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月1期
table22 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'180-20' 券类型,'h596341649348972544' as 券id,'20240703' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004920') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月1期
table23 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'180-20' 券类型,'h596341649348972544' as 券id,'20240703' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1004970') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月2期
table24 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h601059169240588288' as 券id,'20240716' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005014') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月2期
table25 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h601059169240588288' as 券id,'20240716' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005174') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月2期
table26 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h600707460932804608' as 券id,'20240716' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005020') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月2期
table27 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h600707460932804608' as 券id,'20240716' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005177') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月3期
table28 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'180-20' 券类型,'h601846508257402880' as 券id,'20240719' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005157') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月3期
table29 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'180-20' 券类型,'h601846508257402880' as 券id,'20240719' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005179') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月3期
table30 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'150-15' 券类型,'h601847365769375744' as 券id,'20240719' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005154') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),


---- 7月3期
table31 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'150-15' 券类型,'h601847365769375744' as 券id,'20240719' as 活动开始日期
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005178') and ds >20240530
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid)

SELECT DISTINCT id, mbr_id, 券类型, 券id,活动开始日期 from ( 
select * from table0 
 union all select * from table1 
 union all select * from table2 
 union all select * from table3 
 union all select * from table4 
 union all select * from table5 
 union all select * from table6 
 union all select * from table7 
 union all select * from table8 
 union all select * from table9 
 union all select * from table10 
 union all select * from table11 
 union all select * from table12 
 union all select * from table13 
 union all select * from table14 
 union all select * from table15 
 union all select * from table16 
 union all select * from table17 
 union all select * from table18 
 union all select * from table19 
 union all select * from table20 
 union all select * from table21 
 union all select * from table22 
 union all select * from table23 
 union all select * from table24 
 union all select * from table25 
 union all select * from table26 
 union all select * from table27 
 union all select * from table28 
 union all select * from table29 
 union all select * from table30 
 union all select * from table31);


drop table hzy_ai_help_sale0809_b;
create table hzy_ai_help_sale0809_b as 
SELECT *, if(a.券类型 like "%全单%",'折扣券','满减券') as 券类别 from (
SELECT DISTINCT id, mbr_id, 券类型, 券id ,活动开始日期 from hzy_ai_help_sale0809) a;




 -- 
 SELECT * from hzy_ai_help_sale0809_b;

--- 方案A
drop table hzy_ana_business_his_0809;
set odps.sql.hive.compatible=true;
create table hzy_ana_business_his_0809 as 
with table3 as (--- 业务6-8月触达情况
    SELECT a.*, c.mbr_level_name,c.avg_money,c.avg_reduce_money, is_stu,
  is_emp,
  is_hkh,
  reg_time,
  bill_count,
  account_money,
  bill_count_3,
  account_money_3,
  bill_cycle,
  dissipate_psd,
  if_silent,
  if_lower_price,
  max_account_money,
  account_money_psd,
  dish_code,
  dish_name,
  reduce_money,
  average_reduce_money,
  bill_pre_pro,
  reduce_money_pro,
  max_reduce_money,
  coupons_count,
  hx_pro,
  min_coupons,
  min_coupons_hx,
  min_coupons_hx_pro,
  max_coupons,
  max_coupons_hx,
  max_coupons_hx_pro,
  if_awaken,
  reduce_money_book_pro,
  if_silent_1,
  if_silent_2
   from (
    SELECT a.*,if(b.mbr_id is not null ,1,0) as 是否领券, if(b.send_time is not null ,replace(substr(from_unixtime(unix_timestamp(b.send_time, 'yyyy-MM-dd HH:mm:ss')),1,10),'-',''),活动开始日期) as 发券时间,
    b.is_hx  from hzy_ai_help_sale0809_b a 
left JOIN (SELECT mbr_id,template_id,is_hx,send_time FROM edw_prd.dwd_mbr_new_coupon_record_df
            WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')) b on a.mbr_id = b.mbr_id and a.券id = b.template_id) a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id  and c.ds = a.发券时间
)
select  * from table3;


--
select is_hx,count(1)  from hzy_ana_business_his_0809 
where 是否领券=1 GROUP BY is_hx;



select * from hzy_ana_business_his_0809;


SELECT * FROM edw_prd.dwd_mbr_new_coupon_record_df 
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
(template_type='满减券' or template_type='折扣券') and channel='人群投放' 
and remark LIKE "%唤醒%" and send_time > to_date('2022-06-02','yyyy-MM-dd');


SELECT * FROM edw_prd.dwd_mbr_new_coupon_record_df 
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
(template_type='满减券' or template_type='折扣券') and channel='人群投放' 
and (remark LIKE "%唤醒%" or remark LIKE "%增长中心%") and send_time > to_date('2023-01-02','yyyy-MM-dd');

 
set odps.sql.hive.compatible=true;

SELECT date_format(send_time, 'yyyyMMdd')  FROM edw_prd.dwd_mbr_new_coupon_record_df 
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and send_time > to_date('2023-06-02','yyyy-MM-dd') and template_id='h589121065488625664';


---- 扩大券的数量  方案B
set odps.sql.hive.compatible=true;
create table hzy_ana_business_his_0812 as 
with linshi1 as (
SELECT  benefit_name,count(benefit_name) as 个数,SUM(if(is_hx='Y',1,0))/count(benefit_name) as 核销率 FROM edw_prd.dwd_mbr_new_coupon_record_df 
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
(template_type='满减券' or template_type='折扣券') 
and (remark LIKE "%增长中心%" and remark LIKE "%私域%") and benefit_name not LIKE "锅底" and send_time > to_date('2023-06-02','yyyy-MM-dd') group by benefit_name),


linshi2 as  (
SELECT  mbr_id,benefit_name,remark,template_type,template_id as 券id,is_hx,date_format(DATE_SUB(send_time,1), 'yyyyMMdd') as send_time,verifi_time FROM edw_prd.dwd_mbr_new_coupon_record_df a
WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df') and 
(template_type='满减券' or template_type='折扣券') 
and (remark LIKE "%增长中心%" and remark LIKE "%私域%") and send_time > to_date('2023-06-02','yyyy-MM-dd') and 
benefit_name in (SELECT benefit_name from linshi1 where 个数>500)),

-- SELECT * from linshi2;

table3 as (--- 业务6-8月触达情况
    SELECT a.*, c.mbr_level_name,c.avg_money,c.avg_reduce_money, is_stu,
  is_emp,
  is_hkh,
  reg_time,
  bill_count,
  account_money,
  bill_count_3,
  account_money_3,
  bill_cycle,
  dissipate_psd,
  if_silent,
  if_lower_price,
  max_account_money,
  account_money_psd,
  dish_code,
  dish_name,
  reduce_money,
  average_reduce_money,
  bill_pre_pro,
  reduce_money_pro,
  max_reduce_money,
  coupons_count,
  hx_pro,
  min_coupons,
  min_coupons_hx,
  min_coupons_hx_pro,
  max_coupons,
  max_coupons_hx,
  max_coupons_hx_pro,
  if_awaken,
  reduce_money_book_pro,
  if_silent_1,
  if_silent_2
   from linshi2  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id  and c.ds = a.send_time
)
SELECT * from table3;

SELECT DATE_SUB(to_date('2023-06-02','yyyy-MM-dd'), 1) AS one_day_earlier;


--- 
select * from hzy_ana_business_his_0812 GROUP BY is_hx;
---


select DISTINCT is_hkh  from alg_prd.dwd_mbr_marketing_df where ds= MAX_PT("alg_prd.dwd_mbr_marketing_df");


--
select benefit_name 
from hzy_ana_business_his_0812 GROUP BY benefit_name;