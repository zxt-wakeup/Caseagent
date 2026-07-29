--odps sql 
--********************************************************************--
--创建时间:2022-09-19 13:59:03
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dws_forecast_hh_classify_evaluation_di PARTITION (ds,model)
SELECT 
    uuid() as data_id,
    ratio.store_code,
    item.pos_store_id,
    item.store_name,
    ratio.dish_unicode,
    item.dish_code,
    item.dish_name,
    item.standard_code,
    item.standard_name,
    qty.time_slot,
    ratio.forecast_date,
    cast(ratio.real_ratio * qty.real_qty as DOUBLE) as real_qty,
    cast(ratio.forecast_ratio * qty.forecast_qty as DOUBLE) as forecast_qty,
    ratio.version,
    ratio.source,
    'final' AS model_name,
    GETDATE() AS etl_time,
    ratio.forecast_date AS ds,
    'final' AS model
FROM (
    SELECT 
        a.store_code,               -- 门店编码
        a.dish_unicode,             -- 菜品唯一编码
        a.dish_type_children_code,  -- 菜品子类编码
        a.forecast_date,            -- 预测日期
        if(a.forecast_ratio<0,0,forecast_ratio) as forecast_ratio,           -- 菜品销量比例预测值
        b.real_ratio,               -- 菜品销售比例实际值
        a.version,
        source
    FROM (
        -- 菜品销量比例预测数据
        SELECT 
            store_code,
            dish_unicode,
            dish_type_children_code,
            forecast_date,
            forecast_ratio,
            version,
            source
        FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
        WHERE ds = '${bizdate}' 
        AND source = 'lgbm'
        -- AND store_code = '101201'
        UNION ALL 
        SELECT 
            store_code,
            dish_unicode,
            dish_type_children_code,
            forecast_date,
            forecast_ratio,
            version,
            source
        FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
        WHERE ds >= '${last2_bizdate}' AND ds < '${bizdate}'
        AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
        AND source = 'lgbm'
        -- AND store_code = '101201'
        ) a 
    -- 菜品销量比例实际数据
    LEFT JOIN (
        SELECT 
            store_code,
            dish_unicode,
            dish_type_children_code,
            ds,
            sale_quantity / SUM(sale_quantity) OVER(PARTITION BY store_code,dish_type_children_code,ds) AS real_ratio 
        FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di 
        WHERE ds = '${bizdate}'
        ) b 
    ON a.store_code = b.store_code
    AND a.dish_unicode = b.dish_unicode
    AND a.forecast_date = b.ds
    ) ratio 
LEFT JOIN (
    SELECT 
        a.store_code,
        a.forecast_date,
        a.time_slot,
        a.dish_type_children_code,
        if(a.forecast_qty<0,0,forecast_qty) as forecast_qty,
        b.salequantity as real_qty
    FROM (
        SELECT 
            store_code,
            forecast_date,
            time_slot,
            dish_type_children_code,
            salequantity as forecast_qty,
            etl_time,
            ds
        FROM alg_prd.dwd_forecast_hh_dish_classify_model_di
        WHERE ds = '${bizdate}' 
        AND source = 'lgbm'
        -- AND store_code = '107515'
        UNION ALL 
        SELECT 
            store_code,
            forecast_date,
            time_slot,
            dish_type_children_code,
            salequantity as forecast_qty,
            etl_time,
            ds
        FROM alg_prd.dwd_forecast_hh_dish_classify_model_di
        WHERE ds >= '${last2_bizdate}' AND ds < '${bizdate}'
        AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
        AND source = 'lgbm'
        -- AND store_code = '101201'
        ) a 
    LEFT JOIN alg_prd.ods_forecast_hh_dish_classify_basedata_di b
    ON a.store_code = b.store_code
    AND a.dish_type_children_code = b.dish_type_children_code
    AND a.forecast_date = b.ds
    AND a.time_slot = b.time_slot
    AND b.ds = '${bizdate}'
    ) qty
ON ratio.store_code = qty.store_code
AND ratio.dish_type_children_code = qty.dish_type_children_code
AND ratio.forecast_date = qty.forecast_date
LEFT JOIN (
    SELECT 
        DISTINCT 
        store_code
        ,dish_code
        ,dish_name
        ,dish_unicode
        ,standard_code
        ,standard_name
        ,pos_store_id
        ,store_name
    FROM cmdm.dim_itm_dish a 
    WHERE ds = '${bizdate}'
    AND is_sale = 'Y'
    AND is_delete = 'N'
    ) item
ON ratio.store_code = item.store_code
AND ratio.dish_unicode = item.dish_unicode
WHERE ratio.store_code in ('107515','101201','106664','105607','118235','105542','107434','115059','111849','102977')
AND (case 
        when ratio.store_code in ('107515','101201','106664','105607','118235','105542','107434') 
            then item.dish_code in ('70001743','70002455','09010009','09010232','09010311','70001476','09030119','09010361','09040197','09060100')
        when ratio.store_code in ('115059','111849','102977') 
            then item.dish_code in ('70002045','10020025','10020031','09010358','09040051','09010311','70002338','14020218','70000906','10020027','10020473','10010049','10020071','10020041','10020021','10020043','10020029','70001206','10020053','09020442','03010013','09040432','03010019','03010023','70001476','10020073','09020029','09030119','70001171','10010025','10020035','10030307','70002455','09040041','09030035','10020061')
    end )
;