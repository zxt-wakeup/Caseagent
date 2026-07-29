--odps sql 
--********************************************************************--
--创建时间:2025-02-20 00:20:12
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
with table1 as(
select replace(substr(col1_new,1,10),'-','') as col1_new,'X' as ind  lateral view explode(sequence(cast(TO_DATE(${todayhh}, 'yyyymmddhh') as DATETIME ),
    cast(TO_DATE(${today90hh}, 'yyyymmddhh') as DATETIME ), interval 1 DAY )) adTable as col1_new)
SELECT COLLECT_LIST(col1_new) as col1_new from table1;

--- 开货频率
drop table uat.intellgient_ordeing_order_freq;
set odps.sql.type.system.odps2 = true;
CREATE table uat.intellgient_ordeing_order_freq as
with table1 as(
select replace(substr(col1_new,1,10),'-','') as col1_new,'X' as ind  lateral view explode(sequence(cast(TO_DATE(${today}, 'yyyymmdd') as DATETIME ),
    cast(TO_DATE(${today90}, 'yyyymmdd') as DATETIME ), interval 1 DAY )) adTable as col1_new),
table2 as(
SELECT COLLECT_LIST(col1_new) as col1_new from (select cast(col1_new as string) from table1))
,
table3 as(
SELECT  data_id
        ,pos_store_id
        ,material_code
        ,order_date_source
        ,order_date
        ,etl_time
        ,(select col1_new from table2) as col1_new
FROM    alg_prd.ads_scm_order_freq_conf_df
WHERE   hs = '${todayhhreal}')
select pos_store_id
        ,material_code
        ,order_date_source
        ,order_date,consist_json_order_conf(order_date,col1_new) as order_freq from table3 a
        WHERE EXISTS (select 1 from alg_prd.ads_openstore_material_df b 
                    where b.ds = 2025030316 and a.material_code = b.material_code and a.pos_store_id = b.pos_store_id);

-- 菜品 inputDishStatus
--- {"dish_unicode":row["dish_unicode"],"is_sale":row["is_sale"],"is_delete":row["is_delete"]}
--- 如果存在在售菜品则保留该条，全部不可售，则一条数checkdf会使用。
--- 9点10分才开始
create table uat.intellgient_ordeing_dish_status as
with temp_json_data AS(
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
)
select a.store_code,b.pos_store_id,material_code,dish_status from temp_json_data2 a 
        left join(SELECT
                store_code,
                pos_store_id
                FROM cmdm.dim_pub_store_basic
                WHERE ds =MAX_PT('cmdm.dim_pub_store_basic')) b 
                on a.store_code=b.store_code
        WHERE EXISTS (select 1 from alg_prd.ads_openstore_material_df c 
                    where c.ds = 2025030316 and a.material_code = c.material_code and b.pos_store_id = c.pos_store_id);
---
---
select a.pos_store_id
        ,a.material_code,a.order_freq,b.json_data from uat.intellgient_ordeing_order_freq a 
    left JOIN uat.intellgient_ordeing_dish_status b 
    on a.pos_store_id=b.pos_store_id and a.material_code=b.material_code limit 10;
--- 完成
---inputData.inputInspectHoodStrategy
-- 核查兜底数据  空值处理、部分指标转float
select 
    pos_store_id,
    material_code,
    cast(avg_hight_dailysales as FLOAT ),
    cast(avg_low_dailysales as float),
    cast(max_qty as FLOAT),
    cast(open_num_today as float),
    cast(date_type_list as float) 
    ,max_qty_in AS max_30_in,
    recommend_abnormal_flag,
    recommend_diff,
    learning_about_humanity 
,inventory_y,order_real_json,order_real_rate,order_date_real_order
from alg_prd.src_algo_material_inspec_hood_df where ds= max_pt('alg_prd.src_algo_material_inspec_hood_df');

--- inputData.inputForecastFusion
select store_code,material_code,fc_list  
from alg_prd.ads_forecast_data_fusion_std_fix_di where ds='20250227';

---inputData.inputMaterialSale 物料销量
select a.material_code,store_code,stock_unit_code,avg_sale_7,avg_sale_14,b.safe_day 
    from (select * FROM alg_prd.dws_material_sale_df WHERE ds = MAX_PT('alg_prd.dws_material_sale_df')) a 
    JOIN alg_prd.ads_supply_scm_material_safe_day_view_df b 
    on a.material_code=b.material_code and a.ds=b.ds;

---inputData.inputMaterialSale 物料销量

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
WHERE   rn = 1;
  -- 移除冗余的GROUP BY


-- 历史推荐inputHistoryRecommend
SELECT 
    store_code, material_code
    ,to_json(map_agg(ds, CAST(nvl(real_order,0.0) AS STRING))) as recommend_list
    ,to_json(map_agg(ds, CAST(nvl(reduce_sale_out,0.0) AS STRING))) as sale_out_list
    FROM 
    alg_prd.ads_seal_stock_all_index_di
    WHERE 
    ds BETWEEN '${today_4}' and '${today}'
    GROUP BY store_code, material_code;

-- 库存数据 转float类型 inputData.inputInventoryFusion
---   
select 
        pos_store_id,material_code,
        material_unit,
        cast(inventory as flaot),
        trans_inventory,
        cast(out_sale as FLOAT ),
        cast(residue as FLOAT)
from alg_prd.src_algo_material_inventory_df 
where ds = ${today}
        and hs= (
        SELECT max(hs) 
        from alg_prd.src_algo_material_inventory_df 
        WHERE ds=${today});

--- 一个菜品对应的物料基本单位用量。11：20结束存在数据依赖问题
SELECT 
    a.material_code,(stock_usage * unit_molecule) / unit_denominator AS proportion
FROM
    (SELECT 
        b.material_code,b.stock_usage,b.stock_unit_code,b.dish_unicode
        ,ROW_NUMBER() OVER(PARTITION BY b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
    FROM 
        (SELECT 
            bom_relate_id,dish_code
            ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
        FROM 
            udi.src_aidish_pro_bom_area_df 
        WHERE
            ds = max_pt('udi.src_aidish_pro_bom_area_df') AND change_status = "1" AND dr ='N' AND channel_code = 'POS'
        ) a 
    INNER JOIN 
        (SELECT 
            bom_relate_id,materia_relate_id,material_code
            ,stock_usage,stock_unit_code,dish_unicode
        FROM 
            udi.src_aidish_pro_bom_stock_consume_df 
        WHERE 
            ds = max_pt('udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
        ) b
    ON  a.bom_relate_id = b.bom_relate_id
    AND a.rn = 1) a 
INNER JOIN
    (SELECT material_code,material_unit_code,unit_molecule,unit_denominator,material_base_unit_code 
        FROM alg_prd.dwd_jxc_scm_stock_material_unit_df 
        WHERE ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df')) b 
ON a.material_code = b.material_code
AND a.stock_unit_code = b.material_unit_code
WHERE rn1 = 1;


--- 试点物料可用日inputData.inputMaterialThawTime 物料维度数据很少，百来条
SELECT material_code,stockpile_type,thaw_time 
FROM alg_prd.src_algo_material_recommend_thaw_time_df 
WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_thaw_time_df');


--- inputMateriaInformation 兜底数据
select  store_code,material_code,is_rate_30,order_date_real_order,is_inventory_trust,is_short_article,order_count,order_details,unit_no 
from alg_prd.dwd_algo_material_strategy_optimize_di WHERE ds=MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di');

---
--- 成品菜订货规格
--- inputIkmsSpec(inputData):
---- 没有其它处理
SELECT 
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
        ON  a.busi_date = b.daytime;

---  inputMaterialManual  似乎没有用，早就不更新了已经 小表 下掉 没有用
---- 目标库存强配数据  
SELECT store_name,material_name,order_result as order_result_manual
FROM alg_prd.src_algo_material_recommend_manual_df
 WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_manual_df')
 AND status = 'Y' AND REPLACE(order_date,'/','') >= '${today}';

---inputData.inputMaterialPrioity  物料优先级  小表  尝试下掉，似乎没有用到
SELECT store_name AS shop_name,materia_relate_id,prioity_type,material_code,prioity 
FROM alg_prd.src_algo_material_recommend_prioity_df
WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_prioity_df');

--- 新品flag
--- #新品数据
--- class inputNewMaterialFlag(inputData): 1w条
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
WHERE ds = MAX_PT('alg_prd.dws_algo_new_material_sale_trend_df');

---
-- #果蔬短保策略黑名单  1条数据，保留黑名单数据，但不要拼接
-- class inputShortBlack(inputData):
SELECT material_code,1 AS short_black FROM alg_prd.src_algo_material_recommend_short_black_df
WHERE ds = MAX_PT('alg_prd.src_algo_material_recommend_short_black_df');

----
-- #直送品起订量数据 72条数据 数据量太小不拆
-- class inputMaterialMinQuantity(inputData):
--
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
GROUP BY shop_name;

--- 
-- # 抄码冻品最小起做量数据
-- class inputMaterialMinQty(inputData):
SELECT store_name as shop_name,material_code,spec as min_spec,unit as min_unit 
FROM  alg_prd.src_algo_material_recommend_min_qty_df WHERE ds = MAX_PT(' alg_prd.src_algo_material_recommend_min_qty_df');

--- 实时库存 inputData.inputRealInventory
SELECT a.shop_id            AS pos_store_id,
       a.material_code,
       a.available_stock    AS real_inventory,
       a.material_unit_code AS material_unit
  FROM alg_prd.dws_stock_goods_inventory_snapshot_hh_df a
 WHERE a.ds = MAX_PT('alg_prd.dws_stock_goods_inventory_snapshot_hh_df');


---
select version,status,COUNT(1) 
from alg_prd.ads_material_recommend_num_di where ds=20250304 GROUP BY version,status;

---
select COUNT(1) from(
select a.material_code,store_code,b.safe_day 
    from (select * FROM alg_prd.dws_material_sale_df WHERE ds = MAX_PT('alg_prd.dws_material_sale_df')) a 
    JOIN alg_prd.ads_supply_scm_material_safe_day_view_df b 
    on a.material_code=b.material_code and a.ds=b.ds GROUP BY a.material_code,store_code,b.safe_day);