--odps sql 
--********************************************************************--
--创建时间:2022-11-07 17:43:55
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.dws_forecast_hh_dish_sale_evaluation_di PARTITION(ds,model)
SELECT 
    uuid() as data_id,
    qty.store_code,
    item.pos_store_id,
    item.store_name,
    qty.dish_unicode,
    item.dish_code,
    item.dish_name,
    item.standard_code,
    item.standard_name,
    ratio.time_slot,
    qty.forecast_date,
    -- cast(ratio.real_ratio * qty.real_qty as DOUBLE) as real_qty,
    real_data.real_qty,
    cast(ratio.forecast_ratio * qty.forecast_qty as DOUBLE) as forecast_qty,
    qty.version,
    qty.source,
    'final' AS model_name,
    GETDATE() AS etl_time,
    qty.forecast_date AS ds,
    'final' AS model
FROM (
    SELECT 
        a.store_code,
        a.forecast_date,
        a.dish_unicode,
        if(a.forecast_qty<0,0,forecast_qty) as forecast_qty,
        b.sale_quantity as real_qty,
        a.calc_log,
        a.version,
        a.source
    FROM (
        SELECT 
            store_code,
            forecast_date,
            dish_unicode,
            forecast_qty,
            calc_log,
            version,
            source
        FROM alg_prd.dwd_forecast_dish_sale_model_di
        WHERE ds = '${bizdate}' 
        AND source = 'lgbm'
        -- AND store_code = '107515'
        --UNION ALL 
        --SELECT 
        --    store_code,
        --    forecast_date,
        --    dish_unicode,
        --    forecast_qty,
        --    calc_log,
        --    version,
        --    source
        --FROM alg_prd.dwd_forecast_dish_sale_model_di
        --WHERE ds >= '${last2_bizdate}' AND ds < '${bizdate}'
        --AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
        --AND source = 'lgbm'
        -- AND store_code = '101201'
        ) a 
    LEFT JOIN alg_prd.ods_forecast_dish_sale_ratio_basedata_di b
    ON a.store_code = b.store_code
    AND a.dish_unicode = b.dish_unicode
    AND a.forecast_date = b.ds
    AND b.ds = '${bizdate}'
    ) qty 
LEFT JOIN (
    SELECT 
        a.store_code,               -- 门店编码
        a.time_slot,
        a.forecast_date,            -- 预测日期
        if(a.forecast_ratio<0,0,forecast_ratio)/SUM(if(a.forecast_ratio<0,0,forecast_ratio)) OVER(PARTITION BY a.store_code,a.forecast_date) as forecast_ratio, -- 菜品销量比例预测值
        nvl(b.real_ratio,0) as real_ratio, -- 菜品销售比例实际值
        a.version,
        a.source
    FROM (
        -- 菜品销量比例预测数据
        SELECT 
            store_code,
            time_slot,
            forecast_date,
            forecast_ratio,
            version,
            source
        FROM alg_prd.dwd_forecast_hh_person_cou_ratio_model_di 
        WHERE ds = '${bizdate}' 
        AND source = 'lgbm'
        -- AND store_code = '101201'
        UNION ALL 
        SELECT 
            store_code,
            time_slot,
            forecast_date,
            forecast_ratio,
            version,
            source
        FROM alg_prd.dwd_forecast_hh_person_cou_ratio_model_di 
        WHERE ds >= '${last2_bizdate}' AND ds < '${bizdate}'
        AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
        AND source = 'lgbm'
        -- AND store_code = '101201'
        ) a 
    -- 菜品销量比例实际数据
    LEFT JOIN (
        SELECT 
            store_code,
            time_slot,
            ds,
            person_cou / SUM(person_cou) OVER(PARTITION BY store_code,ds) AS real_ratio 
        FROM alg_prd.ods_forecast_hh_person_cou_ratio_basedata_di 
        WHERE ds = '${bizdate}'
        ) b 
    ON a.store_code = b.store_code
    AND a.time_slot = b.time_slot
    AND a.forecast_date = b.ds
    ) ratio
ON ratio.store_code = qty.store_code
AND ratio.forecast_date = qty.forecast_date
LEFT JOIN (
    SELECT 
        pos.store_code
        ,item.dish_unicode
        ,pos.time_slot
        ,sum(nvl(ord.saleQuantity,0)-nvl(ord.retreatQuantity,0)-nvl(ord.freeQuantity,0)-nvl(ord.giftQuantity,0))  AS real_qty
        ,pos.ds
    FROM edw_prd.dwd_trd_pos_bill_di pos 
    left join(
        SELECT 
            dish_connect_stan_id
            , pos_id
            ,dish_full_name
            , SUM(quantity) 											AS saleQuantity
            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
            , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
            , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
        FROM edw_prd.dwd_trd_order_di 
        where ds = '${bizdate}'
        and (is_combo_detail IS NULL OR is_combo_detail = 'N')
	    AND dish_type IN ('1', '3', '4')
        group by 
            dish_connect_stan_id
            ,pos_id
            ,dish_full_name
        ) ord
    ON pos.pos_id = ord.pos_id
    LEFT JOIN cmdm.dim_itm_dish item 
    ON ord.dish_connect_stan_id = item.mdm_dish_id
    AND pos.store_code = item.store_code
    AND pos.ds = item.ds
    WHERE pos.ds = '${bizdate}'
    and pos.pay_status = '2'
    and saleQuantity != 0
    -- AND pos.store_code='100644'
    GROUP BY 
        pos.store_code
        ,item.dish_unicode
        ,pos.time_slot
        ,pos.ds
    ) real_data
ON qty.store_code = real_data.store_code
AND ratio.time_slot = real_data.time_slot
AND qty.dish_unicode = real_data.dish_unicode
AND qty.forecast_date = real_data.ds
LEFT JOIN (
    SELECT 
        store_code,dish_code,dish_name,dish_unicode,standard_con[0] as standard_code,standard_con[1] as standard_name,pos_store_id,store_name
    FROM (
        SELECT 
            store_code,dish_code,dish_name,dish_unicode,split(standard_con,'--') as standard_con,pos_store_id,store_name
        FROM (
            SELECT 
                store_code
                ,dish_code
                ,dish_name
                ,dish_unicode
                ,max(concat(standard_code,'--',standard_name)) as standard_con
                ,pos_store_id
                ,store_name
            FROM cmdm.dim_itm_dish a 
            WHERE ds = '${bizdate}'
            AND is_sale = 'Y'
            AND is_delete = 'N'
            GROUP BY 
                store_code
                ,dish_code
                ,dish_name
                ,dish_unicode
                ,pos_store_id
                ,store_name
            )a 
        )b 
    ) item
ON qty.store_code = item.store_code
AND qty.dish_unicode = item.dish_unicode
WHERE ratio.store_code in ('107515','101201','106664','105607','118235','105542','107434','115059','111849','102977','117648','119852')
AND (case 
        when ratio.store_code in ('107515','101201','106664','105607','118235','105542','107434','117648') 
            then item.dish_code in ('70001743','70002455','09010009','09010232','09010311','70001476','09030119','09010361','09040197','09060100')
        when ratio.store_code in ('115059','111849','102977') 
            then item.dish_code in ('70002045','10020025','10020031','09010358','09040051','09010311','70002338','14020218','70000906','10020027','10020473','10010049','10020071','10020041','10020021','10020043','10020029','70001206','10020053','09020442','03010013','09040432','03010019','03010023','70001476','10020073','09020029','09030119','70001171','10010025','10020035','10030307','70002455','09040041','09030035','10020061')
        when ratio.store_code in ('119852') 
            then item.dish_code in ('10010049','10020041','10030307','70002898','09020305','03010025','03010019','90000514','90000578')
    end )
;