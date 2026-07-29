--odps sql 
--********************************************************************--
--创建时间:2023-07-21 09:21:31
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH sc AS (
SELECT  GET_JSON_OBJECT(value,'$.login_id') AS login_id
        ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
        ,GET_JSON_OBJECT(value,'$.event') AS event
        ,GET_JSON_OBJECT(value,'$.properties') AS text
        ,GET_JSON_OBJECT(value,'$.properties.page_title') AS page_title
        ,GET_JSON_OBJECT(value,'$.properties.$click_location') AS click_location
        ,GET_JSON_OBJECT(value,'$.properties.func_title') AS func_title
        ,GET_JSON_OBJECT(value,'$.properties.$referrer_title') AS referrer_title
FROM    udi.src_shence_events_di
WHERE   CONCAT(ys,ms,ds) BETWEEN '20230601' AND '20230718'--CONCAT(ys,ms,ds) BETWEEN '20230704' AND '20230718'
),mall AS (
SELECT
customer_id
,COUNT(*) AS bill_cnt
,sum(goods_money) AS goods_money 
 FROM udi.src_himall_order_di
 WHERE ds BETWEEN '20230601' AND '20230718'
 AND dr = 'N'
 GROUP BY customer_id
), ldhh AS (
SELECT
  customer_id
  ,COUNT(*) AS ldhh_cnt
  ,sum(account_money) AS ldhh_money
 FROM edw_prd.dwd_trd_ldhh_order_hi
 WHERE ds BETWEEN '20230601' AND '20230718' 
 GROUP BY customer_id
),emr AS (
SELECT 
*
FROM (
SELECT 
login_id
,GET_JSON_OBJECT(all_platform,'$.system_name') AS all_platform
FROM 
(
SELECT
GET_JSON_OBJECT(value,'$.user.user_unique_id') AS login_id
,GET_JSON_OBJECT(value,'$.header.custom') AS all_platform
FROM udi.src_emr_events_di--小程序商城埋点需要通过火山拿6月中就下线神策了
WHERE CONCAT(ys,ms,ds) BETWEEN '20230601' AND '20230718'
)
)
WHERE all_platform = "会员商城"
)

SELECT 
'小程序外卖' AS 渠道
,SUM(cnt) AS 引流次数
,COUNT(DISTINCT login_id) AS 会员人数
,COUNT_IF(ldhh.customer_id IS NOT NULL) AS 下订单人数
,SUM(NVL(ldhh_cnt,0)) AS 下订单量
,SUM(NVL(ldhh_money,0)) AS 下订单金额
FROM
(
SELECT  
login_id
,COUNT(*) AS cnt  
FROM   sc
WHERE  all_platform in ('捞点好货','海底捞外送小程序')
AND login_id IS not NULL 
GROUP BY login_id
) a 
LEFT JOIN 
ldhh
ON a.login_id = ldhh.customer_id


--SELECT 
--'小程序商城' AS 渠道
--,SUM(cnt) AS 引流次数
--,COUNT(DISTINCT login_id) AS 会员人数
--,COUNT_IF(mall.customer_id IS NOT NULL) AS 下订单人数
--,SUM(NVL(bill_cnt,0)) AS 下订单量
--,SUM(NVL(goods_money,0)) AS 下订单金额
--FROM
--(
--
--SELECT 
--login_id
--,SUM(cnt) AS cnt 
--FROM 
--(
--SELECT  
--login_id
--,COUNT(*) AS cnt  
--FROM   sc
--WHERE  all_platform = '商城小程序'
--AND login_id IS not NULL 
--GROUP BY login_id
--
--UNION
--
--SELECT 
--login_id
--,COUNT(*) AS cnt  
--FROM 
--emr
--GROUP BY login_id
--) 
--GROUP BY  login_id  
--
--) a 
--LEFT JOIN 
--mall
--ON a.login_id = mall.customer_id



--SELECT 
--'app外卖' AS 渠道
--,SUM(cnt) AS 引流次数
--,COUNT(DISTINCT login_id) AS 会员人数
--,COUNT_IF(ldhh.customer_id IS NOT NULL) AS 下订单人数
--,SUM(NVL(ldhh_cnt,0)) AS 下订单量
--,SUM(NVL(ldhh_money,0)) AS 下订单金额
--FROM
--(
--SELECT  
--login_id
--,COUNT(*) AS cnt  
--FROM   sc
--WHERE  all_platform = '海底捞App'
--AND login_id IS not NULL 
--and text LIKE  "%外卖%"
--GROUP BY login_id
--) a 
--LEFT JOIN 
--ldhh
--ON a.login_id = ldhh.customer_id

--app 商城
--SELECT 
--'app商城' AS 渠道
--,SUM(cnt) AS 引流次数
--,COUNT(DISTINCT login_id) AS 会员人数
--,COUNT_IF(mall.customer_id IS NOT NULL) AS 下订单人数
--,SUM(NVL(bill_cnt,0)) AS 下订单量
--,SUM(NVL(goods_money,0)) AS 下订单金额
--FROM
--(
--SELECT  
--login_id
--,COUNT(*) AS cnt  
--FROM   sc
--WHERE  all_platform = '海底捞App'
--AND login_id IS not NULL 
--and text LIKE  "%商城%"
--GROUP BY login_id
--) a 
--LEFT JOIN 
--mall
--ON a.login_id = mall.customer_id