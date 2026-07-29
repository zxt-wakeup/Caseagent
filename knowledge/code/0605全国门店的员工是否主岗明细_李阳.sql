--odps sql 
--********************************************************************--
--创建时间:2023-06-05 16:32:36
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--全国门店的员工是否主岗明细（主岗位和非主岗位的门店分属不同门店）
WITH tb1 AS (SELECT store_code
                   ,employ_id
               FROM uds.ads_per_store_employ_detail_di
              WHERE ds = '${bizdate}'
                AND empl_status = '在职'
                AND is_main_employ = '1')
    ,tb2 AS (SELECT store_code
                   ,employ_id
               FROM uds.ads_per_store_employ_detail_di
              WHERE ds = '${bizdate}'
                AND empl_status = '在职'
                AND is_main_employ = '0')
    ,tb3 AS (SELECT tb1.employ_id
               FROM tb1
               JOIN tb2
                 ON tb1.employ_id = tb2.employ_id
                AND tb1.store_code <> tb2.store_code)

SELECT store_name   AS "门店名称"
      ,employ_id AS "职员代码"
      ,employ_name AS "员工姓名"
      ,position_name AS "职位名称"
      ,employ_type_name AS "员工类型"
      ,DECODE(is_main_employ,CAST('0' AS BIGINT ),'否',CAST('1' AS BIGINT ),'是') AS "是否主岗" 
      ,manager_region_name AS "大区经理"
 FROM uds.ads_per_store_employ_detail_di AS a
WHERE EXISTS(SELECT 1 
               FROM tb3 
              WHERE a.employ_id = tb3.employ_id)
  AND empl_status = '在职'
  AND ds = '${bizdate}'
;