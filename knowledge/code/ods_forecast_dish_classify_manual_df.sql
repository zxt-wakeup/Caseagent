--odps sql 
--********************************************************************--
--创建时间:2023-04-17 15:47:25
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-----菜品分类预测手动buffer数据
WITH tb AS (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_forecast_dish_classify_manual_df 
             WHERE ds = '${bizdate}')
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_classify_manual_df PARTITION (ds = '${bizdate}')
SELECT UUID() AS id
      ,split_part(txzt_text,',',1)   AS store_code
      ,split_part(txzt_text,',',2,2) AS store_name
      ,split_part(txzt_text,',',3,3) AS dish_type_children_code
      ,split_part(txzt_text,',',4,4) AS dish_type_children_name
      ,split_part(txzt_text,',',5,5) AS start_ds
      ,split_part(txzt_text,',',6,6) AS end_ds
      ,split_part(txzt_text,',',7,7) AS weight
      ,split_part(txzt_text,',',8,8) AS is_er
FROM tb
;
