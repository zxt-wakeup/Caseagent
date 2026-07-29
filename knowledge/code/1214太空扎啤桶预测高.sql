--odps sql 
--********************************************************************--
--创建时间:2023-12-14 16:29:27
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


select *
from alg_prd.ads_forecast_dish_sale_evaluation_di AS a
WHERE ds > '${bizdate}'
AND model = 'final'
AND store_code = '101360'
AND dish_unicode IN ('1001200','1003957','70322','98347')


SELECT store_code            --门店编码
                    ,dish_unicode
                    ,adb_time
                    ,dish_code
                    ,SUM(qty) AS forecast_qty
                    ,version
                    ,ds
                FROM alg_prd.dwd_takeaway_forecast_model_di AS a  ---外卖预测量
                WHERE ds = '${bizdate}'
                AND adb_time > '${bizdate}'
                AND adb_time <= '${bizdate_8}'
                AND EXISTS(SELECT 1 
                          FROM alg_prd.ods_takeaway_forecast_dish_di AS b
                          WHERE b.ds > '${bizdate_7}'
                            AND a.store_code = b.store_code 
                            AND a.dish_unicode = b.dish_unicode
                          )
AND store_code = '101360'
AND dish_unicode IN ('1001200','1003957','70322','98347')
                GROUP BY store_code            --门店编码
                        ,dish_unicode
                        ,adb_time
                        ,dish_code
                        ,version
                        ,ds



SELECT *
FROM alg_prd.dwd_forecast_dish_sale_data_di
WHERE ds = '${bizdate}'
  AND material_code = '4027826'
AND store_code = '101360'


SELECT dish_code,material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = '${bizdate}'
                 --AND loss_rate > 0
  --AND material_code = '4027826'
                GROUP BY dish_code,material_code