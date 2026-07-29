--odps sql 
--********************************************************************--
--创建时间:2024-08-17 22:22:36
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



with table_base_log_out AS 
    (SELECT   
        store_code
        ,ds
        ,if(time_region!="22:00-(次)07:59","day","night") AS time_region
        ,sum(busi_table_cou) as qty
        ,1 AS flg
    FROM 
        edw_prd.dwd_trd_pos_bill_di 
    WHERE  ds <= '${bizdate}' AND ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-13,'dd'),'yyyymmdd')
    AND pay_status=2
    GROUP BY store_code,ds,if(time_region!="22:00-(次)07:59","day","night")
    )
,table_base_log AS (
    SELECT store_code,time_region,1 AS flg
      ,SUM(IF(ds = '${bizdate}',qty,0)) AS lag1
      ,SUM(IF(ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-6,'dd'),'yyyymmdd'),qty,0)) AS lag7
      ,SUM(IF(ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd'),'yyyymmdd'),qty,0)) AS lag8
      ,SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-13,'dd'),'yyyymmdd') AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-12,'dd'),'yyyymmdd'),qty,0)) AS sum2
      ,SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-13,'dd'),'yyyymmdd') AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd'),qty,0)) AS sum3
      ,SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-13,'dd'),'yyyymmdd') AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd'),'yyyymmdd'),qty,0)) AS sum7
      ,SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-6,'dd'),'yyyymmdd') AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-5,'dd'),'yyyymmdd'),qty,0)) AS sum9
      ,SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-6,'dd'),'yyyymmdd') AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-4,'dd'),'yyyymmdd'),qty,0)) AS sum10
      ,SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-6,'dd'),'yyyymmdd') AND ds <= '${bizdate}',qty,0)) AS sum14
      ,SUM(IF(ds = '${bizdate}',qty,0))/SUM(IF(ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-6,'dd'),'yyyymmdd'),qty,0)) AS trend1
      ,SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-13,'dd'),'yyyymmdd') AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-12,'dd'),'yyyymmdd'),qty,0))
       /SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-6,'dd'),'yyyymmdd') AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-5,'dd'),'yyyymmdd'),qty,0)) AS trend2
      ,SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-13,'dd'),'yyyymmdd') AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd'),qty,0))
       /SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-6,'dd'),'yyyymmdd') AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-4,'dd'),'yyyymmdd'),qty,0)) AS trend3
      ,SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-13,'dd'),'yyyymmdd') AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd'),'yyyymmdd'),qty,0))
       /SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-6,'dd'),'yyyymmdd') AND ds <= '${bizdate}',qty,0)) AS trend7
      ,SUM(IF(ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-6,'dd'),'yyyymmdd'),qty,0))
       /SUM(IF(ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-13,'dd'),'yyyymmdd') AND ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd'),'yyyymmdd'),qty,0)) AS period
FROM table_base_log_out
GROUP BY store_code,time_region
)
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_table_out_di PARTITION (ds='${bizdate}')
SELECT '${bizdate}' AS adb_time
      ,store_code,time_region,lag1,lag7,lag8,sum2,sum3,sum7,sum9,sum10,sum14,trend1,trend2,trend3,trend7,period
  FROM table_base_log
  ;

