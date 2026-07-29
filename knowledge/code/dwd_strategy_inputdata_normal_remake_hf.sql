--odps sql 
--********************************************************************--
--create time:2025-10-10 15:03:51
--********************************************************************--

-- 智能开货店物料主数据
WITH table1 as (
SELECT
    a.pos_store_id,
    a.store_code,
    d.store_old_code,
    store_name,
    sale_status as store_status_code,
    a.material_code,
    a.material_name,
    b.material_base_unit_code,
    c.unit_name AS material_base_unit_name,
    category_id,
    category_name,
    parent_category_id,
    parent_category_name,
    stock_days,
    work_time,
    city_name,
    sap_store_id,
    safe_day,
    order_date_source,
    order_date,
    spec
 FROM argo_2.dwd_jxc_store_material_base_df a

 LEFT JOIN 
(
    select * from argo_2.src_jxc_scm_material_unit_conversion_df
 where ds = MAX_PT('argo_2.src_jxc_scm_material_unit_conversion_df')
 ) as b
-- seal_stock.scm_material_unit_conversion Z
ON      a.material_code = b.material_code
LEFT JOIN 
(
    select unit_code,max(unit_name) as unit_name from argo_2.src_jxc_scm_unit_df
where ds = MAX_PT('argo_2.src_jxc_scm_unit_df')
GROUP BY unit_code
) as c
ON      b.material_base_unit_code = c.unit_code
left join (
    select pos_store_id,store_code,store_old_code
    from argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
) d
on a.pos_store_id = d.pos_store_id
 WHERE a.ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df') 
 GROUP BY a.pos_store_id,
    a.store_code,
    d.store_old_code,
    store_name,
    sale_status,
    a.material_code,
    a.material_name,
    b.material_base_unit_code,
    c.unit_name,
    category_id,
    category_name,
    parent_category_id,
    parent_category_name,
    stock_days,
    work_time,
    city_name,
    sap_store_id,
    spec,
    safe_day,
    order_date_source,
    order_date
  )
,
company as(
SELECT sap_code AS sap_store_id,to_json(named_struct('leading_time',arrival_period)) AS logistic 
FROM udi.src_gyl_t_base_organization_df where ds=MAX_PT('udi.src_gyl_t_base_organization_df'))
,
bomimf as (
SELECT a.material_code,a.material_base_unit_code,a.material_base_unit_name,b.unit_name,a.material_unit_code,a.unit_denominator,a.unit_molecule 
FROM argo_2.src_jxc_scm_material_unit_conversion_df a 
left join  argo_2.src_jxc_scm_unit_df  b 
on a.material_unit_code = b.unit_code
where EXISTS (select 1 from 
                (select material_code from argo_2.dwd_jxc_store_material_base_df
                    where ds='${todayhh}' GROUP BY material_code) 
            where material_code = a.material_code) and 
                    a.ds=MAX_PT('argo_2.src_jxc_scm_material_unit_conversion_df') 
                    and b.ds=MAX_PT('argo_2.src_jxc_scm_unit_df')),
bom as (
    select material_code
    ,to_json(MAP_AGG(material_unit_code,
                NAMED_STRUCT('material_base_unit_code',material_base_unit_code,'unit_name',unit_name,'unit_denominator',unit_denominator,'unit_molecule',unit_molecule) 
)) as bom
    from bomimf group by material_code
)
,expired_data as (
    select a.pos_store_id,a.material_code,
        if(b.material_code is not null,t_minus1_expired_num+t_expired_base_unit_num+t1_expired_base_unit_num,t_minus1_expired_num+t_expired_base_unit_num) expired_base_unit_num,
        if(b.material_code is not null,d_yesterday_expired_base_unit_num+d_t_expired_base_unit_num+d_t1_expired_base_unit_num,d_yesterday_expired_base_unit_num+d_t_expired_base_unit_num) d_expired_base_unit_num
    from argo_2.dwd_jxc_ultra_short_shelf_life_df a
    left join argo_2.dwd_jxc_cutoff_material_deal_df b
    on a.pos_store_id = b.pos_store_id and a.material_code = b.material_code
        and b.ds = max_pt('argo_2.dwd_jxc_cutoff_material_deal_df')
    where a.ds = max_pt('argo_2.dwd_jxc_ultra_short_shelf_life_df')
)

,
receive as (
    select a.pos_store_id,store_name,a.material_code,receive,sell,recommend_list,sale_out_list,
        case 
            when inventory - nvl(b.expired_base_unit_num,0.0) < 0 then 0
            else inventory - nvl(b.expired_base_unit_num,0.0)
        end as inventory,
        material_unit as material_unit_x,
        trans_inventory,out_sale,residue
    from argo_2.dwd_jxc_sale_stock_change_base_hf a
    left join expired_data b
  on a.pos_store_id = b.pos_store_id
  and a.material_code = b.material_code
    where ds= MAX_PT('argo_2.dwd_jxc_sale_stock_change_base_hf')
)
,
fc_list AS (
    SELECT 
        pos_store_id,
        material_code,
        fc_list  
    FROM argo_2.ads_forecast_data_fusion_std_fix_df 
    WHERE ds = MAX_PT('argo_2.ads_forecast_data_fusion_std_fix_df')
),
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
        ON  a.busi_date = b.daytime
        )
,realInventory AS (
SELECT a.pos_store_id,
       a.material_code,
        CASE 
           WHEN a.available_stock - nvl(b.d_expired_base_unit_num,0.0) < 0 THEN 0
           ELSE a.available_stock - nvl(b.d_expired_base_unit_num,0.0)
       END AS real_inventory,
       a.material_unit_code AS material_unit_y
  FROM argo_2.dwd_stock_goods_inventory_snapshot_di a
  left join expired_data b
  on a.pos_store_id = b.pos_store_id
  and a.material_code = b.material_code
 WHERE a.ds = MAX_PT('argo_2.dwd_stock_goods_inventory_snapshot_di')
 ),

materialInformation as (
    select        
        pos_store_id,
        material_code,
        is_rate_30,
        order_date_real_order,  -- 订货日实际下单
        is_inventory_trust,  --库存是否可信（1.上次盘点天数<安全库存天数， 或 2.（库存>3*七日均销 且 昨日下单>七日均销） ）
        is_short_article,
        order_count,
        order_details,
        unit_no 
 from argo_2.dwd_algo_material_strategy_optimize_df
 WHERE ds = MAX_PT('argo_2.dwd_algo_material_strategy_optimize_df')

)
,
dish_status as
(
  select  
        store_code,
        material_code,
        json_data as dish_status,
        pos_store_id
        FROM argo_2.dwd_dish_data_aggregate_df a 
                WHERE  ds='${today}' 
                 and EXISTS (select 1 from argo_2.dwd_jxc_store_material_base_df  c 
                             where c.ds = '${todayhh}' and a.material_code = c.material_code and a.pos_store_id = c.pos_store_id)  
)
,
materialIputhood as (
    SELECT
  pos_store_id,
  material_code,
  avg_hight_dailysales,
  avg_low_dailysales,
  max_qty,
  open_num_today,
  date_type_list,
  max_qty_in,
  recommend_abnormal_flag,
  recommend_diff,
  max(learning_about_humanity) as learning_about_humanity,
  inventory_y,     
  order_real_json,
  order_real_rate,
  order_date_real_order    --门店常用订货数
 FROM argo_2.dwd_algo_material_inspec_hood_df
 WHERE ds = MAX_PT('argo_2.dwd_algo_material_inspec_hood_df')
 GROUP BY   pos_store_id,
  material_code,
  avg_hight_dailysales,
  avg_low_dailysales,
  max_qty,
  open_num_today,
  date_type_list,
  max_qty_in,
  recommend_abnormal_flag,
  recommend_diff,
  inventory_y,     
  order_real_json,
  order_real_rate,
  order_date_real_order 
)
,
materialSale as (
    SELECT
  pos_store_id,
  store_code,
  store_name,
  material_code,
  material_sale,
  new_material_flag,
  new_material_json
 FROM argo_2.dwd_jxc_store_material_sale_data_df
 WHERE ds = MAX_PT('argo_2.dwd_jxc_store_material_sale_data_df')
 GROUP BY pos_store_id,
  store_code,
  store_name,
  material_code,
  material_sale,
  new_material_flag,
  new_material_json
)

-- ,
-- materialflag as (
-- SELECT 
--   pos_store_id,
--   material_code,
--   is_type AS new_material_flag,  -- 字段重命名
--   TO_JSON(
--     NAMED_STRUCT(
--       'new_material_flag', is_type,
--       'sale_quantity', sale_quantity,
--       'rate', rate
--     )
--   ) AS new_material_json
-- FROM argo_2.dws_algo_new_material_sale_trend_df
-- WHERE ds = MAX_PT('argo_2.dws_algo_new_material_sale_trend_df')

-- )
,
proportion as (
SELECT 
        a.material_code,
        (stock_usage * unit_molecule) / unit_denominator AS proportion
    FROM (
        SELECT 
            b.material_code,
            b.stock_usage,
            b.stock_unit_code,
            ROW_NUMBER() OVER(PARTITION BY b.material_code ORDER BY CAST(b.stock_usage AS double) DESC) rn1
        FROM (
            SELECT 
                bom_relate_id,
                dish_code,
                ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC,bom_sort desc) rn 
            FROM udi.src_aidish_pro_bom_area_df 
            WHERE ds = MAX_PT('udi.src_aidish_pro_bom_area_df') 
            AND change_status = "1" 
            AND dr = 'N' 
            AND channel_code IN ('SFWM','POS','315')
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
        FROM argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) b 
    ON a.material_code = b.material_code
    AND a.stock_unit_code = b.material_unit_code
    WHERE rn1 = 1
)
,
frozenlogic as (
SELECT
  shopid,
  material_code,
  store_code,
  today_refer_order_sum,
  recommendnum,
  hecha_group,
  ds
 FROM argo_2.ads_frozen_under_logic_order_df
 WHERE ds = MAX_PT('argo_2.ads_frozen_under_logic_order_df') 
)
,
daydiff1 as (
    SELECT
  shop_id,
  store_code,
  material_code,
  day_diff,
  --onthewaynum
  IF(parent_category_name IN ('火锅底料','常温','冷冻','粮油干货'),onthewaynum,'0') AS onthewaynum
 FROM argo_2.dws_chain_algo_next_frequency_forecast_df
 WHERE ds = MAX_PT('argo_2.dws_chain_algo_next_frequency_forecast_df')
)
,
daydiff2 as (
    SELECT
  pos_store_id,
  material_code,
  day_diff
 FROM argo_2.dws_algo_day_diff_df
 WHERE ds = MAX_PT('argo_2.dws_algo_day_diff_df')
)
,
newfruit as (
    SELECT
  store_code,
  pos_store_id,
  material_code,
  ord_way,
  order_type,
  spec_order_unit,
  target_inventory,
  base_recommend1,
  base_recommend_count,
  his_recommend,
  his_recommend_count
 FROM argo_2.dwd_algo_fruit_vegetable_new_df
 WHERE ds =  MAX_PT('argo_2.dwd_algo_fruit_vegetable_new_df')
)
,
yeterSales as (
    SELECT
  pos_store_id,
  store_name,
  material_code,
  high_hist_sales,
  low_hist_sales,
  max_sales
 FROM argo_2.dwd_jxc_store_material_yesterday_sales_df
 WHERE ds = MAX_PT('argo_2.dwd_jxc_store_material_yesterday_sales_df')
)
,clutter AS (
    select a.shop_id,a.material_code,final_inventory,
        case 
            when sales_inventory - nvl(b.expired_base_unit_num,0.0) < 0 then 0
            else sales_inventory - nvl(b.expired_base_unit_num,0.0)
        end as sales_inventory,
        re_low_table2,re_top_table2
    from (
        SELECT shop_id,material_code,MAX(final_inventory) AS final_inventory
        ,MAX(sales_inventory) AS sales_inventory,MAX(re_low_table2) AS re_low_table2
        ,MAX(re_top_table2) AS re_top_table2
        FROM argo_2.dwd_small_start_inventory_df
        WHERE ds='${today}'
        GROUP BY shop_id,material_code
    ) a
    left join expired_data b
  on a.shop_id = b.pos_store_id
  and a.material_code = b.material_code
)

INSERT OVERWRITE TABLE argo_2.dwd_strategy_inputdata_normal_remake_hf PARTITION(ds='${todayhh}')
select 
    a.pos_store_id,
    a.store_code,
    a.store_old_code,
    a.store_name,
    cast(a.store_status_code as double) as store_status_code,
    a.material_code,
    a.material_name,
    a.material_base_unit_code,
    a.material_base_unit_name,
    a.category_id,
    nvl(a.category_name,'Null') as category_name,
    nvl(a.parent_category_id,'Null') as parent_category_id,
    nvl(a.parent_category_name,'Null') as parent_category_name,
    cast(a.stock_days as bigint) as stock_days,
    cast(a.work_time as DOUBLE) as work_time,
    a.city_name,
    a.sap_store_id
    ,COALESCE(a.spec, '{}') AS spec
    ,COALESCE(a.safe_day, 7) AS safe_day
    
    ,COALESCE(company.logistic, '{"leading_time":1}') AS logistic    --交期

    ,COALESCE(bom.bom, '{}') AS bom                                  --物料bom

    ,COALESCE(receive.receive, 0) AS receive                         --今日八点之后入库
    ,COALESCE(receive.sell, 0) AS sell                               --今日八点之后出库
    ,COALESCE(receive.recommend_list, '{}') AS recommend_list        --过去四天实际下单
    ,COALESCE(receive.sale_out_list, '{}') AS sale_out_list          --过去四天销售出库
    ,cast(COALESCE(receive.inventory, 0) as float) as inventor       --库存快照，8/12点库存
    ,COALESCE(receive.material_unit_x, '') AS material_unit_x        --库存单位
    ,COALESCE(receive.trans_inventory, '{}') AS trans_inventory      -- 在途库存信息json,包含可替换物料集
    ,cast(COALESCE(receive.out_sale, 0) as float) AS out_sale        -- 昨日8:00-今日8:00出库销量
    ,cast(COALESCE(receive.residue, 0) as float) AS residue          -- 剩余库存

    ,nvl(f1.fc_list, '{}') AS fc_list
    
    ,nvl(i1.busi_date,i2.busi_date) as busi_date
    ,cast(COALESCE(nvl(i1.qty_add,i2.qty_add), 0) as DOUBLE) AS qty_add
    ,COALESCE(nvl(i1.up_ratio,i2.up_ratio), 0) AS up_ratio
    ,cast(COALESCE(nvl(i1.moq,i2.moq), 1) as double) AS moq

    ,COALESCE(realInventory.real_inventory, 0) AS real_inventory          --11点实时库存
    ,realInventory.material_unit_y                                        --实时库存单位

    ,materialInformation.is_rate_30          -- 历史一个月采纳
    ,materialInformation.order_date_real_order as order_date_real_order_11add --订货日实际下单
    ,materialInformation.is_inventory_trust --库存是否可信（1.上次盘点天数<安全库存天数， 或 2.（库存>3*七日均销 且 昨日下单>七日均销） ）短保品兜底
    ,materialInformation.is_short_article   --是否超短保品
    ,materialInformation.order_count        --历史一个月高频下单数量
    ,materialInformation.order_details      --历史一个月下单明细
    ,materialInformation.unit_no            --门店近期开货单位编码

    ,COALESCE(dish_status.dish_status, '{}') AS dish_status

    ,COALESCE(NVL(clutter.re_top_table2,materialIputhood.avg_hight_dailysales), 0.1) AS avg_hight_dailysales
    ,COALESCE(NVL(clutter.re_low_table2,materialIputhood.avg_low_dailysales), 0.1) AS avg_low_dailysales            --低峰均销
    
    ,COALESCE(NVL(clutter.final_inventory,materialIputhood.max_qty), 0.1) AS max_qty                              --30天最高销量
    ,cast(COALESCE(materialIputhood.open_num_today, 0) as float)  AS open_num_today                      --昨日销量
    ,COALESCE(materialIputhood.date_type_list, '[]') AS date_type_list                   -- 日期属性（日期高低峰+节假日属性）
    ,COALESCE(materialIputhood.max_qty_in, '{}') AS max_30_in                             -- 30天日配最大开货量
    ,COALESCE(materialIputhood.recommend_abnormal_flag, '0') AS recommend_abnormal_flag    --异常修正标识
    ,COALESCE(materialIputhood.recommend_diff, '{}') AS recommend_diff                   --昨日开货偏差
    ,COALESCE(materialIputhood.learning_about_humanity, '{}') AS learning_about_humanity    --
    ,cast(COALESCE(materialIputhood.inventory_y, 0) as double) AS inventory_y               -- 库存是否可信（最近7天是否有盘点）
    ,COALESCE(materialIputhood.order_real_json, '{}') AS order_real_json                 --近2周下单习惯
    ,COALESCE(materialIputhood.order_real_rate, '{}') AS order_real_rate                 --偏好比例
    ,COALESCE(materialIputhood.order_date_real_order, '{}') AS order_date_real_order     --偏好下单数

    ,COALESCE(materialSale.material_sale, '{}') AS material_sale                         -- 物料销售情况（七日均销、14日均销json）
    ,COALESCE(materialSale.new_material_flag, 'X') AS new_material_flag                  -- 物料新品标识
    ,COALESCE(materialSale.new_material_json, '{}') AS new_material_json                 -- 新品昨日销量

    ,COALESCE(proportion.proportion, 0) AS proportion                                    -- 物料单位比例

    ,CAST(frozenlogic.recommendnum AS INT) AS recommendnum                     -- 冷冻兜底推荐实际开货数
    ,frozenlogic.hecha_group                                                   -- 冷冻兜底类型

    ,COALESCE(daydiff1.onthewaynum, '0') AS onthewaynum                        --非日配策略备货数量 
    --,nvl(daydiff1.day_diff,daydiff2.day_diff) as day_diff                      --备货天数（非日配+日配）
    ,NVL(daydiff1.day_diff,NVL(daydiff2.day_diff,1)) AS day_diff
    ,nvl(newfruit.ord_way,0) as ord_way                                        -- 果蔬保鲜计算方法（均销法、参考订货法）
    ,nvl(newfruit.order_type,0) as fruit_order_type                            -- 冷藏、短保品、早截单标识
    ,nvl(newfruit.spec_order_unit,0) as spec_order_unit                        -- 大小单位订货
    ,nvl(newfruit.target_inventory,0) as target_inventory                      -- 目标库存
    ,nvl(newfruit.base_recommend1,0) as base_recommend1                        -- 考虑历史开货量的基本推荐量
    ,nvl(newfruit.base_recommend_count,0) as base_recommend_count              -- 历史推荐次数
    ,nvl(newfruit.his_recommend,0) as his_recommend                            -- 历史开货量
    ,nvl(newfruit.his_recommend_count,0) as his_recommend_count                -- 历史开货次数

    ,nvl(yeterSales.high_hist_sales,0) as high_hist_sales                      -- 最近一次高峰销量
    ,nvl(yeterSales.low_hist_sales,0) as low_hist_sales                        -- 最近一次低峰销量
    ,nvl(yeterSales.max_sales,0) as max_sales                                  -- max（high_hist_sales，low_hist_sales）

    ,COALESCE(clutter.final_inventory, '0') as final_inventory                 --小料台销售日目标库存
    ,IF(clutter.shop_id IS NOT NULL,'1','0') as if_clutter                     --是否小料台标识
    ,clutter.sales_inventory    --小料台销售日目标库存
    from table1 a 
    left join company on company.sap_store_id = a.sap_store_id -- 交期
    left join bom on a.material_code = bom.material_code 
    left join receive on a.pos_store_id = receive.pos_store_id and a.material_code = receive.material_code
    left join fc_list f1 on a.pos_store_id = f1.pos_store_id and a.material_code = f1.material_code
    left join ikms i1 on a.store_code = i1.store_code and a.material_code = i1.material_code
    left join ikms i2 on a.store_old_code = i2.store_code and a.material_code = i2.material_code
    left join realInventory on a.pos_store_id = realInventory.pos_store_id and a.material_code = realInventory.material_code
    left join materialInformation on a.pos_store_id = materialInformation.pos_store_id and a.material_code = materialInformation.material_code
    left join dish_status on a.pos_store_id = dish_status.pos_store_id and a.material_code = dish_status.material_code
    left join materialIputhood on a.pos_store_id = materialIputhood.pos_store_id and a.material_code = materialIputhood.material_code
    left join materialSale on a.pos_store_id = materialSale.pos_store_id and a.material_code = materialSale.material_code
    left join proportion on a.material_code = proportion.material_code
    left join frozenlogic on a.pos_store_id = frozenlogic.shopid and a.material_code = frozenlogic.material_code
    left join daydiff1 on a.pos_store_id = daydiff1.shop_id and a.material_code = daydiff1.material_code
    left join daydiff2 on a.pos_store_id = daydiff2.pos_store_id and a.material_code = daydiff2.material_code
    left join newfruit on a.pos_store_id = newfruit.pos_store_id and a.material_code = newfruit.material_code
    left join yeterSales on a.pos_store_id = yeterSales.pos_store_id and a.material_code = yeterSales.material_code
    left join clutter on a.pos_store_id = clutter.shop_id and a.material_code = clutter.material_code

;



-- CREATE TABLE IF NOT EXISTS argo_2.dwd_strategy_inputdata_normal_remake_hf(
-- 	pos_store_id STRING COMMENT '门店id',
--     store_code STRING COMMENT '门店编码',
--     store_old_code STRING COMMENT '旧门店编码',
--     store_name STRING COMMENT '门店名称',
--     store_status_code DOUBLE COMMENT '门店状态',
--     material_code STRING COMMENT '物料编码',
-- 	material_name STRING COMMENT '物料名称',
--     material_base_unit_code STRING COMMENT '单位编码',
-- 	material_base_unit_name STRING COMMENT '单位名称',
-- 	category_id STRING COMMENT '类别id',
-- 	category_name STRING COMMENT '类别名称',
-- 	parent_category_id STRING  COMMENT '父类别id',
-- 	parent_category_name STRING COMMENT '父类别名称',
--     stock_days BIGINT COMMENT '库存天数',
-- 	work_time DOUBLE,
-- 	city_name STRING COMMENT '城市名称',
--     sap_store_id STRING COMMENT 'SAP门店id',
--     spec STRING COMMENT '客户商品关系',
--     safe_day STRING COMMENT '安全库存天数',
--     logistic STRING COMMENT 'leadtime提前期',
--     bom STRING COMMENT 'bom结构',
--     receive DOUBLE COMMENT '今日入库',
--     sell DOUBLE COMMENT '今日出库',    
--     recommend_list STRING COMMENT '最近四天实际下单',
-- 	sale_out_list STRING COMMENT '最近四天实际出库',
-- 	inventory FLOAT COMMENT '实时库存（8/12）',
-- 	material_unit_x STRING COMMENT '实时库存单位',  
--     trans_inventory STRING COMMENT '在途库存信息json,包含可替换物料集',
--     out_sale FLOAT COMMENT '昨日8:00-今日8:00出库销量',
--     residue FLOAT COMMENT '剩余库存',
--     fc_list STRING COMMENT '预测列表',
--     busi_date STRING COMMENT '成品菜-业务日期',
-- 	qty_add DOUBLE COMMENT '成品菜加量',
-- 	up_ratio DOUBLE COMMENT '成品菜加量比例',
-- 	moq DOUBLE COMMENT '成品菜最小起订量',
--     real_inventory DOUBLE COMMENT '11点实时库存',
-- 	material_unit_y STRING COMMENT '实时库存单位',
--     is_rate_30 DOUBLE COMMENT '历史一个月采纳',
-- 	order_date_real_order_11add DOUBLE COMMENT '订货日实际下单',
-- 	is_inventory_trust INT COMMENT '库存是否可信（1.上次盘点天数<安全库存天数， 或 2.（库存>3*七日均销 且 昨日下单>七日均销） ）短保品兜底',
-- 	is_short_article INT COMMENT '是否超短保品',
-- 	order_count STRING COMMENT '历史一个月高频下单数量',
-- 	order_details STRING COMMENT '历史一个月下单明细',
-- 	unit_no STRING COMMENT '门店近期开货单位编码',
--     dish_status STRING COMMENT '物料对应的菜品售卖状态', 
-- 	avg_hight_dailysales DOUBLE COMMENT '高峰日均销',
-- 	avg_low_dailysales DOUBLE COMMENT '低峰日均销',
-- 	max_qty DOUBLE COMMENT '30天最高销量',
-- 	open_num_today FLOAT COMMENT '昨日开货',
-- 	date_type_list STRING COMMENT '日期属性',
-- 	max_30_in STRING COMMENT '30天最大开货量',
-- 	recommend_abnormal_flag STRING COMMENT '异常修正标识',
-- 	recommend_diff STRING COMMENT '昨日开货偏差',
-- 	learning_about_humanity STRING COMMENT '优秀门店周转天数',
-- 	inventory_y DOUBLE COMMENT '库存是否可信（最近7天是否有盘点）',
-- 	order_real_json STRING COMMENT '近2周下单习惯',
-- 	order_real_rate STRING COMMENT '近2周下单习惯占比',
-- 	order_date_real_order STRING COMMENT '偏好下单数',
-- 	material_sale STRING COMMENT '物料销售情况（七日均销、14日均销json）',
--     new_material_flag STRING COMMENT '物料新品标识',
-- 	new_material_json STRING COMMENT '新品昨日销量',
-- 	proportion DOUBLE COMMENT '分子/分母，比例',
--     recommendnum INT COMMENT '冷冻兜底推荐数',
-- 	hecha_group STRING COMMENT '冷冻兜底核查分组标签',
-- 	onthewaynum STRING COMMENT '非日配期初库存',
-- 	day_diff STRING COMMENT '非日配备货天数',
-- 	ord_way STRING COMMENT '参考订货or均销法',
-- 	fruit_order_type STRING COMMENT '冷藏、短保、早截单',
-- 	spec_order_unit STRING COMMENT '大小单位',
-- 	target_inventory DOUBLE COMMENT '目标库存',
-- 	base_recommend1 DOUBLE COMMENT '基本推荐量',
-- 	base_recommend_count DOUBLE COMMENT '基本推荐量的历史推荐次数',
-- 	his_recommend DOUBLE COMMENT '历史推荐量',
-- 	his_recommend_count DOUBLE COMMENT '历史推荐次数',
-- 	high_hist_sales DOUBLE COMMENT '最近一个非节假日高峰销量',
-- 	low_hist_sales DOUBLE COMMENT '最近一个非节假日低峰销量',
-- 	max_sales DOUBLE COMMENT 'MAX(最近一个非节假日低峰销量,最近一个非节假日高峰销量)',
-- 	final_inventory STRING COMMENT '小料台目标库存',
-- 	if_clutter STRING COMMENT '是否小料台物料'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='策略读数模块合并数据') 
-- LIFECYCLE 300;
