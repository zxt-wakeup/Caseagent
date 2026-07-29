--odps sql 
--********************************************************************--
--创建时间:2023-07-27 14:48:15
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--发券的人中复购人数

--CREATE TABLE uat.fg1 LIFECYCLE 1 AS

WITH before AS (
SELECT  mbr_id,store_name
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds <= '20230715'
AND     store_type = "大陆"
AND     mbr_id IS NOT NULL 
GROUP BY mbr_id,store_name
),ago AS (
SELECT  mbr_id,store_name,bill_time
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= '20230715'
AND     store_type = "大陆"
AND     mbr_id IS NOT NULL 
),mbr AS (
SELECT  mbr_id
        ,mbr_mobile
        ,NVL(IF(mbr_name="",null,mbr_name),nick_name) AS mbr_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
AND     mbr_status_code = 0
    )
--,coupon AS (
--SELECT 
--mbr_id,check_code,activity_id,remark,benefit_type,is_hx,verifi_time
--FROM    edw_prd.dwd_mbr_coupon_record_df  --券核销明细
--WHERE   ds = MAX_PT("edw_prd.dwd_mbr_coupon_record_df")
--    )
    

SELECT COUNT(*) FROM (
SELECT
--ROW_NUMBER() OVER () AS num
before.store_name
,mbr.mbr_name
,mbr.mbr_mobile
,IF(ago.mbr_id IS NOT NULL ,"是"，"否") AS if_Re
,ago.bill_time
FROM 
before
LEFT JOIN 
ago
ON before.mbr_id = ago.mbr_id
AND  before.store_name = ago.store_name
JOIN 
mbr
ON before.mbr_id = mbr.mbr_id
WHERE before.store_name LIKE '%北京%'
AND ago.bill_time IS NOT NULL 
ORDER BY  store_name--,num
)