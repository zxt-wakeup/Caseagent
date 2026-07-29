SET odps.sql.type.system.odps2 = true
;

DROP TABLE IF EXISTS uat.ai_sale_advertising_A0815
;

DROP TABLE IF EXISTS uat.ai_sale_advertising_A0815
;

CREATE TABLE uat.ai_sale_advertising_A0815 AS
SELECT  mbr_id
        ,ds
        ,id
FROM    (
            SELECT  a.id
                    ,COALESCE(b.mbr_id,a.mbr_id) AS mbr_id -- 优先取关联后的mbr_id
                    ,a.ds
            FROM    (
                        SELECT  di.id
                                ,di.mbr_id
                                ,di.ds
                        FROM    uds.ads_cdp_segmentations_detail_di di
                        WHERE   di.ds = 20250808
                        AND     di.id IN (1015479,1015480,1015481,1015482,1015483,1015484,1015485)
                    ) a
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,unionid
                            FROM    cmdm.dim_mbr_private_basic
                            WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                            GROUP BY mbr_id
                                     ,unionid -- 确保唯一性
                        ) b
            ON      a.mbr_id = b.unionid
        ) 
GROUP BY mbr_id
         ,ds
         ,id
;

--- 统计数量
SELECT  ds
        ,id
        ,COUNT(1)
FROM    uat.ai_sale_advertising_A0815
GROUP BY ds
         ,id
;

--- 统计数量
WITH table1 AS 
(
    SELECT  a.mbr_id
            ,a.ds
            ,a.id
            ,SUM(IF(c.mbr_id IS NOT NULL,1,0)) AS consume_times
    FROM    (
                SELECT  *
                FROM    uat.ai_sale_advertising_A0815
            ) a
    LEFT JOIN   (
                    SELECT  *
                    FROM    edw_prd.dws_mbr_pos_bill_di
                    WHERE   ds > 20250401
                ) c
    ON      a.mbr_id = c.mbr_id
    AND     TO_DATE(c.ds,'yyyymmdd') >= TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
    AND     TO_DATE(c.ds,'yyyymmdd') <= DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
    GROUP BY a.mbr_id
             ,a.ds
             ,a.id
)
SELECT  ds
        ,id
        ,SUM(consume_times)
        ,COUNT(1)
FROM    table1
GROUP BY ds
         ,id
;
--

           SELECT  id,ds,COUNT(1)
                        FROM    udi.ods_cdp_segmentations_detail_di_new di
                        WHERE   di.ds = 20250815
                        AND     di.id IN (1015850,1015851,1015852,1015854,1015855,1015856) GROUP BY di.ds,di.id;

--
DROP TABLE IF EXISTS uat.ai_sale_advertising_A0818
;

---
CREATE TABLE uat.ai_sale_advertising_A0818 AS
SELECT  mbr_id
        ,ds
        ,id
FROM    (
            SELECT  a.id
                    ,COALESCE(b.mbr_id,a.mbr_id) AS mbr_id -- 优先取关联后的mbr_id
                    ,a.ds
            FROM    (
                        SELECT  di.id
                                ,di.mbr_id
                                ,di.ds
                       FROM    udi.ods_cdp_segmentations_detail_di_new di
                        WHERE   di.ds = 20250815
                        AND     di.id IN (1015850,1015851,1015852,1015854,1015855,1015856)
                    ) a
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,unionid
                            FROM    cmdm.dim_mbr_private_basic
                            WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                            GROUP BY mbr_id
                                     ,unionid -- 确保唯一性
                        ) b
            ON      a.mbr_id = b.unionid
        ) 
GROUP BY mbr_id
         ,ds
         ,id
;

--- 统计数量
SELECT  ds
        ,id
        ,COUNT(1)
FROM    uat.ai_sale_advertising_A0818
GROUP BY ds
         ,id
;

--- 统计数量
WITH table1 AS 
(
    SELECT  a.mbr_id
            ,a.ds
            ,a.id
            ,SUM(IF(c.mbr_id IS NOT NULL,1,0)) AS consume_times
    FROM    (
                SELECT  *
                FROM    uat.ai_sale_advertising_A0818
            ) a
    LEFT JOIN   (
                    SELECT  *
                    FROM    edw_prd.dws_mbr_pos_bill_di
                    WHERE   ds > 20250401
                ) c
    ON      a.mbr_id = c.mbr_id
    AND     TO_DATE(c.ds,'yyyymmdd') >= TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
    AND     TO_DATE(c.ds,'yyyymmdd') <= DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
    GROUP BY a.mbr_id
             ,a.ds
             ,a.id
)
SELECT  ds
        ,id
        ,SUM(consume_times) as consume_time
        ,SUM(if(consume_times!=0,1,0)) as consume_human
        ,SUM(consume_times) /SUM(if(consume_times!=0,1,0)) as 人均
        ,COUNT(1) as 总人数
        ,round(SUM(consume_times) /COUNT(1),6) as 召回率单
        ,round(SUM(if(consume_times!=0,1,0))/COUNT(1),6) as 召回率人
FROM    table1
GROUP BY ds
         ,id
;


---
SELECT
  mbr_id,belong_store_code
 FROM edw_prd.dws_mbr_belong_df
 WHERE ds = '20250819';

---- 效果分析
drop table if exists uat.ai_sale_advertising_A0922;
CREATE TABLE uat.ai_sale_advertising_A0922 AS
SELECT  mbr_id
        ,ds
        ,id
FROM    (
            SELECT  a.id
                    ,COALESCE(b.mbr_id,a.mbr_id) AS mbr_id -- 优先取关联后的mbr_id
                    ,a.ds
            FROM    (
                        SELECT  di.id
                                ,di.mbr_id
                                ,di.ds
                       FROM    udi.ods_cdp_segmentations_detail_di_new di
                        WHERE   di.ds = 20250919
                        AND     di.id IN (1017483,1017491,1017484)
                    ) a
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,unionid
                            FROM    cmdm.dim_mbr_private_basic
                            WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                            GROUP BY mbr_id
                                     ,unionid -- 确保唯一性
                        ) b
            ON      a.mbr_id = b.unionid
        ) 
GROUP BY mbr_id
         ,ds
         ,id
;

--- 统计数量
SELECT  ds
        ,id
        ,COUNT(1)
FROM    uat.ai_sale_advertising_A0922
GROUP BY ds
         ,id
;

--- 统计数量
WITH table1 AS 
(
    SELECT  a.mbr_id
            ,a.ds
            ,a.id
            ,SUM(IF(c.mbr_id IS NOT NULL,1,0)) AS consume_times
    FROM    (
                SELECT  *
                FROM    uat.ai_sale_advertising_A0922
            ) a
    LEFT JOIN   (
                    SELECT  *
                    FROM    edw_prd.dws_mbr_pos_bill_di
                    WHERE   ds > 20250915
                ) c
    ON      a.mbr_id = c.mbr_id
    AND     TO_DATE(c.ds,'yyyymmdd') >= TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
    AND     TO_DATE(c.ds,'yyyymmdd') <= DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
    GROUP BY a.mbr_id
             ,a.ds
             ,a.id
)
SELECT  ds
        ,id
        ,SUM(consume_times) as consume_time
        ,SUM(if(consume_times!=0,1,0)) as consume_human
        ,SUM(consume_times) /SUM(if(consume_times!=0,1,0)) as 人均
        ,COUNT(1) as 总人数
        ,round(SUM(consume_times) /COUNT(1),6) as 召回率单
        ,round(SUM(if(consume_times!=0,1,0))/COUNT(1),6) as 召回率人
FROM    table1
GROUP BY ds
         ,id
;


--- 广告 2-4 单
drop table if exists uat.ai_sale_advertising_A0922;
CREATE TABLE uat.ai_sale_advertising_A0922 AS
SELECT  mbr_id
        ,ds
        ,id
FROM    (
            SELECT  a.id
                    ,COALESCE(b.mbr_id,a.mbr_id) AS mbr_id -- 优先取关联后的mbr_id
                    ,a.ds
            FROM    (
                        SELECT  di.id
                                ,di.mbr_id
                                ,di.ds
                       FROM    udi.ods_cdp_segmentations_detail_di_new di
                        WHERE   di.ds = 20250919
                        AND     di.id IN (1017480,1017490,1017481)
                    ) a
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,unionid
                            FROM    cmdm.dim_mbr_private_basic
                            WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                            GROUP BY mbr_id
                                     ,unionid -- 确保唯一性
                        ) b
            ON      a.mbr_id = b.unionid
        ) 
GROUP BY mbr_id
         ,ds
         ,id
;

--- 统计数量
SELECT  ds
        ,id
        ,COUNT(1)
FROM    uat.ai_sale_advertising_A0922
GROUP BY ds
         ,id
;

--- 统计数量
WITH table1 AS 
(
    SELECT  a.mbr_id
            ,a.ds
            ,a.id
            ,SUM(IF(c.mbr_id IS NOT NULL,1,0)) AS consume_times
    FROM    (
                SELECT  *
                FROM    uat.ai_sale_advertising_A0922
            ) a
    LEFT JOIN   (
                    SELECT  *
                    FROM    edw_prd.dws_mbr_pos_bill_di
                    WHERE   ds > 20250915
                ) c
    ON      a.mbr_id = c.mbr_id
    AND     TO_DATE(c.ds,'yyyymmdd') >= TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
    AND     TO_DATE(c.ds,'yyyymmdd') <= DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
    GROUP BY a.mbr_id
             ,a.ds
             ,a.id
)
SELECT  ds
        ,id
        ,SUM(consume_times) as consume_time
        ,SUM(if(consume_times!=0,1,0)) as consume_human
        ,SUM(consume_times) /SUM(if(consume_times!=0,1,0)) as 人均
        ,COUNT(1) as 总人数
        ,round(SUM(consume_times) /COUNT(1),6) as 召回率单
        ,round(SUM(if(consume_times!=0,1,0))/COUNT(1),6) as 召回率人
FROM    table1
GROUP BY ds
         ,id
;


---

--- 广告 2-4 单
drop table if exists uat.ai_sale_advertising_A0922;
CREATE TABLE uat.ai_sale_advertising_A0922 AS
SELECT  mbr_id
        ,ds
        ,id
FROM    (
            SELECT  a.id
                    ,COALESCE(b.mbr_id,a.mbr_id) AS mbr_id -- 优先取关联后的mbr_id
                    ,a.ds
            FROM    (
                        SELECT  di.id
                                ,di.mbr_id
                                ,di.ds
                       FROM    udi.ods_cdp_segmentations_detail_di_new di
                        WHERE   di.ds = 20250912
                        AND     di.id IN (1017051,1017052)
                    ) a
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,unionid
                            FROM    cmdm.dim_mbr_private_basic
                            WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                            GROUP BY mbr_id
                                     ,unionid -- 确保唯一性
                        ) b
            ON      a.mbr_id = b.unionid
        ) 
GROUP BY mbr_id
         ,ds
         ,id
;


--- 统计数量
WITH table1 AS 
(
    SELECT  a.mbr_id
            ,a.ds
            ,a.id
            ,SUM(IF(c.mbr_id IS NOT NULL,1,0)) AS consume_times
    FROM    (
                SELECT  *
                FROM    uat.ai_sale_advertising_A0922
            ) a
    LEFT JOIN   (
                    SELECT  *
                    FROM    edw_prd.dws_mbr_pos_bill_di
                    WHERE   ds > 20250915
                ) c
    ON      a.mbr_id = c.mbr_id
    AND     TO_DATE(c.ds,'yyyymmdd') >= TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
    AND     TO_DATE(c.ds,'yyyymmdd') <= DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
    GROUP BY a.mbr_id
             ,a.ds
             ,a.id
)
SELECT  ds
        ,id
        ,SUM(consume_times) as consume_time
        ,SUM(if(consume_times!=0,1,0)) as consume_human
        ,SUM(consume_times) /SUM(if(consume_times!=0,1,0)) as 人均
        ,COUNT(1) as 总人数
        ,round(SUM(consume_times) /COUNT(1),6) as 召回率单
        ,round(SUM(if(consume_times!=0,1,0))/COUNT(1),6) as 召回率人
FROM    table1
GROUP BY ds
         ,id
;


---
SELECT
  shop_name,
  ds
 FROM alg_prd.src_algo_ai_push_shopname_df
 WHERE ds = '20250920';

 --
 WITH ai_sale_advertising_A0922 AS (
    SELECT  
        mbr_id,
        ds,
        id
    FROM (
        SELECT  
            a.id,
            COALESCE(b.mbr_id, a.mbr_id) AS mbr_id, -- 优先取关联后的mbr_id
            a.ds
        FROM (
            SELECT  
                di.id,
                di.mbr_id,
                di.ds
            FROM udi.ods_cdp_segmentations_detail_di_new di
            WHERE di.ds = 20250808
                AND di.id IN (1015513, 1015514, 1015500, 1015515, 1015516, 
                    1015504, 1015498, 1015499, 1015500, 1015502, 
                    1015503, 1015504)
        ) a
        LEFT JOIN (
            SELECT  
                mbr_id,
                unionid
            FROM cmdm.dim_mbr_private_basic
            WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
            GROUP BY mbr_id, unionid -- 确保唯一性
        ) b ON a.mbr_id = b.unionid
    ) 
    GROUP BY mbr_id, ds, id
),
table1 AS (
    SELECT  
        a.mbr_id,
        a.ds,
        a.id,
        SUM(IF(c.mbr_id IS NOT NULL, 1, 0)) AS consume_times
    FROM ai_sale_advertising_A0922 a
    LEFT JOIN (
        SELECT *
        FROM edw_prd.dws_mbr_pos_bill_di
        WHERE ds > 20250801
    ) c ON a.mbr_id = c.mbr_id
        AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(a.ds, 'yyyymmdd') -- 发券日开始
        AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(a.ds, 'yyyymmdd'), 6, 'dd')
    GROUP BY a.mbr_id, a.ds, a.id
)
SELECT  
    ds,
    id,
    SUM(consume_times) as consume_time,
    SUM(IF(consume_times != 0, 1, 0)) as consume_human,
    SUM(consume_times) / SUM(IF(consume_times != 0, 1, 0)) as 人均,
    COUNT(1) as 总人数,
    ROUND(SUM(consume_times) / COUNT(1), 6) as 召回率单,
    ROUND(SUM(IF(consume_times != 0, 1, 0)) / COUNT(1), 6) as 召回率人
FROM table1
GROUP BY ds, id;

---
--
 WITH ai_sale_advertising_A0922 AS (
    SELECT  
        mbr_id,
        ds,
        id
    FROM (
        SELECT  
            a.id,
            COALESCE(b.mbr_id, a.mbr_id) AS mbr_id, -- 优先取关联后的mbr_id
            a.ds
        FROM (
            SELECT  
                di.id,
                di.mbr_id,
                di.ds
            FROM udi.ods_cdp_segmentations_detail_di_new di
            WHERE di.ds = 20250815
                AND di.id IN (1015850, 1015851, 1015852, 1015854, 1015855, 1015856, 1015858, 1015859, 1015860, 1015861)
        ) a
        LEFT JOIN (
            SELECT  
                mbr_id,
                unionid
            FROM cmdm.dim_mbr_private_basic
            WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
            GROUP BY mbr_id, unionid -- 确保唯一性
        ) b ON a.mbr_id = b.unionid
    ) 
    GROUP BY mbr_id, ds, id
),
table1 AS (
    SELECT  
        a.mbr_id,
        a.ds,
        a.id,
        SUM(IF(c.mbr_id IS NOT NULL, 1, 0)) AS consume_times
    FROM ai_sale_advertising_A0922 a
    LEFT JOIN (
        SELECT *
        FROM edw_prd.dws_mbr_pos_bill_di
        WHERE ds > 20250801
    ) c ON a.mbr_id = c.mbr_id
        AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(a.ds, 'yyyymmdd') -- 发券日开始
        AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(a.ds, 'yyyymmdd'), 6, 'dd')
    GROUP BY a.mbr_id, a.ds, a.id
)
SELECT  
    ds,
    id,
    SUM(consume_times) as consume_time,
    SUM(IF(consume_times != 0, 1, 0)) as consume_human,
    round(SUM(consume_times) / SUM(IF(consume_times != 0, 1, 0)),3) as 人均,
    COUNT(1) as 总人数,
    ROUND(SUM(consume_times) / COUNT(1), 6) as 召回率单,
    ROUND(SUM(IF(consume_times != 0, 1, 0)) / COUNT(1), 6) as 召回率人
FROM table1
GROUP BY ds, id;

--
 WITH ai_sale_advertising_A0922 AS (
    SELECT  
        mbr_id,
        ds,
        id
    FROM (
        SELECT  
            a.id,
            COALESCE(b.mbr_id, a.mbr_id) AS mbr_id, -- 优先取关联后的mbr_id
            a.ds
        FROM (
            SELECT  
                di.id,
                di.mbr_id,
                di.ds
            FROM udi.ods_cdp_segmentations_detail_di_new di
            WHERE di.ds = 20250919
                AND di.id IN (1017477, 1017478, 1017480, 1017481, 1017489, 1017490)
        ) a
        LEFT JOIN (
            SELECT  
                mbr_id,
                unionid
            FROM cmdm.dim_mbr_private_basic
            WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
            GROUP BY mbr_id, unionid -- 确保唯一性
        ) b ON a.mbr_id = b.unionid
    ) 
    GROUP BY mbr_id, ds, id
),
table1 AS (
    SELECT  
        a.mbr_id,
        a.ds,
        a.id,
        SUM(IF(c.mbr_id IS NOT NULL, 1, 0)) AS consume_times
    FROM ai_sale_advertising_A0922 a
    LEFT JOIN (
        SELECT *
        FROM edw_prd.dws_mbr_pos_bill_di
        WHERE ds > 20250801
    ) c ON a.mbr_id = c.mbr_id
        AND TO_DATE(c.ds, 'yyyymmdd') >= TO_DATE(a.ds, 'yyyymmdd') -- 发券日开始
        AND TO_DATE(c.ds, 'yyyymmdd') <= DATEADD(TO_DATE(a.ds, 'yyyymmdd'), 6, 'dd')
    GROUP BY a.mbr_id, a.ds, a.id
)
SELECT  
    ds,
    id,
    SUM(consume_times) as consume_time,
    SUM(IF(consume_times != 0, 1, 0)) as consume_human,
    round(SUM(consume_times) / SUM(IF(consume_times != 0, 1, 0)),3) as 人均,
    COUNT(1) as 总人数,
    ROUND(SUM(consume_times) / COUNT(1), 6) as 召回率单,
    ROUND(SUM(IF(consume_times != 0, 1, 0)) / COUNT(1), 6) as 召回率人
FROM table1
GROUP BY ds, id;


-----
---- 效果分析
drop table if exists uat.ai_sale_advertising_A0922;
CREATE TABLE uat.ai_sale_advertising_A0922 AS
SELECT  mbr_id
        ,ds
        ,id
FROM    (
            SELECT  a.id
                    ,COALESCE(b.mbr_id,a.mbr_id) AS mbr_id -- 优先取关联后的mbr_id
                    ,a.ds
            FROM    (
                        SELECT  di.id
                                ,di.mbr_id
                                ,di.ds
                       FROM    udi.ods_cdp_segmentations_detail_di_new di
                        WHERE   di.ds = 20250926
                        AND     di.id IN (1018302, 1018303, 1018318, 1018319,
  1018320, 1018321, 1018322, 1018323)
                    ) a
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,unionid
                            FROM    cmdm.dim_mbr_private_basic
                            WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                            GROUP BY mbr_id
                                     ,unionid -- 确保唯一性
                        ) b
            ON      a.mbr_id = b.unionid
        ) 
GROUP BY mbr_id
         ,ds
         ,id
;

--- 统计数量
WITH table1 AS 
(
    SELECT  a.mbr_id
            ,a.ds
            ,a.id
            ,SUM(IF(c.mbr_id IS NOT NULL,1,0)) AS consume_times
    FROM    (
                SELECT  *
                FROM    uat.ai_sale_advertising_A0922
            ) a
    LEFT JOIN   (
                    SELECT  *
                    FROM    edw_prd.dws_mbr_pos_bill_di
                    WHERE   ds > 20250915
                ) c
    ON      a.mbr_id = c.mbr_id
    AND     TO_DATE(c.ds,'yyyymmdd') >= TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
    AND     TO_DATE(c.ds,'yyyymmdd') <= DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
    GROUP BY a.mbr_id
             ,a.ds
             ,a.id
)
SELECT  ds
        ,id
        ,SUM(consume_times) as consume_time
        ,SUM(if(consume_times!=0,1,0)) as consume_human
        ,SUM(consume_times) /SUM(if(consume_times!=0,1,0)) as 人均
        ,COUNT(1) as 总人数
        ,round(SUM(consume_times) /COUNT(1),6) as 召回率单
        ,round(SUM(if(consume_times!=0,1,0))/COUNT(1),6) as 召回率人
FROM    table1
GROUP BY ds
         ,id
;


---
drop table if exists uat.ai_sale_advertising_A0922;
CREATE TABLE uat.ai_sale_advertising_A0922 AS
SELECT  mbr_id
        ,ds
        ,id
FROM    (
            SELECT  a.id
                    ,COALESCE(b.mbr_id,a.mbr_id) AS mbr_id -- 优先取关联后的mbr_id
                    ,a.ds
            FROM    (
                        SELECT  di.id
                                ,di.mbr_id
                                ,di.ds
                       FROM    udi.ods_cdp_segmentations_detail_di_new di
                        WHERE   di.ds = 20250926
                        AND     di.id IN (1018273, 1018274, 1018275, 1018276, 1018277, 1018278, 1018170, 1018171, 1018172, 1018173)
                    ) a
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,unionid
                            FROM    cmdm.dim_mbr_private_basic
                            WHERE   ds = MAX_PT("cmdm.dim_mbr_private_basic")
                            GROUP BY mbr_id
                                     ,unionid -- 确保唯一性
                        ) b
            ON      a.mbr_id = b.unionid
        ) 
GROUP BY mbr_id
         ,ds
         ,id
;

--- 统计数量
WITH table1 AS 
(
    SELECT  a.mbr_id
            ,a.ds
            ,a.id
            ,SUM(IF(c.mbr_id IS NOT NULL,1,0)) AS consume_times
    FROM    (
                SELECT  *
                FROM    uat.ai_sale_advertising_A0922
            ) a
    LEFT JOIN   (
                    SELECT  *
                    FROM    edw_prd.dws_mbr_pos_bill_di
                    WHERE   ds > 20250915
                ) c
    ON      a.mbr_id = c.mbr_id
    AND     TO_DATE(c.ds,'yyyymmdd') >= TO_DATE(a.ds,'yyyymmdd') -- 发券日开始
    AND     TO_DATE(c.ds,'yyyymmdd') <= DATEADD(TO_DATE(a.ds,'yyyymmdd'),6,'dd')
    GROUP BY a.mbr_id
             ,a.ds
             ,a.id
)
SELECT  ds
        ,id
        ,SUM(consume_times) as consume_time
        ,SUM(if(consume_times!=0,1,0)) as consume_human
        ,SUM(consume_times) /SUM(if(consume_times!=0,1,0)) as 人均
        ,COUNT(1) as 总人数
        ,round(SUM(consume_times) /COUNT(1),6) as 召回率单
        ,round(SUM(if(consume_times!=0,1,0))/COUNT(1),6) as 召回率人
FROM    table1
GROUP BY ds
         ,id
;