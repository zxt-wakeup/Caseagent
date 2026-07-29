--odps sql 
--********************************************************************--
--创建时间:2025-06-13 16:34:23
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

WITH open_store AS 
(
    SELECT  a.pos_store_id
            ,a.shop_name
            ,a.material_code
            ,material_name
            ,a.category_name
            ,parent_category_name
            ,b.avg_dailysales_7
            ,b.avg_hight_dailysales
            ,b.avg_low_dailysales
            ,material_base_unit_code
            ,c.set_low_goods_arrived
            ,c.set_tall_goods_arrived
            ,cutoff_flag
    FROM    alg_prd.ads_openstore_material_df a
    LEFT JOIN   (
                    SELECT  shop_id
                            ,material_code
                            ,avg_dailysales_7
                            ,avg_hight_dailysales
                            ,avg_low_dailysales
                    FROM    alg_prd.ads_algo_material_avg_dailysales_df
                    WHERE   ds = MAX_PT('alg_prd.ads_algo_material_avg_dailysales_df')
                ) b --关联均销数据
    ON      a.pos_store_id = b.shop_id
    AND     a.material_code = b.material_code
    LEFT JOIN   (
                    SELECT  shop_id
                            ,material_code
                            ,set_low_goods_arrived
                            ,set_tall_goods_arrived
                    FROM    alg_prd.dws_chain_scm_material_wlj_dwl_df
                    WHERE   ds = MAX_PT('alg_prd.dws_chain_scm_material_wlj_dwl_df')
                ) c --关联参考订货数据
    ON      a.pos_store_id = c.shop_id
    AND     a.material_code = c.material_code
    LEFT JOIN   (
                    SELECT  shop_name
                            ,category_name
                            ,1 AS cutoff_flag
                    FROM    alg_prd.src_algo_material_recommend_cutoff_df
                    WHERE   ds = MAX_PT('alg_prd.src_algo_material_recommend_cutoff_df')
                    GROUP BY shop_name
                             ,category_name
                ) d
    ON      a.shop_name = d.shop_name
    AND     a.category_name = d.category_name
    WHERE   a.ds = '${todayhh}'
    AND     a.parent_category_name IN ('保鲜','果蔬')
    GROUP BY a.pos_store_id
             ,a.shop_name
             ,a.material_code
             ,material_name
             ,a.category_name
             ,parent_category_name
             ,b.avg_dailysales_7
             ,b.avg_hight_dailysales
             ,b.avg_low_dailysales
             ,c.set_low_goods_arrived
             ,c.set_tall_goods_arrived
             ,cutoff_flag
             ,material_base_unit_code
)
,unit AS 
(
    SELECT  material_unit_code
            ,material_code
            ,unit_denominator
            ,unit_molecule
            ,material_base_unit_code
            ,unit_name
    FROM    alg_prd.dwd_jxc_scm_stock_material_unit_df a
    LEFT JOIN   (
                    SELECT  msehi AS unit_code -- 单位编码
                            ,MAX(mseht) AS unit_name -- 单位名称
                    FROM    udi.ods_caiwu_t006a_df
                    WHERE   ds = '${bizdate}'
                    AND     spras = '1'
                    GROUP BY msehi
                ) b
    ON      a.material_base_unit_code = b.unit_code
    WHERE   ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
)

,inputMateriaInformation AS 
(
    SELECT  store_code
            ,material_code
            ,is_rate_30
            ,order_date_real_order
            ,is_inventory_trust
            ,is_short_article
            ,order_count
            ,order_details
            ,GET_JSON_OBJECT(unit_no,'$.1') AS unit_no
            ,GET_JSON_OBJECT(unit_name,'$.1') AS unit_name
    FROM    alg_prd.dwd_algo_material_strategy_optimize_di
    WHERE   ds = MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di')
)
,store AS 
(
    SELECT  a.store_code
            ,a.store_name
            ,a.pos_store_id
            ,NVL(s.sap_new_code,a.sap_store_id) AS sap_store_id
            ,code AS customer_code
            ,a.city_name
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
    ON      s.lose_date IS NULL
    AND     a.store_code = s.store_old_code
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      NVL(s.sap_new_code,a.sap_store_id) = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
)

,ord_type AS 
(
    SELECT  a.pos_store_id
            ,b.store_code
            ,a.shop_name
            ,a.material_code
            ,a.material_name
            ,a.category_name
            ,a.parent_category_name
            ,a.avg_dailysales_7
            ,a.cutoff_flag
            ,a.avg_hight_dailysales
            ,a.avg_low_dailysales
            ,NVL(GET_JSON_OBJECT(c.unit_no,'$.1'),e.recommendunitcode) AS unit_no
            ,c.material_base_unit_code
            ,c.material_base_unit_name
            ,d.unit_molecule
            ,d.unit_denominator
            ,NVL(d.unit_molecule / d.unit_denominator,1) AS spec_proportion
            ,CASE   WHEN abs((set_low_goods_arrived * 4 + set_tall_goods_arrived * 3 - a.avg_low_dailysales * 4 - a.avg_hight_dailysales * 3) / (a.avg_low_dailysales * 4 + a.avg_low_dailysales * 3)) >= 0.15 THEN '参考订货法'
                    WHEN abs((set_low_goods_arrived * 4 + set_tall_goods_arrived * 3 - a.avg_low_dailysales * 4 - a.avg_hight_dailysales * 3) / (a.avg_low_dailysales * 4 + a.avg_low_dailysales * 3)) < 0.15 THEN '均销法'
                    ELSE '无销售数据'
            END AS ord_way
            ,CASE   WHEN a.cutoff_flag = '1' THEN '早截单'
                    WHEN a.category_name = '蔬菜' THEN '短保品'
                    WHEN a.parent_category_name = '保鲜' THEN '冷藏'
                    ELSE 'default'
            END AS order_type --,unit_denominator ,unit_molecule,unit_name
    FROM    open_store a
    LEFT JOIN store b
    ON      a.pos_store_id = b.pos_store_id
    LEFT JOIN   (
                    SELECT  *
                    FROM    alg_prd.dwd_strategy_inputdata_merge_di
                    WHERE   ds = '${today}10'
                ) c
    ON      a.pos_store_id = c.pos_store_id
    AND     a.material_code = c.material_code
    LEFT JOIN   (
                    SELECT  *
                    FROM    alg_prd.ads_algo_material_recommend_check_df
                    WHERE   ds = '${today-1}11'
                ) e
    ON      a.pos_store_id = e.shop_id
    AND     a.material_code = e.material_code --and a.material_base_unit_code =b.material_base_unit_code
    LEFT JOIN unit d
    ON      a.material_code = d.material_code
    AND     NVL(GET_JSON_OBJECT(c.unit_no,'$.1'),e.recommendunitcode) = d.material_unit_code
)


,spec_order_unit AS 
(
    SELECT  a.pos_store_id
            ,a.store_code
            ,a.shop_name
            ,a.material_code
            ,a.material_name
            ,category_name
            ,parent_category_name
            ,cutoff_flag
            ,avg_dailysales_7
            ,a.avg_hight_dailysales
            ,a.avg_low_dailysales
            ,unit_no
            ,material_base_unit_code
            ,material_base_unit_name
            ,unit_molecule
            ,unit_denominator
            ,spec_proportion
            ,ord_way
            ,order_type
            ,NVL(b.ro_opendate_inventory_num,0) AS ro_opendate_inventory_num
            ,CASE   WHEN a.avg_hight_dailysales / spec_proportion <= 3 THEN "大单位订货"
                    ELSE "小单位订货"
            END AS spec_order_unit
    FROM    ord_type a
    LEFT JOIN   (
                    SELECT  *
                    FROM    alg_prd.ads_algo_theory_stock_df
                    WHERE   ds = '${todayhh}'
                ) b
    ON      a.pos_store_id = b.pos_store_id
    AND     a.material_code = b.material_code
) --实时库存

,real_inv AS 
(
    SELECT  shop_id
            ,b.store_code
            ,material_code
            ,material_name
            ,available_stock
            ,material_unit
            ,change_time
            ,ds
    FROM    alg_prd.dws_stock_goods_inventory_snapshot_hh_df a
    left join store b
    on a.shop_id=b.pos_store_id 
    WHERE   ds = '${today}10'
) 

--昨日出库
,yesterday_out as (
    select shop_id,b.store_code,material_code,
    max(replace_yesterday_out) as change_amount 
    FROM alg_prd.ods_change_record_static_hf a
    left join store b
    on a.shop_id=b.pos_store_id 
    where ds = '${today}10'
    GROUP BY shop_id,b.store_code,material_code
    )

--营销日历，节假日高低峰修正系数

,peak_dates AS 
(
    SELECT  REPLACE(SUBSTR(use_date,1,10),'-','') AS use_date
            ,festival_holiday
            ,date_attribute
            ,festival_holiday_num
    FROM    alg_prd.ads_alg_ieos_marketing_calendar_df
    WHERE   ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df')
) ----取内销订单今日到货数据
,order_item AS 
(
    SELECT  t.order_code
            ,t.customer_code
            ,t.delivery_date
            ,t.create_time
            ,t.unit_no
            ,t.sap_product_code
            ,SUM(t.total_real_ship_num) AS total_real_ship_num_sum
    FROM    (
                SELECT  b.order_code
                        ,b.customer_code
                        ,b.delivery_date
                        ,b.create_time
                        ,a.unit_no
                        ,a.sap_product_code
                        ,a.real_ship_num AS total_real_ship_num
                FROM    (
                            SELECT  order_code
                                    ,sap_product_code
                                    ,SUM(NVL(real_ship_num,order_num)) AS real_ship_num
                                    ,unit_no
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = '${today}'
                            AND     hh = ${hour}
                            GROUP BY order_code
                                     ,sap_product_code
                                     ,unit_no
                        ) a
                INNER JOIN  (
                                SELECT  order_code
                                        ,customer_code
                                        ,delivery_date
                                        ,create_time
                                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                                WHERE   ds = '${today}'
                                AND     hh = ${hour}
                                AND     order_status <> 'cancel'
                                AND     create_time <= delivery_date
                            ) b
                ON      a.order_code = b.order_code
                WHERE   REPLACE(SUBSTR(b.delivery_date,1,10),'-','') = '${today}'
            ) t
    GROUP BY t.order_code
             ,t.customer_code
             ,t.delivery_date
             ,t.create_time
             ,t.unit_no
             ,t.sap_product_code
)
,unit_data AS 
(
    SELECT  DISTINCT material_code -- 物料编码
            ,material_name -- 物料名称
            ,material_base_unit_code -- 物料基本单位
            ,t2.unit_name AS unit_name -- 物料基本单位名称
            ,material_unit_code -- 物料开货单位编码
            ,unit_denominator -- 开货单位转基本单位分母
            ,unit_molecule -- 开货单位转基本单位分子
    FROM    alg_prd.dwd_jxc_scm_stock_material_unit_df t1
    LEFT JOIN   (
                    SELECT  unit_code -- 基本单位编码
                            ,unit_name -- 基本单位名称
                    FROM    (
                                SELECT  unit_code
                                        ,unit_name
                                        ,ROW_NUMBER() OVER (PARTITION BY unit_code ORDER BY unit_name ) AS rn
                                FROM    (
                                            SELECT  msehi AS unit_code -- 单位编码
                                                    ,mseht AS unit_name -- 单位名称
                                            FROM    udi.ods_chain_t006a_df
                                            WHERE   ds = MAX_PT('udi.ods_chain_t006a_df')
                                            AND     spras = '1'
                                            GROUP BY msehi
                                                     ,mseht
                                        ) a
                            ) b
                    WHERE   rn = 1
                ) t2
    ON      t1.material_base_unit_code = t2.unit_code
    WHERE   ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
)
,real_order1 AS 
(
    -- 做单位处理
    SELECT  t1.order_code
            ,t1.customer_code
            ,REPLACE(SUBSTR(t1.delivery_date,1,10),'-','') AS delivery_date
            ,REPLACE(SUBSTR(t1.create_time,1,10),'-','') AS create_time
            ,t1.unit_no
            ,t2.unit_name
            ,t1.sap_product_code AS material_code --,t1.total_real_ship_num_sum
            ,CAST(NVL(t2.unit_molecule / t2.unit_denominator,0) AS DOUBLE) AS standard_quantity --转基本单位的理论规格
            ,CAST(NVL(t1.total_real_ship_num_sum * t2.unit_molecule / t2.unit_denominator,0) AS DOUBLE) AS real_order
            ,t3.store_code
            ,t3.pos_store_id
    FROM    order_item t1 -- 明细表
    LEFT JOIN unit_data t2
    ON      t1.sap_product_code = t2.material_code
    AND     t1.unit_no = t2.material_unit_code
    LEFT JOIN store t3
    ON      t1.customer_code = t3.customer_code
    WHERE   t1.total_real_ship_num_sum > 0
)
,real_order AS 
(
    SELECT  store_code
            ,pos_store_id
            ,material_code
            ,delivery_date
            ,SUM(real_order) AS real_order
    FROM    real_order1
    GROUP BY store_code
             ,pos_store_id
             ,material_code
             ,delivery_date
)
,ck_ys1 AS 
(
    SELECT  a.pos_store_id
            ,a.material_code
            ,order_date
            ,GET_JSON_OBJECT(order_date,'$[0]') AS start_date
            ,GET_JSON_OBJECT(order_date,'$[1]') AS end_start
            ,GET_JSON_OBJECT(order_date,'$[2]') AS third_start
            --,DATEDIFF(TO_DATE(GET_JSON_OBJECT(order_date,'$[1]'),'yyyymmdd'),TO_DATE(GET_JSON_OBJECT(order_date,'$[0]'),'yyyymmdd'),'dd') AS day_diff
            ,order_type
    FROM    alg_prd.ads_scm_order_freq_conf_df a 
    left join ord_type b 
    on a.pos_store_id = b.pos_store_id 
    and a.material_code = b.material_code
    WHERE   SUBSTR(hs,1,8) = '${today}'
    AND     hs LIKE '%10'
    -- AND     (GET_JSON_OBJECT(order_date,'$[0]') = '${today}' 
    --     or GET_JSON_OBJECT(order_date,'$[0]') = '${today+1}' )
)
,
ck_ys as (
    select pos_store_id
            ,material_code
            ,order_type
            ,start_date
            ,end_start
            ,third_start
        ,case
            when order_type <> '早截单' or (order_type = '早截单' and start_date = '${today+1}' and end_start is not null)
            then DATEDIFF(TO_DATE(end_start, 'yyyymmdd'), TO_DATE(start_date, 'yyyymmdd')) 
            when order_type = '早截单' and end_start = '${today+1}' and third_start is not null
            then DATEDIFF(TO_DATE(third_start, 'yyyymmdd'), TO_DATE(end_start, 'yyyymmdd')) 
            else 0 
        end AS day_diff
        from ck_ys1
) 

,final_date AS 
(
    SELECT  *
    FROM    alg_prd.ads_algo_strategy_final_date_df
    WHERE   ds = '${today}10'
)
,wlj AS 
(
    SELECT  *
    FROM    alg_prd.dws_chain_scm_material_wlj_dwl_df
    WHERE   ds = MAX_PT('alg_prd.dws_chain_scm_material_wlj_dwl_df')
)

,diff_date AS 
(
    SELECT  a.pos_store_id
            ,a.store_code
            ,a.shop_name
            ,a.material_code
            ,a.material_name
            ,a.category_name
            ,a.parent_category_name
            ,a.cutoff_flag
            ,avg_dailysales_7
            ,a.avg_hight_dailysales
            ,a.avg_low_dailysales
            ,f.set_low_goods_arrived
            ,f.set_tall_goods_arrived
            ,unit_no
            ,material_base_unit_code
            ,material_base_unit_name
            ,unit_molecule
            ,unit_denominator
            ,spec_proportion
            ,ro_opendate_inventory_num
            ,b.available_stock
            ,c.real_order
            ,ord_way
            ,a.order_type
            ,d.day_diff
            ,e.final_date
            ,spec_order_unit
    FROM    spec_order_unit a
    LEFT JOIN real_inv b
    ON      a.pos_store_id = b.shop_id
    AND     a.material_code = b.material_code
    LEFT JOIN real_order c
    ON      a.pos_store_id = c.pos_store_id
    AND     a.material_code = c.material_code
    LEFT JOIN ck_ys d
    ON      a.pos_store_id = d.pos_store_id
    AND     a.material_code = d.material_code
    LEFT JOIN final_date e
    ON      a.pos_store_id = e.pos_store_id
    AND     a.material_code = e.material_code
    LEFT JOIN wlj f
    ON      a.pos_store_id = f.shop_id
    AND     a.material_code = f.material_code
)

,st_day AS 
(
    SELECT  pos_store_id
            ,store_code
            ,shop_name
            ,material_code
            ,material_name
            ,category_name
            ,parent_category_name
            ,cutoff_flag
            ,avg_dailysales_7
            ,avg_hight_dailysales
            ,avg_low_dailysales
            ,set_low_goods_arrived
            ,set_tall_goods_arrived
            ,unit_no
            ,material_base_unit_code
            ,material_base_unit_name
            ,unit_molecule
            ,unit_denominator
            ,spec_proportion
            ,ro_opendate_inventory_num
            ,available_stock
            ,real_order
            ,ord_way
            ,order_type
            ,day_diff
            ,final_date
            ,TO_CHAR(DATEADD(TO_DATE(final_date,'yyyymmdd'),day_diff-1,'dd'),'yyyymmdd') AS stock_day
            ,spec_order_unit
    FROM    diff_date
    where day_diff is not null
    and day_diff<>0
)

,lat_date AS 
(
    SELECT  pos_store_id
            ,store_code
            ,shop_name
            ,material_code
            ,material_name
            ,category_name
            ,parent_category_name
            ,cutoff_flag
            ,avg_dailysales_7
            ,avg_hight_dailysales
            ,avg_low_dailysales
            ,set_low_goods_arrived
            ,set_tall_goods_arrived
            ,unit_no
            ,material_base_unit_code
            ,material_base_unit_name
            ,unit_molecule
            ,unit_denominator
            ,spec_proportion
            ,ro_opendate_inventory_num
            ,available_stock
            ,real_order
            ,ord_way
            ,order_type
            ,day_diff
            ,final_date
            ,stock_day
            ,REPLACE(SUBSTR(exploded_date,1,10),'-','') AS final_date_list
            ,spec_order_unit
    FROM    st_day
    LATERAL VIEW EXPLODE(
            sequence(TO_DATE(final_date,'yyyymmdd'),TO_DATE(stock_day,'yyyymmdd'),INTERVAL 1 DAY)
    ) exploded_table AS exploded_date
)

--销售日节假日系数
,high_coefficient as (
SELECT a.data_time
          ,a.store_code
          ,b.store_name
          ,a.is_calendar_type_name
          ,a.is_calendar_type
          ,a.is_calendar_period
          ,a.is_calendar_day
          ,CASE WHEN a.is_calendar_period = '节后' THEN a.df_qty ELSE a.gf_qty END AS x_forecast_qty
          ,CASE WHEN a.is_calendar_period = '节后' THEN a.df_ro ELSE a.gf_ro END AS xs
          ,a.forecast_qty
          ,a.gf_real_qty
          ,a.df_real_qty
    FROM alg_prd.ads_forecast_table_holiday_di AS a
    LEFT JOIN cmdm.dim_pub_store_basic AS b
           ON a.store_code = b.store_code
           AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE a.ds =  max_pt('alg_prd.ads_forecast_table_holiday_di')
    AND a.is_holiday_all = 1
)
--物料保质期
,expiration_date as 
(
    SELECT
  material_code,
  material_name,
  safe_day,
  ds
 FROM alg_prd.ads_supply_scm_material_safe_day_view_df
 WHERE ds = MAX_PT('alg_prd.ads_supply_scm_material_safe_day_view_df')
 ) 
,table1 as (
SELECT  pos_store_id
            ,a.store_code
            ,shop_name
            ,a.material_code
            ,a.material_name
            ,category_name
            ,parent_category_name
            ,cutoff_flag
            ,avg_dailysales_7
            ,nvl(avg_hight_dailysales,0) as avg_hight_dailysales
            ,nvl(avg_low_dailysales,0) as avg_low_dailysales
            ,nvl(set_low_goods_arrived,0) as set_low_goods_arrived
            ,nvl(set_tall_goods_arrived,0) as set_tall_goods_arrived
            ,unit_no
            ,material_base_unit_code
            ,material_base_unit_name
            ,unit_molecule
            ,unit_denominator
            ,spec_proportion
            ,ro_opendate_inventory_num
            ,available_stock
            ,real_order
            ,ord_way
            ,order_type
            ,day_diff
            ,final_date
            ,stock_day
            ,final_date_list
            ,spec_order_unit
            ,p.date_attribute
            ,nvl(h.xs,1) as xs
            ,case 
                when ed.safe_day = 1 then 0.9
                when ed.safe_day = 2 then 1
                when ed.safe_day = 3 then 1.5
                when (ed.safe_day = 4 or ed.safe_day = 5 ) then 1.8
            else 2
            end as safe_stock_ratio,
            
            nvl(ed.safe_day,0) as expiration_date
FROM    lat_date a 
left join peak_dates p 
on a.final_date_list = p.use_date 
left join high_coefficient h 
on a.store_code = h.store_code
and a.final_date_list = h.data_time
left join expiration_date ed 
on a.material_code = ed.material_code
)

,target_inventory as (
SELECT 
    store_code,
    material_code,
    shop_name,     
    parent_category_name,
    ord_way,       -- 均销法还是参考订货法
    order_type,    -- 冷藏、短保品、早截单
    spec_order_unit, --大小单位
    ro_opendate_inventory_num, --理论库存
    avg_hight_dailysales
    ,avg_low_dailysales
    ,set_low_goods_arrived
    ,set_tall_goods_arrived,
    '${today}' as use_date,
    sum(CASE 
            WHEN ord_way = '均销法' and day_diff>0 and date_attribute = 1 THEN (safe_stock_ratio+day_diff-1)*avg_hight_dailysales*xs/day_diff
            WHEN ord_way = '均销法' and day_diff>0 and date_attribute = 2 THEN (safe_stock_ratio+day_diff-1)*avg_low_dailysales*xs/day_diff
            WHEN ord_way = '参考订货法' and day_diff>0 AND date_attribute = 1 THEN (safe_stock_ratio+day_diff-1)*set_tall_goods_arrived*xs/day_diff
            WHEN ord_way = '参考订货法' and day_diff>0 AND date_attribute = 2 THEN (safe_stock_ratio+day_diff-1)*set_low_goods_arrived*xs/day_diff
            ELSE 0
        END
    )AS target_inventory,
    sum(CASE 
            WHEN ord_way = '均销法' and day_diff>0 and date_attribute = 1 THEN avg_hight_dailysales*xs
            WHEN ord_way = '均销法' and day_diff>0 and date_attribute = 2 THEN avg_low_dailysales*xs
            WHEN ord_way = '参考订货法' and day_diff>0 AND date_attribute = 1 THEN set_tall_goods_arrived*xs
            WHEN ord_way = '参考订货法' and day_diff>0 AND date_attribute = 2 THEN set_low_goods_arrived*xs
            ELSE 0
        END
    )AS theory_num
FROM table1

GROUP BY store_code, material_code,shop_name,ord_way,order_type,spec_order_unit,ro_opendate_inventory_num,
avg_hight_dailysales,avg_low_dailysales,set_low_goods_arrived,set_tall_goods_arrived,parent_category_name
)
,replace_material AS 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    )
,
material_change_base as (
    SELECT 
    shop_id,
    --s.store_code,
    REPLACE(SUBSTR(adb_time, 1, 10), '-', '') as adb_time,
    store_name,
    material_code,
    material_name,
    order_date_real_order,
    material_base_unit_name,
    material_base_unit_code
    --COUNT(1) AS order_real_num
FROM alg_prd.ads_seal_stock_all_index_di a 
-- left join store s 
-- on a.shop_id = s.pos_store_id 
WHERE ds >= '${biz-14}'
    AND parent_category_name IN ('保鲜','果蔬')
    AND order_date_real_order > 0
    AND is_recommend = '1'
)

,material_change AS 
    (SELECT 
        a.shop_id,d.store_code,a.material_name,a.store_name AS shop_name,a.material_code,a.material_base_unit_name AS material_unit,
        a.material_base_unit_code as material_unit_code,adb_time
        ,c.material_replace_code
        ,a.order_date_real_order
        ,c.conversion_scale
    FROM 
        material_change_base a 
    LEFT JOIN 
        replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT ('cmdm.dim_pub_store_basic')) d 
    ON a.shop_id = d.pos_store_id
)
,conversion_scale as (
SELECT 
    UUID(),shop_id,shop_name,adb_time,material_code,material_unit,material_unit_code,material_replace_code
    ,sum(order_date_real_order) order_date_real_order
FROM 
    material_change
WHERE NVL(material_replace_code,'X') = 'X'
GROUP BY shop_id,shop_name,adb_time,material_code,material_unit,material_unit_code,material_replace_code
UNION ALL 
-- 替换物料集物料
SELECT 
    UUID(),a.shop_id,a.shop_name,adb_time,b.material_code,b.sap_unit_name AS material_base_unit_name,b.sap_unit_code AS material_base_unit_code,
    a.material_replace_code
    ,ROUND(a.order_date_real_order / b.conversion_scale,2) AS order_date_real_order
FROM 
    (SELECT 
        a.shop_id,a.shop_name,adb_time,a.material_replace_code
        ,SUM(NVL(a.order_date_real_order*a.conversion_scale,0)) AS order_date_real_order
    FROM 
        material_change a 
    WHERE NVL(a.material_replace_code,'X') <> 'X'
    GROUP BY 
        a.shop_id,a.shop_name,adb_time,a.material_replace_code
    ) a 
LEFT JOIN 
    replace_material b  
ON  a.material_replace_code = b.material_replace_code
)
,history_open as (
SELECT 
    shop_id,
    s.store_code,
    shop_name as store_name,
    material_code,
    --material_name,
    order_date_real_order,
    material_unit,
    COUNT(1) AS order_real_num
FROM conversion_scale a
left join store s 
on a.shop_id = s.pos_store_id 
-- WHERE ds >= '${biz-14}'
--     AND parent_category_name IN ('保鲜','果蔬')
--     AND order_date_real_order > 0
--     AND is_recommend = '1'
GROUP BY 
    shop_id,
    s.store_code,
    shop_name,
    material_code,
    material_unit,
    --material_name,
    order_date_real_order  -- 仅按实际销售量分组
)


,min_max_cot as (
select     a.store_code,
    material_code,
    shop_name,     
    parent_category_name,
    ord_way,       -- 均销法还是参考订货法
    order_type,    -- 冷藏、短保品、早截单
    spec_order_unit, --大小单位
    ro_opendate_inventory_num, --理论库存
    avg_hight_dailysales
    ,avg_low_dailysales
    ,set_low_goods_arrived
    ,set_tall_goods_arrived,
    target_inventory,a.use_date,
    theory_num,
    p.date_attribute
    ,nvl(h.xs,1) as xs
    -- 计算最大最小订货量阈值
    ,CASE 
        WHEN ord_way = '均销法' AND date_attribute = 1 THEN avg_hight_dailysales * nvl(h.xs,1)
        WHEN ord_way = '均销法' AND date_attribute = 2 THEN avg_low_dailysales * nvl(h.xs,1)
        WHEN ord_way = '参考订货法' AND date_attribute = 1 THEN set_tall_goods_arrived * nvl(h.xs,1)
        WHEN ord_way = '参考订货法' AND date_attribute = 2 THEN set_low_goods_arrived * nvl(h.xs,1)
        ELSE 0
    END AS min_cot,
    -- 计算最大订货量
    CASE 
        WHEN ord_way = '均销法' AND date_attribute = 1 THEN 1.2 * avg_hight_dailysales * nvl(h.xs,1)
        WHEN ord_way = '均销法' AND date_attribute = 2 THEN 1.2 * avg_low_dailysales * nvl(h.xs,1)
        WHEN ord_way = '参考订货法' AND date_attribute = 1 THEN 1.2 * set_tall_goods_arrived * nvl(h.xs,1)
        WHEN ord_way = '参考订货法' AND date_attribute = 2 THEN 1.2 * set_low_goods_arrived * nvl(h.xs,1)
        ELSE 0
    END AS max_cot
from target_inventory a
left join peak_dates p 
on a.use_date = p.use_date 
left join high_coefficient h 
on a.store_code = h.store_code
and a.use_date = h.data_time
)
,unit1 AS (
    SELECT 
        material_code,material_unit_code,unit_denominator,unit_molecule
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    WHERE 
        ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
)
,yy AS (
    SELECT material_code
          ,recommendunit        --推荐数量单位名称
          ,recommendunitcode    --推荐数量单位code
    FROM alg_prd.ads_material_recommend_num_di
    WHERE ds = '${today-1}'
    --AND material_code = '3001915'
    GROUP BY material_code,recommendunit,recommendunitcode
)
,yy_mb AS (
    SELECT yy.material_code
          ,yy.recommendunit      --推荐数量单位名称
          ,yy.recommendunitcode  --推荐数量单位code
          ,unit_denominator      --分子
          ,unit_molecule         --分母
    FROM yy
    JOIN unit1
    ON yy.material_code = unit1.material_code
    AND yy.recommendunitcode = unit1.material_unit_code
)
,yy_base as (
    SELECT a.shop_id
            ,a.material_code
            ,s.store_code
            ,ROUND(NVL(a.recommend,0) / unit_denominator * unit_molecule,2) AS yy_base
            ,ROUND(a.recommend_base,2) AS recommend_base --算法基本单位开货量
        FROM (SELECT  b.shop_id
                    ,b.store_name AS  shop_name
                    ,b.material_code
                    ,b.material_name
                    ,a.source_code
                    ,a.recommend
                    ,a.recommend_unit
                    ,a.bussiness_type
                    ,a.version
                    ,a.deliver_date
                    ,b.recommendnum AS recommend_base
            FROM    
                (
                SELECT data_id,
                        bussiness_type,
                        source_code,
                        status,
                        version,
                        IF(check_status = 2,'已核查','未核查') AS check_status,
                        recommend,
                        recommend_unit,
                        deliver_date,
                        primary_cause,
                        secondary_cause,
                        is_sell_out,
                        notes,
                        check_result,
                        sheet_token,
                        sheet_id,
                        hs,
                        type
                        FROM alg_prd.dwd_seal_stock_extract_check_df_transfer 
                        WHERE hs='${today}10'
                        AND check_status = '2'
                        AND status IN (0,3)
                        AND type IN ('cutorder','experiment01')
                ) a 
            LEFT JOIN 
                (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = '${today-1}') b  
            ON  a.data_id = b.data_id) AS a
        JOIN yy_mb
        ON a.material_code = yy_mb.material_code
        AND a.recommend_unit = yy_mb.recommendunit
        left join store s 
        on a.shop_id = s.pos_store_id
        )
--取大盘盘点表的数据

,inventory_count1 AS (
    SELECT 
        a.shop_code,
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.create_time,      --物料提交的盘点时间
        a.change_amount,    --盘差
        a.inventory_date 
        ,REPLACE(SUBSTR(a.inventory_date, 1, 10), '-', '') as inventory_date1  --最近盘点时间
        ,a.sorting_inventory
        --,a.available_stock --盘点前剩余可用库存
        ,b.store_code
        ,DATEDIFF(TO_DATE('${today}', 'yyyymmdd'), TO_DATE(REPLACE(SUBSTR(a.inventory_date, 1, 10), '-', ''), 'yyyymmdd')) as inv_countdiff
    FROM 
        udi.src_chain_scm_inventory_count_details_time11_df a
    left JOIN store b
    ON      a.shop_id = b.pos_store_id
    WHERE 
        a.ds = MAX_PT('udi.src_chain_scm_inventory_count_details_time11_df')
        and 
        REPLACE(SUBSTR(a.inventory_date, 1, 10), '-', '') <'${today}'
)
,inventory_count as (
SELECT * FROM (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY shop_id, material_code
            ORDER BY inv_countdiff ASC  -- 按差值升序排序，最小值排第一
        ) AS rn
    FROM inventory_count1
) t
WHERE rn = 1
)
,table2 as (
select  
    a.store_code,
    a.material_code,
    a.shop_name,    
    parent_category_name, 
    ord_way,       -- 均销法还是参考订货法
    a.order_type,    -- 冷藏、短保品、早截单
    spec_order_unit, --大小单位
    ro_opendate_inventory_num, --理论库存
    a.avg_hight_dailysales
    ,a.avg_low_dailysales
    ,a.set_low_goods_arrived
    ,a.set_tall_goods_arrived
    ,a.target_inventory
    ,b.change_amount     --昨日出库
    ,c.available_stock   --实时库存
    ,case 
        when parent_category_name='果蔬' and ic.inv_countdiff<=3 then c.available_stock
        when parent_category_name='保鲜' and ic.inv_countdiff<=7 then c.available_stock
        when parent_category_name='果蔬' and ic.inv_countdiff>3 and ro_opendate_inventory_num<>0 and c.available_stock>0 then least(c.available_stock,ro_opendate_inventory_num)
        when parent_category_name='保鲜' and ic.inv_countdiff>7 and ro_opendate_inventory_num<>0 and c.available_stock>0 then least(c.available_stock,ro_opendate_inventory_num)
        when parent_category_name='果蔬' and ic.inv_countdiff>3 and ro_opendate_inventory_num=0 and c.available_stock>0 then c.available_stock
        when parent_category_name='保鲜' and ic.inv_countdiff>7 and ro_opendate_inventory_num=0 AND c.available_stock>0 then c.available_stock
        when parent_category_name='果蔬' and ic.inv_countdiff>3 and ro_opendate_inventory_num>0 and c.available_stock<0 then ro_opendate_inventory_num
        when parent_category_name='保鲜' and ic.inv_countdiff>7 and ro_opendate_inventory_num>0 AND c.available_stock<0 then ro_opendate_inventory_num
        else 0
    end as use_stock
    ,nvl(d.real_order,0) as real_order     --今日到货
    ,a.use_date
    ,TO_CHAR(DATEADD(TO_DATE(a.use_date,'yyyymmdd'),1,'dd'),'yyyymmdd') as tomorrow
    ,TO_CHAR(DATEADD(TO_DATE(a.use_date,'yyyymmdd'),2,'dd'),'yyyymmdd') as after_tomorrow
    ,TO_CHAR(DATEADD(TO_DATE(a.use_date,'yyyymmdd'),-1,'dd'),'yyyymmdd') as yesterday
    ,a.date_attribute
    ,p.date_attribute as tomorrow_date_attribute
    ,q.date_attribute as after_tomorrow_date_attribute
    ,r.festival_holiday as yesterday_festival_holiday     --昨日节假日属性
    ,s.festival_holiday as today_festival_holiday         -- 今日节假日属性
    ,a.xs                   -- 今日节假日系数
    ,nvl(f.xs,1) as xs1   --明日节假日系数
    ,nvl(g.xs,1) as xs2   --T+2日节假日系数
    ,min_cot
    ,max_cot
    ,case  
        when a.date_attribute = 1 then avg_hight_dailysales else avg_low_dailysales  end as today_avg_sales
    ,case  
        when p.date_attribute = 1 then avg_hight_dailysales else avg_low_dailysales  end as tomorrow_avg_sales
    ,case  
        when q.date_attribute = 1 then avg_hight_dailysales else avg_low_dailysales  end as after_tomorrow_avg_sales
    ,case  
        when a.date_attribute = 1 then set_tall_goods_arrived else set_low_goods_arrived  end as today_set_arrived
    ,case  
        when p.date_attribute = 1 then set_tall_goods_arrived else set_low_goods_arrived  end as tomorrow_set_arrived
    ,case  
        when q.date_attribute = 1 then set_tall_goods_arrived else set_low_goods_arrived  end as after_tomorrow_set_arrived
    ,nvl(e.yy_base,0) as recommendnum_1
    ,ic.inv_countdiff --最近一次盘点日距今天数
    ,theory_num
    from min_max_cot a 
    left join peak_dates p     --明天的日期属性
on TO_CHAR(DATEADD(TO_DATE(a.use_date,'yyyymmdd'),1,'dd'),'yyyymmdd') = p.use_date 
    left join peak_dates q     --后天的日期属性，用于计算早截单
on TO_CHAR(DATEADD(TO_DATE(a.use_date,'yyyymmdd'),2,'dd'),'yyyymmdd') = q.use_date 
    left join peak_dates r     --昨天的节假日属性
    on TO_CHAR(DATEADD(TO_DATE(a.use_date,'yyyymmdd'),-1,'dd'),'yyyymmdd') = r.use_date
    left join peak_dates s     -- 今天的节假日属性
    on a.use_date = s.use_date
    left join yesterday_out b     -- 关联昨日出库
    on a.store_code = b.store_code
    and a.material_code = b.material_code
    left join real_inv c       --关联实时库存
    on a.store_code = c.store_code
    and a.material_code = c.material_code
    left join real_order d 
    on a.store_code = d.store_code
    and a.material_code = d.material_code
    left join yy_base e
    on a.store_code = e.store_code
    and a.material_code = e.material_code
    left join high_coefficient f 
on a.store_code = f.store_code
and TO_CHAR(DATEADD(TO_DATE(a.use_date,'yyyymmdd'),1,'dd'),'yyyymmdd') = f.data_time
    left join high_coefficient g
on a.store_code = g.store_code
and TO_CHAR(DATEADD(TO_DATE(a.use_date,'yyyymmdd'),2,'dd'),'yyyymmdd') = g.data_time
    left join inventory_count ic 
    on a.store_code = ic.store_code
    and a.material_code = ic.material_code
)

,table3 as (
select    
    t2.store_code,
    t2.material_code,
    shop_name,     
    ord_way,       -- 均销法还是参考订货法
    order_type,    -- 冷藏、短保品、早截单
    spec_order_unit, --大小单位
    ro_opendate_inventory_num --理论库存
    ,avg_hight_dailysales
    ,avg_low_dailysales
    ,set_low_goods_arrived
    ,set_tall_goods_arrived
    ,target_inventory
    ,change_amount     --昨日出库
    ,available_stock   --实时库存
    ,inv_countdiff
    ,real_order        --今日到货
    ,use_date 
    ,date_attribute
    ,recommendnum_1
    ,use_stock --使用参与计算的库存
    ,min_cot
    ,max_cot
    ,theory_num
    ,case 
    --均销法,非早截单
        when ord_way = '均销法' and order_type<>'早截单' and yesterday_festival_holiday is not null and date_attribute = '2' 
            then target_inventory -  GREATEST((use_stock + real_order - today_avg_sales*xs - tomorrow_avg_sales*xs1 ),0)
        when ord_way = '均销法' and order_type<>'早截单' and yesterday_festival_holiday is not null and date_attribute = '1' 
            then target_inventory -  GREATEST((use_stock + real_order - greatest(change_amount,today_avg_sales*xs) - greatest(change_amount,tomorrow_avg_sales*xs1)),0)
        when ord_way = '均销法' and order_type<>'早截单' and yesterday_festival_holiday is null
            then target_inventory -  GREATEST((use_stock + real_order - greatest(change_amount,today_avg_sales*xs) - greatest(change_amount,tomorrow_avg_sales*xs1)),0)
    --均销法，早截单
        when ord_way = '均销法' and order_type = '早截单' and yesterday_festival_holiday is not null and date_attribute = '2' 
            then target_inventory -  GREATEST((use_stock + real_order - today_avg_sales*xs - tomorrow_avg_sales*xs1 + recommendnum_1 - after_tomorrow_avg_sales*xs2),0)
        when ord_way = '均销法' and order_type = '早截单' and yesterday_festival_holiday is not null and date_attribute = '1' 
            then target_inventory -  GREATEST((use_stock + real_order - greatest(change_amount,today_avg_sales*xs) +recommendnum_1- greatest(change_amount,tomorrow_avg_sales*xs1)
            + recommendnum_1 - greatest(change_amount,after_tomorrow_avg_sales*xs2)),0)
        when ord_way = '均销法' and order_type = '早截单' and yesterday_festival_holiday is null
            then target_inventory -  GREATEST((use_stock + real_order - greatest(change_amount,today_avg_sales*xs) +recommendnum_1- greatest(change_amount,tomorrow_avg_sales*xs1)
            + recommendnum_1 - greatest(change_amount,after_tomorrow_avg_sales*xs2)),0)

    --参考订货法,非早截单

        when ord_way = '参考订货法' and order_type<>'早截单'
            then target_inventory -  GREATEST((use_stock + real_order - today_set_arrived*xs - tomorrow_set_arrived*xs1 ),0)
    --参考订货法，早截单
        when ord_way = '参考订货法' and order_type = '早截单'
            then target_inventory -  GREATEST((use_stock + real_order - today_set_arrived*xs - tomorrow_set_arrived*xs1 + recommendnum_1 - after_tomorrow_set_arrived*xs2),0)
        else 0
    end as base_recommend
    from table2 t2 
)

,filtered_history AS (
    SELECT 
        h.store_code,
        h.material_code,
        h.order_date_real_order,
        h.order_real_num,
        t.date_attribute,
        t.base_recommend,
        CASE 
            WHEN t.date_attribute = '1' THEN t.set_tall_goods_arrived
            WHEN t.date_attribute = '2' THEN t.set_low_goods_arrived
            ELSE NULL
        END AS target_goods_arrived
    FROM history_open h
    JOIN table3 t 
    ON h.store_code = t.store_code 
    AND h.material_code = t.material_code
),
closest_to_base AS (
    SELECT
        store_code,
        material_code,
        order_date_real_order AS recommend_base_quantity,
        order_real_num AS recommend_base_count,
        ROW_NUMBER() OVER (PARTITION BY store_code, material_code 
                          ORDER BY ABS(order_date_real_order - base_recommend) ASC, order_date_real_order DESC) AS rn
    FROM filtered_history
),
closest_to_target AS (
    SELECT
        store_code,
        material_code,
        order_date_real_order AS recommend_target_quantity,
        order_real_num AS recommend_target_count,
        ROW_NUMBER() OVER (PARTITION BY store_code, material_code 
                          ORDER BY ABS(order_date_real_order - target_goods_arrived) ASC, order_date_real_order DESC) AS rn
    FROM filtered_history
),
most_frequent AS (
    SELECT
        store_code,
        material_code,
        order_date_real_order AS recommend_max_quantity,
        MAX(order_real_num) AS recommend_max_count,
        ROW_NUMBER() OVER (PARTITION BY store_code, material_code 
                          ORDER BY order_real_num DESC, order_date_real_order DESC) AS rn
    FROM filtered_history
    GROUP BY store_code, material_code, order_date_real_order,order_real_num
)

,table4 as (
SELECT
    t.store_code,
    t.material_code,
    ord_way,
    order_type,
    spec_order_unit,
    target_inventory,
    ro_opendate_inventory_num,  --理论库存
    available_stock,   --实时库存
    use_stock, --使用参与计算的库存
    inv_countdiff,
    t.min_cot,
    t.max_cot,
    t.base_recommend,
    theory_num,
    cb.recommend_base_quantity,
    cb.recommend_base_count,
    ct.recommend_target_quantity,
    ct.recommend_target_count,
    mf.recommend_max_quantity,
    mf.recommend_max_count
FROM table3 t
LEFT JOIN closest_to_base cb 
ON t.store_code = cb.store_code AND t.material_code = cb.material_code AND cb.rn = 1
LEFT JOIN closest_to_target ct 
ON t.store_code = ct.store_code AND t.material_code = ct.material_code AND ct.rn = 1
LEFT JOIN most_frequent mf 
ON t.store_code = mf.store_code AND t.material_code = mf.material_code AND mf.rn = 1
)
,table5 as (
SELECT
    store_code,
    material_code,
    ord_way,
    order_type,
    spec_order_unit,
    target_inventory,
    ro_opendate_inventory_num,
    available_stock,
    use_stock,
    inv_countdiff,
    min_cot,
    max_cot,
    base_recommend as cru_base_recommend,
    case 
        when base_recommend>theory_num then theory_num
        else base_recommend
    end as base_recommend,
    theory_num,
    recommend_base_quantity,
    recommend_base_count,
    recommend_target_quantity,
    recommend_target_count,
    recommend_max_quantity,
    recommend_max_count,
    -- 新增字段：取三个count的最大值
    CASE 
        WHEN COALESCE(recommend_base_count, -1) >= COALESCE(recommend_target_count, -1)
             AND COALESCE(recommend_base_count, -1) >= COALESCE(recommend_max_count, -1)
            THEN recommend_base_count
        WHEN COALESCE(recommend_target_count, -1) >= COALESCE(recommend_max_count, -1)
            THEN recommend_target_count
        ELSE recommend_max_count
    END AS final_recommend_count,
    -- 新增字段：取对应最大值的quantity
    CASE 
        WHEN COALESCE(recommend_base_count, -1) >= COALESCE(recommend_target_count, -1)
             AND COALESCE(recommend_base_count, -1) >= COALESCE(recommend_max_count, -1)
            THEN recommend_base_quantity
        WHEN COALESCE(recommend_target_count, -1) >= COALESCE(recommend_max_count, -1)
            THEN recommend_target_quantity
        ELSE recommend_max_quantity
    END AS final_recommend_quantity
FROM table4
)

, table6 as (
    select 
    t5.store_code,
    t5.material_code,
    ord_way,
    order_type,
    spec_order_unit,
    s.pos_store_id,
    target_inventory,
    ro_opendate_inventory_num,  --理论库存
    available_stock,   --实时库存
    use_stock, --使用参与计算的库存
    inv_countdiff,
    theory_num,
    cru_base_recommend,
    base_recommend,
    case 
        when spec_order_unit = '大单位订货' and base_recommend > 0 then base_recommend
        when spec_order_unit = '小单位订货' and base_recommend > 0 then final_recommend_quantity
        else 0 
    end as base_recommend1,

    case 
        when spec_order_unit = '小单位订货' and base_recommend > 0 then final_recommend_count
        else 0 
    end as base_recommend_count,
    recommend_target_count as his_recommend_count,
    recommend_target_quantity as his_recommend
from table5 t5
left join store s 
on t5.store_code = s.store_code
)

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_fruit_vegetable_test_v2 PARTITION (ds = '${todayhh}')
select store_code,
    material_code,
    ord_way,
    order_type,
    spec_order_unit,
    target_inventory,
    ro_opendate_inventory_num,  --理论库存
    available_stock,   --实时库存
    use_stock, --使用参与计算的库存
    inv_countdiff,
    theory_num,    --销售日节假日系数*参考销量or参考订货量
    cru_base_recommend, -- 实际推荐量（目标-期初计算的）
    base_recommend,  -- 如果推荐量>（销售日节假日系数*参考销量or参考订货量），则修正为销售日节假日系数*参考销量or参考订货量
    base_recommend1,  --综合推荐量（条件优化的，考虑历史实际推荐）
    base_recommend_count,
    his_recommend,
    his_recommend_count
    from table6

;
select * from alg_prd_dev.ads_algo_fruit_vegetable_test_v2
where ds = '2025072310'
and store_code ='109968'
and material_code ='4033982'
;

-- DROP TABLE IF EXISTS alg_prd_dev.ads_algo_fruit_vegetable_test;

--  CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_fruit_vegetable_test_v2(
--             store_code STRING COMMENT '门店编码',
--             material_code STRING COMMENT '物料编码',
--             ord_way STRING COMMENT '计算方法',
--             order_type string COMMENT '品类',
--             spec_order_unit STRING COMMENT '大小单位',     
--             target_inventory DOUBLE COMMENT '目标库存',
--             ro_opendate_inventory_num DOUBLE COMMENT '理论库存',  --理论库存
--             available_stock DOUBLE COMMENT '目标库存',   --实时库存
--             use_stock DOUBLE COMMENT '使用参与计算的库存', --使用参与计算的库存
--             inv_countdiff DOUBLE COMMENT '盘点日距今天数', 
--             theory_num DOUBLE COMMENT '销售日节假日系数*参考销量or参考订货量',
--             cru_base_recommend DOUBLE COMMENT '实际推荐量（目标-期初计算的）',
--             base_recommend DOUBLE COMMENT '如果推荐量>（销售日节假日系数*参考销量or参考订货量），则修正为销售日节假日系数*参考销量or参考订货量',
--             base_recommend1 DOUBLE COMMENT '考虑历史开货量的基本推荐量',
--             base_recommend_count DOUBLE COMMENT '历史推荐次数',
--             his_recommend DOUBLE COMMENT '历史开货量',
--             his_recommend_count DOUBLE COMMENT '历史开货次数'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='果蔬保鲜数据test');





-- select * from alg_prd.src_algo_material_inspec_hood_df
-- where ds =MAX_PT('alg_prd.src_algo_material_inspec_hood_df')
-- and pos_store_id='C13352C0B4000000A60000000016E000';

-- select * from alg_prd.ads_algo_material_recommend_check_df
-- where ds ='2025062711'
-- and material_code = '1000155'
-- and store_code= '100885';

-- select * from  alg_prd_dev.ads_material_recommend_num_di 
-- where ds='batch3' 
-- and material_code = '1002111'
-- and store_code= '105474';

