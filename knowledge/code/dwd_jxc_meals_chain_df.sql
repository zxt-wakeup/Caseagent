--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2023-05-29 17:23:35
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（ 促销飞书提醒需求 ）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH tb AS (SELECT split_part(txzt_text,',',1)   AS store_name
                  ,split_part(txzt_text,',',2,2) AS adb_time
             FROM(SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                            FROM alg_prd.src_jxc_meals_chain_not_df 
                            WHERE ds = '${bizdate}'))
,dc AS (SELECT store_code,store_name
                FROM edw_prd.dwd_trd_order_task_di
                WHERE ds >= '${dc_date}'
                  AND ds <= '${bizdate}'
                GROUP BY store_code,store_name)
INSERT OVERWRITE TABLE alg_prd.dwd_jxc_meals_chain_df PARTITION (ds = '${bizdate}')
SELECT SUBSTR('${bizdate}',1,6) AS mon
      ,b.store_code
      ,b.store_name
      ,0
      ,0
      ,b.employ_name
      ,b.employ_phone
      ,b.job_name
      ,0
      ,(SELECT COUNT(1) FROM dc) AS dc
FROM (SELECT store_code
                 ,store_name
                 ,employ_name
                 ,employ_phone
                 ,job_name
            FROM edw_prd.dwd_per_emp_staff_df
            WHERE ds = MAX_PT('edw_prd.dwd_per_emp_staff_df')
            AND job_name IN ('大堂经理','后堂经理','值班经理')
            AND empl_status = '在职'
            AND store_code IN (SELECT store_code
                            FROM cmdm.dim_pub_store_basic
                            WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                            AND store_type = '大陆'
                            AND store_status_name = '营业')
            UNION 
           SELECT store_code
                 ,store_name
                 ,manager_name
                 ,manager_phone
                 ,'店经理' AS job_name
            FROM cmdm.dim_pub_store_basic
            WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
              AND store_type = '大陆'
              AND store_status_name = '营业'
            ) AS b
WHERE NOT EXISTS(SELECT 1 FROM dc WHERE b.store_code = dc.store_code)
  AND NOT EXISTS(SELECT 1 FROM tb WHERE b.store_name = tb.store_name AND tb.adb_time = '${bizdate}')
GROUP BY b.store_code
        ,b.store_name 
        ,b.employ_name
        ,b.employ_phone
        ,b.job_name
;


