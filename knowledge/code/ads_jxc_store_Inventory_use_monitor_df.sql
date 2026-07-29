--odps sql 
--********************************************************************--
--创建时间:2023-06-29 15:33:26
--创建者:孙文润 
--所属主题：进销存
--功能说明：库存盘点功能使用监控表
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--数据日期	"2023-05-01 00:00:00 ~ 2023-05-0123:59:59
--【查询时间范围为5月1日】
--支持选择时间段，但以日维度进行展示"
--门店名称	BI名称
--大区经理	姓名
--店经理	姓名
--是否主动盘点	是/否
--小票打印机	是/否


INSERT OVERWRITE TABLE alg_prd.ads_jxc_store_Inventory_use_monitor_df PARTITION (ds = '${bizdate}')
SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time -- 业务日期
      ,main.manager_region_name
      ,main.store_code
      ,store_name
      ,manager_name
      ,IF(inventory.count_type = '0','是','否') AS count_type --是否主动盘点
      ,IF(printer.shop_id IS NOT NULL,'是','否') AS is_printer --是否小票打印机      
      ,IF(ord.shop_id IS NOT NULL,'是','否') AS is_order --门店是否使用排序功能
FROM(
    -- 存储全量门店信息
    SELECT pos_store_id -- pos门店id
            ,store_code -- 门店名称
            ,store_name -- 门店编码
            ,manager_fmy_name -- 管理家族长姓名
            ,manager_region_name -- 管理大区姓名
            ,manager_name -- 店经理姓名
            ,store_status_name -- 营业状态
            ,city_name -- 城市名称
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${bizdate}'
        AND store_type = '大陆' 
        AND store_status_name = '营业'
)main
LEFT OUTER JOIN(
    -- 计算门店提交的盘点物料全集
    SELECT shop_id -- pos门店id
            ,MIN(inventory_date) AS inventory_date_early -- 盘点最早开始时间
            ,MAX(inventory_date) AS inventory_date_last -- 盘点最晚开始时间
            ,WM_CONCAT('#',material_code) AS inventory_material_list -- 当日盘点物料集合
            ,MIN(IF(count_type = 3,0,99)) AS count_type 
    FROM udi.ods_chain_scm_inventory_count_details_df
    WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
        AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
    GROUP BY shop_id
)inventory
ON main.pos_store_id = inventory.shop_id
LEFT JOIN (
    SELECT shop_id
     FROM udi.ods_chain_print_printer_info_push_log_df
    WHERE ds = '${bizdate}'
      AND status = '1'
		AND type = '库存盘点' 
      AND REPLACE(SUBSTR(create_time,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
      AND REPLACE(SUBSTR(update_time,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
    GROUP BY shop_id
)printer
ON main.pos_store_id = printer.shop_id
LEFT JOIN (
    SELECT shop_id
      FROM alg_prd.ods_jxc_kpad_shop_config_df
    WHERE ds = '${bizdate}'
      AND config_type = 'TAKING_CATEGORY_TYPE' 
      AND config_value = 'SORT'
    GROUP BY shop_id
) AS ord
ON main.pos_store_id = ord.shop_id
;



INSERT OVERWRITE TABLE alg_prd.ads_jxc_store_Inventory_use_monitor_df PARTITION (ds = '${yestday}')
SELECT TO_CHAR(DATEADD(TO_DATE('${yestday}','yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time -- 业务日期
      ,main.manager_region_name
      ,main.store_code
      ,store_name
      ,manager_name
      ,IF(inventory.count_type = '0','是','否') AS count_type --是否主动盘点
      ,IF(printer.shop_id IS NOT NULL,'是','否') AS is_printer --是否小票打印机      
      ,IF(ord.shop_id IS NOT NULL,'是','否') AS is_order --门店是否使用排序功能
FROM(
    -- 存储全量门店信息
    SELECT pos_store_id -- pos门店id
            ,store_code -- 门店名称
            ,store_name -- 门店编码
            ,manager_fmy_name -- 管理家族长姓名
            ,manager_region_name -- 管理大区姓名
            ,manager_name -- 店经理姓名
            ,store_status_name -- 营业状态
            ,city_name -- 城市名称
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${yestday}'
        AND store_type = '大陆' 
        AND store_status_name = '营业'
)main
LEFT OUTER JOIN(
    -- 计算门店提交的盘点物料全集
    SELECT shop_id -- pos门店id
            ,MIN(inventory_date) AS inventory_date_early -- 盘点最早开始时间
            ,MAX(inventory_date) AS inventory_date_last -- 盘点最晚开始时间
            ,WM_CONCAT('#',material_code) AS inventory_material_list -- 当日盘点物料集合
            ,MIN(IF(count_type = 3,0,99)) AS count_type 
    FROM udi.ods_chain_scm_inventory_count_details_df
    WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
        AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${yestday}','yyyymmdd'),1,'dd'),'yyyymmdd')
    GROUP BY shop_id
)inventory
ON main.pos_store_id = inventory.shop_id
LEFT JOIN (
    SELECT shop_id
     FROM udi.ods_chain_print_printer_info_push_log_df
    WHERE ds = '${bizdate}'
      AND status = '1'
		AND type = '库存盘点' 
      AND REPLACE(SUBSTR(create_time,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${yestday}','yyyymmdd'),1,'dd'),'yyyymmdd')
      AND REPLACE(SUBSTR(update_time,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${yestday}','yyyymmdd'),1,'dd'),'yyyymmdd')
    GROUP BY shop_id
)printer
ON main.pos_store_id = printer.shop_id
LEFT JOIN (
    SELECT shop_id
      FROM alg_prd.ods_jxc_kpad_shop_config_df
    WHERE ds = '${bizdate}'
      AND config_type = 'TAKING_CATEGORY_TYPE' 
      AND config_value = 'SORT'
    GROUP BY shop_id
) AS ord
ON main.pos_store_id = ord.shop_id
;