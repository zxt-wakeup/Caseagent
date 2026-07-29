--odps sql 
--********************************************************************--
--创建时间:2025-07-16 15:40:45
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH tb AS (
        SELECT st.pos_store_id AS shop_id
        ,SUBSTR(a.ds,1,6)AS data_time
        ,ROUND(SUM(work_per)/COUNT(DISTINCT IF(work_per > 0,a.ds,NULL)),2) AS average_attendance
    FROM uds.ads_per_workload_store_hour_di AS a
    JOIN cmdm.dim_pub_store_basic AS st  
      ON a.store_code = st.store_code
     AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE SUBSTR(a.ds,1,6) IN ('${month}','${month_1}')
    GROUP BY st.pos_store_id
        ,SUBSTR(a.ds,1,6)
),pr AS (
        SELECT
        a.collect_summary_id as id,
        round(sum( a.collect_number * b.verpr ) ,2) as amount
        FROM(
            SELECT material_code,collect_summary_id,sap_code,collect_number
            FROM udi.src_chain_scm_collect_hi
            WHERE ds = MAX_PT('udi.src_chain_scm_collect_hi')
              AND dr = 'N'  
            ) AS a
        LEFT JOIN alg_prd.src_jxc_sap_mbew_df as b 
            ON a.sap_code = b.BWKEY
            AND SUBSTR( b.matnr, 12, 7 )= a.material_code
            AND b.ds = MAX_PT('alg_prd.src_jxc_sap_mbew_df')
        GROUP BY a.collect_summary_id
)
,tb1 AS (
        SELECT shop_id
            ,REPLACE(SUBSTR(create_time,1,7),'-','') AS data_time
            --,REPLACE(SUBSTR(create_time,1,7),'-','') || '01'
            ,SUM(IF(collect_process_status = '3',b.amount, 0)) AS un_posted_amount
            ,SUM(IF(collect_process_status = '5',b.amount, 0)) AS posting_failed_amount
            ,SUM(IF(collect_process_status = '4',a.total_price, 0)) AS total_posted_amount 
            ,SUM(IF(general_ledger_code = '51014216' and collect_process_status = '4' ,a.total_price, 0)) AS employee_meal_posted_amount 
        FROM alg_prd.src_jxc_scm_collect_summary_df AS a
        LEFT JOIN pr AS b
            ON a.id = b.id
        WHERE ds = MAX_PT('alg_prd.src_jxc_scm_collect_summary_df')
        AND REPLACE(SUBSTR(create_time,1,7),'-','') IN ('${month}','${month_1}')
        and a.dr = 'N'
        GROUP BY shop_id
            ,REPLACE(SUBSTR(create_time,1,7),'-','')
)
INSERT OVERWRITE TABLE alg_prd.ads_hihi_scm_hh_collect_statistics_df PARTITION (ds = '${todayhh}')
SELECT NVL(tb1.shop_id,tb.shop_id)
      ,TO_DATE(NVL(tb1.data_time,tb.data_time) || '01', 'yyyymmdd') AS data_time
      ,CAST(tb1.un_posted_amount AS DOUBLE) AS un_posted_amount
      ,CAST(tb1.posting_failed_amount AS DOUBLE) AS posting_failed_amount
      ,CAST(tb1.total_posted_amount  AS DOUBLE) AS total_posted_amount
      ,CAST(tb1.employee_meal_posted_amount  AS DOUBLE) AS employee_meal_posted_amount
      ,CAST(tb.average_attendance  AS DOUBLE) AS average_attendance
      ,CAST(IF(NVL(tb.average_attendance,0)=0,NULL,ROUND(tb1.employee_meal_posted_amount/tb.average_attendance,2))  AS DOUBLE) AS per_capita_cost
FROM tb1
FULL JOIN tb
       ON tb1.shop_id = tb.shop_id
      AND tb1.data_time = tb.data_time
WHERE NVL(tb1.shop_id,tb.shop_id) IS NOT NULL
;
