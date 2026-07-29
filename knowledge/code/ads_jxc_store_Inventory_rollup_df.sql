--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-06-28 10:37:32
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（每日盘点完成情况表）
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


---门店明细
WITH pd AS 
    (SELECT a.ds
           ,a.store_code  -- "门店编码"
           ,a.store_name  -- "门店名称"
           ,a.manager_region_name  --"大区名称"
           ,DECODE(a.is_check,'N','未盘点','Y','已盘点','null') AS is_check  -- "是否盘点"
           ,a.total_less_amonut   --"盘亏差异"
           ,a.total_more_amonut   --"盘盈差异"
           ,a.adb_time
           ,st.manager_name
    FROM uds.ads_itm_store_inventory_detail_di AS a
    JOIN cmdm.dim_pub_store_basic AS st
      ON st.store_code = a.store_code
     AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
     AND st.store_status_name = '营业'
    WHERE a.ds = '${bizdate}'
      AND a.adb_time = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
      AND a.adb_time IN (SELECT REPLACE(SUBSTR(date_time,1,10),'-','') --限制非节假日&&非周末
                        FROM cmdm.dim_date_ya
                        WHERE is_weekend = 0
                        AND is_holiday = 0)
    AND a.should_check = 'Y'        --门店需要盘点（通过门店营业数据判断）
    AND a.should_check_manual = 'Y' --门店需要盘点（通过手工数据判断）
    )
INSERT OVERWRITE TABLE alg_prd.ads_jxc_store_Inventory_rollup_df PARTITION (ds = '${bizdate}')
SELECT pd.manager_region_name
      ,pd.store_code
      ,pd.store_name
      ,pd.manager_name
      ,1 AS date_sn --时间范围
      ,IF(pd.is_check = '已盘点',1,0) AS y_check --已盘点天数
      ,IF(pd.is_check = '未盘点',1,0) AS n_check --未盘点天数
      ,pd.adb_time AS adb_time
      ,GETDATE() AS etl_time
FROM cmdm.dim_date_ya AS ya
LEFT JOIN pd
       ON REPLACE(SUBSTR(ya.date_time,1,10),'-','') = pd.adb_time
WHERE REPLACE(SUBSTR(ya.date_time,1,10),'-','') = '${today}'
  AND ya.is_weekend = 0
  AND is_holiday = 0
;

