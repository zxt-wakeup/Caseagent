--odps sql 
--********************************************************************--
--创建时间:2023-05-24 15:47:59
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--城市 门店 30天内黑产登录次数 30天内黑产登录人数distinct  join会员到店表

SELECT 
a.city_name,
a.store_name,
count(a.mbr_id) AS day30_login_cnt ,
count(distinct a.mbr_id) AS day30_person_cnt
FROM 
(
--1.到店
SELECT  
a.customer_key AS  mbr_id
,b.store_name
,b.city_name
,a.ds
FROM    (
            SELECT  customer_key
                    ,store_id
                    ,ds
            FROM    udi.src_cust_info_collection_di a --顾客到店记录表
            WHERE   ds <= '${bizdate}'
            AND     ds > TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd'),'yyyymmdd')
        ) a
JOIN    (
            SELECT  store_no
                    ,store_code
                    ,store_name
                    ,city_name
            FROM    cmdm.dim_pub_store_basic
            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
        ) b
ON      a.store_id = b.store_no
) a   
JOIN 
(
--2.黑名单
SELECT 
mbr_id
--,ds
FROM 
alg_prd.ads_anticheat_blackwhite_list_hi
WHERE 
type IN ('black','gray') 
AND 
ds = '${bizdate}'
) b   
ON 
a.mbr_id = b.mbr_id
GROUP BY 
a.city_name,
a.store_name
ORDER BY day30_login_cnt DESC 



--