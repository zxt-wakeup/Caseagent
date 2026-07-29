--odps sql 
--********************************************************************--
--创建时间:2023-05-29 16:30:03
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;
SET odps.sql.hive.compatible = true;


--edw_prd.dws_mbr_belong_df 全量归属门店数据
--1.0:江苏参与活动门店全量金黑海顾客会员账号给到会员服务中心
--DROP TABLE uat.jiangsu_active_level_mbr;
--CREATE TABLE uat.jiangsu_active_level_mbr LIFECYCLE 3 AS

SELECT  a.belong_store_name
        ,CONCAT('#',a.mbr_id) AS mbr_id
        ,b.mbr_level_name
        ,b.mbr_mobile
        ,b.mbr_name
        ,b.nick_name
FROM    (
            SELECT  mbr_id
                    ,belong_store_name
                    ,belong_city_name
                    ,belong_province_name
            FROM    edw_prd.dws_mbr_belong_df
            WHERE   ds = '${bizdate}'
            AND     belong_province_name = '江苏'
        ) a
JOIN    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
                    ,mbr_name
                    ,nick_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
            AND     mbr_level_code IN ("3","4")
            AND     mbr_status_code = '0'
        ) b
ON      a.mbr_id = b.mbr_id
WHERE   a.belong_store_name IN ("江阴一店","盐城九店","宝应一店","盱眙一店","南通九店","徐州九店","启东二店","宜兴二店","盐城六店","丹阳一店","无锡七店","苏州十店","无锡五店")
ORDER BY a.belong_store_name,mbr_level_name
;




--2.0:江苏区域、3个月以上未到店消费各级别会员人数
SELECT  a.belong_store_name AS "门店"
        ,CAST(COUNT(DISTINCT IF(mbr_level_name = '黑海',a.mbr_id,NULL)) AS INT) AS "黑海"
        ,CAST(COUNT(DISTINCT IF(mbr_level_name = '金海',a.mbr_id,NULL)) AS INT) AS "金海"
        ,CAST(COUNT(DISTINCT IF(mbr_level_name = '银海',a.mbr_id,NULL)) AS INT) AS "银海"
        ,CAST(COUNT(DISTINCT IF(mbr_level_name = '红海',a.mbr_id,NULL)) AS INT) AS "红海"
        ,CAST(COUNT(DISTINCT a.mbr_id) AS INT ) AS "合计" 
        --a.belong_store_name--
        --,COUNT(1)--
FROM    (
            SELECT  mbr_id
                    ,belong_store_name
                    ,TO_DATE('${bizdate}','yyyymmdd') AS now
                    ,last_bill_time
                    ,DATEDIFF(TO_DATE('${bizdate}','yyyymmdd'),TO_DATE(REPLACE(SUBSTRING(last_bill_time,1,10),'-',''),'yyyymmdd'),'mm') AS interval_m
            FROM    edw_prd.dws_mbr_belong_df
            WHERE   ds = '${bizdate}'
            AND     belong_province_name = '江苏'
            AND     DATEDIFF(TO_DATE('${bizdate}','yyyymmdd'),TO_DATE(REPLACE(SUBSTRING(last_bill_time,1,10),'-',''),'yyyymmdd'),'mm') >= 3 --AND belong_store_name = '丹阳二店'--
        ) a
JOIN    (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_mobile
                    ,mbr_name
                    ,nick_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
            AND     mbr_status_code = '0'
        ) b
ON      a.mbr_id = b.mbr_id --WHERE b.mbr_level_name = '黑海'--
GROUP BY a.belong_store_name
ORDER BY CAST( COUNT(DISTINCT a.mbr_id) AS INT )
;