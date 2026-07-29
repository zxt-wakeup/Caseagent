--odps sql 
--********************************************************************--
--创建时间:2023-07-27 14:56:27
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-----菜品数据
WITH tb AS (SELECT REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[\'',''),'\']',''),'\', \'',' '),'\', ',' '),', \'',' '),']',''),'[',''),',','')  AS txzt_text
              FROM alg_prd_dev.src_feishu_material_recommend_check_di 
             WHERE ds = '${today}'
             AND type = 'beverage'
             )
INSERT OVERWRITE TABLE alg_prd_dev.ods_feishu_material_recommend_check_di PARTITION (hs = '${today}',type = 'beverage')
SELECT split_part(txzt_text,' ',1)   AS    shop_name                  
      ,split_part(txzt_text,' ',2,2) AS    shop_id             
      ,split_part(txzt_text,' ',3,3) AS    category_name   
      ,split_part(txzt_text,' ',4,4) AS    material_code         
      ,split_part(txzt_text,' ',5,5) AS    material_name           
      ,split_part(txzt_text,' ',6,6) AS    bussiness_type          
      ,split_part(txzt_text,' ',7,7) AS    source_code              
      ,split_part(txzt_text,' ',8,8) AS    status           
      ,split_part(txzt_text,' ',9,9) AS    version     
      ,split_part(txzt_text,' ',10,10) AS  check_result         
      ,split_part(txzt_text,' ',11,11) AS  check_status             
      ,split_part(txzt_text,' ',12,12) AS  recommend          
      ,split_part(txzt_text,' ',13,13) AS  recommendunit             
      ,split_part(txzt_text,' ',14,14) AS  recommend_base              
      ,split_part(txzt_text,' ',15,15) AS  material_base_unit             
      ,split_part(txzt_text,' ',16,16) AS  inventory           
      ,split_part(txzt_text,' ',17,17) AS  count_inventory                
      ,split_part(txzt_text,' ',18,18) AS  real_out                  
      ,split_part(txzt_text,' ',19,19) AS  receive_out
      ,split_part(txzt_text,' ',24,24) AS  truns_inventory                 
      ,split_part(txzt_text,' ',25,25) AS  low_peaks               
      ,split_part(txzt_text,' ',26,26) AS  high_peaks                
      ,split_part(txzt_text,' ',27,27) AS  max_30_sales                
      ,split_part(txzt_text,' ',28,28) AS  goods_cat                 
      ,split_part(txzt_text,' ',29,29) AS  turnover_day                 
      ,split_part(txzt_text,' ',30,30) AS  for_qty
      ,split_part(txzt_text,' ',20,20) AS  real_inventory                 
      ,split_part(txzt_text,' ',23,23) AS  trans_inventory_all_real
      ,split_part(txzt_text,' ',31,31) AS  reduce_last1  
      ,split_part(txzt_text,' ',21,21) AS  trans_inventory_today
      ,split_part(txzt_text,' ',22,22) AS  trans_inventory_tomorrow
FROM tb
;
