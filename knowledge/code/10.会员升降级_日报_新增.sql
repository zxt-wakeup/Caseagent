DROP TABLE ads_mbr_level_change_detail_di
;

-- uds.ads_mbr_level_change_detail_di
CREATE TABLE ads_mbr_level_change_detail_di
LIFECYCLE 7 AS
SELECT  mbr1.ds
        ,mbr1.mbr_id
        ,mbr1.mbr_level_code
        ,mbr1.mbr_level_name
        ,mbr2.mbr_level_code AS mbr_level_code_before
        ,mbr2.mbr_level_name AS mbr_level_name_before
        ,CASE   WHEN mbr1.mbr_level_code > mbr2.mbr_level_code THEN '升级'
                WHEN mbr1.mbr_level_code < mbr2.mbr_level_code THEN '降级'
                WHEN mbr2.mbr_id IS NULL THEN '新注册'
        END AS types
FROM    (
            SELECT  ds
                    ,mbr_id
                    ,mbr_level_code
                    ,mbr_level_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '${bizdate}'
            AND     mbr_level_code IN ('1','2','3','4')
            AND     mbr_status_code IN (0,2)
        ) mbr1
LEFT JOIN   (
                SELECT  mbr_id
                        ,mbr_level_code
                        ,mbr_level_name
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                AND     mbr_level_code IN ('1','2','3','4')
                AND     mbr_status_code IN (0,2)
            ) mbr2
ON      mbr1.mbr_id = mbr2.mbr_id
WHERE   mbr2.mbr_id IS NULL
OR      mbr1.mbr_level_code != mbr2.mbr_level_code
GROUP BY mbr1.ds
         ,mbr1.mbr_id
         ,mbr2.mbr_id
         ,mbr1.mbr_level_code
         ,mbr1.mbr_level_name
         ,mbr2.mbr_level_code
         ,mbr2.mbr_level_name
;

-- select COUNT(*) FROM ads_mbr_level_change_detail_di;
-- select * FROM ads_mbr_level_change_detail_di;
SELECT  types
        ,COUNT(1)
FROM    ads_mbr_level_change_detail_di
GROUP BY types
;

SELECT  ds
        ,types
        ,COUNT(1)
FROM    uds.ads_mbr_level_change_detail_di
WHERE   ds > '20230701'
GROUP BY ds
         ,types
;

-- select *  FROM ads_mbr_level_change_detail_di
-- where (mbr_level_code - mbr_level_code_before)>1
-- ;
-- SELECT  *
-- FROM    udi.src_mbr_member_opt_log_di
-- WHERE   ds = 20230731
-- AND     STATUS = 0
-- AND     subject = 'LEVEL'
-- AND     value_after - value_before < 0
-- ;
-- SELECT  ds
--         ,COUNT(1)
-- FROM    udi.src_mbr_member_opt_log_di
-- WHERE   ds > 20230501
-- AND     STATUS = 0
-- AND     subject = 'LEVEL'
-- AND     value_after - value_before < 0
-- GROUP BY ds
-- ;
SELECT  ds
        ,COUNT(DISTINCT CASE WHEN types IN ('升级','降级','新注册') THEN mbr_id END)
FROM    uds.ads_mbr_level_change_detail_di
WHERE   ds >= '20230701'
AND     mbr_level_name = '红海'
GROUP BY ds
ORDER BY ds DESC
;

SELECT  ds
        ,SUM(upgrade_nums)
FROM    uds.ads_mbr_member_control_detail_di
WHERE   ds >= '20230701'
AND     mbr_level_name = '黑海'
GROUP BY ds
ORDER BY ds DESC
;


SELECT  ds
        ,mbr_level_name
        ,types
        ,COUNT(DISTINCT mbr_id)
FROM    uds.ads_mbr_level_change_detail_di
WHERE   ds = '20230801'
AND     mbr_level_name = '红海'
GROUP BY ds
         ,mbr_level_name
         ,types
ORDER BY ds DESC
;


SELECT  adb_time
        ,SUM(upgrade_nums)
FROM    uds.ads_mbr_member_control_detail_di_temp
WHERE   ms >= '202308'
AND     mbr_level_name = '红海'
GROUP BY adb_time
ORDER BY adb_time DESC
;
