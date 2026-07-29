--odps sql 
--********************************************************************--
--创建时间:2023-06-26 13:42:05
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT '已盘点门店总数' AS index_name
        ,adb_time
        ,to_date(adb_time) AS data_time
        ,SUM(CASE 
                WHEN should_check = 'Y' AND is_check = 'Y' THEN 1
                ELSE 0
             END) AS check_num -- 盘点门店总数
FROM uds.ads_itm_store_inventory_detail_di 
WHERE should_check_manual = 'Y'
AND ds = 20230625
GROUP BY adb_time,to_date(adb_time)
UNION 
SELECT '未盘点门店总数' AS index_name
        ,adb_time
        ,to_date(adb_time) AS data_time
        ,SUM(CASE 
                WHEN should_check = 'Y' AND is_check = 'N' THEN 1
                ELSE 0
             END) AS check_num -- 盘点门店总数
FROM uds.ads_itm_store_inventory_detail_di 
WHERE should_check_manual = 'Y' 
AND ds = 20230625
GROUP BY adb_time,to_date(adb_time)
;



---门店明细
SELECT store_code AS "门店编码"
      ,store_name AS "门店名称"
      ,manager_region_name AS "大区名称"
      ,DECODE(is_check,'N','未盘点','Y','已盘点','null') AS "是否盘点"
      ,total_less_amonut AS "盘亏差异"
      ,total_more_amonut AS "盘盈差异"
      ,DECODE(should_check_manual,'N','否','Y','是','null') AS "门店需要盘点（通过手工数据判断）"
      ,DECODE(should_check,'N','否','Y','是','null') AS "门店需要盘点（通过门店营业数据判断）"
FROM uds.ads_itm_store_inventory_detail_di 
WHERE ds = 20230625
--AND should_check = 'Y'
--AND should_check_manual = 'Y' 
;




