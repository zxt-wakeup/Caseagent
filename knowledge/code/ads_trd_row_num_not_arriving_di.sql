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
        ,a.phone_number
        ,CASE a.number_source   WHEN 1   THEN "H5取号"
                                when 2   THEN "PAD取号"
                                when 3   THEN "老APP（已弃用）"
                                when 4   THEN "扫码取号"
                                when 5   THEN "不味不用等"
                                when 6   THEN "小美"
                                when 7   THEN "话吧取号"
                                when 8   THEN "APP（已弃用，变更为苹果手机APP与安卓手机APP）"
                                when 9   THEN "支付宝生活号"
                                when 10  THEN "苹果手机APP"
                                when 11  THEN "安卓手机APP"
                                when 12  THEN "微信公众号"
                                when 13  THEN "口碑app渠道"
                                when 14  THEN "话务中心"
                                when 15  THEN "门迎机器人"
                                when 16  THEN "微信小程序"
                                when 17  THEN "会员小程序"
        END AS channel
        ,IF(b.mbr_id IS NOT NULL,"是"，"否") AS if_today_pos
FROM 
(
SELECT  ds
        ,store_name      
        ,member_id
        ,phone_number
        ,number_source   
FROM    edw_prd.dwd_trd_row_num_di --订餐排号表
WHERE  ds = ${bizdate} 
AND    number_status = 2
AND     member_id IS NOT NULL AND member_id!=''
) a     
LEFT JOIN 
(
SELECT  mbr_id,store_name,ds
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds = ${bizdate}  
--AND     store_type = "大陆"
AND     mbr_id IS NOT NULL 
GROUP BY mbr_id,store_name,ds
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
WHERE IF(b.mbr_id IS NOT NULL,"是"，"否") = "否"
ORDER BY a.ds
        ,a.store_name  
)


INSERT OVERWRITE TABLE alg_prd.ads_trd_row_num_not_arriving_di PARTITION (ds = ${bizdate})
SELECT
uuid() AS data_id，
data.*,
getdate() AS etl_time,
'${bizdate}' AS adb_time
FROM data  


--CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_trd_row_num_not_arriving_di (
--    data_id STRING COMMENT "",
--    time STRING COMMENT "",
--    store_name STRING COMMENT "店铺名称",
--    mbr_level_name STRING COMMENT "",
--    phone_number STRING COMMENT "",
--    channel STRING COMMENT "渠道",
--    if_today_pos STRING COMMENT "是否到店",
--    etl_time STRING COMMENT "",
--    adb_time STRING COMMENT ""
--)
--COMMENT '排号未到店增量'
--PARTITIONED BY (ds STRING);