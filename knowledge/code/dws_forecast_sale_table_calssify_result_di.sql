--odps sql 
--********************************************************************--
--创建时间:2022-08-31 13:45:46
--创建者:孙文润 
--所属主题：算法域
--功能说明：销售额、桌数预测结果
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dws_forecast_sale_table_calssify_result_di PARTITION (ds = '${bizdate}',source = 'hw',type)
SELECT s_r.store_code   --门店id
      ,s_r.time_region  --开台时段
      ,TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),rn+1,'dd'),'yyyymmdd') AS pred_date --预测日期
      ,CASE WHEN type = 'qty' THEN ROUND(CAST(s_r.quantity AS DOUBLE),0) 
            WHEN type = 'income' THEN ROUND(CAST(s_r.quantity AS DOUBLE),2)
        ELSE 0 END AS pred_qty  --预测销量
      ,'' AS calc_log
      ,'v1.2' AS version
      ,type
  FROM(SELECT store_code
             ,time_region
             ,IF(CAST(quantity AS DOUBLE) > 0,quantity,0) AS quantity
             ,type
             ,ROW_NUMBER() OVER(PARTITION BY store_code,time_region,type ) rn
       FROM alg_prd.dwd_forecast_sale_table_calssify_model_di 
       LATERAL VIEW EXPLODE(SPLIT(sale_quantity,',')) t as quantity
       WHERE ds = '${bizdate}') AS s_r
;

--select * from alg_prd.dws_forecast_sale_table_calssify_result_di where ds = 20220830 and type = 'qty';