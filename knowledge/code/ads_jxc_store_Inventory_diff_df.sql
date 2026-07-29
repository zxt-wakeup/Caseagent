--odps sql 
--********************************************************************--
--创建时间:2023-06-28 15:49:43
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--时间	"2023-05-01 00:00:00 ~ 2023-05-0123:59:59
--【查询时间范围为5月1日】"	以选择的时间段维度进行数据展示
--门店名称	只统计营业门店明细，以所选时间范围最后一天门店状态为准	
--大区经理	姓名	
--店经理	姓名	
--日盘盈数据	"①盘盈物料数据求和汇总
--②如果1日内多次进行盘点，则每个物料盘差结果以多次盘差求和的结果为准"	
--日盘亏数据	"①盘亏物料数据求和汇总
--②如果1日内多次进行盘点，则每个物料盘差结果以多次盘差求和的结果为准"	
--日盘差数据【盘盈与盘亏数据的绝对值之和】	"①盘盈物料数据求和汇总的绝对值＋盘亏物料数据求和汇总的绝对值
--②如果1日内多次进行盘点，则每个物料盘差结果以多次盘差求和的结果为准"	

---门店明细
WITH pd AS 
    (SELECT ds
        ,store_code  -- "门店编码"
        ,store_name  -- "门店名称"
        ,manager_region_name  --"大区名称"
        ,DECODE(is_check,'N','未盘点','Y','已盘点','null') AS is_check  -- "是否盘点"
        ,NVL(total_less_amonut,0) AS total_less_amonut   --"盘亏差异"
        ,NVL(total_more_amonut,0) AS total_more_amonut   --"盘盈差异"
        ,ABS(NVL(total_less_amonut,0)) + ABS(NVL(total_more_amonut,0)) AS total_amount
        ,adb_time
    FROM uds.ads_itm_store_inventory_detail_di_diff 
    WHERE ds >= '${yestdate}'
      AND ds <= '${bizdate}'
      --AND adb_time = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
    AND should_check = 'Y'        --门店需要盘点（通过门店营业数据判断）
    AND should_check_manual = 'Y' --门店需要盘点（通过手工数据判断）
    )
INSERT OVERWRITE TABLE alg_prd.ads_jxc_store_Inventory_diff_df PARTITION (ds)
SELECT st.manager_region_name
      ,st.store_code
      ,st.store_name
      ,st.manager_name
      ,pd.is_check          --是否盘点
      ,pd.total_more_amonut --日盘盈数据
      ,pd.total_less_amonut --日盘亏数据
      ,pd.total_amount      --日盘差数据
      ,pd.adb_time
      ,GETDATE() AS etl_time
      ,pd.ds
FROM cmdm.dim_pub_store_basic AS st
JOIN pd
  ON st.store_code = pd.store_code
WHERE st.ds = MAX_PT('cmdm.dim_pub_store_basic')
  AND st.store_status_name = '营业' 
;
