--odps sql 
--********************************************************************--
--创建时间:2023-06-30 13:40:55
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--1.0
SELECT 
source
,COUNT(a.mbr_id) AS pos_cnt
,COUNT(DISTINCT  a.mbr_id) AS mbr_cnt
,COUNT(a.mbr_id)/COUNT(DISTINCT a.mbr_id) AS pc  
FROM 
(
SELECT  
mbr_id
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= '20220101'
AND     ds <= '20221231'
AND     mbr_id IS NOT NULL
) a  
JOIN 
(
SELECT  
CASE WHEN source = 'pad' THEN 'pad商城' ELSE '会员商城' END AS source
,mbr_id
FROM    uds.ads_himall_order_goods_df --会员商城兑换购买表
WHERE   ds = MAX_PT("uds.ads_himall_order_goods_df")
AND     pay_score IS NOT NULL
) b   
ON a.mbr_id = b.mbr_id
GROUP BY source;



--2
SELECT 
source 
,CASE WHEN Consumption_cnt BETWEEN 1 AND 2 THEN '1-2次'
      WHEN Consumption_cnt BETWEEN 3 AND 4 THEN '3-4次'
      WHEN Consumption_cnt >= 5 THEN '5次以上'
      ELSE '0-1次' END AS tag  
,COUNT(distinct mbr_id ) AS mbr_cnt
FROM
(  
--2.0
SELECT 
source
,a.mbr_id
,COUNT(a.mbr_id)/COUNT(DISTINCT a.mbr_id) AS Consumption_cnt 
FROM 
(
SELECT  
mbr_id
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= '20220101'
AND     ds <= '20221231'
AND     mbr_id IS NOT NULL
) a  
JOIN 
(
SELECT  
CASE WHEN source = 'pad' THEN 'pad商城' ELSE '会员商城' END AS source
,mbr_id
FROM    uds.ads_himall_order_goods_df --会员商城兑换购买表
WHERE   ds = MAX_PT("uds.ads_himall_order_goods_df")
AND     pay_score IS NOT NULL
) b   
ON a.mbr_id = b.mbr_id
GROUP BY a.mbr_id,source
) 
GROUP BY 
source
,CASE WHEN Consumption_cnt BETWEEN 1 AND 2 THEN '1-2次'
      WHEN Consumption_cnt BETWEEN 3 AND 4 THEN '3-4次'
      WHEN Consumption_cnt >= 5 THEN '5次以上'
      ELSE '0-1次' END;

