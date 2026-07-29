--odps sql 
--********************************************************************--
--创建时间:2023-07-19 10:19:11
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（连续三次未动促提醒门店）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH tb AS (SELECT store_code
              FROM alg_prd.dwd_jxc_meals_chain_df
              WHERE ds <= '${bizdate}'
                AND ds >= '${bizdate_28}'
                AND SUBSTR(ds,1,6) = SUBSTR('${bizdate}',1,6)
            GROUP BY store_code HAVING COUNT(DISTINCT ds) >= 3
            )
INSERT OVERWRITE TABLE alg_prd.ads_jxc_meals_chain_coiled_three_df PARTITION (ds = '${bizdate}')
SELECT store_code
      ,store_name
      ,employ_name
      ,employ_phone
      ,job_name
FROM alg_prd.dwd_jxc_meals_chain_df
WHERE ds = '${bizdate}'
  AND store_code IN (SELECT store_code FROM tb)
;