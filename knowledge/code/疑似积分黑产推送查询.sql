--odps sql 
--********************************************************************--
--创建时间:2023-12-04 09:41:03
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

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
WHERE   ds >= concat(substring('${bizdate}', 1, 6), '01') AND ds < ${bizdate}
AND     type = '1'
GROUP BY mbr_id,manager_name
 ) b  
 ON a.mbr_id = b.mbr_id AND a.manager_name = b.manager_name
 WHERE b.mbr_id IS NULL 


SELECT account_emp_id
               ,mbr_id
			   ,pos_id,store_code ,store_type 
               ,*
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= concat(substring('${bizdate}', 1, 6), '01')
AND   ds <= '${bizdate}'
and   pay_status='2'
and   bill_origin_money>0                               --完全0账单不取。但是有一种情况是用了优惠券导致实付为0的但是点了菜的，这种取
AND   mbr_id IS NOT NULL
AND   account_emp_id IS NOT NULL                       --结账服务员不为空
AND   mbr_id IN ( 'n-93867486788608','n-18839151')











--核对数据
WITH t1 AS  (
            SELECT  COUNT(DISTINCT a1.pos_id) AS pos_cnt
                    ,ROUND(SUM(login_duration) / COUNT(a1.pos_id),2) AS login_avg
                    ,a1.mbr_id AS mbr_id
                    ,a3.mbr_mobile AS mbr_mobile
                    ,a4.store_code AS store_code
                    ,a4.store_name AS store_name
                    ,a4.city_name AS city_name
                    ,a4.manager_name AS manager_name
                    ,a2.employ_id AS employ_id
                    ,a2.employ_name AS employ_name
                    ,a2.job_name AS job_name
                    ,SUBSTRING(a2.hire_date,1,10) AS hire_date
                    ,a2.employ_phone AS employ_phone
            FROM    (
                        SELECT  account_emp_id
                                ,mbr_id
                                ,pos_id
                                ,store_code
                                ,NVL(login_duration,0) AS login_duration
                        FROM    (
                                    SELECT  account_emp_id
                                            ,mbr_id
                                            ,pos_id
                                            ,store_code
                                            ,table_no
                                            ,bill_no
                                            ,CONCAT(mbr_id,table_no,bill_no) AS yw_id
                                    FROM    edw_prd.dwd_trd_pos_bill_di
                                    WHERE   ds >= CONCAT(SUBSTRING('${bizdate}',1,6),'01')
                                    AND     ds <= '${bizdate}'
                                    AND     pay_status = '2'
                                    AND     bill_origin_money > 0 --完全0账单不取。但是有一种情况是用了优惠券导致实付为0的但是点了菜的，这种取
                                    AND     mbr_id IS NOT NULL
                                    AND     account_emp_id IS NOT NULL --结账服务员不为空
                                    AND     pos_id NOT IN (
                                                SELECT  table_bill_id
                                                FROM    udi.ods_pos_pro_bill_detail_df --支付方式为建行支付的
                                                WHERE   ds = '${bizdate}'
                                                AND     dr = 'N'
                                                AND     pay_type = 'ccbOnlinePay'
                                            ) 
                                ) a
                        LEFT JOIN   (
                                        SELECT  CONCAT(customer_key,table_id,bill_no) AS yw_id
                                                -- ,login_time
                                                -- ,NVL(logout_time,pay_time) AS end_time
                                                -- ,NVL(CAST(logout_time AS DATETIME),CAST(pay_time AS DATETIME)) AS "登出时间"
                                                -- ,CAST(SUBSTRING(login_time,1,19) AS DATETIME) AS "登录时间"
                                                ,SUM(DATEDIFF(
                                                         NVL(CAST(logout_time AS DATETIME),CAST(pay_time AS DATETIME))
                                                ,CAST(SUBSTRING(login_time,1,19) AS DATETIME),'mi' )) AS login_duration
                                        FROM    udi.src_cust_info_collection_di --每一餐平均登录时长
                                        WHERE   ds >= CONCAT(SUBSTRING('${bizdate}',1,6),'01')
                                        AND     ds <= '${bizdate}'
                                        AND     login_terminal = "2"
                                        AND     NVL(logout_time,pay_time) IS NOT NULL
										GROUP BY CONCAT(customer_key,table_id,bill_no)
                                    ) b
                        ON      a.yw_id = b.yw_id
                    ) a1 --取出当月会员消费数据
            INNER JOIN  (
                            SELECT  employ_id
                                    ,employ_name
                                    ,employ_phone
                                    ,hire_date
                                    ,job_name
                            FROM    cmdm.dim_per_emp_staff
                            WHERE   ds = '${bizdate}'
                            AND     empl_status = '在职'
                        ) a2 --关联在职员工，取出员工ID、手机号等信息
            ON      a1.account_emp_id = a2.employ_id
            INNER JOIN  (
                            SELECT  mbr_id
                                    ,mbr_mobile
                                    ,mbr_status_name
                            FROM    cmdm.dim_mbr_basic
                            WHERE   ds = '${bizdate}'
                            AND     mbr_status_code IN (0,5)
                        ) a3 --关联正常和潜在状态的会员，取出相关信息
            ON      a1.mbr_id = a3.mbr_id
            LEFT JOIN   (
                            SELECT  store_code
                                    ,store_name
                                    ,city_name
                                    ,manager_name
                            FROM    cmdm.dim_pub_store_basic_simple
                            WHERE   ds = '${bizdate}'
                        ) a4
            ON      a1.store_code = a4.store_code
            GROUP BY a1.mbr_id
                     ,a3.mbr_mobile
                     ,a4.store_code
                     ,a4.store_name
                     ,a4.city_name
                     ,a4.manager_name
                     ,a2.employ_id
                     ,a2.employ_name
                     ,a2.job_name
                     ,a2.hire_date
                     ,a2.employ_phone
            HAVING  COUNT(DISTINCT a1.pos_id) >= 5 --一个服务员当月给同一个会员结账5次及以上
        ) 
, t2 AS (
SELECT 
	    COUNT(DISTINCT a1.pos_id)             AS pos_cnt
        ,a1.mbr_id                            AS mbr_id
        ,a3.mbr_mobile                        AS mbr_mobile
	    ,a4.store_code                        AS store_code
        ,a4.store_name                        AS store_name
        ,a4.city_name                         AS city_name
        ,a4.manager_name                      AS manager_name
        ,a2.employ_id                         AS employ_id
	    ,a2.employ_name                       AS employ_name
        ,a2.job_name                          AS job_name
	    ,substring(a2.hire_date, 1, 10)       AS hire_date
	    ,a2.employ_phone                      AS employ_phone
        ,a1.store_type                        AS store_type 
FROM   (SELECT account_emp_id
               ,mbr_id
			   ,pos_id,store_code ,store_type 
	   FROM    edw_prd.dwd_trd_pos_bill_di
       WHERE   ds >= concat(substring('${bizdate}', 1, 6), '01')
		 AND   ds <= '${bizdate}'
		 and   pay_status='2'
		 and   bill_origin_money>0                               --完全0账单不取。但是有一种情况是用了优惠券导致实付为0的但是点了菜的，这种取
         AND   mbr_id IS NOT NULL
         AND   account_emp_id IS NOT NULL                       --结账服务员不为空
       ) a1                                                      --取出当月会员消费数据
INNER JOIN 
       (SELECT * FROM (
           SELECT employ_id
	           ,employ_name
			   ,employ_phone
			   ,hire_date
			   ,job_name
               ,ROW_NUMBER()OVER (PARTITION BY employ_id ORDER BY hire_date desc) AS rk
	   FROM    cmdm.dim_per_emp_staff
	   WHERE   ds = '${bizdate}'
	     AND   empl_status = '在职'
       ) WHERE rk = 1 AND job_name !="店经理" ) a2                                                       --关联在职员工，取出员工ID、手机号等信息
ON     a1.account_emp_id = a2.employ_id
LEFT JOIN 
       (SELECT mbr_id
	           ,mbr_mobile
			   ,mbr_status_name
	   FROM    cmdm.dim_mbr_basic 
	   WHERE   ds = '${bizdate}'
		-- AND   mbr_status_code IN (0, 5)
       ) a3                                                        --关联正常和潜在状态的会员，取出相关信息
ON     a1.mbr_id = a3.mbr_id
LEFT JOIN 
      (SELECT store_code
              ,store_name
              ,city_name
              ,manager_name
      FROM    cmdm.dim_pub_store_basic_simple  
      WHERE   ds = '${bizdate}'
      ) a4
ON    a1.store_code = a4.store_code
GROUP BY 
      a1.mbr_id
	  ,a3.mbr_mobile
	  ,a4.store_code
	  ,a4.store_name 
	  ,a4.city_name 
	  ,a4.manager_name
	  ,a2.employ_id
	  ,a2.employ_name
	  ,a2.job_name
	  ,a2.hire_date
	  ,a2.employ_phone
      ,a1.store_type
HAVING 
      COUNT(DISTINCT a1.pos_id) >= 5                                         --一个服务员当月给同一个会员结账5次及以上
)
SELECT t1.pos_cnt,t1.employ_name,t1.mbr_id,t2.pos_cnt,t2.employ_name,t2.mbr_id FROM t1 LEFT JOIN t2 ON t1.mbr_id = t2.mbr_id WHERE t1.pos_cnt <> t2.pos_cnt AND t1.employ_name = t2.employ_name

--为什么差134条数据






SELECT 
	    COUNT(DISTINCT a1.pos_id)             AS pos_cnt
        ,a1.mbr_id                            AS mbr_id
        ,a3.mbr_mobile                        AS mbr_mobile
	    ,a4.store_code                        AS store_code
        ,a4.store_name                        AS store_name
        ,a4.city_name                         AS city_name
        ,a4.manager_name                      AS manager_name
        ,a2.employ_id                         AS employ_id
	    ,a2.employ_name                       AS employ_name
        ,a2.job_name                          AS job_name
	    ,substring(a2.hire_date, 1, 10)       AS hire_date
	    ,a2.employ_phone                      AS employ_phone
        ,a1.store_type                        AS store_type 
FROM   (SELECT account_emp_id
               ,mbr_id
			   ,pos_id,store_code ,store_type 
	   FROM    edw_prd.dwd_trd_pos_bill_di
       WHERE   ds >= concat(substring('${bizdate}', 1, 6), '01')
		 AND   ds <= '${bizdate}'
		 and   pay_status='2'
		 and   bill_origin_money>0                               --完全0账单不取。但是有一种情况是用了优惠券导致实付为0的但是点了菜的，这种取
         AND   mbr_id IS NOT NULL
         AND   account_emp_id IS NOT NULL                       --结账服务员不为空
        --  AND   mbr_id = '0100000057291725'
       ) a1                                                      --取出当月会员消费数据
INNER JOIN 
       (
           SELECT * FROM (
           SELECT employ_id
	           ,employ_name
			   ,employ_phone
			   ,hire_date
			   ,job_name
               ,ROW_NUMBER()OVER (PARTITION BY employ_id ORDER BY hire_date desc) AS rk
	   FROM    cmdm.dim_per_emp_staff
	   WHERE   ds = '${bizdate}'
	     AND   empl_status = '在职'
        --  AND    employ_name = '杨克'
       ) WHERE rk = 1 AND job_name !="店经理" 
       ) a2                                                       --关联在职员工，取出员工ID、手机号等信息
ON     a1.account_emp_id = a2.employ_id
LEFT JOIN 
       (SELECT mbr_id
	           ,mbr_mobile
			   ,mbr_status_name
	   FROM    cmdm.dim_mbr_basic 
	   WHERE   ds = '${bizdate}'
		-- AND   mbr_status_code IN (0, 5)
       ) a3                                                        --关联正常和潜在状态的会员，取出相关信息
ON     a1.mbr_id = a3.mbr_id
LEFT JOIN 
      (SELECT store_code
              ,store_name
              ,city_name
              ,manager_name
      FROM    cmdm.dim_pub_store_basic_simple  
      WHERE   ds = '${bizdate}'
      ) a4
ON    a1.store_code = a4.store_code
GROUP BY 
      a1.mbr_id
	  ,a3.mbr_mobile
	  ,a4.store_code
	  ,a4.store_name 
	  ,a4.city_name 
	  ,a4.manager_name
	  ,a2.employ_id
	  ,a2.employ_name
	  ,a2.job_name
	  ,a2.hire_date
	  ,a2.employ_phone
      ,a1.store_type
HAVING 
      COUNT(DISTINCT a1.pos_id) >= 5                                         --一个服务员当月给同一个会员结账5次及以上































--ddddddddddddddddddddddddddddd
   SELECT  *
                            FROM    cmdm.dim_per_emp_staff
                            WHERE   ds = '${bizdate}'
                            AND     empl_status = '在职'
                            AND employ_name = ''