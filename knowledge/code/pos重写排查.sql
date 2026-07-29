
-- SELECT 
-- *
-- FROM 
-- uat.pos_test
-- WHERE
-- mbr_id IN ("n-85995367480064","n-198973") 

WITH bizdate AS (
SELECT 
	    COUNT(DISTINCT a1.pos_id)                     AS pos_cnt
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
	   FROM    uat.pos_test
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
               ,ROW_NUMBER()OVER (PARTITION BY employ_name ORDER BY hire_date desc) AS rk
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
      COUNT(DISTINCT a1.pos_id)  >= 5                                         --一个服务员当月给同一个会员结账5次及以上
)
--剔除前一天已经出现的相同的次数和会员
, yesterday AS (
SELECT 
	    COUNT(DISTINCT a1.pos_id)                     AS pos_cnt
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
	   FROM    uat.pos_test
       WHERE   ds >= concat(substring('${yesterday}', 1, 6), '01')
		 AND   ds <= '${yesterday}'
		 and   pay_status='2'
		 and   bill_origin_money>0                               --完全0账单不取。但是有一种情况是用了优惠券导致实付为0的但是点了菜的，这种取
         AND   mbr_id IS NOT NULL
         AND   account_emp_id IS NOT NULL                        --结账服务员不为空
         --AND   store_type = "大陆"
       ) a1                                                      --取出当月会员消费数据
INNER JOIN 
       (SELECT * FROM (
           SELECT employ_id
	           ,employ_name
			   ,employ_phone
			   ,hire_date
			   ,job_name
               ,ROW_NUMBER()OVER (PARTITION BY employ_name ORDER BY hire_date desc) AS rk
	   FROM    cmdm.dim_per_emp_staff
	   WHERE   ds = '${yesterday}'
	     AND   empl_status = '在职'
       ) WHERE rk = 1 AND job_name !="店经理" ) a2                                                       --关联在职员工，取出员工ID、手机号等信息
ON     a1.account_emp_id = a2.employ_id
LEFT  JOIN 
       (SELECT mbr_id
	           ,mbr_mobile
			   ,mbr_status_name
	   FROM    cmdm.dim_mbr_basic 
	   WHERE   ds = '${yesterday}'
		 --AND   mbr_status_code IN (0, 5)
       ) a3                                                        --关联正常和潜在状态的会员，取出相关信息
ON     a1.mbr_id = a3.mbr_id
LEFT JOIN 
      (SELECT store_code
              ,store_name
              ,city_name
              ,manager_name
      FROM    cmdm.dim_pub_store_basic_simple  
      WHERE   ds = '${yesterday}'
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
      COUNT(DISTINCT a1.pos_id)  >= 5   
)
,ct AS (
SELECT 
*
FROM 
bizdate

MINUS

SELECT 
*
FROM 
yesterday
)
,ctt AS 
(
SELECT 
a.pos_cnt
,a.mbr_id
,a.mbr_mobile
,a.store_code
,a.store_name
,a.city_name
,a.manager_name
,a.employ_id
,a.employ_name
,a.job_name
,a.hire_date
,a.employ_phone
,a.store_type 
FROM ct a 
LEFT JOIN (
SELECT  mbr_id,manager_name
FROM    alg_prd.dws_anticheat_staff_score_di
WHERE   ds >= concat(substring('{bizdate}', 1, 6), '01') AND ds < ${bizdate}
AND     type = '1'
GROUP BY mbr_id,manager_name
 ) b  
 ON a.mbr_id = b.mbr_id AND a.manager_name = b.manager_name
 WHERE b.mbr_id IS NULL 
 AND a.store_name NOT IN ("日本一店"，"日本十一店")
)
,zc AS (
SELECT 
*
FROM 
alg_prd.dws_anticheat_staff_score_di
WHERE 
ds='20231121' 
AND 
type = '2'
)

SELECT * FROM ctt
LEFT JOIN zc ON ctt.mbr_id = zc.mbr_id
-- WHERE zc.mbr_id IS NULL 

-- SELECT 
-- DISTINCT ctt.store_name FROM ctt
-- LEFT JOIN zc ON ctt.mbr_id = zc.mbr_id
-- WHERE zc.mbr_id IS NULL
