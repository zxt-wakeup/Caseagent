--odps sql 
--********************************************************************--
--创建时间:2024-07-22 14:47:56
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



--odps sql 
--********************************************************************--
--创建时间:2022-09-15 10:08:10
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_model_di PARTITION(ds = '${bizdate}' ,source = 'lgbm')
SELECT 
    ratio.store_code,
    ratio.dish_unicode,
    ratio.forecast_date,
    ratio.forecast_ratio * qty.forecast_qty as forecast_qty,
    CONCAT('菜品销量占比预测特征:','forecast_ratio:',ratio.forecast_ratio,'calssify_forecast_qty:',qty.forecast_qty,'菜品分类预测特征：',qty.calc_log) as calc_log,
    ratio.version
FROM (
    SELECT 
        store_code,
        dish_unicode,
        dish_type_children_code,
        forecast_date,
        -- 归一化处理
        if(forecast_ratio<0,0,forecast_ratio) / sum(if(forecast_ratio<0,0,forecast_ratio))over(partition by store_code,dish_type_children_code,forecast_date) as forecast_ratio
        ,version
    FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
    WHERE ds = '${bizdate}' 
    AND source = 'final'
    union all
    SELECT 
        store_code,
        dish_unicode,
        dish_type_children_code,
        forecast_date,
        -- 归一化处理
        if(forecast_ratio<0,0,forecast_ratio) / sum(if(forecast_ratio<0,0,forecast_ratio))over(partition by store_code,dish_type_children_code,forecast_date) as forecast_ratio
        ,version
    FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
    WHERE ds = '${bizdate}' 
    AND source = 'lgbm_hmt'
    ) ratio 
-- 菜品分类销量数据
JOIN (
    SELECT 
        store_code
        ,dish_type_children_code
        ,forecast_date
        ,forecast_qty
        ,calc_log
    FROM (
        SELECT 
        b1.store_code,b1.dish_type_children_code,b1.forecast_date,b1.forecast_qty,b1.source,b1.version,b1.calc_log
        ,ROW_NUMBER() OVER(PARTITION BY b1.store_code,b1.dish_type_children_code,b1.forecast_date ORDER BY b2.priority) AS rn  
    FROM (
        SELECT a.store_code
              ,a.dish_type_children_code
              ,a.forecast_date
              ,CASE WHEN b.weight IS NULL THEN a.forecast_qty
                    ELSE NVL(b.weight,1) * a.forecast_qty
                END AS forecast_qty
              ,a.source
              ,a.version
              ,CASE WHEN b.weight IS NULL THEN a.calc_log
                    ELSE a.calc_log || ' 手动权重buffer为：' || b.weight || ',原始预测值为：' || a.forecast_qty
                                    || '修正预测值为：' || NVL(b.weight,1) * a.forecast_qty
                END AS calc_log
        FROM alg_prd.dwd_forecast_dish_calssify_model_di AS a
        LEFT JOIN alg_prd.ods_forecast_dish_classify_manual_df AS b --添加手动权重buffer
               ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
              AND a.forecast_date >= b.start_ds
              AND a.forecast_date <= b.end_ds
              AND b.ds = MAX_PT('alg_prd.ods_forecast_dish_classify_manual_df')
              AND is_er = 'Y'
        WHERE a.ds = '${bizdate}'
        AND a.source IN ('lgbm','resumption','holiday','hw')
        ) b1
    LEFT JOIN (
        SELECT priority,source 
        FROM alg_prd.ods_forecast_model_priority 
        WHERE type = 'forecast_dish_calss'
        ) b2
    ON  b1.source = b2.source
    ) a
    WHERE a.rn = 1
    ) qty
ON ratio.store_code = qty.store_code
AND ratio.dish_type_children_code = qty.dish_type_children_code
AND ratio.forecast_date = qty.forecast_date
;