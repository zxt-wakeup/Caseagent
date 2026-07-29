--odps sql 
--********************************************************************--
--创建时间:2023-06-27 10:20:19
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--韩国门店消费账单20230501-20230531的会员
SELECT  
mbr_id 
,bill_time
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= '20230501'
AND     ds <= '20230531'
AND     mbr_id IS NOT NULL
AND     pay_status = '2'
AND 	store_name = '韩国四店'
AND     bill_time >= '2023-05-01 00:00:00'
AND     bill_time < '2023-06-01 00:00:00'



SELECT 
*
FROM 
uds.ads_himall_order_goods_df 
WHERE   ds = MAX_PT("uds.ads_himall_order_goods_df")
AND storename = '韩国四店'



SELECT  mbr_id
        ,COUNT(*) AS pad_score_cnt
FROM    uds.ads_himall_order_goods_df --会员商城兑换购买表
WHERE   ds = MAX_PT("uds.ads_himall_order_goods_df")
AND     order_bill_time BETWEEN '2023-06-05 00:00:00' AND '2023-06-12 23:59:59'
AND     source = 'pad'
AND     pay_score IS NOT NULL
GROUP BY mbr_id