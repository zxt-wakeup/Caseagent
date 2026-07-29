--odps sql 
--********************************************************************--
--创建时间:2022-12-23 11:20:01
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select store_code,sum(pred_qty),sum(real_qty)
 from alg_prd.ads_forecast_dish_calssify_evaluation_di where ds = '${bizdate}'
AND model_name = 'lgbm'
and store_code IN (SELECT store_code
                        FROM
                        cmdm.dim_pub_store_basic
                        WHERE
                        ds = '${bizdate}'
                        AND store_status_code = 0
                        AND country_name IN ('中国台湾','中国香港','中国澳门')
                        --AND store_type='大陆'
                        )
group by store_code
;

--原始港澳台销量
SELECT store_code,SUM(qty)
FROM alg_prd.ods_forecast_dish_classify_reg_di
where ds = '${bizdate}'
and store_code IN (SELECT store_code
                        FROM
                        cmdm.dim_pub_store_basic
                        WHERE
                        ds = '${bizdate}'
                        AND store_status_code = 0
                        AND country_name IN ('中国台湾','中国香港','中国澳门')
                        --AND store_type='大陆'
                        )
group by store_code
;
