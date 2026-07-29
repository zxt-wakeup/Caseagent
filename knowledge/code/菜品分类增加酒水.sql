--odps sql 
--********************************************************************--
--创建时间:2022-09-14 10:40:42
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

alter table alg_prd.dwd_forecast_dish_calss_model_di rename to dwd_forecast_dish_calssify_model_di;

alter table alg_prd.dws_forecast_dish_calss_result_di rename to dws_forecast_dish_calssify_result_di;

SELECT 
         dish_type_children_name
        ,dish_type_children_code
        ,dish_type_parent_name
        ,count(1)
    FROM cmdm.dim_itm_dish
    WHERE  
        dish_type IN ('1','2')
    AND is_delete = 'N' 
    AND 
        ds = '${bizdate}'
    AND (dish_type_children_name 
    IN ('丸滑类','豆面制品','牛羊肉类','叶菜类','经典火锅菜','水产及其制品','根茎与菌类','特色菜类','小吃类','主食类')
    OR dish_type_parent_name = '酒水')
    GROUP BY 
        dish_type_children_name,dish_type_children_code,dish_type_parent_name;

--hw 菜品分类 ads
SELECT dish_type_children_code,dish_type_children_name,ds,SUM(pred_qty)
 FROM alg_prd.ads_forecast_dish_calssify_evaluation_di WHERE ds > '20220913'
 AND model='hw'
group by dish_type_children_code,dish_type_children_name,ds ;

--hw 菜品分类 dws
SELECT dish_type_children_code,forecast_date,SUM(forecast_qty)
 FROM alg_prd.dwd_forecast_dish_calssify_model_di 
 WHERE ds = '20220913'
 AND source='hw'
group by dish_type_children_code,forecast_date ;

--hw 菜品分类 清洗
select dish_type_children_code,ds,SUM(sale_quantity)
from alg_prd.dwd_forecast_dish_calssify_basedata_fix_di where ds > 20220820 and cycle=1
group by dish_type_children_code,ds;

--hw 菜品分类 原始
select dish_type_children_code,ds,SUM(sale_quantity)
from alg_prd.ods_forecast_dish_classify_basedata_di where ds > 20220820 
group by dish_type_children_code,ds


SELECT dish_type_children_code,dish_type_children_name,ds
    FROM cmdm.dim_itm_dish
    WHERE is_delete = 'N' 
      AND dish_type IN ('1','2')
      AND ds > 20220820
        --0914增加酒水大类
        AND ( dish_type_parent_name = '酒水')
GROUP BY dish_type_children_code,dish_type_children_name,ds;


SELECT 
    a.dish_type_children_code,a.ds,dish_code,dish_name,dish_type_children_name
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
FROM 
    (SELECT
        store_code,dish_type_children_code,mdm_dish_id,ds,dish_type_parent_name,dish_code,dish_name,dish_type_children_name
    FROM cmdm.dim_itm_dish
    WHERE is_delete = 'N' 
      AND dish_type IN ('1','2')
      AND ds = 20220913
        --0914增加酒水大类
        AND ( dish_type_parent_name = '酒水')
    ) a 
LEFT JOIN 
    (SELECT
        dish_connect_stan_id
        ,CAST(SUM(sale_quantity) AS BIGINT ) sale_quantity
        ,ds
    FROM 
        edw_prd.dws_trd_dish_sale_shop_di
    WHERE ds = 20220913
    GROUP BY dish_connect_stan_id,ds   
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
GROUP BY 
    a.dish_type_children_code,dish_type_children_name
    ,a.ds,dish_code,dish_name