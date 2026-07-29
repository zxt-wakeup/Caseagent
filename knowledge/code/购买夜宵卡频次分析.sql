--odps sql 
--********************************************************************--
--创建时间:2023-08-04 10:21:38
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE;

WITH
    --,ROW_NUMBER() OVER(PARTITION BY member_id ORDER BY sale_date_from) AS rn --取购买夜宵卡会员以及最早购买时间
    mbr AS ( 
        SELECT member_id ,TO_CHAR(sale_date_from,'yyyymmdd') AS sale_date_from 
        FROM edw_prd.dwd_mbr_card_detail_df 
        WHERE ds = MAX_PT ("edw_prd.dwd_mbr_card_detail_df") 
        AND card_name_type = "夜宵卡" 
        AND send = "1" 
        AND sale_date_from >= "2023-07-15 00:00:00" 
        AND status = "1"
        GROUP BY member_id,TO_CHAR(sale_date_from,'yyyymmdd') )
    ,pos AS ( 
        SELECT mbr_id ,bill_time 
        ,CASE WHEN bill_time BETWEEN '2023-06-30 00:00:00' AND '2023-07-14 00:00:00' THEN '6.30-7.14' 
              WHEN bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-07-29 00:00:00' THEN '7.15-7.29' 
              ELSE '其余时间段' END AS tag_15 
        ,CASE WHEN bill_time BETWEEN '2023-06-15 00:00:00' AND '2023-07-14 00:00:00' THEN '6.15-7.14' 
              WHEN bill_time BETWEEN '2023-07-15 00:00:00' AND '2023-08-13 00:00:00' THEN '7.15-8.13' 
              ELSE '其余时间段' END AS tag_30 
        ,CASE WHEN ( TO_CHAR(bill_time,'HH:mi') >= '21:00' OR TO_CHAR(bill_time,'HH:mi') <= '07:59' ) THEN '21:00-7:59' 
              ELSE '非夜间' END AS tag_time 
        FROM edw_prd.dwd_trd_pos_bill_di 
        WHERE ds >= '20230615' 
        AND pay_status = '2' AND bill_origin_money > 0 AND mbr_id IS NOT NULL )

--SELECT 
--tag_15,
--AVG(fre_15) AS fre_15
--FROM 
--(
----1.0 购买 15天
--SELECT 
--pos.mbr_id
--,COUNT(*)/15 AS fre_15
--,pos.tag_15
--FROM 
--pos 
--WHERE pos.mbr_id IN (SELECT member_id FROM mbr WHERE sale_date_from ='20230715')
--AND pos.tag_time = '21:00-7:59'
--AND pos.tag_15 = '6.30-7.14'
--GROUP BY pos.mbr_id,pos.tag_15
--)GROUP BY tag_15

--SELECT 
--tag_15,
--AVG(fre_15) AS fre_15
--FROM 
--(
----1.1 非购买 与购买 相同频率 15天
--SELECT 
--pos.mbr_id
--,COUNT(*)/15 AS fre_15
--,pos.tag_15
--FROM 
--pos 
--WHERE pos.mbr_id NOT IN (SELECT member_id FROM mbr WHERE sale_date_from ='20230715')
--AND pos.tag_time = '21:00-7:59'
--AND pos.tag_15 = '6.30-7.14'
--GROUP BY pos.mbr_id,pos.tag_15
--HAVING ROUND(COUNT(*)/15,2) BETWEEN 0.07 AND 0.09
--)GROUP BY tag_15


--SELECT 
--tag_15,
--AVG(fre_15) AS fre_15
--FROM 
--(
----1.2 非购买 15天
--SELECT 
--pos.mbr_id
--,COUNT(*)/15 AS fre_15
--,pos.tag_15
--FROM 
--pos 
--WHERE pos.mbr_id NOT IN (SELECT member_id FROM mbr WHERE sale_date_from ='20230715')
--AND pos.tag_time = '21:00-7:59'
--AND pos.tag_15 = '7.15-7.29'
--GROUP BY pos.mbr_id,pos.tag_15
--)GROUP BY tag_15



--SELECT 
--tag_30,
--AVG(fre_30) AS fre_30
--FROM 
--(
----2.0 30天
--SELECT 
--pos.mbr_id
--,COUNT(*)/30 AS fre_30
--,pos.tag_30
--FROM 
--pos 
--WHERE pos.mbr_id IN (SELECT member_id FROM mbr WHERE sale_date_from ='20230715')
--AND pos.tag_time = '21:00-7:59'
--AND pos.tag_30 = '6.15-7.14'
--GROUP BY pos.mbr_id,pos.tag_30
--)GROUP BY tag_30

--SELECT 
--tag_30,
--AVG(fre_30) AS fre_30
--FROM 
--(
----2.2 非购买 与购买 相同频率 30天
--SELECT 
--pos.mbr_id
--,COUNT(*)/30 AS fre_30
--,pos.tag_30
--FROM 
--pos 
--WHERE pos.mbr_id NOT IN (SELECT member_id FROM mbr WHERE sale_date_from ='20230715')
--AND pos.tag_time = '21:00-7:59'
--AND pos.tag_30 = '6.15-7.14'
--GROUP BY pos.mbr_id,pos.tag_30
--HAVING ROUND(COUNT(*)/30,2) BETWEEN 0.03 AND 0.06
--)GROUP BY tag_30

--SELECT 
--tag_30,
--AVG(fre_30) AS fre_30
--FROM 
--(
----2.1 30天
--SELECT 
--pos.mbr_id
--,COUNT(*)/30 AS fre_30
--,pos.tag_30
--FROM 
--pos 
--WHERE pos.mbr_id IN (SELECT member_id FROM mbr WHERE sale_date_from ='20230715')
--AND pos.tag_time = '21:00-7:59'
--AND pos.tag_30 = '6.15-7.14'
--GROUP BY pos.mbr_id,pos.tag_30
--)GROUP BY tag_30


--SELECT 
--tag_30,
--AVG(fre_30) AS 
--FROM 
--(
----2.0 30天
--SELECT 
--pos.mbr_id
--,COUNT(*)/30 AS fre_30
--,pos.tag_30
--FROM 
--pos 
--WHERE pos.mbr_id IN (SELECT member_id FROM mbr WHERE sale_date_from ='20230715') --AND sale_date_to >="20230813"
----AND pos.tag_time = '21:00-7:59'
--AND pos.tag_30 = '7.15-8.13'
--GROUP BY pos.mbr_id,pos.tag_30
--)GROUP BY tag_30
