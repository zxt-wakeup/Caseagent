--@exclude_input=argo_2.src_argo_mid_store_df
--@exclude_input=argo_2.src_seal_stock_scm_inventory_day_hf
--@exclude_input=argo_2.dwd_jxc_material_sales_abnormal_deviation_analysis_df
--@exclude_input=argo_2.dwd_stock_goods_inventory_snapshot_di
--@exclude_input=argo_2.dwd_jxc_material_sales_deviation_analysis_df
--@exclude_input=argo_2.dwd_algo_material_strategy_optimize_df
--@exclude_input=argo_2.dwd_seal_stock_extract_check_df_transfer
--@exclude_input=argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=argo_2.dwd_algo_theory_stock_df
--@exclude_input=alg_prd.ads_forecast_dish_sale_data_di
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--@exclude_input=argo_2_dev.dwd_jxc_material_sales_deviation_forecast_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-24 17:53:33
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间：2026-05-14    修改人：张文修     修改内容：新增字段（新增在途、取消在途）
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SET odps.sql.mapper.split.size=64;
set odps.stage.reducer.num=999;
set odps.service.mode=off;

set odps.stage.mapper.mem=4096;
set odps.stage.reducer.mem=4096;
set odps.stage.joiner.mem=4096;

SET odps.sql.performance.tuning=true;
SET odps.sql.adaptive.join.enabled=true;
SET odps.sql.skew.join=true;
SET odps.sql.reshuffle.dynamicpt=true;
SET odps.sql.skew.join.optimization=true;

WITH 
unit AS (
    SELECT 
        material_unit_code,material_unit_name,material_code,unit_denominator ,
        unit_molecule,material_base_unit_code,material_base_unit_name
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = '${bizdate}'
)
,available_stock AS (
    SELECT 
        a.pos_store_id,a.material_code,
        max(round((a.available_stock+nvl(b.real_ship_num_base,0)),4)) as available_stock
    FROM (
        SELECT 
            COALESCE(t1.pos_store_id, t2.shop_id) as pos_store_id,
            COALESCE(t1.material_code, t2.material_code) as material_code,
            CASE WHEN nvl(t1.available_stock,0) > 0 THEN t1.available_stock 
                WHEN nvl(t2.available_stock,0) > 0 THEN t2.available_stock
                ELSE 0 END as available_stock 
        FROM (
            SELECT pos_store_id,material_code,if(available_stock>0,available_stock,0) available_stock
            FROM (
                SELECT shop_id as pos_store_id,shop_name,material_code,material_name,change_amount,change_type,change_time
                    ,TO_CHAR(create_time,'yyyymmdd') AS change_date,surplus_available_stock,material_unit,material_unit_code
                    ,round((surplus_available_stock - nvl(seal_order_lock_inventory, 0) -nvl(refund_lock_inventory, 0)),3) as available_stock
                    ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY change_time DESC) AS rn
                FROM 
                    udi.src_chain_scm_material_change_record_hi
                WHERE ds ='${bizdate}'
                    and TO_CHAR(change_time,'yyyymmdd')='${bizdate}'
            )t WHERE rn=1  
        ) t1
        FULL OUTER JOIN (
            SELECT shop_id, material_code, available_stock
            FROM argo_2.src_seal_stock_scm_inventory_day_hf
            WHERE ds = concat('${today}','08') 
        ) t2 ON t1.pos_store_id = t2.shop_id AND t1.material_code = t2.material_code 
    )a 
    LEFT JOIN (
        SELECT 
            d.pos_store_id,b.sap_product_code as material_code
            ,sum(real_ship_num* unit_molecule/unit_denominator) AS real_ship_num_base
        FROM 
            (SELECT  
                order_code,customer_code,create_time,receiver_time,product_num,TO_CHAR(create_time,'yyyymmdd') AS create_day
            FROM udi.ods_supc_gyl_t_hi_order_hh_df 
            WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
                and TO_CHAR(receiver_time,'yyyymmdd')='${today}'
                -- and HOUR(receiver_time)>=8 
                and HOUR(receiver_time)<=${hour}
            and order_status <> 'cancel'
            GROUP BY order_code,customer_code,create_time,receiver_time,product_num
            ) a 
        INNER JOIN 
            (SELECT  
                order_code,sap_product_code,cast(real_ship_num as DOUBLE) as real_ship_num,unit_no
            FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
            WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
            and item_status <> 'cancel' and real_ship_num>0
            and TO_CHAR(last_modifier_time,'yyyymmdd')='${today}'
            GROUP BY order_code,sap_product_code,real_ship_num,unit_no
            ) b 
        ON a.order_code = b.order_code
        LEFT JOIN unit c on b.unit_no = c.material_unit_code and b.sap_product_code=c.material_code
        LEFT JOIN (
                SELECT  pos_store_id,customer_code
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            )d ON a.customer_code=d.customer_code
        -- LEFT JOIN (
        --     SELECT 
        --         a.shop_id,a.material_code,final_date, SUBSTR(ds,1,8) check_day
        --     FROM 
        --         argo_2.ads_algo_material_recommend_check_df a
        --     WHERE ds >= concat(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-7,'dd'),'yyyymmdd') ,'11')
        --     GROUP BY a.shop_id,a.material_code,final_date,SUBSTR(ds,1,8)
        -- )e ON d.pos_store_id=e.shop_id and b.sap_product_code=e.material_code and e.check_day=a.create_day
        GROUP BY d.pos_store_id,b.sap_product_code
    )b ON a.material_code=b.material_code AND a.pos_store_id=b.pos_store_id
    GROUP BY a.pos_store_id,a.material_code
)
,material_recommend AS (
    SELECT 
        a.data_id,a.shop_id,a.store_name,a.material_code,a.material_name,
        a.sell_num_avg_tomorrow,a.trans_inventory_today,
        a.parent_category_name,a.parent_category_id,a.sell_num_avg_sellday,
        a.category_name,a.category_id,a.material_base_unit_code,a.material_base_unit_name,open_unit_code,open_unit_name
        ,business_type,sell_num_avg_today,t_one_refer_order,t_set_refer_order,recent_ship_num,wastage
    FROM 
        argo_2.ads_algo_material_recommend_check_df a
    INNER JOIN (
        select pos_store_id,material_code,get_json_object(unit_no,'$.1') as open_unit_code,
            get_json_object(unit_name,'$.1') as open_unit_name
        from argo_2.dwd_algo_material_strategy_optimize_df
        where ds = MAX_PT('argo_2.dwd_algo_material_strategy_optimize_df') AND get_json_object(unit_no,'$.1') IS NOT NULL
    )b on a.shop_id=b.pos_store_id and a.material_code=b.material_code
    INNER JOIN (
        select DISTINCT store_name from argo_2.src_argo_mid_store_df where ds=MAX_PT('argo_2.src_argo_mid_store_df') and take_date <='${today}'
    )c ON a.store_name=c.store_name
    WHERE ds = concat('${today}','11') 
    and wastage='否'
)
---- 今日缺口
,today_gap as (
    -- SELECT 
    --     a.pos_store_id,a.shop_name,a.material_code,a.material_name,material_unit
    --     ,a.forecast_today_sales_quantity
    --     ,b.available_stock
    --     ,a.today_sales_quantity
    --     ,today_sales_ratio
    --     ,a.today_sales_growth_rate
    --     ,a.today_sales_quantity - a.history_avg_sales_quantity AS today_sales_change
    --     ,a.forecast_today_sales_quantity - b.available_stock AS today_gap
    -- FROM (
    --     SELECT *
    --     FROM argo_2.dwd_jxc_material_sales_deviation_analysis_df
    --     WHERE ds = '${todayhh}'
    -- )a 
    -- LEFT JOIN available_stock b ON a.pos_store_id = b.pos_store_id AND a.material_code = b.material_code

    SELECT a.shop_id as pos_store_id,a.material_code,a.material_name
        ,nvl(today_sales_quantity,0) AS today_sales_quantity
        ,nvl(forecast_today_sales_quantity,0) AS forecast_today_sales_quantity
        ,nvl(c.available_stock,0) AS available_stock
        ,nvl(today_sales_deviation_rate,0) AS today_sales_ratio
        ,nvl(today_sales_growth_rate,0) AS today_sales_growth_rate
        ,nvl(today_sales_change,0) AS today_sales_change
        ,nvl(forecast_today_sales_quantity,0) - nvl(c.available_stock,0) AS today_gap
    FROM material_recommend a
    LEFT JOIN 
    (
        select *
        from argo_2.dws_jxc_dish_material_sales_deviation_forecast_df
        where ds = '${todayhh}'
    ) b on a.shop_id = b.pos_store_id and a.material_code = b.material_code
    LEFT JOIN available_stock c ON a.shop_id = c.pos_store_id AND a.material_code = c.material_code
)

---- 明日缺口
,tomorrow_gap AS (
    SELECT shop_id,store_name,material_code,material_name,sell_num_avg_tomorrow,trans_inventory_today
        ,sell_num_avg_tomorrow-trans_inventory_today AS tomorrow_gap
    FROM 
        material_recommend
)
---- 菜品销量预测
,dish_sale_forecast AS (
    SELECT
        pos_store_id,
        material_code,
        biz_date,
        forecast_qty
    FROM (
        SELECT
            a.pos_store_id,
            a.material_code,
            a.biz_date,
            a.forecast_qty,
            ROW_NUMBER() OVER (
                PARTITION BY a.pos_store_id, a.material_code, a.biz_date
                ORDER BY a.forecast_qty DESC
            ) AS rn
        FROM argo_2.ads_forecast_dish_sale_data_df a
        WHERE a.ds = MAX_PT('argo_2.ads_forecast_dish_sale_data_df')
    ) t
    WHERE rn = 1
)

---- 销售日缺口
,sellday_gap AS (
    SELECT a.data_id,b.shop_id,b.store_name,b.material_code,b.material_name,recommend as recommend_base,
        recommend*unit_molecule/unit_denominator as recommend,
        c.final_date,d.forecast_qty  AS sellday_forecast_qty,
        (d.forecast_qty - recommend*unit_molecule/unit_denominator) AS sellday_gap
    FROM (
        select a.data_id,recommend,recommend_unit
        from argo_2.dwd_seal_stock_extract_check_df_transfer a 
        
        WHERE ds=MAX_PT('argo_2.dwd_seal_stock_extract_check_df_transfer')
    ) a 
    INNER JOIN material_recommend b ON a.data_id = b.data_id
    LEFT JOIN unit e on b.open_unit_code = e.material_unit_code and b.material_code=e.material_code
    INNER JOIN (
        select *
        from argo_2.dwd_algo_theory_stock_df
        WHERE ds=concat('${today}','11')
    ) c ON b.shop_id=c.pos_store_id and b.material_code=c.material_code
    INNER JOIN dish_sale_forecast d 
    ON d.pos_store_id=b.shop_id and b.material_code=d.material_code and c.final_date=d.biz_date
)
--- 异常情况产生量
,abnormal_gap AS (
    SELECT pos_store_id,material_code,total_abnormal_gap,gap_detail_json
    FROM argo_2.dwd_jxc_material_sales_abnormal_deviation_analysis_df
    WHERE ds='${todayhh}'
)
--- 今日11点至当前时点 新增在途、取消在途
,afternoon_trans_inventory_chg AS (
    SELECT 
        shop_id,
        material_code,
        SUM(onthewaynum_increase) AS onthewaynum_increase,
        SUM(onthewaynum_decrease) AS onthewaynum_decrease
    FROM argo_2.dwd_jxc_afternoon_trans_inventory_chg_hf
    WHERE ds='${todayhh}'
    GROUP BY shop_id, material_code
)
,total_gap as (
    SELECT 
        a.shop_id,
        a.store_name,
        a.material_code,
        a.material_name,
        a.parent_category_name,
        a.parent_category_id,
        a.category_name,a.category_id,
        recent_ship_num AS recent_order_quantity,
        nvl(b.today_gap,0) today_gap,
        nvl(b.today_sales_quantity,0) today_sales_quantity, 
        nvl(b.forecast_today_sales_quantity,0) forecast_today_sales_quantity,
        nvl(b.available_stock,0) today_available_stock,
        nvl(b.today_sales_ratio,0) today_sales_ratio,
        nvl(b.today_sales_growth_rate,0) today_sales_growth_rate,
        nvl(b.today_sales_change,0) today_sales_change,
        nvl(c.tomorrow_gap,0) tomorrow_gap,
        nvl(c.sell_num_avg_tomorrow,0) forecast_tomorrow_sales_quantity,
        nvl(c.trans_inventory_today,0) today_trans_inventory,
        nvl(d.sellday_gap,0) sellday_gap,
        nvl(d.sellday_forecast_qty,0) sellday_forecast_qty,
        nvl(d.recommend,0) today_recommend,
        nvl(e.total_abnormal_gap,0) total_abnormal_gap,
        nvl(e.gap_detail_json,0) total_abnormal_gap_detail_json,
        nvl(g.onthewaynum_increase,0) afternoon_increase_trans_inventory, 
        nvl(g.onthewaynum_decrease,0) afternoon_decrease_trans_inventory, 
        nvl(b.today_gap,0)+nvl(c.tomorrow_gap,0)+nvl(d.sellday_gap,0)+nvl(e.total_abnormal_gap,0)-nvl(g.onthewaynum_increase,0) AS total_gap,
        (nvl(b.today_gap,0)+nvl(c.tomorrow_gap,0)+nvl(d.sellday_gap,0)+nvl(e.total_abnormal_gap,0)-nvl(g.onthewaynum_increase,0))* unit_denominator/unit_molecule AS need_replenish_quantity_tmp,
        a.material_base_unit_code,
        f.material_base_unit_name,
        a.open_unit_code,
        f.material_unit_name,
        a.business_type,
        sell_num_avg_today,t_one_refer_order,t_set_refer_order
        ,unit_denominator,unit_molecule
    FROM material_recommend a 
    LEFT JOIN today_gap b ON a.shop_id=b.pos_store_id and a.material_code=b.material_code
    LEFT JOIN tomorrow_gap c ON a.shop_id=c.shop_id and a.material_code=c.material_code
    LEFT JOIN sellday_gap d ON a.shop_id=d.shop_id and a.material_code=d.material_code
    LEFT JOIN abnormal_gap e ON a.shop_id=e.pos_store_id and a.material_code=e.material_code
    LEFT JOIN unit f ON a.material_code=f.material_code and a.open_unit_code=f.material_unit_code
    LEFT JOIN afternoon_trans_inventory_chg g ON a.material_code=g.material_code and a.shop_id=g.shop_id
)
,need_replenish_quantity as (
    SELECT *,
        case 
            when parent_category_name in ('冷冻')  
                then if(need_replenish_quantity_tmp<1,CEIL(need_replenish_quantity_tmp),if(need_replenish_quantity_tmp<0.3,FLOOR(need_replenish_quantity_tmp),CEIL(need_replenish_quantity_tmp)))
            when parent_category_name in ('常温','底料','粮油干货')  
                then if(need_replenish_quantity_tmp<0.5,FLOOR(need_replenish_quantity_tmp),CEIL(need_replenish_quantity_tmp))
            else if(need_replenish_quantity_tmp<0.4, FLOOR(need_replenish_quantity_tmp),CEIL(need_replenish_quantity_tmp)) end need_replenish_quantity
    FROM total_gap
)

-- 融合消耗品预测
, need_replenish_quantity_all as (
    SELECT
        shop_id, store_name, material_code, material_name,
        parent_category_name, parent_category_id,
        category_name, category_id,
        CAST(recent_order_quantity AS DOUBLE) AS recent_order_quantity,
        CAST(today_gap AS DOUBLE) AS today_gap,
        CAST(today_sales_quantity AS DOUBLE) AS today_sales_quantity,
        CAST(forecast_today_sales_quantity AS DOUBLE) AS forecast_today_sales_quantity,
        CAST(today_available_stock AS DOUBLE) AS today_available_stock,
        CAST(today_sales_ratio AS DOUBLE) AS today_sales_ratio,
        CAST(today_sales_growth_rate AS DOUBLE) AS today_sales_growth_rate,
        CAST(today_sales_change AS DOUBLE) AS today_sales_change,
        CAST(tomorrow_gap AS DOUBLE) AS tomorrow_gap,
        CAST(forecast_tomorrow_sales_quantity AS DOUBLE) AS forecast_tomorrow_sales_quantity,
        CAST(today_trans_inventory AS DOUBLE) AS today_trans_inventory,
        CAST(sellday_gap AS DOUBLE) AS sellday_gap,
        CAST(sellday_forecast_qty AS DOUBLE) AS sellday_forecast_qty,
        CAST(today_recommend AS DOUBLE) AS today_recommend,
        CAST(total_abnormal_gap AS DOUBLE) AS total_abnormal_gap,
        CAST(total_abnormal_gap_detail_json AS STRING) AS total_abnormal_gap_detail_json,
        CAST(total_gap AS DOUBLE) AS total_gap,
        CAST(need_replenish_quantity AS DOUBLE) AS need_replenish_quantity,
        material_base_unit_code,
        open_unit_code AS recommendunit,
        business_type,
        CAST(sell_num_avg_today AS STRING) AS sell_num_avg_today,
        CAST(t_one_refer_order AS STRING) AS t_one_refer_order,
        CAST(t_set_refer_order AS STRING) AS t_set_refer_order,
        material_unit_name, material_base_unit_name,
        CAST(afternoon_increase_trans_inventory AS DOUBLE) AS afternoon_increase_trans_inventory,
        CAST(afternoon_decrease_trans_inventory AS DOUBLE) AS afternoon_decrease_trans_inventory
    FROM need_replenish_quantity
    UNION ALL
    SELECT
        shop_id, store_name, material_code, material_name,
        parent_category_name, parent_category_id,
        category_name, category_id, recent_order_quantity,
        today_gap, today_sales_quantity, forecast_today_sales_quantity,
        today_available_stock, today_sales_ratio, today_sales_growth_rate,
        today_sales_change, tomorrow_gap, forecast_tomorrow_sales_quantity,
        today_trans_inventory, sellday_gap, sellday_forecast_qty,
        today_recommend, total_abnormal_gap, total_abnormal_gap_detail_json,
        total_gap, need_replenish_quantity, material_base_unit_code,
        recommendunit,
        business_type, sell_num_avg_today, t_one_refer_order, t_set_refer_order,
        material_unit_name, material_base_unit_name,
        afternoon_increase_trans_inventory, afternoon_decrease_trans_inventory
    FROM argo_2.dws_jxc_secondary_replenishment_wastage_df
    WHERE ds = '${todayhh}'
)

--- 同一门店同一物料可能存在多条记录（不同单位），按照缺口数量最大原则去重，优先保留大单位
,need_replenish_quantity_dedup as (
    SELECT *
    FROM (
        SELECT
            a.*,
            ROW_NUMBER() OVER (
                PARTITION BY shop_id, material_code
                ORDER BY need_replenish_quantity DESC, total_gap DESC
            ) AS rn
        FROM need_replenish_quantity_all a
    ) t
    WHERE rn = 1
)

INSERT OVERWRITE TABLE argo_2.dws_jxc_secondary_replenishment_df PARTITION(ds='${todayhh}')
SELECT 
    '${today}' AS version,
    a.shop_id,
    a.store_name,
    a.material_code,
    a.material_name,
    a.parent_category_name,
    a.parent_category_id,
    a.category_name,a.category_id,
    recent_order_quantity,
    today_gap,
    today_sales_quantity, 
    forecast_today_sales_quantity,
    today_available_stock,
    today_sales_ratio,
    today_sales_growth_rate,
    today_sales_change,
    tomorrow_gap,
    forecast_tomorrow_sales_quantity,
    today_trans_inventory,
    sellday_gap,
    sellday_forecast_qty,
    today_recommend,
    total_abnormal_gap,
    total_abnormal_gap_detail_json,
    total_gap,
    need_replenish_quantity,
    material_base_unit_code,
    recommendunit,
    a.business_type,
    sell_num_avg_today
    ,t_one_refer_order
    ,t_set_refer_order,
    material_unit_name,
    material_base_unit_name,
    afternoon_increase_trans_inventory,
    afternoon_decrease_trans_inventory
FROM need_replenish_quantity_dedup a
;
