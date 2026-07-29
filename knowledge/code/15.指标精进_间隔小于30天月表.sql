
-- SELECT main.store_code AS 门店编码
--         ,info.store_name AS 门店名称
--         ,info.manager_region_name AS 大区经理
--         ,info.store_city_name AS 城市名称
--         ,to_date(main.adb_time,'yyyymm') AS 数据时间
--         ,main.adb_time AS 业务时间
--         ,main.table_num_assess AS 考核营业桌数
--         ,tab.table_num_assess AS 门店考核营业桌数
--         ,main.real_tabs_num AS 门店餐位数
-- FROM(
--     SELECT SUBSTR(adb_time,1,6) adb_time
--             ,store_code -- 门店编码
--             ,MAX(real_tabs_num) AS real_tabs_num -- 营业桌数
--             ,SUM(table_num_assess) AS table_num_assess -- 考核营业桌数        
--     FROM ads_mbr_bill_analysis_store_mi
--     WHERE mbr_type = '本单距离上单30天内'
--     GROUP BY SUBSTR(adb_time,1,6)
--             ,store_code -- 门店编码
-- )main
-- LEFT OUTER JOIN(
--     SELECT store_code,manager_region_name,store_city_name,store_name
--     FROM ads_pub_grant_store_df
-- )info
-- ON main.store_code = info.store_code
-- LEFT OUTER JOIN(
--     SELECT SUBSTR(adb_time,1,6) AS adb_time 
--             ,store_code
--             ,SUM(buss_table_assess) AS table_num_assess
--     FROM ads_trd_assess_daily_report_mi 
--     GROUP BY SUBSTR(adb_time,1,6) 
--             ,store_code
-- )tab
-- ON main.store_code = tab.store_code
--     AND main.adb_time = tab.adb_time


SELECT main.store_code AS 门店编码
        ,info.store_name AS 门店名称
        ,info.manager_region_name AS 大区经理
        ,info.store_city_name AS 城市名称
        ,to_date(main.adb_time,'yyyymm') AS 数据时间
        ,main.adb_time AS 业务时间
        ,main.table_num_assess AS 考核营业桌数
        ,tab.table_num_assess AS 门店考核营业桌数
        ,tab.real_tabs_num AS 门店餐位数
FROM(
    SELECT SUBSTR(adb_time,1,6) AS adb_time 
            ,store_code
            ,SUM(buss_table_assess) AS table_num_assess
            ,SUM(tabs_num_mainland) AS real_tabs_num
    FROM ads_trd_assess_daily_report_mi 
    GROUP BY SUBSTR(adb_time,1,6) 
            ,store_code
)tab
LEFT OUTER JOIN(
    SELECT SUBSTR(adb_time,1,6) adb_time
            ,store_code -- 门店编码
            ,SUM(table_num_assess) AS table_num_assess -- 考核营业桌数        
    FROM ads_mbr_bill_analysis_store_mi
    WHERE mbr_type = '本单距离上单30天内'
    GROUP BY SUBSTR(adb_time,1,6)
            ,store_code -- 门店编码
)main
ON main.store_code = tab.store_code
    AND main.adb_time = tab.adb_time
LEFT OUTER JOIN(
    SELECT store_code,manager_region_name,store_city_name,store_name
    FROM ads_pub_grant_store_df
)info
ON tab.store_code = info.store_code