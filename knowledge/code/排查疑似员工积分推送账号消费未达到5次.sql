--odps sql 
--********************************************************************--
--创建时间:2023-11-22 14:08:45
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT  account_emp_id
        ,mbr_id
        ,pos_id
        ,store_code
        ,store_type
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= CONCAT(SUBSTRING('${bizdate}',1,6),'01')
AND     ds <= '${bizdate}'
AND     pay_status = '2'
AND     bill_origin_money > 0 --完全0账单不取。但是有一种情况是用了优惠券导致实付为0的但是点了菜的，这种取
AND     mbr_id IS NOT NULL
AND     account_emp_id IS NOT NULL     
AND     mbr_id IN ("n-85995367480064","n-198973")


SELECT * FROM 
alg_prd.dws_anticheat_staff_score_di
WHERE ds='20231121' AND type = '2'


SELECT 
a.*
,c.manager_phone
FROM 
(
SELECT
  mbr_id,
  mbr_mobile,
  pos_cnt,
  store_name,
  city_name,
  manager_name,
  --feishu_id,
  employ_name,
  job_name,
  hire_date,
  employ_phone,
  approval_code,
  node_id,
  instance_code,
  feedback,
  comment,
  store_type
 FROM alg_prd.dws_anticheat_staff_score_di
 WHERE ds = ${bizdate}
 AND type = '1'
 AND store_name NOT IN (SELECT NVL(store_name,'') FROM alg_prd.dwd_anticheat_staff_white_list_staff_df WHERE ds= ${bizdate} AND employ_name = "整店")
 ) a   
 LEFT JOIN 
 (
    SELECT store_name
    ,manager_region_name
    ,manager_name
    ,manager_phone
FROM uds.ads_pub_store_basic_df
WHERE ds = ${bizdate}
AND manager_name IS NOT NULL 
 ) c
 ON a.store_name = c.store_name
 AND a.manager_name = c.manager_name
 LEFT JOIN (
SELECT  mbr_id,manager_name
FROM    alg_prd.dws_anticheat_staff_score_di
WHERE   ds >= concat(substring('{bizdate}', 1, 6), '01') AND ds < ${bizdate}
AND     type = '1'
GROUP BY mbr_id,manager_name
 ) b  
 ON a.mbr_id = b.mbr_id AND a.manager_name = b.manager_name
 WHERE b.mbr_id IS NULL 