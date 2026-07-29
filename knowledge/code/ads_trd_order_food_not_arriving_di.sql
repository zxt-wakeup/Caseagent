--@exclude_input=cmdm.dim_mbr_basic
--odps sql 
--********************************************************************--
--创建时间:2023-08-02 09:32:58
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH DATA AS (
SELECT 
a.ds AS time 
        ,a.store_name      
        --,a.member_id
        ,c.mbr_level_name
        ,a.contact_phone
        ,CASE a.order_channel   
                when "Z"	then "坐席"
                when "M"	then "门店"
                when "S"	then "手机"
                when "I"	then "智慧客服"
                when "S0"	then "IOS手机"
                when "S1"	then "安卓手机"
                when "T"	then "支付宝"
                when "X"	then "微信"
                when "MW"	then "美味不用等"
                when "SA"	then "超级app"
                when "K"	then "口碑"
                when "CC"	then "呼叫中心"
                when "XMP"  then "小程序"
        END AS channel
        ,IF(b.mbr_id IS NOT NULL,"是"，"否") AS if_today_pos
FROM 
(
SELECT  ds
        ,store_name      
        ,member_id
        ,contact_phone
        ,order_channel   
FROM    edw_prd.dwd_trd_order_food_di --订餐表
WHERE   ds = ${bizdate} 
AND     member_id IS NOT NULL AND member_id != ""
AND     contact_phone IS NOT NULL
AND     store_name IS NOT NULL 
and order_type = "1"-- 排号、扫码排号
and trim(market_type)<>'0' -- 与业务沟通后，市别为0为数据问题
) a  
LEFT JOIN 
(
SELECT  mbr_id,store_name,ds
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds = ${bizdate}  
AND     mbr_id IS NOT NULL 
AND     pay_status = '2' --AND 
GROUP BY mbr_id,store_name,ds
HAVING sum(bill_origin_money) > 0
) b     
ON a.member_id = b.mbr_id
AND a.store_name = b.store_name
LEFT JOIN 
(
SELECT  mbr_id
        ,mbr_mobile
        ,mbr_level_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
AND     mbr_status_code = 0
) c    
ON a.member_id = c.mbr_id 
WHERE b.mbr_id IS NULL 
ORDER BY a.ds
        ,a.store_name  
)


INSERT OVERWRITE TABLE alg_prd.ads_trd_order_food_not_arriving_di PARTITION (ds = ${bizdate})
SELECT
uuid() AS data_id，
data.*,
getdate() AS etl_time,
'${bizdate}' AS adb_time
FROM data  


--CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_trd_order_food_not_arriving_di (
--    data_id STRING COMMENT "",
--    time STRING COMMENT "",
--    store_name STRING COMMENT "店铺名称",
--    mbr_level_name STRING COMMENT "",
--    contact_phone STRING COMMENT "",
--    channel STRING COMMENT "渠道",
--    if_today_pos STRING COMMENT "是否到店",
--    etl_time STRING COMMENT "",
--    adb_time STRING COMMENT ""
--)
--COMMENT '订餐未到店增量'
--PARTITIONED BY (ds STRING);