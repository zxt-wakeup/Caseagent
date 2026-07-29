--odps sql 
--********************************************************************--
--创建时间:2023-07-31 16:34:23
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE uat.ph0801 LIFECYCLE 4 AS 
--1.0排号
--SELECT  SUBSTRING (ds,1,6) AS month
--        ,COUNT(*)
--FROM (
SELECT 
a.ds
        ,a.store_name      
        ,a.member_id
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
WHERE  ds >= '20230801'
AND    ds <= ${bizdate} 
AND    number_status = 2
AND     member_id IS NOT NULL AND member_id!=''
) a     
LEFT JOIN 
(
SELECT  mbr_id,store_name,ds
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= '20230801'
AND     ds <= ${bizdate}  
--AND     store_type = "大陆"
AND     mbr_id IS NOT NULL 
GROUP BY mbr_id,store_name,ds
) b     
ON a.member_id = b.mbr_id
AND a.store_name = b.store_name
AND a.ds = b.ds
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
--)
--GROUP BY SUBSTRING (ds,1,6) 




CREATE TABLE uat.dc0801 LIFECYCLE 4 AS 
--SELECT count(*) FROM (
--2.0订餐
SELECT 
a.ds
        ,a.store_name      
        ,a.member_id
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
WHERE  ds >= '20230801'
AND    ds <= ${bizdate} 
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
WHERE   ds >= '20230801'
AND     ds <= ${bizdate}  
AND     mbr_id IS NOT NULL 
AND     pay_status = '2' --AND 
GROUP BY mbr_id,store_name,ds
HAVING sum(bill_origin_money) > 0
) b     
ON a.member_id = b.mbr_id
AND a.store_name = b.store_name
AND a.ds = b.ds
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
--)
      