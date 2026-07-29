SELECT main.store_code AS 门店编码
        ,info2.store_name AS 门店名称
        ,info2.manager_region_name AS 大区经理
        ,info2.store_city_name AS 城市名称
        ,to_date(info.adb_time,'yyyymmdd') AS 数据时间
        ,info.adb_time AS 业务时间
        ,main.table_num_assess AS 考核营业桌数
        ,info.table_num_assess AS 门店考核营业桌数
        ,info.real_tabs_num AS 门店餐位数
FROM(
    SELECT adb_time 
            ,store_code
            ,buss_table_assess AS table_num_assess
            ,tabs_num_mainland AS real_tabs_num
    FROM ads_trd_assess_daily_report_mi 
)info 
LEFT OUTER JOIN(    
    SELECT adb_time 
            ,store_code
            ,SUM(table_num_assess) AS table_num_assess
    FROM ads_mbr_bill_analysis_store_mi
    WHERE mbr_type = '本单距离上单30天内'
    GROUP BY adb_time 
            ,store_code
)main 
ON main.adb_time = info.adb_time
    AND main.store_code = info.store_code
LEFT OUTER JOIN(
    SELECT store_code,manager_region_name,store_city_name,store_name
    FROM ads_pub_grant_store_df
)info2
ON info.store_code = info2.store_code