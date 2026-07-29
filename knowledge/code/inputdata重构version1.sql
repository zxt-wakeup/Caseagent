
-- drop table if exists uat.intellgient_ordeing_order_freq;
-- set odps.sql.type.system.odps2 = true;
-- CREATE table uat.intellgient_ordeing_order_freq as
-- with table1 as(
-- select replace(substr(col1_new,1,10),'-','') as col1_new,'X' as ind  lateral view explode(sequence(cast(TO_DATE(${today}, 'yyyymmdd') as DATETIME ),
--     cast(TO_DATE(${today90}, 'yyyymmdd') as DATETIME ), interval 1 DAY )) adTable as col1_new),
-- table2 as(
-- SELECT COLLECT_LIST(col1_new) as col1_new from (select cast(col1_new as string) from table1))
-- ,
-- table3 as(  --- 潜在的风险
-- SELECT  data_id
--         ,pos_store_id
--         ,material_code
--         ,order_date_source
--         ,order_date
--         ,etl_time
--         ,(select col1_new from table2) as col1_new
-- FROM    alg_prd.ads_scm_order_freq_conf_df
-- WHERE   hs = MAX_PT('alg_prd.ads_scm_order_freq_conf_df'))
-- select a.pos_store_id
--         ,c.store_code
--         ,c.store_name
--         ,a.material_code
--         ,order_date_source
--         ,order_date
--         ,consist_json_order_conf(order_date,col1_new) as order_freq
--         ,b.material_name
--         ,b.category_name
--         from table3 a
--         left join(SELECT
--                 store_code,
--                 pos_store_id,
--                 store_name
--                 FROM cmdm.dim_pub_store_basic
--                 WHERE ds =MAX_PT('cmdm.dim_pub_store_basic')) c 
--                 on a.pos_store_id=c.pos_store_id
--         inner join (select pos_store_id,material_code,shop_name,material_name,category_name from alg_prd.ads_openstore_material_df
--                     where ds = ${todayhh} GROUP BY pos_store_id,material_code,shop_name,material_name,category_name) b 
--                     on a.material_code = b.material_code and a.pos_store_id = b.pos_store_id;

-- -- 菜品 inputDishStatus
-- --- {"dish_unicode":row["dish_unicode"],"is_sale":row["is_sale"],"is_delete":row["is_delete"]}
-- --- 如果存在在售菜品则保留该条，全部不可售，则一条数checkdf会使用。
-- --- 9点10分才开始
-- SELECT COUNT(1) from uat.intellgient_ordeing_order_freq;

-- ---
-- drop table if EXISTS uat.intellgient_ordeing_dish_status;
-- create table uat.intellgient_ordeing_dish_status as
-- with temp_json_data AS(
-- SELECT
--     store_code,
--     material_code,
--         to_json(named_struct(
--             'dish_unicode', dish_unicode,
--             'is_sale', is_sale,
--             'is_delete', is_delete
--         )
--     ) AS json_data
-- FROM
--     (select * from alg_prd.dwd_dish_status_df WHERE ds =${bizdate}
--         and is_sale='Y' and is_delete='N')),
-- temp_json_data2 as (
--     select store_code,material_code,
--     to_json(named_struct('dish_status',
--         COLLECT_LIST(json_data)))
--         AS dish_status from temp_json_data GROUP BY store_code,material_code
-- )
-- select a.store_code,b.pos_store_id,material_code,dish_status from temp_json_data2 a 
--         left join(SELECT
--                 store_code,
--                 pos_store_id
--                 FROM cmdm.dim_pub_store_basic
--                 WHERE ds =MAX_PT('cmdm.dim_pub_store_basic')) b 
--                 on a.store_code=b.store_code
--         WHERE EXISTS (select 1 from alg_prd.ads_openstore_material_df c 
--                     where c.ds = ${todayhh} and a.material_code = c.material_code and b.pos_store_id = c.pos_store_id);

--
drop table if exists uat.intellgient_ordeing_version1;
create table uat.intellgient_ordeing_version1 as
with table1 as(
select replace(substr(col1_new,1,10),'-','') as col1_new,'X' as ind  lateral view explode(sequence(cast(TO_DATE(${today}, 'yyyymmdd') as DATETIME ),
    cast(TO_DATE(${today90}, 'yyyymmdd') as DATETIME ), interval 1 DAY )) adTable as col1_new),
table2 as(
SELECT COLLECT_LIST(col1_new) as col1_new from (select cast(col1_new as string) from table1))
,
table3 as(  --- 潜在的风险
SELECT  data_id
        ,pos_store_id
        ,material_code
        ,order_date_source
        ,order_date
        ,etl_time
        ,(select col1_new from table2) as col1_new
FROM    alg_prd.ads_scm_order_freq_conf_df
WHERE   hs = MAX_PT('alg_prd.ads_scm_order_freq_conf_df')),

intellgient_ordeing_order_freq as (
    select a.pos_store_id
        ,c.store_code
        ,c.store_name
        ,a.material_code
        ,order_date_source
        ,order_date
        ,consist_json_order_conf(order_date,col1_new) as order_freq
        ,b.material_name
        ,b.category_name
        from table3 a
        left join(SELECT
                store_code,
                pos_store_id,
                store_name
                FROM cmdm.dim_pub_store_basic
                WHERE ds =MAX_PT('cmdm.dim_pub_store_basic')) c 
                on a.pos_store_id=c.pos_store_id
        inner join (select pos_store_id,material_code,shop_name,material_name,category_name from alg_prd.ads_openstore_material_df
                    where ds = ${todayhh} GROUP BY pos_store_id,material_code,shop_name,material_name,category_name) b 
                    on a.material_code = b.material_code and a.pos_store_id = b.pos_store_id
),

inputInspectHoodStrategy AS (
    SELECT 
        pos_store_id,
        material_code,
        CAST(avg_hight_dailysales AS FLOAT) as avg_hight_dailysales,
        CAST(avg_low_dailysales AS FLOAT) as avg_low_dailysales,
        CAST(max_qty AS FLOAT) max_qty,
        CAST(open_num_today AS FLOAT) open_num_today,
        CAST(date_type_list AS FLOAT) date_type_list,
        max_qty_in AS max_30_in,
        recommend_abnormal_flag,
        recommend_diff,
        learning_about_humanity,
        inventory_y,
        order_real_json,
        order_real_rate,
        order_date_real_order
    FROM alg_prd.src_algo_material_inspec_hood_df 
    WHERE ds = MAX_PT('alg_prd.src_algo_material_inspec_hood_df')
),
temp_json_data AS(
SELECT
    store_code,
    material_code,
        to_json(named_struct(
            'dish_unicode', dish_unicode,
            'is_sale', is_sale,
            'is_delete', is_delete
        )
    ) AS json_data
FROM
    (select * from alg_prd.dwd_dish_status_df WHERE ds =${bizdate}
        and is_sale='Y' and is_delete='N')),
temp_json_data2 as (
    select store_code,material_code,
    to_json(named_struct('dish_status',
        COLLECT_LIST(json_data)))
        AS dish_status from temp_json_data GROUP BY store_code,material_code
),
intellgient_ordeing_dish_status as
(
  select a.store_code,b.pos_store_id,material_code,dish_status from temp_json_data2 a 
        left join(SELECT
                store_code,
                pos_store_id
                FROM cmdm.dim_pub_store_basic
                WHERE ds =MAX_PT('cmdm.dim_pub_store_basic')) b 
                on a.store_code=b.store_code
        WHERE EXISTS (select 1 from alg_prd.ads_openstore_material_df c 
                    where c.ds = ${todayhh} and a.material_code = c.material_code and b.pos_store_id = c.pos_store_id)  
),
inputForecastFusion AS (
    SELECT 
        store_code,
        material_code,
        fc_list  
    FROM alg_prd.ads_forecast_data_fusion_std_fix_di 
    WHERE ds = ${today}
),

inputMaterialSale AS (
SELECT  store_code
        ,material_code
        ,safe_day
        ,TO_JSON(
                NAMED_STRUCT('stock_unit_code',stock_unit_code,
                             'avg_sale_7',avg_sale_7,
                             'avg_sale_14',avg_sale_14)
        ) AS material_sale
FROM    (
            SELECT  a.material_code,store_code,stock_unit_code,avg_sale_7,avg_sale_14,b.safe_day
                    ,ROW_NUMBER() OVER (PARTITION BY a.material_code,a.store_code,b.safe_day ORDER BY a.avg_sale_7 DESC,
a.avg_sale_14 DESC) AS rn
            FROM    (
                        SELECT  
                                material_code,
                                store_code,
                                stock_unit_code,
                                avg_sale_7,
                                avg_sale_14,
                                ds
                        FROM    alg_prd.dws_material_sale_df
                        WHERE   ds = MAX_PT('alg_prd.dws_material_sale_df') 
                        GROUP BY material_code,store_code,stock_unit_code,avg_sale_7,avg_sale_14,ds
                    ) a
            JOIN    alg_prd.ads_supply_scm_material_safe_day_view_df b
            ON      a.material_code = b.material_code
            AND     a.ds = b.ds
        ) tmp
WHERE   rn = 1
),

inputHistoryRecommend AS (
    SELECT 
        store_code, 
        material_code,
        TO_JSON(MAP_AGG(ds, CAST(NVL(real_order,0.0) AS STRING))) AS recommend_list,
        TO_JSON(MAP_AGG(ds, CAST(NVL(reduce_sale_out,0.0) AS STRING))) AS sale_out_list
    FROM alg_prd.ads_seal_stock_all_index_di
    WHERE ds BETWEEN '${today_4}' AND '${today}'
    GROUP BY store_code, material_code
),

inputInventoryFusion AS (
    SELECT 
        pos_store_id,
        material_code,
        material_unit,
        CAST(inventory AS FLOAT) AS inventory,
        trans_inventory,
        CAST(out_sale AS FLOAT) AS out_sale,
        CAST(residue AS FLOAT) AS residue
    FROM alg_prd.src_algo_material_inventory_df 
    WHERE ds = ${today}
    AND hs = (SELECT MAX(hs) FROM alg_prd.src_algo_material_inventory_df WHERE ds = ${today})
),

materialProportion AS (
    SELECT 
        a.material_code,
        (stock_usage * unit_molecule) / unit_denominator AS proportion
    FROM (
        SELECT 
            b.material_code,
            b.stock_usage,
            b.stock_unit_code,
            ROW_NUMBER() OVER(PARTITION BY b.material_code ORDER BY CAST(b.stock_usage AS INT) DESC) rn1
        FROM (
            SELECT 
                bom_relate_id,
                dish_code,
                ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
            FROM udi.src_aidish_pro_bom_area_df 
            WHERE ds = MAX_PT('udi.src_aidish_pro_bom_area_df') 
            AND change_status = "1" 
            AND dr = 'N' 
            AND channel_code = 'POS'
        ) a 
        INNER JOIN (
            SELECT 
                bom_relate_id,
                materia_relate_id,
                material_code,
                stock_usage,
                stock_unit_code,
                dish_unicode
            FROM udi.src_aidish_pro_bom_stock_consume_df 
            WHERE ds = MAX_PT('udi.src_aidish_pro_bom_stock_consume_df') 
            AND status = 'Y' 
            AND dr = 'N'
        ) b
        ON a.bom_relate_id = b.bom_relate_id
        AND a.rn = 1
    ) a 
    INNER JOIN (
        SELECT 
            material_code,
            material_unit_code,
            unit_molecule,
            unit_denominator
        FROM alg_prd.dwd_jxc_scm_stock_material_unit_df 
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) b 
    ON a.material_code = b.material_code
    AND a.stock_unit_code = b.material_unit_code
    WHERE rn1 = 1
),

inputMaterialThawTime AS (
    SELECT 
        material_code,
        stockpile_type,
        thaw_time 
    FROM alg_prd.src_algo_material_recommend_thaw_time_df 
    WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_thaw_time_df')
),

inputMateriaInformation AS (
    SELECT  
        store_code,
        material_code,
        is_rate_30,
        order_date_real_order,
        is_inventory_trust,
        is_short_article,
        order_count,
        order_details,
        unit_no 
    FROM alg_prd.dwd_algo_material_strategy_optimize_di 
    WHERE ds = MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di')
),
--- 成品菜订货规格
--- inputIkmsSpec(inputData):
---- 没有其它处理
ikms as (SELECT 
        shop_code AS store_code
        ,material_code
        ,busi_date
        ,CASE WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) AND day_weather LIKE '%雨%' THEN rain_1_4
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) AND day_weather NOT LIKE '%雨%' THEN n_rain_1_4
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4,5,6) AND day_weather LIKE '%雨%' THEN rain_5_7
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4,5,6) AND day_weather NOT LIKE '%雨%' THEN n_rain_5_7
            ELSE 0
            END AS qty_add
        ,CASE WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) THEN week1_4_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4) THEN week_5_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (5) THEN week_6_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (6) THEN week_7_ratio
            ELSE 0
            END AS up_ratio
        ,moq
        FROM 
            (SELECT 
                shop_code,standard_code,rain_1_4,rain_5_7,n_rain_1_4,n_rain_5_7
                ,TO_CHAR(DATEADD(GETDATE(),2,'dd'),'yyyymmdd') AS busi_date
                ,week1_4_ratio,week_5_ratio,week_6_ratio,week_7_ratio,moq,material_code
                FROM udi.src_ikms_takeaway_forecast_df
            WHERE ds = MAX_PT ('udi.src_ikms_takeaway_forecast_df')
            ) a 
        LEFT JOIN 
            (SELECT
                area,daytime,day_weather
            FROM alg_prd.ods_future_weather_info_di
            WHERE ds = MAX_PT ('alg_prd.ods_future_weather_info_di')
            AND area = '海淀'
            ) b  
        ON  a.busi_date = b.daytime),

---  inputMaterialManual  似乎没有用，早就不更新了已经 小表 下掉 没有用 
---- 目标库存强配数据 
materialManual AS (
SELECT store_name,material_name,order_result as order_result_manual
FROM alg_prd.src_algo_material_recommend_manual_df
 WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_manual_df')
 AND status = 'Y' AND REPLACE(order_date,'/','') >= '${today}'),

--- inputData.inputMaterialPrioity  
--- 物料优先级  小表  尝试下掉，似乎没有用到 4条
materialPrioity AS (
SELECT store_name AS shop_name,materia_relate_id,prioity_type,material_code,prioity 
FROM alg_prd.src_algo_material_recommend_prioity_df
WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_prioity_df')),

--- 新品flag
--- #新品数据
--- class inputNewMaterialFlag(inputData): 1w条
materialflag as (
SELECT 
  pos_store_id,
  material_code,
  is_type AS new_material_flag,  -- 字段重命名
  TO_JSON(
    NAMED_STRUCT(
      'new_material_flag', is_type,
      'sale_quantity', sale_quantity,
      'rate', rate
    )
  ) AS new_material_json
FROM alg_prd.dws_algo_new_material_sale_trend_df
WHERE ds = MAX_PT('alg_prd.dws_algo_new_material_sale_trend_df')),

---
-- #果蔬短保策略黑名单  1条数据，保留黑名单数据，但不要拼接  -- 似乎没有用 可以去掉了
-- class inputShortBlack(inputData):
shortBlack as (
SELECT material_code,1 AS short_black FROM alg_prd.src_algo_material_recommend_short_black_df
WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_short_black_df')),
----
-- #直送品起订量数据 72条数据 数据量太小不拆
-- class inputMaterialMinQuantity(inputData):
--
materialMinQuantity as (
SELECT 
  shop_name,
  TO_JSON(
    NAMED_STRUCT(
      'supplier', COLLECT_LIST(
        NAMED_STRUCT(
          'supplier', supplier,
          'material_code', material_code,
          'source_code', source_code,
          'min_quantity', min_quantity
        )
      )
    )
  ) AS supplier
FROM (
  SELECT 
    store_name AS shop_name,
    supplier,
    material_name AS material_code,
    sourceCode AS source_code,
    min_quantity
  FROM alg_prd.src_algo_material_min_quantity_df
  WHERE ds = MAX_PT('alg_prd.src_algo_material_min_quantity_df')
) tmp
GROUP BY shop_name),

--- 
-- # 抄码冻品最小起做量数据
-- class inputMaterialMinQty(inputData):
materialMinQty as (
SELECT store_name as shop_name,material_code,spec as min_spec,unit as min_unit 
FROM  alg_prd.src_algo_material_recommend_min_qty_df WHERE ds = MAX_PT(' alg_prd.src_algo_material_recommend_min_qty_df')),

--- 实时库存 inputData.inputRealInventory
realInventory AS (
SELECT a.shop_id            AS pos_store_id,
       a.material_code,
       a.available_stock    AS real_inventory,
       a.material_unit_code AS material_unit
  FROM alg_prd.dws_stock_goods_inventory_snapshot_hh_df a
 WHERE a.ds = MAX_PT('alg_prd.dws_stock_goods_inventory_snapshot_hh_df')),
--- SELECT shop_name,category_name,1 AS cutoff_flag FROM "+table+" WHERE ds = MAX_PT('"+table+"')"
-- CUtoff
cutoff as (
SELECT shop_name,category_name,1 AS cutoff_flag FROM alg_prd.src_algo_material_recommend_cutoff_df
WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df'))

-- 主查询整合
SELECT 
    a.pos_store_id AS pos_store_id, -- 
    a.store_code AS store_code, --
    a.material_code,
    a.order_freq,
    b.dish_status,
    c.avg_hight_dailysales,
    c.avg_low_dailysales,
    c.max_qty,
    c.open_num_today,
    c.date_type_list,
    c.max_30_in,
    c.recommend_abnormal_flag,
    c.recommend_diff,
    c.learning_about_humanity,
    c.inventory_y,
    c.order_real_json,
    c.order_real_rate,
    c.order_date_real_order,

    d.fc_list,

    e.material_sale,
    e.safe_day,
    
    f.recommend_list,
    f.sale_out_list,

    g.inventory,
    g.material_unit as material_unit_x,
    g.trans_inventory,
    g.out_sale,
    g.residue,

    h.proportion,

    i.stockpile_type,
    i.thaw_time,

    j.is_rate_30,
    j.order_date_real_order as order_date_real_order_11add,
    j.is_inventory_trust,
    j.is_short_article,
    j.order_count,
    j.order_details,
    j.unit_no,
    ikms.busi_date,
    ikms.qty_add,
    ikms.up_ratio,
    ikms.moq,
    mm.order_result_manual,

    mf.new_material_flag,
    mf.new_material_json,

    shortBlack.short_black,
    
    materialMinQuantity.supplier,

    mmin.min_spec,
    mmin.min_unit,

    real_inventory.real_inventory,
    real_inventory.material_unit as material_unit_y,
    
    cutoff.cutoff_flag
    
FROM intellgient_ordeing_order_freq a  -- 1
LEFT JOIN intellgient_ordeing_dish_status b -- 1 
    ON a.pos_store_id = b.pos_store_id 
    AND a.material_code = b.material_code
LEFT JOIN inputInspectHoodStrategy c  --1
    ON a.pos_store_id = c.pos_store_id 
    AND a.material_code = c.material_code
LEFT JOIN inputForecastFusion d  --1
    ON a.store_code = d.store_code 
    AND a.material_code = d.material_code
LEFT JOIN inputMaterialSale e 
    ON a.store_code = e.store_code 
    AND a.material_code = e.material_code
LEFT JOIN inputHistoryRecommend f 
    ON a.store_code = f.store_code 
    AND a.material_code = f.material_code
LEFT JOIN inputInventoryFusion g   ---1
    ON a.pos_store_id = g.pos_store_id 
    AND a.material_code = g.material_code
LEFT JOIN materialProportion h  -- 1
    ON a.material_code = h.material_code
LEFT JOIN inputMaterialThawTime i  --1
    ON a.material_code = i.material_code
LEFT JOIN inputMateriaInformation j  --1
    ON a.store_code = j.store_code 
    AND a.material_code = j.material_code
left join ikms ikms --1
        ON a.store_code = ikms.store_code 
    AND a.material_code = ikms.material_code
left join materialManual mm --2
    on a.store_name = mm.store_name
    and a.material_name = mm.material_name
left join materialflag mf
    on a.pos_store_id=mf.pos_store_id
    and a.material_code = mf.material_code
left JOIN shortBlack
    on a.material_code = shortBlack.material_code
left join materialMinQuantity
    on a.store_name = materialMinQuantity.shop_name
left JOIN materialMinQty mmin
    on a.store_name = mmin.shop_name
    and a.material_code = mmin.material_code
left join realInventory real_inventory
    on a.pos_store_id = real_inventory.pos_store_id
    and a.material_code = real_inventory.material_code
left join cutoff
    on a.store_name = cutoff.shop_name
    and a.category_name = cutoff.category_name
;


-- ---
select COUNT(1) from  uat.intellgient_ordeing_version1;

-- ---
-- select COUNT(1) from 
--     (select pos_store_id,material_code,shop_name,material_name,category_name from alg_prd.ads_openstore_material_df
--                     where ds = ${todayhh} GROUP BY pos_store_id,material_code,shop_name,material_name,category_name);


-- ---

-- ---
-- select version,status,COUNT(1) from alg_prd.ads_material_recommend_num_di where ds=20250305 GROUP BY version,status;
-- ---
-- select version,avg(recommendnum) from alg_prd.ads_material_recommend_num_di where ds=20250305 GROUP BY version;
-- ---
-- select VERSION ,COUNT(1) from alg_prd.ads_material_recommend_num_di where ds=20250305 GROUP BY version;