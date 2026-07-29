--odps sql 
--********************************************************************--
--创建时间:2023-06-20 10:14:14
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--报表1
--门店名称	只统计营业门店明细，以所选时间范围最后一天门店状态为准
--大区经理  姓名
--店经理    姓名
--时间范围	"2023-05-01 00:00:00 ~ 2023-05-31 23:59:59
--【查询时间范围为5月1日至31日】"
--完成盘点天数	统计求和完成酒水盘点的天数
--未完成盘点天数	统计求和未完成酒水盘点的天数
--备注说明	国家法定节假日不统计天数

SELECT '已盘点门店总数' AS index_name
        ,adb_time
        ,to_date(adb_time) AS data_time
        ,SUM(CASE 
                WHEN should_check = 'Y' AND is_check = 'Y' THEN 1
                ELSE 0
             END) AS check_num -- 盘点门店总数
FROM ads_itm_store_inventory_detail_di 
WHERE should_check_manual = 'Y' AND city_name = '${city_name}'
GROUP BY adb_time,to_date(adb_time)
UNION 
SELECT '未盘点门店总数' AS index_name
        ,adb_time
        ,to_date(adb_time) AS data_time
        ,SUM(CASE 
                WHEN should_check = 'Y' AND is_check = 'N' THEN 1
                ELSE 0
             END) AS check_num -- 盘点门店总数
FROM ads_itm_store_inventory_detail_di 
WHERE should_check_manual = 'Y' AND city_name = '${city_name}'
GROUP BY adb_time,to_date(adb_time)
;



---门店明细
WITH pd AS 
    (SELECT ds
        ,store_code  -- "门店编码"
        ,store_name  -- "门店名称"
        ,manager_region_name  --"大区名称"
        ,DECODE(is_check,'N','未盘点','Y','已盘点','null') AS is_check  -- "是否盘点"
        ,total_less_amonut   --"盘亏差异"
        ,total_more_amonut   --"盘盈差异"
        ,adb_time
    FROM uds.ads_itm_store_inventory_detail_di 
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${mon01}','yyyymmdd'),-1,'dd'),'yyyymmdd')
      AND adb_time >= '${mon01}'
      AND adb_time IN (SELECT REPLACE(SUBSTR(date_time,1,10),'-','') --限制非节假日&&非周末
                        FROM cmdm.dim_date_ya
                        WHERE is_weekend = 0
                        AND is_holiday = 0)
    AND should_check = 'Y'        --门店需要盘点（通过门店营业数据判断）
    AND should_check_manual = 'Y' --门店需要盘点（通过手工数据判断）
    )
SELECT st.manager_region_name
      ,st.store_code
      ,st.store_name
      ,st.manager_name
      ,'${mon01}' || '~' || MAX(pd.adb_time) AS date_sn --时间范围
      ,SUM(IF(pd.is_check = '已盘点',1,0)) AS y_check --已盘点天数
      ,SUM(IF(pd.is_check = '未盘点',1,0)) AS n_check --未盘点天数
FROM cmdm.dim_pub_store_basic AS st
JOIN pd
  ON st.store_code = pd.store_code
WHERE st.ds = MAX_PT('cmdm.dim_pub_store_basic')
  AND st.store_status_name = '营业'
GROUP BY st.manager_region_name
        ,st.store_code
        ,st.store_name
        ,st.manager_name 
;

--门店名称	只统计营业门店明细，以所选时间范围最后一天门店状态为准
--大区经理  姓名
--店经理    姓名
--时间范围	"2023-05-01 00:00:00 ~ 2023-05-31 23:59:59
--【查询时间范围为5月1日至31日】"
--完成盘点天数	统计求和完成酒水盘点的天数
--未完成盘点天数	统计求和未完成酒水盘点的天数
--备注说明	国家法定节假日不统计天数

SELECT ds
        ,store_code  -- "门店编码"
        ,store_name  -- "门店名称"
        ,manager_region_name  --"大区名称"
        ,DECODE(is_check,'N','未盘点','Y','已盘点','null') AS is_check  -- "是否盘点"
        ,total_less_amonut   --"盘亏差异"
        ,total_more_amonut   --"盘盈差异"
        ,adb_time
    FROM uds.ads_itm_store_inventory_detail_di 
    WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${mon01}','yyyymmdd'),-1,'dd'),'yyyymmdd')
      AND adb_time >= '${mon01}'
      AND adb_time IN (SELECT REPLACE(SUBSTR(date_time,1,10),'-','') --限制非节假日&&非周末
                        FROM cmdm.dim_date_ya
                        WHERE is_weekend = 0
                        AND is_holiday = 0)
    AND should_check = 'Y'        --门店需要盘点（通过门店营业数据判断）
    AND store_name = '北京十九店'
    AND should_check_manual = 'Y' --门店需要盘点（通过手工数据判断）