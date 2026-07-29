--odps sql 
--********************************************************************--
--创建时间:2024-10-20 11:57:53
--创建者:杜娅丽-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


select 
from alg_prd.ads_material_recommend_num_di
where ds >= 20241019 or ds = 'result'



--找到问题物料,拿到替换物料集编码
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024101913'
AND store_name = '杭州一店'
AND material_code = '4032762' 
;
--找到该门店物料集下的所有物料,共四款物料,source——code正常补充,且下发标记都是下发
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024101913'
AND store_name = '杭州一店'
AND material_replace_code = '40136' 
;


SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024101913'
AND store_name = '杭州八店'
AND material_code = '4032762' 
;
--找到该门店物料集下的所有物料,共四款物料,正常的标记了未下发,下发标记都是不正常状态
SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024101913'
AND store_name = '杭州八店'
AND material_replace_code = '40136' 
;


SELECT city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,
material_code,material_name,recommendnum,version,business_type,status,forecast,recommendnum_1,
recommendunit,max_qty,source_code,material_replace_code,leading_time,is_open_gyl,
recommendunitcode,data_status,replace_material_status,is_distribute,
forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7,forecast_yesterday,min_quantity,final_date
 FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024112411'
AND store_name = '北京十九店'
AND material_code = '4026539' 
;
--找到该门店物料集下的所有物料,共四款物料,正常的标记了未下发,下发标记都是不正常状态
SELECT city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,
material_code,material_name,recommendnum,version,business_type,status,forecast,recommendnum_1,
recommendunit,max_qty,source_code,material_replace_code,leading_time,is_open_gyl,
recommendunitcode,data_status,replace_material_status,is_distribute,
forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7,forecast_yesterday,min_quantity,final_date
FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024112511'
AND store_name = '酒泉一店'
AND material_replace_code = '40175' 
;




-----菜品状态表
SELECT *
    FROm alg_prd.dwd_dish_status_df
    WHERE ds = 20241021
    and store_code = 116398
    and material_code = 4031657
;


----智能开货门店白名单表
select *
from alg_prd.src_scm_white_list_common_configuration_shop_df 
where ds = 20241023 
and config_id = 10062
;


----核查文档token表
select *
from alg_prd.ads_algo_material_recommend_check_token_di
where ds = 20241022 
;

select * from alg_prd.src_algo_material_recommend_cutoff_df 
where ds = 20241022；


SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024102013'
AND store_code = 101447
AND material_replace_code = '40129' 
;


select a.* 
from(
select 
store_code,material_replace_code,material_code,material_name,is_distribute,is_open_gyl,replace_material_status
FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024102013'
and status = 2 and is_distribute = '是'
) a 
join(
SELECT 
store_code,material_replace_code,count(distinct status)
FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024102013'
group by store_code,material_replace_code
having count(distinct status)  > 1
) b 
on a.store_code = b.store_code and a.material_replace_code = b.material_replace_code





select a.*,b.*
from(
select 
store_name,material_replace_code,material_code,material_name,is_distribute,is_open_gyl,replace_material_status
FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024102013'
and status = 2 and is_distribute = '是'
) a 
join(
select 
store_name,material_replace_code,material_code,material_name,is_distribute,is_open_gyl,replace_material_status
FROM alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = '2024102013'
and status = 0 and is_distribute = '否'
) b 
on a.store_name = b.store_name and a.material_replace_code = b.material_replace_code



select *
from udi.src_gyl_t_base_organization_df
where ds = 20241019
limit 10;


SELECT 
                'X' AS link_flag
                ,GET_JSON_OBJECT(config_values_json,'$.formula') AS formula
                ,GET_JSON_OBJECT(config_values_json,'$.priority') AS priority
                ,GET_JSON_OBJECT(config_values_json,'$.value') AS value
                ,REPLACE(REPLACE(config_values_json,"('","['"),"')","']") AS config_values_json
            FROM alg_prd.src_scm_config_field_value_group_df
            WHERE ds = MAX_PT ('alg_prd.src_scm_config_field_value_group_df')
            AND module_type='order_goods_config'
            AND status = 0