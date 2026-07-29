--odps sql 
--********************************************************************--
--创建时间:2023-06-05 09:18:26
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;

--夜宵优惠券业务 需要 1. 22：00-7：00时段60天 未到店黑海 和 2. 30天未到店的金海 顾客数量


SELECT * FROM 

(
--1.22：00-7：00时段60天 未到店黑海
SELECT 
a.belong_store_name
,COUNT(DISTINCT a.mbr_id) AS level_4_60_cnt
FROM 
(
SELECT  * --mbr_id
--,belong_store_name
--,belong_city_name
--,belong_province_name
        ,SUBSTR(last_bill_time,12) AS time
        ,TO_DATE(REPLACE(SUBSTR(last_bill_time,1,10),'-',''),'yyyymmdd') 
FROM    edw_prd.dws_mbr_belong_df
WHERE   ds = '${bizdate}'
AND     (
            (
                        SUBSTR(last_bill_time,12) >= '22:00:00'
                        AND     SUBSTR(last_bill_time,12) <= '23:59:59'
            )
            OR      (
                        SUBSTR(last_bill_time,12) >= '00:00:00'
                        AND     SUBSTR(last_bill_time,12) <= '07:00:00'
            )
)
AND     belong_store_name IN ('北京二店','北京七十九店','北京新八店','北京六店','北京二十三店','北京八十店','北京十六店','北京四十店','北京五十五店','北京五十八店','北京六十八店','北京九十四店','北京九十九店','北京九十一店','北京四十七店','北京十三店','北京三十八店','北京二十八店','北京三十四店','北京三十二店','北京一百零四店','北京三十六店','北京五十六店','北京五十店','北京七十七店','北京七十三店','北京七十四店','北京新四店','北京五十一店','北京九十二店','北京六十七店','北京七十店','北京八十六店','北京七十一店','北京一百零八店','北京六十店','北京一百零二店','北京三十三店','北京四十一店','北京二十二店','北京十一店','北京十九店','北京三店','北京二十四店','北京二十六店','北京九十三店','北京三十店','北京五十九店','北京二十七店','北京九十店','北京六十六店','北京六十九店','北京三十五店','北京四十三店','北京五十四店','北京八十三店','北京四十五店','北京八十二店','北京十七店','北京十四店','北京九十八店','北京六十三店','北京七十五店','北京七十二店','北京八十八店','北京五十三店','北京一百零三店','北京一百店','北京八十七店','北京八十九店','北京三十九店','北京六十一店','北京二十一店')
AND     TO_DATE(REPLACE(SUBSTR(last_bill_time,1,10),'-',''),'yyyymmdd') >= DATEADD(TO_DATE(REPLACE(SUBSTR(last_bill_time,1,10),'-',''),'yyyymmdd'),-60,'dd')
) a  
JOIN    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
                    ,mbr_name
                    ,nick_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
            AND     mbr_level_code = '4' --IN ("3","4")
            AND     mbr_status_code = '0'
        ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.belong_store_name
) a 

LEFT JOIN 

(

--2. 30天未到店的金海 顾客数量
SELECT 
a.belong_store_name
,COUNT(DISTINCT a.mbr_id) AS level_3_30_cnt
FROM 
(
SELECT  * --mbr_id
--,belong_store_name
--,belong_city_name
--,belong_province_name
        ,SUBSTR(last_bill_time,12) AS time
        ,TO_DATE(REPLACE(SUBSTR(last_bill_time,1,10),'-',''),'yyyymmdd') 
FROM    edw_prd.dws_mbr_belong_df
WHERE   ds = '${bizdate}'
AND     (
            (
                        SUBSTR(last_bill_time,12) >= '22:00:00'
                        AND     SUBSTR(last_bill_time,12) <= '23:59:59'
            )
            OR      (
                        SUBSTR(last_bill_time,12) >= '00:00:00'
                        AND     SUBSTR(last_bill_time,12) <= '07:00:00'
            )
)
AND     belong_store_name IN ('北京二店','北京七十九店','北京新八店','北京六店','北京二十三店','北京八十店','北京十六店','北京四十店','北京五十五店','北京五十八店','北京六十八店','北京九十四店','北京九十九店','北京九十一店','北京四十七店','北京十三店','北京三十八店','北京二十八店','北京三十四店','北京三十二店','北京一百零四店','北京三十六店','北京五十六店','北京五十店','北京七十七店','北京七十三店','北京七十四店','北京新四店','北京五十一店','北京九十二店','北京六十七店','北京七十店','北京八十六店','北京七十一店','北京一百零八店','北京六十店','北京一百零二店','北京三十三店','北京四十一店','北京二十二店','北京十一店','北京十九店','北京三店','北京二十四店','北京二十六店','北京九十三店','北京三十店','北京五十九店','北京二十七店','北京九十店','北京六十六店','北京六十九店','北京三十五店','北京四十三店','北京五十四店','北京八十三店','北京四十五店','北京八十二店','北京十七店','北京十四店','北京九十八店','北京六十三店','北京七十五店','北京七十二店','北京八十八店','北京五十三店','北京一百零三店','北京一百店','北京八十七店','北京八十九店','北京三十九店','北京六十一店','北京二十一店')
AND     TO_DATE(REPLACE(SUBSTR(last_bill_time,1,10),'-',''),'yyyymmdd') >= DATEADD(TO_DATE(REPLACE(SUBSTR(last_bill_time,1,10),'-',''),'yyyymmdd'),-30,'dd')
) a  
JOIN    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
                    ,mbr_name
                    ,nick_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
            AND     mbr_level_code = '3' --IN ("3","4")
            AND     mbr_status_code = '0'
        ) b
ON      a.mbr_id = b.mbr_id
GROUP BY a.belong_store_name

) b   
ON a.belong_store_name = b.belong_store_name