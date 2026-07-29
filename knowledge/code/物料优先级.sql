--odps sql 
--********************************************************************--
--创建时间:2026-04-24 16:37:31
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH 
group_r as (
    SELECT 
        a.*,b.material_replace_code
    FROM (
        select pos_store_id,material_code,is_open_material
        from argo_2.dim_jxc_store_material_base_df
        where ds=MAX_PT('argo_2.dim_jxc_store_material_base_df')
    )a 
    LEFT JOIN (
        SELECT
        material_code,material_group_id AS material_replace_code
        FROM argo_2.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df') AND dr = 'N'
    )b ON a.material_code=b.material_code
)
,base as (
    SELECT 
    a.*,b.material_replace_code,b.is_open_material
    FROM (
        select *
        from  argo_2.ads_jxc_secondary_replenishment_df 
        WHERE ds='2026042319'
    )a 
    LEFT JOIN group_r b ON a.shop_id = b.pos_store_id AND a.material_code = b.material_code 
)
,re as (
    SELECT a.*,b.material_code as material_code_re
    FROM base a 
    LEFT JOIN group_r b ON a.material_replace_code=b.material_replace_code and a.shop_id=b.pos_store_id
    WHERE a.is_open_material='否' and b.is_open_material='是'
)

SELECT version,shop_id,store_name,material_code,material_name,parent_category_name,parent_category_id,category_name,category_id,today_sales_quantity,today_available_stock,today_sales_ratio,today_sales_growth_rate,today_sales_change,forecast_today_sales_quantity,today_gap,tomorrow_gap,forecast_tomorrow_sales_quantity,today_trans_inventory,sellday_gap,sellday_forecast_qty,today_recommend,total_abnormal_gap,total_abnormal_gap_detail_json,total_gap,need_replenish_quantity,material_base_unit_code,recommendunit,abnormal_type,abnormal_detail,material_off_data,business_type,sell_num_avg_today,t_one_refer_order,t_set_refer_order,recent_order_quantity,order_unit_name,base_unit_name,ds,material_replace_code,is_open_material,max(material_code_re) material_code_re
FROM re
GROUP BY version,shop_id,store_name,material_code,material_name,parent_category_name,parent_category_id,category_name,category_id,today_sales_quantity,today_available_stock,today_sales_ratio,today_sales_growth_rate,today_sales_change,forecast_today_sales_quantity,today_gap,tomorrow_gap,forecast_tomorrow_sales_quantity,today_trans_inventory,sellday_gap,sellday_forecast_qty,today_recommend,total_abnormal_gap,total_abnormal_gap_detail_json,total_gap,need_replenish_quantity,material_base_unit_code,recommendunit,abnormal_type,abnormal_detail,material_off_data,business_type,sell_num_avg_today,t_one_refer_order,t_set_refer_order,recent_order_quantity,order_unit_name,base_unit_name,ds,material_replace_code,is_open_material

UNION 

SELECT version,shop_id,store_name,material_code,material_name,parent_category_name,parent_category_id,category_name,category_id,today_sales_quantity,today_available_stock,today_sales_ratio,today_sales_growth_rate,today_sales_change,forecast_today_sales_quantity,today_gap,tomorrow_gap,forecast_tomorrow_sales_quantity,today_trans_inventory,sellday_gap,sellday_forecast_qty,today_recommend,total_abnormal_gap,total_abnormal_gap_detail_json,total_gap,need_replenish_quantity,material_base_unit_code,recommendunit,abnormal_type,abnormal_detail,material_off_data,business_type,sell_num_avg_today,t_one_refer_order,t_set_refer_order,recent_order_quantity,order_unit_name,base_unit_name,ds,material_replace_code,is_open_material,'' as material_code_re
FROM base
WHERE is_open_material='是';