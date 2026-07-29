SELECT 
month
--,mbr_level_name
,SUM(IF(level="升级黑海",1,0)) AS 升级黑海
,SUM(IF(level="升级金海",1,0)) AS 升级金海
,SUM(IF(level="升级银海",1,0)) AS 升级银海
--,SUM(IF(bir="生日",1,0)) AS 生日数
FROM (
SELECT  month
        ,ds
        ,mbr_id
        ,mbr_level_code
        ,mbr_level_name
        ,CASE   WHEN before_1 = '3'
                    AND mbr_level_code = '4' THEN '升级黑海'
                WHEN before_1 = '2'
                    AND mbr_level_code = '3' THEN '升级金海'
                WHEN before_1 = '1'
                    AND mbr_level_code = '2' THEN '升级银海'
        END AS level
        --,IF(CONCAT('2023',TO_CHAR(birthday_solar,"mmdd")) = ds,"生日","非生日") AS bir
FROM    (
            SELECT  mbr_id
                    ,mbr_level_code
                    ,mbr_level_name
                    ,ds
                    ,SUBSTRING(ds,1,6) AS month
                    ,LAG(mbr_level_code,1) OVER (PARTITION BY mbr_id ORDER BY ds ) AS before_1
                    ,LAG(ds,1) OVER (PARTITION BY mbr_id ORDER BY ds ) AS before_ds
                    ,birthday_solar
            FROM    cmdm.dim_mbr_basic
            WHERE   ds >= '20230601' --最新日期
            AND     ds <= '20230731'
            AND     mbr_status_code = '0'
            AND     mbr_level_code IN ("1","2","3","4")
        ) 
)
GROUP BY month--,mbr_level_name


SELECT 
month
,mbr_level_name
,SUM(IF(bir="生日",1,0)) AS 生日数
FROM (
SELECT  month
        ,mbr_id
        ,mbr_level_code
        ,mbr_level_name
        ,CONCAT('2023',TO_CHAR(birthday_solar,"mm"))
        ,IF(CONCAT('2023',TO_CHAR(birthday_solar,"mm")) = month,"生日","非生日") AS bir
FROM    (
            SELECT  mbr_id
                    ,mbr_level_code
                    ,mbr_level_name
                    ,ds
                    ,SUBSTRING(ds,1,6) AS month
                    ,birthday_solar
            FROM    cmdm.dim_mbr_basic
            WHERE   (ds = '20230628' --最新日期
            or     ds = '20230728')
            AND     mbr_status_code = '0'
            AND     mbr_level_code IN ("1","2","3","4")
            AND     birthday_solar IS NOT NULL 
        ) 
)WHERE bir = "生日"
GROUP BY month,mbr_level_name