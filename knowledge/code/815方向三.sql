------- 要确定人群包是最新的！！！！！！！！！！
--------------
-----------






    ---- 6月1期
CREATE table hzy_ai_help_sale0808 as 
WITH   table0 as (
    SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h585863874434994176' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h585863874434994176' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'300-35' 券类型,'h585866035854155776' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'300-35' 券类型,'h585866035854155776' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h589121065488625664' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h589121065488625664' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h589121065488625664' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129256251301888' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129256251301888' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129256251301888' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129385742602240' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129385742602240' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h589129385742602240' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h593489617898393600' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h593492936827445248' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h593493052514738176' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'300-35' 券类型,'h596338119938527232' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'300-35' 券类型,'h596338119938527232' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h596340881425862656' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h596340881425862656' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h596341454991368192' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h596341454991368192' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'180-20' 券类型,'h596341649348972544' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'180-20' 券类型,'h596341649348972544' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h601059169240588288' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'210-25' 券类型,'h601059169240588288' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h600707460932804608' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'全单88（最高减35）' 券类型,'h600707460932804608' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'180-20' 券类型,'h601846508257402880' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'180-20' 券类型,'h601846508257402880' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'150-15' 券类型,'h601847365769375744' as 券id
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
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.mbr_id as 类一,b.mbr_id as 类二,a.ds,'150-15' 券类型,'h601847365769375744' as 券id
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
union all select * from table31;

create table hzy_ai_help_sale0808_b as 
SELECT *, if(a.券类型 like "%全单%",'折扣券','满减券') as 券类别 from (
SELECT DISTINCT id, mbr_id, 券类型, 券id from hzy_ai_help_sale0808) a;

-- 


----------- 从这里开始跑就可以

---- 业务给的人群 用完删除
----------- 跑之前确定
DROP TABLE IF EXISTS hzy_linshi1_0815;
CREATE table hzy_linshi1_0815 as 
-- with table1 as (
-- SELECT a.cdp_id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.ds
-- FROM (
--     SELECT cdp_id, mbr_id,ds
--     FROM uds.ads_cdp_segmentations_detail_di_last
--     WHERE cdp_id IN ('1005401','1005406','1005411','1005416') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di_last")
-- ) a
-- LEFT JOIN (
--     SELECT mbr_id, unionid
--     FROM cmdm.dim_mbr_private_basic
--     WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
--     GROUP BY mbr_id, unionid
-- ) b ON a.mbr_id = b.unionid),
with table1 as (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.ds
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di
    WHERE id IN ('1005401','1005406','1005411','1005416') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di")
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid),
 cm AS (
    SELECT mbr_id
          ,is_stu
          ,is_emp 
          ,is_hkh
          ,mbr_level_name   --会员等级
          ,avg_reduce_money --平均优惠金额
          ,avg_money
          --,reduce_money_pro --优惠订单中平均优惠占比
            ,CASE 
                WHEN if_silent = '是' THEN '重度沉默'
                WHEN if_silent_2 = '是' THEN '中度沉默'
                WHEN if_silent_1 = '是' THEN '轻度沉默'
            ELSE '否'
            END AS silent
            FROM alg_prd.dwd_mbr_marketing_df
            WHERE ds = MAX_PT("alg_prd.dwd_mbr_marketing_df")
),

table2 as (
SELECT b.mbr_id,CASE 
            WHEN a.avg_money = 1 THEN '100以内'
              WHEN a.avg_money = 2 THEN '100~150'
              WHEN a.avg_money = 3 THEN '150~200'
              WHEN a.avg_money = 4 THEN '200~300'
              WHEN a.avg_money = 5 THEN '300~500'
              WHEN a.avg_money = 6 THEN '500及以上'
            ELSE NULL END 
        AS "平均单价分组",
        cm.avg_money as 平均单价
       ,cm.avg_reduce_money AS "平均优惠金额" from table1 b 
       left JOIN  alg_prd.dws_mbr_marketing_df a on a.mbr_id = b.mbr_id and a.ds = MAX_PT("alg_prd.dws_mbr_marketing_df")
        LEFT JOIN cm on b.mbr_id = cm.mbr_id
),
table3 as (--- 业务6-8月触达情况
    SELECT a.*,if(b.mbr_id is not null ,1,0) as 是否领券,b.is_hx from hzy_ai_help_sale0808_b a 
left JOIN (SELECT mbr_id,template_id,is_hx FROM edw_prd.dwd_mbr_new_coupon_record_df
            WHERE ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')) b on a.mbr_id = b.mbr_id and a.券id = b.template_id
),
table4 as(SELECT a.*,if(b.是否领券 is not null ,1,0) as 是否在历史人群中, b.是否领券,b.is_hx,b.券类型,b.券类别 from table2 a left JOIN  table3 b on a.mbr_id=b.mbr_id) 
SELECT * from table4 ;


-- SELECT COUNT(DISTINCT a.mbr_id)
-- FROM (
--     SELECT id, mbr_id,ds
--     FROM uds.ads_cdp_segmentations_detail_di
--     WHERE id IN ('1005401','1005406','1005411','1005416') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di")
-- ) a
-- LEFT JOIN (
--     SELECT mbr_id, unionid
--     FROM cmdm.dim_mbr_private_basic
--     WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
--     GROUP BY mbr_id, unionid
-- ) b ON a.mbr_id = b.unionid;

-- --- 换个表看看
-- SELECT *
-- FROM (
--     SELECT cdp_id, mbr_id,ds
--     FROM uds.ads_cdp_segmentations_detail_di_last
--     WHERE cdp_id IN ('1005401','1005406','1005411','1005416') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di_last")
-- ) a
-- LEFT JOIN (
--     SELECT mbr_id, unionid
--     FROM cmdm.dim_mbr_private_basic
--     WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
--     GROUP BY mbr_id, unionid
-- ) b ON a.mbr_id = b.unionid;

---

-- SELECT a.cdp_id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.ds
-- FROM (
--     SELECT cdp_id, mbr_id,ds
--     FROM uds.ads_cdp_segmentations_detail_di_last
--     WHERE cdp_id IN ('1005401','1005406','1005411','1005416') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di_last")
-- ) a
-- LEFT JOIN (
--     SELECT mbr_id, unionid
--     FROM cmdm.dim_mbr_private_basic
--     WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
--     GROUP BY mbr_id, unionid
-- ) b ON a.mbr_id = b.unionid;

---


----- 最终推送业务的人群
DROP TABLE IF EXISTS hzy_linshi1_0815_have_coupon;
CREATE table hzy_linshi1_0815_have_coupon as 
with linshi1 as (SELECT a.*, 
    CASE 
        WHEN 是否在历史人群中 = 1 and  是否领券 = 1 AND is_hx = 'N' and 券类别 = '满减券' AND cast(regexp_extract(a.券类型, "^(\\d+)", 1) AS INT) > a.平均单价 THEN '(算法)9折最高抵扣30元'
        WHEN 是否在历史人群中 = 1 and 是否领券 = 1 AND is_hx = 'N' and 券类别 = '满减券' AND cast(regexp_extract(a.券类型, "^(\\d+)", 1) AS INT) < a.平均单价 THEN '(算法)88折最高抵扣35元（150起用）'
        WHEN 是否在历史人群中 = 1 and 是否领券 = 1 AND is_hx = 'N' and 券类别 = '折扣券' THEN '(算法)88折最高抵扣35元（150起用）'
        WHEN 是否在历史人群中 = 1 and 是否领券 = 1 AND is_hx = 'Y' THEN '(算法)89折最高抵扣30元（120起用）'
        WHEN 是否在历史人群中 = 1 and 是否领券 = 0  
            THEN if(RAND()<0.6,'(算法)88折最高抵扣35元（150起用）',if(a.平均单价<210,'(算法)89折最高抵扣30元（120起用）',if(a.平均单价<255,'(算法)满210减25','(算法)满300减35')))

        WHEN 是否在历史人群中 = 0  and 平均单价<180  THEN '(算法)89折最高抵扣30元（120起用）'
        WHEN 是否在历史人群中 = 0  and 平均单价>=180 and 平均单价<210  THEN '(算法)满180减20'
        WHEN 是否在历史人群中 = 0  and 平均单价>=210 and 平均单价<300  THEN '(算法)满210减25'
        WHEN 是否在历史人群中 = 0  and 平均单价>300 and 平均单价<400  THEN '(算法)满300减35'
        WHEN 是否在历史人群中 = 0  and 平均单价>400 THEN '(算法)88折最高抵扣35元（150起用）'
    ELSE '(算法)88折最高抵扣35元（150起用）' end as 最终券,

    CASE 
        WHEN 是否在历史人群中 = 1 and  是否领券 = 1 AND is_hx = 'N' and 券类别 = '满减券' AND cast(regexp_extract(a.券类型, "^(\\d+)", 1) AS INT) > a.平均单价 THEN '0'
        WHEN 是否在历史人群中 = 1 and 是否领券 = 1 AND is_hx = 'N' and 券类别 = '满减券' AND cast(regexp_extract(a.券类型, "^(\\d+)", 1) AS INT) < a.平均单价 THEN '1'
        WHEN 是否在历史人群中 = 1 and 是否领券 = 1 AND is_hx = 'N' and 券类别 = '折扣券' THEN '2'
        WHEN 是否在历史人群中 = 1 and 是否领券 = 1 AND is_hx = 'Y' THEN '3'
        WHEN 是否在历史人群中 = 1 and 是否领券 = 0  THEN '10'
        WHEN 是否在历史人群中 = 0  and 平均单价<180  THEN '4'
        WHEN 是否在历史人群中 = 0  and 平均单价>=180 and 平均单价<210  THEN '5'
        WHEN 是否在历史人群中 = 0  and 平均单价>=210 and 平均单价<300  THEN '6'
        WHEN 是否在历史人群中 = 0  and 平均单价>300 and 平均单价<400  THEN '7'
        WHEN 是否在历史人群中 = 0  and 平均单价>400 THEN '8'
    ELSE '9' end as 人群类型
FROM hzy_linshi1_0815 a)

SELECT *
FROM (
  SELECT *,
         ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY 人群类型 DESC ) AS row_num
  FROM linshi1 
) t
WHERE row_num = 1;

SELECT COUNT(1) from hzy_linshi1_0815_have_coupon;


--- 特征表 ，
DROP table IF EXISTS hzy_feature_0815;
create table hzy_feature_0815 as 
SELECT * from (
    SELECT a.mbr_id, c.mbr_level_name,c.avg_money,c.avg_reduce_money, is_stu,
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
   from hzy_linshi1_0815_have_coupon  a
left JOIN alg_prd.dwd_mbr_marketing_df  c on a.mbr_id = c.mbr_id  and c.ds = MAX_PT("alg_prd.dwd_mbr_marketing_df")
);






--- 
SELECT COUNT(1) from hzy_feature_0815;




--- 算法执行好后，在这里拼接。
-- DROP table if EXISTS alg_prd_dev.hzy_toward3_end; 22w
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.hzy_toward3_end as 
-- select  mbr_id,随机数, 最终券 as 规则,方法一结果,方法二结果,
--         CASE  
--             WHEN  随机数<0.6 THEN 最终券
--             WHEN 随机数<0.8 THEN 方法一结果 
--             ELSE 方法二结果 
--         END as 最终券
-- FROM (
-- SELECT a.*,b.coupon_type as 方法一结果,c.coupon_type as 方法二结果,RAND() as 随机数 from hzy_linshi1_0815_have_coupon a 
-- LEFT JOIN (SELECT * from alg_prd_dev.hzy_forecastv1_return0815 where ds=MAX_PT("alg_prd_dev.hzy_forecastv1_return0815")) b on a.mbr_id=b.mbr_id
-- LEFT JOIN (SELECT * from alg_prd_dev.hzy_forecastv2_return0815 where ds=MAX_PT("alg_prd_dev.hzy_forecastv2_return0815")) c on a.mbr_id=c.mbr_id);


-- 插入cdp表 截至 完成
INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_twentypb_di PARTITION (ds = '${bizdate}')
SELECT mbr_id
      ,最终券
FROM alg_prd_dev.hzy_toward3_end;
-- ;
-- SELECT 最终券,COUNT(最终券) from hzy_toward3_end GROUP BY 最终券;

-- --
-- SELECT 最终券,COUNT(最终券) from hzy_linshi1_0815_have_coupon GROUP BY 最终券;

--- 

-----
SELECT *
FROM
(SELECT cdp_id, mbr_id,ds
FROM uds.ads_cdp_segmentations_detail_di_last
WHERE cdp_id IN ('1005416') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di_last")
and   mbr_id LIKE '%Z5%'
)a
LEFT JOIN (
SELECT mbr_id, unionid
FROM cmdm.dim_mbr_private_basic
WHERE ds >0
GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid and b.mbr_id is NULL 
;