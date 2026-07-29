--@exclude_input=alg_prd.dwd_anticheat_staff_white_list_df
--@exclude_output=alg_prd_dev.dws_anticheat_staff_score_di
--@exclude_input=alg_prd.dws_anticheat_blackwhite_list_hi
--odps sql 
--********************************************************************--
--创建时间:2023-07-26 09:29:09
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH bizdate AS (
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
	   FROM    edw_prd.dwd_trd_pos_bill_di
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
               ,ROW_NUMBER()OVER (PARTITION BY employ_id ORDER BY hire_date desc) AS rk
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
      COUNT(DISTINCT a1.pos_id) >= 5   
)
, di AS (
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

INSERT OVERWRITE TABLE alg_prd.dws_anticheat_staff_score_di  PARTITION (ds,type) 
SELECT  mbr_id
        ,NVL(mbr_mobile,0) AS mbr_mobile
        ,pos_cnt
        ,store_name
        ,city_name
        ,manager_name
        ,"" AS  feishu_id
        ,employ_name
        ,job_name
        ,hire_date
        ,employ_phone
        ,"" AS  approval_code
        ,"" AS  node_id 
        ,"" AS  instance_code
        ,"" AS  feedback
        ,"" AS  comment
        ,store_type 
        ,"${bizdate}" AS ds
        ,"1" AS type
FROM    di
WHERE   (NVL(mbr_mobile,0) NOT IN (
            SELECT  mbr_mobile
            FROM    alg_prd.dws_anticheat_blackwhite_list_hi
            WHERE   type = 'white'
            AND     ds = '${bizdate}'
            AND     hh = 'white_list'
    ))
--1.0 加入白名单
AND
 ( mbr_id not IN (
SELECT NVL(mbr_id,"")  FROM alg_prd.dwd_anticheat_staff_white_list_df
 WHERE ds=${bizdate} AND type = "2" GROUP BY  NVL(mbr_id,"") 
)
)
--员工白名单
AND 
(employ_name NOT IN (SELECT NVL(employ_name,"") FROM alg_prd.dwd_anticheat_staff_white_list_staff_df WHERE ds=${bizdate}))



--测试门店
--AND store_name IN ("渭南三店","合肥二店")

--CREATE TABLE IF NOT EXISTS alg_prd_dev.dws_anticheat_staff_score_di (
--    mbr_id STRING COMMENT "",
--    mbr_mobile STRING COMMENT "",
--    pos_cnt STRING COMMENT "结账次数",
--    store_name STRING COMMENT "",
--    city_name STRING COMMENT "",
--    manager_name STRING COMMENT "经理名称",
--    feishu_id STRING COMMENT "飞书open_id",
--    employ_name STRING COMMENT "",
--    job_name STRING COMMENT "",
--    hire_date STRING COMMENT "入职时间",
--    employ_phone STRING COMMENT "员工手机号",
--    approval_code STRING COMMENT "审批定义码",
--    node_id STRING COMMENT "审批节点码",
--    instance_code STRING COMMENT "审批实例码",
--    feedback STRING COMMENT "审批状态",
--    comment STRING COMMENT "审批意见"
--)
--COMMENT '疑似员工积分每日增量'
--PARTITIONED BY (ds STRING, type STRING);

----增加字段：
--alter table alg_prd.dws_anticheat_staff_score_di 
--  add columns (store_type STRING COMMENT '门店类型');

--SELECT * FROM alg_prd.dws_anticheat_staff_score_di WHERE ds<="20230731" AND type = "1"