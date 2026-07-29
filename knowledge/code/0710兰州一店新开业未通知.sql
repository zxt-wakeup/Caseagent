--odps sql 
--********************************************************************--
--创建时间:2023-07-10 14:06:30
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT t1.store_code,t1.store_name
    FROM(
        SELECT store_code,store_name,table_num_org
        FROM edw_prd.dwt_trd_assess_daily_report_mi
        WHERE ms = SUBSTR('${bizdate}',1,6) AND adb_time = '${bizdate}'
            AND table_num_org > 10
    )t1
    INNER JOIN(
        SELECT store_code,store_name,count(adb_time) AS total_buss_days
        FROM(
            SELECT store_code,store_name,adb_time,max(table_num_org) as table_num_org
            FROM(    
                SELECT store_code,store_name,table_num_org,adb_time
                FROM edw_prd.dwt_trd_assess_daily_report_mi
                WHERE ms IN(SUBSTR('${bizdate}',1,6),TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdate}',1,6),'yyyymm'),-1,'mm'),'yyyymm'),TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdate}',1,6),'yyyymm'),-2,'mm'),'yyyymm'),TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdate}',1,6),'yyyymm'),-3,'mm'),'yyyymm'))
                    AND adb_time BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-89,'dd'),'yyyymmdd') AND TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    AND store_name = '兰州一店'
                UNION 
                SELECT store_code,store_name,0 AS table_num_org,ds AS adb_time
                FROM cmdm.dim_pub_store_basic
                WHERE ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-89,'dd'),'yyyymmdd') AND TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-1,'dd'),'yyyymmdd')
                    AND store_status_code != '0'
                    AND store_name = '兰州一店'
                    AND store_type = '大陆'
            )one 
            GROUP BY store_code,store_name,adb_time
        )temp 
        WHERE table_num_org <= 10
        GROUP BY store_code,store_name
        HAVING total_buss_days >= 89
    )t2
    ON t1.store_code = t2.store_code