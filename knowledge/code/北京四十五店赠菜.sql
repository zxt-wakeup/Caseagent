--odps sql 
--********************************************************************--
--创建时间:2023-05-11 18:26:25
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--5月8日、5月9日，北京四十五店，11：30～13点下单的订单，有赠送菜品的订单明细
--,订单号、桌台号、下单时间、赠送的菜品名称、赠送的菜品金额（正常售价）、赠送菜品数量

CREATE TABLE IF NOT EXISTS uat.bj45gift LIFECYCLE 3 AS --创建临时表

SELECT 
a.store_name
,a.ds
--,a.order_dish_id
,a.bill_no
--,a.table_id
,b.table_name
,a.order_dish_time_ex
,a.dish_name
,a.dish_price
,a.quantity
FROM 
(
SELECT 
store_name
,ds
,order_dish_id
,bill_no
,table_id
,order_dish_time_ex
,dish_name
,dish_price
,quantity
FROM 
edw_prd.dwd_trd_order_di
WHERE 
ds in ('20230508','20230509')
AND dish_abnormal_status = 'gift'
AND store_name = '北京四十五店'
AND SUBSTR(order_dish_time_ex,12)  BETWEEN ('11:30:00') AND ('13:00:00')
) a
LEFT JOIN 
(
SELECT 
table_id
,table_no
,table_name
FROM 
cmdm.dim_pub_store_table
WHERE 
ds=20230511
--AND table_id = '476F4D14CE9E843F000163E32A492001'
) b
ON b.table_id=a.table_id
ORDER BY ds
--table_id