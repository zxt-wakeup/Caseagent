--@exclude_input=argo_2.dwd_small_forecast_df
--@exclude_input=argo_2.dwd_short_shelf_items_order_hurdle_model_di
--@exclude_input=alg_prd.ads_jxc_scm_shop_material_purchase_sales_df
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--@exclude_input=argo_2.dwd_small_start_inventory_df
--@exclude_input=alg_prd.ads_result_doudi_order_df
--@exclude_input=argo_2.dwd_forecast_dish_sale_data_df
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_input=udi.ods_chain_scm_white_shop_list_receive_df
--@exclude_input=cmdm.dim_date_ya
--@exclude_input=argo_2.dwd_dish_status_df
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=udi.src_chain_scm_material_category_rel_df
--@exclude_input=udi.ods_chain_scm_inventory_count_details_df
--@exclude_input=argo_2.ads_algo_material_avg_dailysales_fix_df
--@exclude_input=argo_2.ads_algo_future_refer_order_df
--@exclude_input=argo_2.dwd_algo_dish_new_days_type_df
--@exclude_input=argo_2.dwd_algo_inventory_count_isnormal_df
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=udi.manual_feishu_jm_store_mapping
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=argo_2.dwd_jxc_order_sale_stock_all_index_df
--@exclude_input=argo_2.dws_chain_scm_material_wlj_dwl_df
--@exclude_input=argo_2.src_jxc_gyl_t_shsc_sale_price_df
--@exclude_input=argo_2.src_gyl_t_sap_shop_dict_df
--@exclude_input=argo_2.src_jxc_gyl_t_base_organization_df
--@exclude_input=argo_2.src_jxc_gyl_t_hy_sale_price_df
--@exclude_input=argo_2.src_jxc_gyl_t_customer_product_supply_rel_df
--@exclude_input=argo_2.dwd_dishnew_bom_material_df
--@exclude_input=argo_2.src_forecast_blacklist_dish_type_df
--@exclude_input=udi.src_ipms_wf_task_record_detail_di
--@exclude_input=udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
--@exclude_input=argo_2.src_forecast_special_dish_type_df
--@exclude_input=argo_2.dwd_dish_basck_classify_df
--@exclude_input=udi.src_ipms_pro_bom_material_df
--@exclude_input=udi.src_aidish_pro_bom_stock_consume_df
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=argo_2.ads_yc_store_dish_df
--@exclude_input=udi.src_aidish_pro_bom_area_df
--@exclude_input=argo_2.dwd_algo_material_relate_order_status_df
--@exclude_input=argo_2.src_sealstock_gyl_t_customer_product_rel_hf
--odps sql 
--********************************************************************--
--create time:2025-10-31 14:18:03
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;
SET odps.sql.udf.getjsonobj.new=true;

-- create table argo_2.dwd_algo_material_recommend_check_df(
--     city_name STRING COMMENT '城市',
--     store_code STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
--     parent_category_name STRING COMMENT '一级分类',
--     parent_category_id STRING COMMENT '一级分类编码',
--     category_name STRING COMMENT '二级分类',
--     category_id STRING COMMENT '二级分类编码',
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     real_qty_last5 BIGINT COMMENT 'T-5日实际营业桌数',
--     open_num_last7 DOUBLE COMMENT 'T-7日实际开货数量',
--     forecast_qty_2 BIGINT COMMENT 'T+2日预计桌数',
--     recommendnum DOUBLE COMMENT 'T日推荐开货数量',
--     sorting_inventory DOUBLE COMMENT 'T日盘点数',
--     change_amount DOUBLE COMMENT 'T日盘差',
--     sorting_inventory_last1 DOUBLE COMMENT 'T-1日盘点数',
--     change_amount_last1 DOUBLE COMMENT 'T-1日盘差',
--     open_num_low DOUBLE COMMENT '低峰日均开货量',
--     open_num_high DOUBLE COMMENT '高峰日均开货量',
--     material_base_unit_code STRING COMMENT '基本单位编码',
--     material_base_unit_name STRING COMMENT '基本单位',
--     safe_inventory DOUBLE COMMENT '安全库存',
--     surplus_available_stock DOUBLE COMMENT '计算时库存',
--     `version` STRING COMMENT '版本号',
--     business_type STRING COMMENT '是否直送',
--     divides STRING COMMENT 'ABC品',
--     safe_day INT COMMENT '安全天数',
--     add_last1 DOUBLE COMMENT 'T-1到货',
--     reduce_last1 DOUBLE COMMENT 'T-1出库',
--     sell_num DOUBLE COMMENT 'T&T+1理论出库数量',
--     trans_inventory_all DOUBLE COMMENT '在途库存',
--     sell_num_low DOUBLE COMMENT '低峰销量',
--     sell_num_hight DOUBLE COMMENT '高峰销量',
--     safe_inventory_avg DOUBLE COMMENT '周转需求库存',
--     forecast_inventory_avg DOUBLE COMMENT '预估可用库存',
--     recommendnum_hc DOUBLE COMMENT '核查开货数量',
--     `status` INT COMMENT '数据状态',
--     real_calc_sell DOUBLE COMMENT '今日实际出库',
--     forecast STRING COMMENT '预测值',
--     recommendnum_1 DOUBLE COMMENT '推荐数量',
--     recommendunit STRING COMMENT '推荐单位',
--     max_qty DOUBLE COMMENT '近30天最大日出库',
--     shop_id STRING,
--     source_code STRING,
--     real_inventory DOUBLE COMMENT '真实库存',
--     receive DOUBLE COMMENT '今日领用',
--     trans_inventory_all_real DOUBLE COMMENT '实时在途',
--     trans_inventory_today DOUBLE COMMENT '今日在途',
--     trans_inventory_tomorrow DOUBLE COMMENT '今日开货',
--     material_replace_code STRING COMMENT '物料替换关系',
--     is_short_sku DOUBLE COMMENT '是否短保品',
--     expiration_date DOUBLE COMMENT '保质期',
--     max_inventory_date STRING COMMENT '最近盘点日',
--     date_of_stocking STRING COMMENT '合计开货天数',
--     non_daily_leading_time STRING COMMENT '非日配到货天数',
--     recent_order_forbid_date_cnt STRING COMMENT '备货天数',
--     inventory_level STRING COMMENT '库存水位线',
--     store_delivery_type STRING COMMENT '门店类型',
--     order_type STRING COMMENT '订货方式',
--     hood_sign STRING COMMENT '是否兜底策略',
--     deliver_date STRING COMMENT '预计交货日期',
--     short_insurance_inventory DOUBLE COMMENT '短保品理论库存',
--     leading_time STRING COMMENT '备货周期',
--     sell_num_avg_today DOUBLE COMMENT 'T日高低峰参考均销量',
--     sell_num_avg_tomorrow DOUBLE COMMENT 'T+1日高低峰参考均销量',
--     sell_num_avg_after_tomorrow DOUBLE COMMENT 'T+2日高低峰参考均销量',
--     sell_num_avg_yesterday DOUBLE COMMENT 'T-1日高低峰参考均销量',
--     sell_num_avg_begin_inventory DOUBLE COMMENT '销售日期初量(销量用均值)',
--     sell_num_avg_sellday DOUBLE COMMENT '销售日高低峰销量',
--     trans_sell_num_avg DOUBLE COMMENT '在途周期消耗量',
--     spec_proportion DOUBLE COMMENT '开货规格',
--     real_order_num DOUBLE COMMENT '最终订货量',
--     min_target_inventory DOUBLE COMMENT '最小目标库存',
--     max_target_inventory DOUBLE COMMENT '最大目标库存',
--     is_weekend STRING COMMENT '日期性质',
--     redeuce_today STRING COMMENT 'T日出库',
--     is_thaw_time STRING COMMENT '是否解冻品',
--     is_chao_ma STRING COMMENT '是否抄码品',
--     forecast_today STRING COMMENT '今日预测',
--     forecast_tomorrow STRING COMMENT '明日预测',
--     forecast_after_tomorrow STRING COMMENT '后日预测',
--     rule_value STRING COMMENT '核查规则',
--     beginning_inventory STRING COMMENT '期初库存',
--     data_id STRING COMMENT '唯一主键',
--     next_order_date STRING COMMENT '非日配门店下个订货日',
--     is_order_day STRING COMMENT '今日是否开货',
--     sales_days STRING COMMENT '售卖天数',
--     is_open_gyl STRING COMMENT '物料是否可开货',
--     is_sale STRING COMMENT '菜品是否下架',
--     recommendunitcode STRING COMMENT '推荐单位编码',
--     turnover_day STRING COMMENT '理论周转天数（理论期初/高低峰销量）',
--     data_status STRING,
--     replace_material_status STRING COMMENT '正常，异常，该物料未配置替换物料集',
--     area STRING COMMENT '仓信息',
--     order_inspection STRING COMMENT '订货数据检测结果',
--     is_distribute STRING COMMENT '数据是否下发核查表',
--     if_manual_buffer STRING COMMENT '预测干预情况',
--     forecast_today_4 STRING COMMENT '订货日第4天预测',
--     forecast_today_5 STRING COMMENT '订货日第5天预测',
--     forecast_today_6 STRING COMMENT '订货日第6天预测',
--     forecast_today_7 STRING COMMENT '订货日第7天预测',
--     forecast_yesterday STRING COMMENT '订货日昨天预测（昨天为销售日时出的预测）',
--     calc_date_sale_log STRING COMMENT '订货日未来7天参考日均销量',
--     foc_rate STRING COMMENT '未来销量波动情况',
--     hood_order_type STRING COMMENT '短保品订货标识',
--     order_real_json STRING COMMENT '短保品近期下单数',
--     min_quantity STRING COMMENT '最小起订量',
--     final_date STRING,
--     limit_quantity_day STRING COMMENT '每日限购数量',
--     one_low_goods_arrived DOUBLE COMMENT '单物料低峰到货',
--     one_tall_goods_arrived DOUBLE COMMENT '单物料高峰到货',
--     today_plan_shipment DOUBLE COMMENT '今日预计开货',
--     recent_delivery_date DOUBLE COMMENT '最近一次开货的交货日期-dev',
--     recent_ship_num DOUBLE COMMENT '最近一次开货的交货数量',
--     recent_delivery_date1 STRING COMMENT '最近一次开货的交货日期',
--     open_store_type STRING COMMENT '物料加入智能开货方式',
--     days_since_inventory STRING COMMENT '最近盘点距开货日天数',
--     days_since_opengoods STRING COMMENT '物料加入智能开货天数',
--     recent_open_days STRING COMMENT '最近开货日距开货日天数',
--     count_is_normal STRING COMMENT '物料最近盘点是否异常',
--     dish_dd STRING COMMENT '新品已售天数',
--     dish_new_online_dd STRING COMMENT '新品上线天数',
--     is_new_type STRING COMMENT '新品类型：1有销售记录，2有对标品，3纯新品',
--     future_onthewaynum DOUBLE COMMENT '未来在途',
--     t_one_refer_order DOUBLE COMMENT '单物料T日参考订货',
--     t1_one_refer_order DOUBLE COMMENT '单物料T+1日参考订货',
--     t2_one_refer_order DOUBLE COMMENT '单物料T+2日参考订货',
--     t3_one_refer_order DOUBLE COMMENT '单物料T+3日参考订货',
--     t4_one_refer_order DOUBLE COMMENT '单物料T+4日参考订货',
--     t5_one_refer_order DOUBLE COMMENT '单物料T+5日参考订货',
--     t6_one_refer_order DOUBLE COMMENT '单物料T+6日参考订货',
--     t7_one_refer_order DOUBLE COMMENT '单物料T+7日参考订货',
--     t_set_refer_order DOUBLE COMMENT '物料集T日参考订货',
--     t1_set_refer_order DOUBLE COMMENT '物料集T+1日参考订货',
--     t2_set_refer_order DOUBLE COMMENT '物料集T+2日参考订货',
--     t3_set_refer_order DOUBLE COMMENT '物料集T+3日参考订货',
--     t4_set_refer_order DOUBLE COMMENT '物料集T+4日参考订货',
--     t5_set_refer_order DOUBLE COMMENT '物料集T+5日参考订货',
--     t6_set_refer_order DOUBLE COMMENT '物料集T+6日参考订货',
--     t7_set_refer_order DOUBLE COMMENT '物料集T+7日参考订货',
--     theory_stock DOUBLE COMMENT '计算日理论库存',
--     onthewaynum DOUBLE COMMENT '非日配目标库存(基本单位)',
--     day_diff STRING COMMENT '非日配备货天数',
--     base_recommend1 DOUBLE COMMENT '推荐实际订货量',
--     base_recommend_count INT COMMENT '推荐实际订货量使用次数',
--     strategy_his_sales STRING COMMENT '策略昨日销量',
--     wastage STRING COMMENT '是否小料台物料',
--    yc_brand_code STRING COMMENT '品牌编码',
--    yc_brand_name STRING COMMENT '品牌名称'
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='智能开货店物料核查表');

WITH  today_real_trans AS (
    SELECT 
        shop_id as pos_store_id,
        store_code as s1,
        material_code as m1,
        onthewaynum AS onthewaynum  
    FROM argo_2.dwd_stock_opengoods_ontheway_material_replace_hf 
    WHERE ds = ${todayhh}
        and REPLACE(SUBSTR(onthewaydate,1,10),'-','') = ${today}
),bom_relate_l AS 
    (SELECT material_code
    FROM argo_2.src_jxc_scm_material_group_relation_df AS a
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
      AND material_group_id IS NOT NULL
      AND dr = 'N'
    GROUP BY material_code
),
store AS (
    SELECT 
        store_code,
        store_old_code,
        store_name,
        pos_store_id,
        sap_store_id,
        customer_code,
        city_name,
        yc_brand_code,
        yc_brand_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
),
customer_product AS (
    SELECT 
        customer_code,sap_code 
    FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf 
    WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY customer_code,sap_code
),
thd AS (
    SELECT bp_material_code material_code,pos_store_id,store_code,data_status
    FROM  argo_2.dwd_algo_material_relate_order_status_df
    WHERE ds=MAX_PT('argo_2.dwd_algo_material_relate_order_status_df')
),

------------------------原alg_prd.ads_alg_materia_relate_di表---------------------
materia_relate_di_d_bom as (
    SELECT pos_store_id,
            store_code,
            bom_relate_id,
            dish_code
        FROM argo_2.dwd_bom_relate_view_df
        where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
),
materia_relate_di_dish AS (
    SELECT 
        pos_store_id,store_code,dish_code,MAX(dish_name) AS dish_name
    FROM cmdm.dim_itm_dish 
    WHERE ds = MAX_PT ('cmdm.dim_itm_dish')
        AND is_sale = 'Y'
        AND is_delete = 'N'
    GROUP BY pos_store_id,store_code,dish_code
    union 
    select shop_id as pos_store_id,shop_code as store_code,dish_code,max(dish_name) AS dish_name
    from argo_2.ads_yc_store_dish_df
    where ds = max_pt('argo_2.ads_yc_store_dish_df')
        and eff_status=1 
        and state=1
    group by shop_id,shop_code,dish_code
),
materia_relate_di_m_list AS (
    SELECT st.pos_store_id,materia_relate_id,MAX(bom_name) AS bom_name
        ,b.material_code,material_name
        ,WM_CONCAT(distinct ',',a.dish_code ||':'||a.dish_name) AS dish_list
    FROM (
        SELECT m_d_bom.pos_store_id,m_d_bom.store_code,bom_relate_id,m_d_bom.dish_code,materia_relate_di_dish.dish_name
        FROM materia_relate_di_d_bom m_d_bom
        LEFT JOIN materia_relate_di_dish
        ON m_d_bom.dish_code = materia_relate_di_dish.dish_code
          AND m_d_bom.pos_store_id = materia_relate_di_dish.pos_store_id
        --where m_d_bom.rn = 1
    ) a 
    JOIN argo_2.ads_algo_gyl_base_organization_day_df AS st
    ON a.pos_store_id = st.pos_store_id
        AND st.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df') 
    INNER JOIN (
        SELECT 
            bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
            ,stock_usage,stock_unit,stock_unit_code,dish_unicode,bom_name
            ,priority
        FROM (
            select *
            from udi.src_aidish_pro_bom_stock_consume_df
            WHERE ds = MAX_PT('udi.src_aidish_pro_bom_stock_consume_df') 
                AND status = 'Y' 
                AND dr ='N'
        ) AS b
        LEFT JOIN (
            SELECT  relate_id
                    ,MAX(material_name) AS bom_name
            FROM    udi.src_ipms_pro_bom_material_df --bom物料集
            WHERE   ds = MAX_PT('udi.src_ipms_pro_bom_material_df')
            AND     dr = 'N'
            GROUP BY relate_id
        ) a
        ON a.relate_id = b.materia_relate_id   
    ) b
    ON  a.bom_relate_id = b.bom_relate_id
    WHERE (
            NOT EXISTS(
                SELECT 1
                FROM argo_2.dwd_dish_basck_classify_df AS basck
                WHERE ds = MAX_PT('argo_2.dwd_dish_basck_classify_df')
                AND category_id IN ('47','34','41','44','43','45','42')
                AND a.pos_store_id = basck.pos_store_id
                AND a.dish_code = basck.dish_code
            )
            OR a.dish_code IN ( 
                SELECT split_part(txzt_text,',',2,2) AS dish_code 
                FROM (
                    SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                    FROM argo_2.src_forecast_special_dish_type_df 
                    WHERE ds = MAX_PT('argo_2.src_forecast_special_dish_type_df') 
                )
            )
        )
    GROUP BY st.pos_store_id,materia_relate_id,b.material_code,material_name
),

materia_relate_di as (
    SELECT pos_store_id AS shopid
        ,materia_relate_id
        ,bom_name
        ,material_code
        ,material_name
        ,dish_list
    FROM materia_relate_di_m_list
    WHERE dish_list IS NOT NULL
),

----------------------------------------------------------------------------------
tsp AS (    
    SELECT a.shopid,a.material_code
    FROM materia_relate_di AS a
    GROUP BY a.shopid,a.material_code
),
dish_off as (
    with relate_id AS (
        SELECT
            pos_store_id
            ,store_code
            ,relate.material_code
            ,dish_code
        FROM (
            SELECT 
                b.pos_store_id,b.store_code,a.bom_relate_id,a.dish_code,a.area_type
                ,ROW_NUMBER() OVER(PARTITION BY b.pos_store_id,b.store_code,a.dish_code ORDER BY a.area_type DESC) rn 
            FROM (
                SELECT 
                    area_code,area_name,bom_relate_id,dish_code,area_type,'X' AS flag
                FROM udi.src_aidish_pro_bom_area_df b
                WHERE ds = MAX_PT ('udi.src_aidish_pro_bom_area_df')
                    AND change_status = "1" 
                    AND channel_code IN ('SFWM','POS','315') 
                    AND dr ='N'
                    AND NOT EXISTS (
                        SELECT 'X'
                        FROM (
                            SELECT dish_code 
                            FROM cmdm.dim_itm_dish 
                            WHERE ds = MAX_PT('cmdm.dim_itm_dish') 
                                AND dish_name LIKE '%测试%' 
                            GROUP BY dish_code
                            union 
                            select dish_code
                            from argo_2.ads_yc_store_dish_df
                            where ds = max_pt('argo_2.ads_yc_store_dish_df')
                                and dish_name LIKE '%测试%' 
                            group by dish_code
                        ) a
                        WHERE a.dish_code = b.dish_code
                    ) 
            ) a 
            INNER JOIN (
                SELECT store_code,store_old_code,pos_store_id,store_name,NVL(city_code,1) AS city_id,1 AS cou,'X' AS flag
                FROM argo_2.ads_algo_gyl_base_organization_day_df
                where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
                and nation_code = 'CHN'
            ) b 
            ON a.flag = b.flag
                AND ((a.area_code = b.pos_store_id AND a.area_type = 3) OR (a.area_code = b.city_id AND a.area_type = 2) OR (IF(a.area_code = '',1,1) = b.cou AND a.area_type = 1) )
        ) bom_relate
        INNER JOIN (
            SELECT a.bom_relate_id,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.material_name,a.relate_id 
                ,a.bom_relate_id_b
                ,a.materia_relate_id
                ,a.material_code
                ,a.material_name_b
                ,a.standard_name
                ,a.standard_relate_id
                ,a.stock_usage
                ,a.stock_unit
                ,a.stock_unit_code
                ,a.dish_unicode
                ,a.priority
            FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df as a
            WHERE ds=MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
        ) relate
        ON  bom_relate.bom_relate_id = relate.bom_relate_id
        GROUP BY pos_store_id,store_code,relate.material_code,dish_code
    )
    ,dish_bom as (
        SELECT 
            t1.pos_store_id,
            t1.store_code,
            t1.dish_code,
            t1.material_code,
            is_delete,is_sale
        FROM (
            SELECT 
                a.pos_store_id,a.store_code,a.material_code,a.dish_code,is_delete,is_sale
            FROM relate_id a 
            INNER JOIN (
                SELECT a.pos_store_id,b.store_code,dish_code,is_delete,is_sale
                from (
                    select pos_store_id,dish_code,is_delete,is_sale
                    from cmdm.dim_itm_dish
                    where ds = max_pt('cmdm.dim_itm_dish')
                    and dish_unicode<>'' and dish_unicode is not null 
                    and dish_name NOT LIKE '%测试%' 
                    union 
                    select shop_id as pos_store_id,dish_code,
                        IF(state = '1','N','Y') as is_delete,
                        IF(eff_status = '1','Y','N') as is_sale 
                    from argo_2.ads_yc_store_dish_df
                    where ds = max_pt('argo_2.ads_yc_store_dish_df')
                    and dish_unicode<>'' and dish_unicode is not null 
                    and dish_name NOT LIKE '%测试%' 
                )  a 
                LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b 
                on a.pos_store_id = b.pos_store_id
                where b.ds=MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df') 
                    and b.pos_store_id is not null 
                GROUP BY a.pos_store_id,b.store_code,dish_code,is_delete,is_sale
            ) b 
            ON a.dish_code = b.dish_code 
                and a.pos_store_id = b.pos_store_id
        )t1
        GROUP BY t1.pos_store_id,t1.store_code,t1.material_code,t1.dish_code,is_delete,is_sale
    )
    ,task_record_detail_dish_off AS (
        SELECT 
            t1.dish_code,t1.shop_id,t2.store_code,t2.material_code,dish_off_status
        FROM (
            SELECT a.dish_code
                ,a.shop_id
                ,st.store_code
                ,a.detail_type
                ,a.status
                ,case when status in (2,11,6) THEN '菜品下架完成'
                    when status in (21) THEN '菜品下架中' END dish_off_status
                ,create_time_dt
            FROM (
                SELECT  shop_id
                    ,status
                    ,dish_code
                    ,dr
                    ,detail_type
                    ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                    ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))),'yyyymmdd') create_time_dt
                    ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT))),'yyyymmdd') modify_time_dt
                    ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_code ORDER BY create_time desc) AS rn 
                FROM udi.src_ipms_wf_task_record_detail_di 
                WHERE ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
                    AND dr = 'N'
                    AND dish_code IS NOT NULL 
                    AND dish_code<>''
                    AND status in (2,11,6,21)
                    AND detail_type IN ('SC23','21','08') 
            ) AS a
            LEFT JOIN (
                select *
                from argo_2.ads_algo_gyl_base_organization_day_df
                where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) AS st  
            ON a.shop_id = st.pos_store_id
            WHERE rn=1 
                AND store_code is NOT NULL  
                AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-7,'dd'),'yyyymmdd')
        )t1
        LEFT JOIN dish_bom t2 
        ON t1.dish_code=t2.dish_code 
            and t1.shop_id=t2.pos_store_id
    ),
    task_record_detail_dish_on AS (
        SELECT 
            t1.dish_code,t1.shop_id,t2.store_code,t2.material_code,dish_on_status
        FROM (
            SELECT a.dish_code
                ,a.shop_id
                ,st.store_code
                ,a.detail_type
                ,a.status
                ,case when status in (2,11,6) THEN '菜品上架完成'
                    when status in (21) THEN '菜品上架中' END dish_on_status
                ,create_time_dt
            FROM (
                SELECT shop_id
                    ,status
                    ,dish_code
                    ,dr
                    ,detail_type
                    ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                    ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))),'yyyymmdd') create_time_dt
                    ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT))),'yyyymmdd') modify_time_dt
                    ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_code ORDER BY create_time desc) AS rn 
                FROM udi.src_ipms_wf_task_record_detail_di 
                WHERE ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
                    AND dr = 'N'
                    AND dish_code IS NOT NULL AND dish_code<>''
                    AND status in (2,11,6,21)
                    AND detail_type IN ('01','03','04','06','10','20','SC24') 
            ) AS a
            LEFT JOIN (
                select *
                from argo_2.ads_algo_gyl_base_organization_day_df
                where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) AS st  
            ON a.shop_id = st.pos_store_id
            WHERE rn=1 
                AND store_code is NOT NULL 
                AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
        )t1
        LEFT JOIN dish_bom t2 
        ON t1.dish_code=t2.dish_code and t1.shop_id=t2.pos_store_id
    )

    SELECT 
        a.shop_id as pos_store_id,a.store_code,a.material_code,a.dish_off_status,
        COLLECT_SET(b.dish_code) AS dish_code_list
    FROM task_record_detail_dish_off a
    LEFT JOIN (
        SELECT pos_store_id,store_code,material_code,dish_code 
        from (
            select pos_store_id,store_code,material_code,dish_code 
            from dish_bom
            WHERE is_delete='N' and is_sale='Y'
            GROUP BY pos_store_id,store_code,material_code,dish_code
            UNION 
            select shop_id as pos_store_id,store_code,material_code,dish_code 
            from task_record_detail_dish_on
            GROUP BY shop_id,store_code,material_code,dish_code
        )t 
        GROUP BY pos_store_id,store_code,material_code,dish_code 
    ) b 
    ON a.material_code=b.material_code and a.shop_id=b.pos_store_id and a.dish_code<>b.dish_code
    LEFT ANTI JOIN (
        select dish_code 
        from task_record_detail_dish_off 
        group by dish_code
    ) c 
    ON c.dish_code=b.dish_code
    LEFT ANTI JOIN (
        SELECT split_part(txzt_text,',',2,2) AS dish_code 
        FROM (
            SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
            FROM argo_2.src_forecast_blacklist_dish_type_df 
            WHERE ds = MAX_PT('argo_2.src_forecast_blacklist_dish_type_df')
        )
    ) d on d.dish_code=b.dish_code
    LEFT ANTI JOIN (
        SELECT dish_code
        FROM (
            select *
            from argo_2.dwd_dish_basck_classify_df
            WHERE ds = MAX_PT('argo_2.dwd_dish_basck_classify_df')
                AND category_id IN ('47','34','41','44','43','45','42')
        ) a
        LEFT ANTI JOIN (
            SELECT split_part(txzt_text,',',2,2) AS dish_code 
            FROM (
                SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                FROM argo_2.src_forecast_special_dish_type_df 
                WHERE ds = MAX_PT('argo_2.src_forecast_special_dish_type_df')
            )
        )b 
        ON a.dish_code=b.dish_code
        GROUP BY dish_code
    ) e 
    ON e.dish_code=b.dish_code
    WHERE a.material_code IS NOT NULL 
    GROUP BY a.shop_id,a.store_code,a.material_code,a.dish_off_status
    HAVING SIZE(dish_code_list)=0
),
material_recommend_old AS (
    SELECT 
        DATEADD(TO_DATE('${today}','yyyymmdd'),CAST(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.fc_inv.leading_time') AS int)+1,'dd') AS sale_date
        ,a.shopid,shopname,a.material_code,a.material_name,a.store_code,business_type,unitdenominator,unitmolecule
        ,orderdate,recommendunit,recommendunitcode,version
        --,status  --这里
        ,CASE WHEN xlt.material_code IS NOT NULL --消耗品物料
                AND NVL(xlt_yxj.rn,2) > 1 --替换物料集优先级
                AND xlt_yxj.sap_code_new IS NOT NULL --替换可开货
            THEN 1
            WHEN xlt.material_code IS NOT NULL --消耗品物料
                AND NVL(xlt_yxj.rn,2) > 1 --替换物料集优先级
                AND xlt_yxj.sap_code_new IS NULL --替换不可开货
                AND bom_relate_l.material_code IS NOT NULL --有无替换物料集
            THEN 2
            ELSE status
        END AS status
        ,sourcecode AS source_code
        ,case when status IN ('0','3') AND d.dish_off_status is not null THEN 0 ELSE a.recommendnum END recommendnum
        ,null AS safe_inventory
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.divides') AS divides
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.safe_day') AS safe_day
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.is_short_sku') AS is_short_sku
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.expiration_date') AS expiration_date
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.fc_inv.trans_inventory_all') AS trans_inventory_all -- 早截单 15点 其余 8点无需特殊化
        ,if(NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.order_type'),"") !='早截单' ,
            NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0), CONCAT("$.fc_inv.trans_inventory.", '${today}', ".unsigned_inventory")),0),
            NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0), CONCAT("$.fc_inv.trans_inventory.", '${today}', ".unsigne_inventory_signfor")),0)) AS trans_inventory_today
        ,nvl(c.onthewaynum,0) as trans_inventory_today1
        , if(NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.order_type'),"") !='早截单' ,
            NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0), CONCAT("$.fc_inv.trans_inventory.", '${today+1}', ".unsigned_inventory")),0),
            NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0), CONCAT("$.fc_inv.trans_inventory.", '${today+1}', ".unsigne_inventory_signfor")),0)) AS trans_inventory_tomorrow
        ,if(NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.order_type'),"") !='早截单' ,
            NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0), CONCAT("$.fc_inv.trans_inventory.", '${today+2}', ".unsigned_inventory")),0),
            NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0), CONCAT("$.fc_inv.trans_inventory.", '${today+2}', ".unsigne_inventory_signfor")),0)) AS trans_inventory_t2
        ,if(NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.order_type'),"") !='早截单' ,
            NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0), CONCAT("$.fc_inv.trans_inventory.", '${today+3}', ".unsigned_inventory")),0),
            NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0), CONCAT("$.fc_inv.trans_inventory.", '${today+3}', ".unsigne_inventory_signfor")),0)) AS trans_inventory_t3
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.fc_inv.real_calc_sell') AS real_calc_sell
        ,CONCAT('${today}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today}'),'$.forecast_qty'),','
        ,'${today+1}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today+1}'),'$.forecast_qty'),','
        ,'${today+2}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today+2}'),'$.forecast_qty'),','
        ,'${today+3}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today+3}'),'$.forecast_qty'),','
        ,'${today+4}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today+4}'),'$.forecast_qty'),','
        ,'${today+5}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today+5}'),'$.forecast_qty'))
             AS forecast
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.real_inventory') AS real_inventory
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.receive') AS receive
        ,null AS new_beginning_inventory
        ,null AS date_of_stocking
        ,null AS non_daily_leading_time
        ,COALESCE(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.recent_order_forbid_date_cnt'),
        GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.recent_order_forbid_date_cnt'),0) AS recent_order_forbid_date_cnt
        ,NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.deduct.inventory_level'),0) AS inventory_level
        ,null AS store_delivery_type
        ,NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.order_type'),"") AS order_type
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.onthewaynum') AS onthewaynum_new
        ,df.day_diff
        ,NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.hood_sign'),"false") AS hood_sign
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.str_deliver_date') AS deliver_date
        ,null AS short_insurance_inventory
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.fc_inv.leading_time') AS leading_time
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.fc_inv.min_target_inventory') AS min_target_inventory
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.fc_inv.max_target_inventory') AS max_target_inventory
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.is_work_time') as is_thaw_time
        ,null as is_chao_ma
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today}'),'$.forecast_qty') as forecast_today
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today+1}'),'$.forecast_qty') as forecast_tomorrow
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today+2}'),'$.forecast_qty') as forecast_after_tomorrow
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today+3}'),'$.forecast_qty') as forecast_today_4
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today+4}'),'$.forecast_qty') as forecast_today_5
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today+5}'),'$.forecast_qty') as forecast_today_6
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.fc_list'), '$.${today+6}'),'$.forecast_qty') as forecast_today_7
        ,NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.next_order_date'),0) AS next_order_date
        ,IF (GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.order_forbid_date_list') LIKE IF(NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.order_type'),"") = '早截单','%${today+1}%','%${today}%'),'否','是') AS is_order_day
        ,sourcecode,REPLACE(calc_log,'NaN',0) AS calc_log
        ,d.dish_off_status as d_dish_off_status
        ,xp.material_code as xp_material_code
        ,thd.data_status as thd_data_status
        ,tsp.material_code as tsp_material_code
        ,IF (GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.material_status') = 0,0,1) AS material_dish_status
        ,NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.sale_date_sale'),0) AS sale_date_sale
        ,NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.calc_date_sale'),0) AS calc_date_sale
        ,NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.tomorrow_sale'),0) AS tomorrow_sale
        ,NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.after_tomorrow_sale'),0) AS after_tomorrow_sale
        ,NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.yesterday_sale'),0) AS yesterday_sale
        ,NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.calc_date_sale_log'),0) AS calc_date_sale_log
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.hood_order_type') AS hood_order_type
        ,null AS order_real_json
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.rslt_spec.min_quantity') AS min_quantity
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.final_date') as final_date
        ,DATEDIFF(FROM_UNIXTIME(unix_timestamp(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.final_date'), 'yyyyMMdd')), FROM_UNIXTIME(unix_timestamp('${today}', 'yyyyMMdd'))) - 1 as cal_leading_time
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.his_recommend') as base_recommend1
        ,GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.his_recommend_count') as base_recommend_count
    FROM (
        select *
        from argo_2.ads_material_recommend_num_di
        where ds = 'result'
    ) AS a
    LEFT JOIN thd
    ON a.shopid = thd.pos_store_id
        AND a.material_code = thd.material_code
    LEFT JOIN tsp
    ON a.shopid = tsp.shopid
        AND a.material_code = tsp.material_code
    LEFT JOIN (
        select *
        from argo_2.dwd_dishnew_bom_material_df
        where ds = MAX_PT('argo_2.dwd_dishnew_bom_material_df')
    ) AS xp
    ON a.shopid = xp.pos_store_id
        AND a.material_code = xp.material_code
    left JOIN today_real_trans c
    on c.pos_store_id = a.shopid and c.m1 = a.material_code
    LEFT JOIN dish_off d
    on a.shopid=d.pos_store_id 
        and a.material_code=d.material_code
    LEFT JOIN (
        select *
        from argo_2.dwd_strategy_inputdata_merge_hf
        where ds = MAX_PT('argo_2.dwd_strategy_inputdata_merge_hf')
    ) AS df
    ON a.shopid = df.pos_store_id
        AND a.material_code = df.material_code
    LEFT JOIN (
        SELECT shop_id,material_code
            ,MAX(top_table2) AS top_table2
            ,MAX(low_table2) AS low_table2
            ,MAX(re_top_table2) AS re_top_table2
            ,MAX(re_low_table2) AS re_low_table2
            ,MAX(calc_inventory) AS calc_inventory
            ,MAX(lg) AS lg
        FROM argo_2.dwd_small_start_inventory_df
        WHERE ds = MAX_PT('argo_2.dwd_small_start_inventory_df')
        GROUP BY shop_id,material_code
    ) AS xlt
    ON a.material_code = xlt.material_code
        AND a.shopid = xlt.shop_id
    LEFT JOIN (
        SELECT pos_store_id AS shop_id,material_code
            ,MAX(sap_code_new) AS sap_code_new
            ,rn
        FROM argo_2.dwd_material_relate_priority_df_wastage_strategy
        WHERE ds = MAX_PT('argo_2.dwd_material_relate_priority_df_wastage_strategy')
        GROUP BY pos_store_id,material_code,rn
    ) AS xlt_yxj
    ON a.material_code = xlt_yxj.material_code
        AND a.shopid = xlt_yxj.shop_id
    LEFT JOIN bom_relate_l
    ON a.material_code = bom_relate_l.material_code
),

dwd_algo_material_price_df as (
    SELECT customer_id,
        product_id,
        price
    FROM (    
        SELECT (CASE WHEN cc.code is null then b.customer_id else cc.code END) as customer_id,
            b.product_id
            , c.price
        from (
            select *
            from argo_2.src_jxc_gyl_t_customer_product_supply_rel_df
            where ds = MAX_PT('argo_2.src_jxc_gyl_t_customer_product_supply_rel_df')
                and customer_type IN ('2', '3') 
                and is_default=1
                and customer_type = '2'
        ) b
        inner join (
            select *
            from argo_2.src_jxc_gyl_t_hy_sale_price_df
            where ds = MAX_PT('argo_2.src_jxc_gyl_t_hy_sale_price_df')
                and tenant_code = 'shsc' 
                and status=1 
                and REPLACE(SUBSTR(start_time,1,10),'-','') <= '${today}' 
                AND REPLACE(SUBSTR(end_time,1,10),'-','') >= '${today}'
        ) c 
        on b.product_id=c.sku_id 
            and b.cooperate_business_id=c.factory_code 
        LEFT JOIN (
            select *
            from argo_2.src_jxc_gyl_t_base_organization_df
            where ds = MAX_PT('argo_2.src_jxc_gyl_t_base_organization_df')
        ) AS cc
        ON cc.parent_code = b.customer_id
        UNION 
        select b.customer_id, b.product_id
            ,(case when a.sap_cust_code is null then e.price else d.price end) as price--,'sh' as source
        FROM ( 
            SELECT (CASE WHEN cc.code is null then b.customer_id else cc.code END) as customer_id
                ,b.product_id,b.cooperate_business_id
            FROM (
                select *
                from argo_2.src_jxc_gyl_t_customer_product_supply_rel_df
                where ds = MAX_PT('argo_2.src_jxc_gyl_t_customer_product_supply_rel_df')
                    and customer_type IN ('2', '3') 
                    and is_default=1
                    and customer_type = '2'
            ) b 
            LEFT JOIN (
                select *
                from argo_2.src_jxc_gyl_t_base_organization_df
                where ds = MAX_PT('argo_2.src_jxc_gyl_t_base_organization_df')
            ) AS cc
            ON cc.parent_code = b.customer_id
        ) AS b
        left join argo_2.src_gyl_t_sap_shop_dict_df AS a
        ON a.shop_id = b.customer_id
            AND a.ds = MAX_PT('argo_2.src_gyl_t_sap_shop_dict_df')
        left join argo_2.src_jxc_gyl_t_shsc_sale_price_df d 
        on b.product_id=d.sku_id 
            and b.cooperate_business_id=d.factory_code 
            and d.status=1 
            and REPLACE(SUBSTR(d.start_time,1,10),'-','') <= '${today}' 
            AND REPLACE(SUBSTR(d.end_time,1,10),'-','') >= '${today}'
            and d.cust_code = a.sap_cust_code 
            AND d.ds = MAX_PT('argo_2.src_jxc_gyl_t_shsc_sale_price_df')
        left join argo_2.src_jxc_gyl_t_shsc_sale_price_df e 
        on b.product_id=e.sku_id 
            and b.cooperate_business_id=e.factory_code 
            and e.status=1 
            and REPLACE(SUBSTR(e.start_time,1,10),'-','') <= '${today}' 
            AND REPLACE(SUBSTR(e.end_time,1,10),'-','') >= '${today}'
            and e.cust_code is null
            AND e.ds = MAX_PT('argo_2.src_jxc_gyl_t_shsc_sale_price_df')
    )
    WHERE NVL(price,0) > 0
),
material_recommend AS (
    SELECT 
        *
        ,CASE 
            WHEN status IN ('0','3') AND d_dish_off_status is not null THEN d_dish_off_status
            WHEN status IN ('0','3') THEN '正常'
            WHEN NOT EXISTS(
                SELECT 1
                FROM (
                    SELECT store.pos_store_id,store.store_code,ll.product_id
                    FROM dwd_algo_material_price_df AS ll
                    JOIN store 
                    ON ll.customer_id = store.customer_code 
                ) AS ll
                WHERE ll.pos_store_id = a.shopid
                    AND ll.product_id = a.sourcecode
            ) THEN '物料无价格信息'
            WHEN sourcecode IS NULL OR sourcecode = '' THEN '蜀海不可开货'
            WHEN GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.is_not_order_day') = 'true' THEN '配置今日不开货'
            WHEN GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.material_status') = 0 THEN '菜品未售卖'
            WHEN GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.material_status') = -1 THEN '缺失BOM数据'
            WHEN IF(IF(a.is_order_day = '是',DATEDIFF(TO_DATE(a.next_order_date,'yyyymmdd'),TO_DATE(SUBSTR(IF(a.order_type = '早截单','${today+1}','${today}'),1,8),'yyyymmdd'),'dd'),0)<0,0,IF(a.is_order_day = '是',DATEDIFF(TO_DATE(a.next_order_date,'yyyymmdd'),TO_DATE(SUBSTR(IF(a.order_type = '早截单','${today+1}','${today}'),1,8),'yyyymmdd'),'dd'),0))=90
                THEN '备货天数异常'
            WHEN xp_material_code IS NOT NULL THEN '新品菜品无预测'
            WHEN thd_data_status IS NOT NULL THEN thd_data_status
            WHEN tsp_material_code IS NULL THEN '特殊品类无预测'
            ELSE '其他'
        END AS data_status
    from material_recommend_old a
),
inventory AS (
    SELECT 
        shop_id,material_code,available_stock,ds
    FROM argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf
    WHERE ds = '${todayhh}'
),
open1 AS (
    SELECT 
        shop_id,material_code,
        set_low_goods_arrived,
        set_tall_goods_arrived,
        one_low_goods_arrived,
        one_tall_goods_arrived
    FROM argo_2.dws_chain_scm_material_wlj_dwl_df a 
    WHERE ds = MAX_PT ('argo_2.dws_chain_scm_material_wlj_dwl_df')
),
today_plan_ship as (
    WITH material AS (
        SELECT pos_store_id
            ,store_name as shop_name
            ,material_code
            ,material_name
            ,store_code
            ,customer_code
        FROM argo_2.dwd_jxc_store_material_base_df
        where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
        GROUP BY pos_store_id,store_name,material_code,material_name,store_code,customer_code
    )
    ,table1 AS (
        SELECT 
            t.order_code,
            t.customer_code,
            t.delivery_date,
            t.create_time,
            t.unit_no,
            t.sap_product_code,
            SUM(t.total_real_ship_num) AS total_real_ship_num_sum
        FROM (
            SELECT 
                b.order_code,
                b.customer_code,
                b.delivery_date,
                b.create_time,
                a.unit_no,
                a.sap_product_code,
                a.real_ship_num AS total_real_ship_num
            FROM (
                SELECT 
                    order_code,
                    sap_product_code,
                    sum(NVL(real_ship_num, order_num)) AS real_ship_num, 
                    unit_no
                FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE ds = ${today}
                    AND hh = ${hour}
                    and item_status <> 'cancel'
                GROUP BY order_code,
                    sap_product_code,
                    unit_no
            ) a
            INNER JOIN (
                SELECT 
                    order_code,
                    customer_code,
                    delivery_date,
                    create_time
                FROM udi.ods_supc_gyl_t_hi_order_hh_df
                WHERE ds = ${today}
                    AND hh = ${hour}
                    and REPLACE(SUBSTR(create_time, 1, 10), '-', '') = ${today}
                    AND REPLACE(SUBSTR(delivery_date, 1, 10), '-', '') = ${tomorrow}
            ) b
            ON a.order_code = b.order_code 
        ) t
        GROUP BY 
            t.order_code,
            t.customer_code,
            t.delivery_date,
            t.create_time,
            t.unit_no,
            t.sap_product_code     
    )
    ,table2 AS (
        SELECT  material_code -- 物料编码
            ,customer_code
            ,SUM(recommend_byyy) AS total_yesterday_recommend_num -- 推荐订货数
        FROM argo_2.dwd_jxc_order_sale_stock_all_index_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_order_sale_stock_all_index_df')
        GROUP BY material_code
                ,customer_code
    )
    ,table3 AS (
        SELECT DISTINCT material_code -- 物料编码
            ,material_name -- 物料名称
            ,material_base_unit_code -- 物料基本单位
            ,material_base_unit_name AS unit_name -- 物料基本单位名称
            ,material_unit_code -- 物料开货单位编码
            ,unit_denominator -- 开货单位转基本单位分母
            ,unit_molecule -- 开货单位转基本单位分子
        FROM argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ),
    table4 as (  -- 做单位处理
        SELECT  
            t1.order_code
            ,t1.customer_code
            ,t1.delivery_date
            ,t1.create_time
            ,t1.unit_no
            ,t1.sap_product_code
            ,t1.total_real_ship_num_sum
            ,cast(nvl(t1.total_real_ship_num_sum*t3.unit_molecule/t3.unit_denominator,0)AS DOUBLE) as onTheWayNum
        FROM table1 t1  -- 明细表
        left join table3 t3
        on t1.sap_product_code=t3.material_code
            and t1.unit_no = t3.material_unit_code
    ),
    table5 as (  -- 店物料的一个下单量
        select 
            customer_code,
            sap_product_code,
            sum(t4.onTheWayNum) as onTheWayNum 
        from table4 t4
        GROUP BY  customer_code,sap_product_code
    ),
    table6 as ( -- 主表关联上 两个字段
        select 
            m.pos_store_id
            ,m.shop_name
            ,m.material_code
            ,m.material_name
            ,m.customer_code
            ,m.store_code
            ,t5.onTheWayNum
            ,t2.total_yesterday_recommend_num
        from material m
        LEFT join table5 t5
        on m.customer_code=t5.customer_code 
            and m.material_code=t5.sap_product_code
        left JOIN  table2 t2
        on m.customer_code=t2.customer_code 
            and m.material_code=t2.material_code
    ),
    today_plan_shipment_df as (
        SELECT t6.pos_store_id,
            t6.shop_name,
            t6.material_code,
            t6.material_name,
            t6.customer_code,
            t6.store_code,
            t6.onTheWayNum,
            t6.total_yesterday_recommend_num,
            nvl(t6.onTheWayNum,nvl(t6.total_yesterday_recommend_num,0)) as today_plan_shipment 
        FROM table6 t6
    )

    SELECT
        pos_store_id,
        material_code,
        store_code, 	
        today_plan_shipment 
    from today_plan_shipment_df
),
recent_date as(
    WITH store AS (
        SELECT 
                store_code,store_name,pos_store_id,
                sap_store_id
                ,customer_code as code
                ,city_name
            FROM argo_2.ads_algo_gyl_base_organization_day_df
            where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        ),
        table1 AS (
            select customer_code,unit_no,sap_product_code,delivery_date,sum(real_ship_num_sum) as real_ship_num_sum from (
            SELECT 
                t.order_code,t.customer_code,REPLACE(SUBSTR(t.delivery_date,1,10),'-','') delivery_date,t.unit_no,
                t.sap_product_code,t.arrival_period,
                SUM(t.real_ship_num) AS real_ship_num_sum
            FROM (
                SELECT 
                    b.order_code,b.customer_code,b.delivery_date,a.unit_no,
                    a.sap_product_code,a.arrival_period,a.real_ship_num 
                FROM (
                    SELECT 
                        order_code,sap_product_code,
                        sum(NVL(real_ship_num, order_num)) AS real_ship_num, 
                        unit_no,arrival_period
                    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
                    WHERE ds = ${today}
                        AND hh = ${hour}
                        and item_status <> 'cancel'
                    GROUP BY order_code,sap_product_code,unit_no,arrival_period
                ) a
                INNER JOIN (
                    SELECT 
                        order_code,customer_code,delivery_date
                    FROM udi.ods_supc_gyl_t_hi_order_hh_df
                    WHERE ds = ${today}
                        AND hh = ${hour}
                        AND TO_CHAR(delivery_date, 'yyyymmdd') < ${today}
                ) b
                ON a.order_code = b.order_code
            ) t
            GROUP BY 
                t.order_code,
                t.customer_code,
                t.delivery_date,
                t.unit_no,
                t.sap_product_code,
                t.arrival_period     
            )
            GROUP BY  customer_code,unit_no,sap_product_code,delivery_date
        )
        ,
        ranked_data AS (
            SELECT *,
                ROW_NUMBER() OVER (
                    PARTITION BY customer_code,sap_product_code
                    ORDER BY delivery_date  DESC 
                ) AS rn
            FROM table1
        )

        -- 筛选出每个分组内 rn 为 1 的记录，即距离当天最近的 delivery_date 那组数据
        ,t2 as (
            SELECT 
                customer_code,
                delivery_date,
                unit_no,
                sap_product_code,
                real_ship_num_sum
            FROM ranked_data
            WHERE rn = 1
        )
        ,table3 as (
            SELECT 
                t2.customer_code,
                t2.delivery_date,
                t2.unit_no,
                t2.sap_product_code,
                t2.real_ship_num_sum,
                s.pos_store_id,
                s.store_code,
                s.store_name
            from t2 
            left join store s
            on t2.customer_code = s.code
            where s.code is not null
        )
        ,table4 AS (  --读取基本单位数据
            SELECT  DISTINCT material_code -- 物料编码
                ,material_name -- 物料名称
                ,material_base_unit_code -- 物料基本单位
                ,material_base_unit_name AS unit_name -- 物料基本单位名称
                ,material_unit_code -- 物料开货单位编码
                ,unit_denominator -- 开货单位转基本单位分母
                ,unit_molecule -- 开货单位转基本单位分子
            FROM argo_2.dwd_jxc_scm_material_unit_base_df
            WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
        ),
        recent_delivery_df as (
            SELECT  
                t3.customer_code
                ,t3.delivery_date as recent_delivery_date
                ,t3.sap_product_code as material_code
                ,t3.pos_store_id
                ,t3.store_code
                ,cast(nvl(t3.real_ship_num_sum*t4.unit_molecule/t4.unit_denominator,0)AS DOUBLE) as recent_ship_num
                ,t3.unit_no
                ,t4.unit_name
            FROM table3 t3  
            left join table4 t4
            on t3.sap_product_code=t4.material_code
                and t3.unit_no = t4.material_unit_code
        )

    select material_code,
        pos_store_id,
        store_code,
        replace(SUBSTR(recent_delivery_date,1,10),'-','') as recent_delivery_date1,
        recent_ship_num,
        null as recent_delivery_date
    from recent_delivery_df
),
openstore_type as(
    select 
        shop_id as pos_store_id,
        store_code,
        material_code,
        open_store_type,          --物料加入智能开货方式
        days_since_inventory,    --最近盘点距开货日天数
        days_since_opengoods,    --物料加入智能开货天数
        recent_open_days         --最近开货日距开货日天数
    from argo_2.ads_algo_open_store_type_df
    where ds =MAX_PT('argo_2.ads_algo_open_store_type_df')
),
inv_count_isnormal as(
    select pos_store_id,
        store_code,
        material_code,
        is_normal as count_is_normal            --物料最近盘点是否异常
    from argo_2.dwd_algo_inventory_count_isnormal_df
    where ds =MAX_PT('argo_2.dwd_algo_inventory_count_isnormal_df')
),
dish_new_type as (
    select shop_id as pos_store_id,
        store_code,
        material_code,
        ROUND(dish_dd,0) AS dish_dd,               --新品已售天数
        dish_new_online_dd,    --新品上线天数
        is_new_type            --新品类型：1有销售记录，2有对标品，3纯新品
    from argo_2.dwd_algo_dish_new_days_type_df
    where ds=MAX_PT('argo_2.dwd_algo_dish_new_days_type_df')
),
future_onthewaynum as (
    SELECT 
        pos_store_id,
        store_code,
        shopname,
        material_code,
        SUM(onthewaynum) AS future_onthewaynum
    FROM (
        -- 子查询筛选出满足条件的记录
        SELECT 
            shop_id as pos_store_id,
            store_code,
            shop_name as shopname,
            material_code,
            onthewaynum,
            onthewaydate
        FROM argo_2.dwd_stock_opengoods_ontheway_material_replace_hf 
        WHERE ds = '${todayhh}'
            AND TO_CHAR(onthewaydate, 'yyyymmdd') > '${today}'
    ) subquery
    GROUP BY 
        pos_store_id,
        store_code,
        shopname,
        material_code
),
future_refer_order as(
    select pos_store_id,store_code,material_code,
        t_one_refer_order,t1_one_refer_order,t2_one_refer_order,t3_one_refer_order,
        t4_one_refer_order,t5_one_refer_order,t6_one_refer_order,t7_one_refer_order,
        t_set_refer_order,t1_set_refer_order,t2_set_refer_order,t3_set_refer_order,
        t4_set_refer_order,t5_set_refer_order,t6_set_refer_order,t7_set_refer_order
    from argo_2.ads_algo_future_refer_order_df
    where ds=MAX_PT('argo_2.ads_algo_future_refer_order_df')
),
open3 AS (
    SELECT
        shop_id,
        material_code,
        material_base_unit_code,
        'add' as type,
        max(t_1_arrive) as open_num_today
    FROM argo_2.dwd_change_record_static_hf
    WHERE ds = '${todayhh}' 
        and t_1_arrive is not null
    GROUP BY shop_id,material_code,material_base_unit_code
    UNION 
    SELECT
        shop_id,
        material_code,
        material_base_unit_code,
        'reduce' as type,
        max(t_1_out) as open_num_today
    FROM argo_2.dwd_change_record_static_hf
    WHERE ds = '${todayhh}' 
        and t_1_out is not null
    GROUP BY shop_id,material_code,material_base_unit_code  
),
open3_new AS (SELECT
        shop_id,
        material_code,
        max(replace_yesterday_out) as change_amount
    FROM argo_2.dwd_change_record_static_hf
    WHERE ds = '${todayhh}' 
        and replace_yesterday_out is not null
    GROUP BY shop_id,material_code
),
sell1_new AS (--节假日修正高低峰
    SELECT 
        shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
    FROM argo_2.ads_algo_material_avg_dailysales_fix_df 
    WHERE ds = MAX_PT ('argo_2.ads_algo_material_avg_dailysales_fix_df')
),
inventory_count AS (
    SELECT 
        shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code
        ,sorting_inventory,change_amount
    FROM (
        SELECT 
            shop_id,inventory_date,sorting_inventory,cast(change_amount as DOUBLE) as change_amount,material_code
            ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
        FROM udi.ods_chain_scm_inventory_count_details_df
        WHERE ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
    )
    WHERE rn = 1    
),

replace_material AS (
    SELECT
        material_code,MAX(material_group_id) AS material_replace_code
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
    GROUP BY material_code
),
inventory_count_two_old AS (
    SELECT
        t1.shop_id
        ,MAX(t1.inventory_date) AS inventory_date,t1.material_code
        ,sum(cast(change_amount as DOUBLE)) as change_amount
        ,MAX(t1.material_replace_code) as material_replace_code
    FROM (
        SELECT 
            shop_id,inventory_date,material_code,material_replace_code
        FROM (
            SELECT 
                a.shop_id,SUBSTR(REPLACE(a.inventory_date,'-',''),1,8) AS inventory_date
                ,a.material_code
                ,MAX(b.material_replace_code) AS material_replace_code
                ,ROW_NUMBER() OVER (PARTITION BY a.shop_id,a.material_code ORDER BY SUBSTR(REPLACE(a.inventory_date,'-',''),1,8) DESC) rn 
            FROM udi.ods_chain_scm_inventory_count_details_df AS a
            LEFT JOIN replace_material b  
            ON a.material_code = b.material_code
            WHERE ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
            GROUP BY a.shop_id,SUBSTR(REPLACE(a.inventory_date,'-',''),1,8),a.material_code
        )
        WHERE rn <= 2
    ) t1
    JOIN (
        SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,cast(change_amount as DOUBLE) as change_amount
        FROM udi.ods_chain_scm_inventory_count_details_df
        WHERE ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
    ) t2
    ON t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
    group by t1.shop_id,t1.material_code 
),
daily_inventory_summary AS ( -- 先按店、替换物料集、盘点日期进行聚合
    SELECT 
        a.shop_id,
        SUBSTR(REPLACE(a.inventory_date, '-', ''), 1, 8) AS inventory_date,
        b.material_replace_code,
        SUM(CAST(a.change_amount * NVL(c.conversion_scale, 1) AS DOUBLE)) AS daily_change_amount --替换物料集基本单位
    FROM udi.ods_chain_scm_inventory_count_details_df a
    JOIN replace_material b ON a.material_code = b.material_code
    LEFT JOIN (
        SELECT 
            material_group_id AS material_replace_code,
            material_code,
            CAST(conversion_scale AS DOUBLE) AS conversion_scale
        FROM argo_2.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
            AND dr = 'N'
    ) c ON a.material_code = c.material_code 
        AND b.material_replace_code = c.material_replace_code
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
    GROUP BY 
        a.shop_id,
        SUBSTR(REPLACE(a.inventory_date, '-', ''), 1, 8),
        b.material_replace_code
),
recent_two_days AS (
    SELECT 
        shop_id,
        material_replace_code,
        inventory_date,
        daily_change_amount,
        ROW_NUMBER() OVER (
            PARTITION BY shop_id, material_replace_code 
            ORDER BY inventory_date DESC
        ) AS date_rank
    FROM daily_inventory_summary
),
inventory_count_two_old_re AS (--选择最近两天的盘点日 并求和 得到累计盘差
    SELECT
        shop_id,
        material_replace_code,
        max(inventory_date) as inventory_date, -- 最近盘点日
        SUM(daily_change_amount) AS change_amount
    FROM recent_two_days
    WHERE date_rank <= 2
    GROUP BY shop_id, material_replace_code
),
inventory_count_two_old_re_explode as(
    select shop_id,a.material_replace_code,inventory_date,change_amount/nvl(b.conversion_scale,1) as change_amount,b.material_code -- 转回物料基本单位
    from inventory_count_two_old_re a 
    LEFT JOIN (
        SELECT 
            material_group_id AS material_replace_code,
            material_code,
            CAST(conversion_scale AS DOUBLE) AS conversion_scale
        FROM argo_2.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
            AND dr = 'N'
    ) b ON  a.material_replace_code = b.material_replace_code
)
,inventory_count_two AS (    
SELECT shop_id
       ,inventory_date
       ,material_code
       ,change_amount
       ,material_replace_code
FROM inventory_count_two_old
WHERE material_replace_code IS NULL
UNION
SELECT a.shop_id
       ,b.inventory_date
       ,b.material_code
       ,b.change_amount
       ,a.material_replace_code
FROM (select shop_id,material_replace_code from inventory_count_two_old GROUP BY shop_id,material_replace_code) AS a
LEFT JOIN inventory_count_two_old_re_explode AS b
  ON a.shop_id = b.shop_id
 AND a.material_replace_code = b.material_replace_code
WHERE a.material_replace_code IS NOT NULL
),

inventory_count1 AS (
    SELECT
        t1.shop_id,t1.inventory_date,t1.material_code,sorting_inventory,sum(cast(change_amount as DOUBLE)) as change_amount
    FROM (
        SELECT 
            shop_id,inventory_date,material_code,sorting_inventory
        FROM (
            SELECT 
                shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,sorting_inventory,material_code
                ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
            FROM udi.ods_chain_scm_inventory_count_details_df
            WHERE ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
        )
        WHERE rn = 1   
    ) t1
    JOIN (
        SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,cast(change_amount as DOUBLE) as change_amount
        FROM udi.ods_chain_scm_inventory_count_details_df
        WHERE ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
    ) t2
    ON t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
    group by t1.shop_id,t1.inventory_date,t1.material_code,t1.sorting_inventory 
),
unit AS (
    SELECT 
        material_unit_code,material_code,unit_denominator ,unit_molecule,
        material_base_unit_code,material_base_unit_name as unit_name 
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
),
material_category AS (
    SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM argo_2.src_jxc_scm_material_category_rel_df
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_category_rel_df')
),
max_30 AS (
    SELECT
        shop_id,
        material_code,
        max(replace_max30_in) as max_qty
    FROM argo_2.dwd_change_record_static_hf
    WHERE ds = '${todayhh}' 
        and replace_max30_in is not null
    GROUP BY shop_id,material_code
),
real_trans AS (
    SELECT 
        shop_id as pos_store_id,store_code,material_code,SUM(onthewaynum) AS onthewaynum  
    FROM argo_2.dwd_stock_opengoods_ontheway_material_replace_hf  
    WHERE ds = '${todayhh}' 
        AND TO_CHAR(onthewaydate,'yyyymmdd') >= '${today-6}'
    GROUP BY shop_id,store_code,material_code
),
dish_status AS (
    SELECT pos_store_id,store_code,material_code,SUM(IF(is_sale = 'Y' AND is_delete = 'N',0,1)) AS is_sale
    FROm argo_2.dwd_dish_status_df
    WHERE ds = MAX_PT ('argo_2.dwd_dish_status_df')
    GROUP BY pos_store_id,store_code,material_code
),
holiday AS (
    SELECT IF(day_of_week_name IN ('星期五','星期六','星期日') AND is_working_day = 0,1,0) + int(is_holiday) AS holiday_flag,
        date_time AS sale_date
    FROM cmdm.dim_date_ya
),
shop_area AS (
    SELECT shop_id,MAX(area) AS area
    FROM udi.ods_chain_scm_white_shop_list_receive_df
    WHERE ds = MAX_PT ('udi.ods_chain_scm_white_shop_list_receive_df')
    GROUP BY shop_id
),
--近5天算法和运营都未推荐，但是门店有开货的数据
check_index_data AS (
    SELECT 
        shop_id,material_code,'Y' AS flag
    FROM (
        SELECT 
            shop_id,material_code,ds
            ,IF(SUM(recommendnum) > 0,1,0) AS is_algo_recommend
            ,IF(SUM(recommend_byyy) > 0,1,0) AS is_per_recommend
            ,IF(SUM(real_order) > 0,1,0) AS is_real_order
        FROM argo_2.dwd_jxc_order_sale_stock_all_index_df 
        WHERE ds > '${today-6}'
        GROUP BY shop_id,material_code,ds
    )
    GROUP BY shop_id,material_code
    HAVING SUM(is_algo_recommend) = 0 AND SUM(is_per_recommend) = 0 AND SUM(is_real_order) >= 2
),
manual_buffer AS (
    SELECT t.shop_id,
       CONCAT('{',
              WM_CONCAT(',', t.ratio) WITHIN GROUP(ORDER BY t.use_date),
              '}'
        ) AS if_manual_buffer
    FROM (
        SELECT distinct a.shop_id,
            TO_CHAR(a.use_date,'yyyymmdd') use_date,
            CONCAT('\'', TO_CHAR(a.use_date,'yyyymmdd'), 
            '\':', round(a.calculate_tables/if(date_attribute=1,high_tables,low_tables), 2)) AS ratio
        FROM (
            select *
            from argo_2.src_ieos_marketing_calendar_item_df
            where ds = '${today}'
                AND TO_CHAR(use_date,'yyyymmdd') >= '${today-2}'
                AND TO_CHAR(use_date,'yyyymmdd') <= '${today+7}'
        ) a
        LEFT JOIN (
            select *
            from argo_2.ads_alg_ieos_marketing_calendar_df
            where ds = '${today}'
        ) b 
        ON a.use_date = b.use_date
    ) t
    GROUP BY t.shop_id
),
--昨天销量预测
yesterday_forecast AS (
    SELECT pos_store_id,material_code,max(forecast_qty) as forecast_qty
    FROM argo_2.ads_forecast_dish_sale_data_df
    WHERE ds = '${today-3}' 
        AND biz_date = '${yesterday}'
    group by pos_store_id,material_code
),
--销售日销量波动
forecase_rate AS (
    SELECT 
        a.pos_store_id,a.store_code,a.material_code,a.biz_date
        ,a.forecast_qty,IF(d.holiday_flag > 0,c.avg_hight_dailysales,c.avg_low_dailysales) AS avg_sale
        ,ROUND((a.forecast_qty - IF(d.holiday_flag > 0,c.avg_hight_dailysales,c.avg_low_dailysales)) / IF(d.holiday_flag > 0,c.avg_hight_dailysales,c.avg_low_dailysales),2)
        AS foc_rate
    FROM (
        SELECT pos_store_id,store_code,material_code,biz_date,forecast_qty
        FROM argo_2.ads_forecast_dish_sale_data_df
        WHERE ds = '${bizdate}'
            AND biz_date = TO_CHAR(DATEADD(TO_DATE(ds, 'yyyymmdd'),3,'dd'),'yyyymmdd')
    ) a 
    INNER JOIN (
        SELECT store_code,pos_store_id 
        FROM argo_2.ads_algo_gyl_base_organization_day_df 
        WHERE ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
    ) b 
    ON a.pos_store_id = b.pos_store_id
    INNER JOIN (
        SELECT 
            shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
        FROM argo_2.ads_algo_material_avg_dailysales_fix_df 
        WHERE ds = MAX_PT ('argo_2.ads_algo_material_avg_dailysales_fix_df')
    ) c  
    ON a.pos_store_id = c.shop_id AND a.material_code = c.material_code
    INNER JOIN (
        SELECT  
            IF(day_of_week_name IN ('星期五','星期六','星期日') AND is_working_day = 0,1,0) + int(is_holiday) AS holiday_flag,
            date_time AS sale_date
        FROM cmdm.dim_date_ya
    ) d  
    ON  TO_DATE(a.biz_date,'yyyymmdd') = d.sale_date
),
last_source_code AS (
    SELECT 
        a.customer_code,b.material_code,b.source_code,'FZS' AS business_type,b.unit_no,b.unit_name
        ,b.last_modifier_time
    FROM (
        SELECT  
            order_code,customer_code 
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds= ${today}
        AND hh= (SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '${today}')
    ) a 
    INNER JOIN (
        SELECT  
            order_code,sap_product_code AS material_code , gaia_product_code AS source_code,unit_no,unit_name 
             ,last_modifier_time
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh= (SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = '${today}')
    ) b 
    ON a.order_code = b.order_code
),
real_inventory AS (
    SELECT 
        shop_id,material_code, available_stock
    FROM argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf
    WHERE ds =${todayhh}
),
result AS (
    SELECT
        store.city_name
        ,a.store_code
        ,a.shopname
        ,store.customer_code
        ,store.yc_brand_code
        ,store.yc_brand_name
        ,j.parent_category_name
        ,j.parent_category_id
        ,j.category_name
        ,j.category_id
        ,a.material_code
        ,a.material_name
        ,null AS real_qty_last5 --置空
        ,null AS open_num_last7
        ,null AS forecast_qty_2
        ,(a.recommendnum * l.unit_molecule) / l.unit_denominator AS recommendnum_base
        ,null AS sorting_inventory
        ,NVL(c_two.change_amount,0) AS change_amount
        ,NVL(c_two.inventory_date,0) AS max_inventory_date    
        ,null AS sorting_inventory_last1
        ,NVL(f.change_amount,0) AS change_amount_last1
        ,NVL(g.set_low_goods_arrived,0) AS open_num_low
        ,NVL(g.set_tall_goods_arrived,0) AS open_num_high
        ,NVL(g.one_low_goods_arrived,0) AS one_low_goods_arrived
        ,NVL(g.one_tall_goods_arrived,0) AS one_tall_goods_arrived
        ,NVL(tps.today_plan_shipment,0) AS today_plan_shipment    -- 今日预计开货
        ,rd.recent_delivery_date  
        ,rd.recent_ship_num          -- 最近一次开货的交货日期对应的订单数量
        ,rd.recent_delivery_date1   --最近一次开货的交货日期
        ,opt.open_store_type          --物料加入智能开货方式
        ,opt.days_since_inventory       --最近盘点距开货日天数
        ,opt.days_since_opengoods       --物料加入智能开货天数
        ,opt.recent_open_days           --最近开货日距开货日天数
        ,icin.count_is_normal          --物料最近盘点是否异常
        ,dnt.dish_dd               --新品已售天数
        ,dnt.dish_new_online_dd    --新品上线天数
        ,dnt.is_new_type            --新品类型：1有销售记录，2有对标品，3纯新品
        ,fo.future_onthewaynum   --未来在途
        ,fro.t_one_refer_order    --单物料T日参考订货
        ,fro.t1_one_refer_order
        ,fro.t2_one_refer_order
        ,fro.t3_one_refer_order
        ,fro.t4_one_refer_order
        ,fro.t5_one_refer_order
        ,fro.t6_one_refer_order
        ,fro.t7_one_refer_order
        ,fro.t_set_refer_order     --物料集T日参考订货
        ,fro.t1_set_refer_order
        ,fro.t2_set_refer_order
        ,fro.t3_set_refer_order
        ,fro.t4_set_refer_order
        ,fro.t5_set_refer_order
        ,fro.t6_set_refer_order
        ,fro.t7_set_refer_order
        ,l.material_base_unit_code
        ,l.unit_name AS material_base_unit_name
        ,a.safe_inventory
        ,if(order_type!='早截单',i.available_stock,a.real_inventory)  as available_stock -- 计算时库存早截单15点，其它8点
        ,a.version
        ,a.business_type
        ,IF(a.divides = 'N','C',a.divides) AS divides
        ,CAST(a.safe_day AS int) AS safe_day
        ,NVL(m.open_num_today,0)  AS add_last1
        ,NVL(n1.change_amount,0) AS reduce_last1
        ,IF(WEEKDAY(TO_DATE('${today}','yyyymmdd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)) + IF(WEEKDAY(TO_DATE('${today+1}','yyyymmdd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0))
        AS sell_num
        ,a.trans_inventory_all
        ,NVL(o_new.avg_low_dailysales,0) AS sell_num_low
        ,NVL(o_new.avg_hight_dailysales,0) AS sell_num_hight
        ,null as  safe_inventory_avg
        ,null as forecast_inventory_avg
        ,l.unit_molecule
        ,l.unit_denominator
        ,a.status
        ,a.real_calc_sell
        ,a.forecast
        ,a.recommendnum AS recommendnum
        ,a.recommendunit
        ,x.max_qty
        ,a.shopid
        ,a.source_code
        ,NVL(aj.available_stock,0) AS real_inventory
        ,a.receive
        ,y.onthewaynum
        ,a.trans_inventory_today1 as trans_inventory_today
        ,a.trans_inventory_tomorrow
        ,if(a.is_short_sku='true',1,0) as is_short_sku
        ,NVL(a.expiration_date,-1) as expiration_date
        ,null as date_of_stocking
        ,a.non_daily_leading_time
        ,a.recent_order_forbid_date_cnt
        ,a.inventory_level
        ,a.store_delivery_type
        ,a.order_type
        ,a.hood_sign
        ,a.deliver_date
        ,a.short_insurance_inventory
        ,a.leading_time
        ,a.calc_date_sale AS sell_num_avg_today
        ,a.tomorrow_sale AS sell_num_avg_tomorrow
        ,a.after_tomorrow_sale AS sell_num_avg_after_tomorrow
        ,a.yesterday_sale AS sell_num_avg_yesterday
        ,IF(a.leading_time >= 1,a.calc_date_sale,0) +
        IF(a.leading_time >= 1,a.tomorrow_sale,0) +
        IF(a.leading_time >= 2,a.after_tomorrow_sale,0) +
        IF(a.leading_time >= 3,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),3,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0) 
            AS trans_sell_num_avg
        ,greatest(
            greatest(
                greatest(
                    greatest(NVL(i.available_stock,0)+(NVL(a.trans_inventory_all,0) - NVL(a.trans_inventory_today,0)- NVL(a.trans_inventory_tomorrow,0) - NVL(a.trans_inventory_t2,0) - NVL(a.trans_inventory_t3,0)) - IF(a.cal_leading_time >= 1,a.calc_date_sale,0),0)  -- T 日结余
                    + (NVL(a.trans_inventory_today,0))
                    -IF(a.cal_leading_time >= 1,a.tomorrow_sale,0),0) + IF(a.cal_leading_time >= 2,NVL(a.trans_inventory_tomorrow,0),0) - IF(a.cal_leading_time >= 2,a.after_tomorrow_sale,0),0)
                    + IF(a.cal_leading_time >= 3,NVL(a.trans_inventory_t2,0),0) - IF(a.cal_leading_time >= 3,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),3,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0),0)
        + NVL(((a.recommendnum * l.unit_molecule) / l.unit_denominator),0)
            AS sell_num_avg_begin_inventory
        ,NVL(unitmolecule / unitdenominator,0) AS spec_proportion
        ,null AS sell_num_avg_sellday
        ,null AS real_order_num
        ,NVL(a.min_target_inventory,0) AS min_target_inventory
        ,NVL(a.max_target_inventory,0) AS max_target_inventory
        ,null AS is_weekend
        ,null AS redeuce_today
        ,a.is_thaw_time
        ,a.is_chao_ma
        ,a.forecast_today
        ,a.forecast_tomorrow
        ,a.forecast_after_tomorrow
        ,'初始化' AS rule_value
        ,a.new_beginning_inventory as beginning_inventory
        ,a.next_order_date
        ,a.is_order_day
        ,IF(IF(a.is_order_day = '是',DATEDIFF(TO_DATE(a.next_order_date,'yyyymmdd'),TO_DATE(SUBSTR(IF(a.order_type = '早截单','${today+1}','${today}'),1,8),'yyyymmdd'),'dd'),0)<0,0,IF(a.is_order_day = '是',DATEDIFF(TO_DATE(a.next_order_date,'yyyymmdd'),TO_DATE(SUBSTR(IF(a.order_type = '早截单','${today+1}','${today}'),1,8),'yyyymmdd'),'dd'),0))
            AS sales_days
        ,IF(z.sap_code IS NOT NULL,'是','否') AS is_open_gyl
        ,IF(aa.is_sale > 0 ,'否','是') AS is_sale
        ,a.recommendunitcode
        ,o_new.avg_low_dailysales
        ,o_new.avg_hight_dailysales
        ,a.data_status
        ,a.material_dish_status
        ,ac.area
        ,null AS order_inspection
        ,ae.if_manual_buffer AS if_manual_buffer
        ,NVL(a.forecast_today_4,0) forecast_today_4
        ,NVL(forecast_today_5,0) forecast_today_5
        ,NVL(forecast_today_6,0) forecast_today_6
        ,NVL(forecast_today_7,0) forecast_today_7
        ,NVL(af.forecast_qty,0) AS forecast_yesterday
        ,a.calc_date_sale_log
        ,ag.foc_rate
        ,a.hood_order_type
        ,a.order_real_json
        ,a.min_quantity
        ,a.final_date
        ,a.onthewaynum_new
        ,a.day_diff
        ,a.base_recommend1
        ,a.base_recommend_count
    FROM material_recommend a
    LEFT JOIN store 
    ON  a.shopid = store.pos_store_id 
    LEFT JOIN inventory_count_two AS c_two
    ON a.shopid = c_two.shop_id
        AND a.material_code = c_two.material_code
    LEFT JOIN inventory_count1 f
    ON a.shopid = f.shop_id
        AND a.orderdate  = TO_CHAR(DATEADD(TO_DATE(f.inventory_date,'yyyymmdd'),1,'dd'),'yyyymmdd')  
        AND a.material_code = f.material_code
    LEFT JOIN open1 g 
    ON a.shopid = g.shop_id
        AND a.material_code = g.material_code 
    left JOIN today_plan_ship tps
    on a.shopid = tps.pos_store_id   
        and a.material_code = tps.material_code 
    left JOIN recent_date rd
    on a.shopid = rd.pos_store_id   
        and a.material_code = rd.material_code 
    left JOIN openstore_type opt
    on a.shopid = opt.pos_store_id   
        and a.material_code = opt.material_code 
    left join inv_count_isnormal icin
    on a.shopid = icin.pos_store_id   
        and a.material_code = icin.material_code 
    left join dish_new_type dnt
    on a.shopid = dnt.pos_store_id   
        and a.material_code = dnt.material_code 
    left join future_onthewaynum fo
    on a.shopid = fo.pos_store_id   
        and a.material_code = fo.material_code 
    left join future_refer_order fro
    on a.shopid = fro.pos_store_id   
        and a.material_code = fro.material_code 
    LEFT JOIN inventory i 
    ON  a.shopid = i.shop_id
        AND a.material_code = i.material_code 
    LEFT JOIN material_category j
    ON a.material_code = j.material_code
    LEFT JOIN unit l 
    ON a.recommendunitcode = l.material_unit_code
        AND a.material_code = l.material_code
    LEFT JOIN open3 m 
    ON a.shopid = m.shop_id
        AND a.material_code = m.material_code
        AND m.type = 'add'
    LEFT JOIN open3_new n1 
    ON a.shopid = n1.shop_id
        AND a.material_code = n1.material_code
    LEFT JOIN sell1_new o_new
    ON a.shopid = o_new.shop_id
        AND a.material_code = o_new.material_code
    LEFT JOIN max_30 x 
    ON a.shopid = x.shop_id
        AND a.material_code = x.material_code 
    LEFT JOIN real_trans y 
    ON a.shopid = y.pos_store_id
        AND a.material_code = y.material_code
    LEFT JOIN customer_product z 
    ON store.customer_code = z.customer_code 
        AND a.material_code = z.sap_code   
    LEFT JOIN dish_status aa 
    ON a.shopid = aa.pos_store_id 
        AND a.material_code = aa.material_code
    LEFT JOIN holiday ab 
    ON a.sale_date = ab.sale_date
    LEFT JOIN shop_area ac 
    ON a.shopid = ac.shop_id
    LEFT JOIN check_index_data ad 
    ON a.shopid = ad.shop_id 
        AND a.material_code = ad.material_code
    LEFT JOIN manual_buffer ae 
    ON a.shopid = ae.shop_id
    LEFT JOIN yesterday_forecast af 
    ON a.shopid = af.pos_store_id 
        AND a.material_code = af.material_code
    LEFT JOIN forecase_rate ag 
    ON a.shopid = ag.pos_store_id 
        AND a.material_code = ag.material_code
    LEFT JOIN real_inventory aj
    ON a.shopid = aj.shop_id 
        AND a.material_code = aj.material_code 
),
gq AS (
    SELECT customer_code
        ,sap_code
        ,source_code
        ,limit_quantity_day  --每天限购数量
        ,limit_quantity_end_date --限购失效日期
    FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf
    WHERE ds = MAX_PT('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf')
        AND corp_code = '0N10000001' 
),
final_data as (
    SELECT 
        a.customer_code
        ,city_name
        ,a.store_code
        ,shopname as shop_name
        -- ,if(newmap.store_new_name is not null,newmap.store_new_name,shopname) as shop_name
        ,parent_category_name
        ,parent_category_id
        ,category_name
        ,category_id
        ,a.material_code
        ,material_name
        ,real_qty_last5
        ,open_num_last7
        ,forecast_qty_2
        ,recommendnum_base
        ,sorting_inventory    
        ,change_amount --近两个盘点日盘差之和
        ,sorting_inventory_last1
        ,change_amount_last1
        ,open_num_low
        ,open_num_high
        ,material_base_unit_code
        ,material_base_unit_name
        ,safe_inventory
        ,available_stock
        ,version
        ,NVL(d.business_type,a.business_type) AS business_type
        ,divides
        ,safe_day
        ,add_last1
        ,reduce_last1
        ,sell_num
        ,trans_inventory_all
        ,sell_num_low
        ,sell_num_hight
        ,safe_inventory_avg
        ,IF(forecast_inventory_avg<0,0,forecast_inventory_avg) AS forecast_inventory_avg 
        ,null as recommendnum_hc
        ,status
        ,real_calc_sell
        ,forecast
        ,recommendnum
        ,NVL(d.unit_name,a.recommendunit) AS recommendunit
        ,max_qty
        ,a.shopid
        ,NVL(d.source_code,a.source_code) AS source_code
        ,real_inventory
        ,receive
        ,onthewaynum AS trans_inventory_all_real
        ,trans_inventory_today
        ,trans_inventory_tomorrow
        ,b.material_replace_code
        ,is_short_sku
        ,expiration_date
        ,max_inventory_date --最近盘点日
        ,date_of_stocking
        ,non_daily_leading_time
        ,recent_order_forbid_date_cnt
        ,inventory_level
        ,store_delivery_type
        ,order_type
        ,hood_sign
        ,deliver_date
        ,short_insurance_inventory
        ,a.leading_time
        ,sell_num_avg_today
        ,sell_num_avg_tomorrow
        ,sell_num_avg_after_tomorrow
        ,sell_num_avg_yesterday
        ,sell_num_avg_begin_inventory
        ,sell_num_avg_sellday
        ,trans_sell_num_avg
        ,spec_proportion
        ,real_order_num
        ,min_target_inventory
        ,max_target_inventory
        ,is_weekend
        ,redeuce_today
        ,is_thaw_time
        ,is_chao_ma
        ,forecast_today
        ,forecast_tomorrow
        ,forecast_after_tomorrow
        ,rule_value
        ,beginning_inventory
        ,UUID() AS data_id
        ,next_order_date
        ,is_order_day
        ,sales_days
        ,is_open_gyl
        ,is_sale
        ,NVL(d.unit_no,a.recommendunitcode) AS recommendunitcode
        ,null AS turnover_day
        ,data_status
        ,NVL(c.replace_material_status,'该物料未配置替换物料集') AS replace_material_status
        ,a.area
        ,a.order_inspection
        ,case 
            when c.replace_material_status is null then '是' -- 没有替换物料 则全部下发 
            when c.material_change_num=0 THEN  IF(c.replace_material_status = '正常' AND a.is_open_gyl = '否','否','是') -- 没有变更,正常下
            when (c.material_change_num>0 and c.init_available_status=1) then IF(a.status IN ('0','1','3'),'是','否') -- 原始可开则替换物料正常、下发状态码正常的物料及1.
            when (c.material_change_num>0 and c.init_available_status=0) then '是' -- 全展示
            ELSE '是'
            end as is_distribute
        ,a.if_manual_buffer
        ,a.forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7
        ,a.forecast_yesterday
        ,a.calc_date_sale_log
        ,a.foc_rate
        ,a.hood_order_type
        ,a.order_real_json
        ,min_quantity
        ,a.final_date 
        ,CASE WHEN SUBSTR(GETDATE(),12,2) <= 15 AND REPLACE(SUBSTR(gq.limit_quantity_end_date,1,10),'-','') >= REPLACE(SUBSTR(GETDATE(),1,10),'-','') THEN gq.limit_quantity_day
            WHEN REPLACE(SUBSTR(gq.limit_quantity_end_date,1,10),'-','') >= REPLACE(SUBSTR(DATEADD(GETDATE(),1,'dd'),1,10),'-','') THEN gq.limit_quantity_day
            ELSE NULL END AS limit_quantity_day
        ,a.one_low_goods_arrived    --单物料低峰到货
        ,a.one_tall_goods_arrived   --单物料高峰到货
        ,a.today_plan_shipment  --今日预计开货
            ,a.recent_delivery_date     
        ,a.recent_ship_num          -- 最近一次开货的交货日期对应的订单数量
        ,a.recent_delivery_date1        --最近一次开货的交货日期
        ,a.open_store_type          --物料加入智能开货方式
        ,a.days_since_inventory    --最近盘点距开货日天数
        ,a.days_since_opengoods    --物料加入智能开货天数
        ,a.recent_open_days         --最近开货日距开货日天数
        ,a.count_is_normal            --物料最近盘点是否异常
        ,a.dish_dd               --新品已售天数
        ,a.dish_new_online_dd    --新品上线天数
        ,a.is_new_type            --新品类型：1有销售记录，2有对标品，3纯新品
        ,a.future_onthewaynum   --未来在途
        ,a.t_one_refer_order    --单物料T日参考订货
        ,a.t1_one_refer_order
        ,a.t2_one_refer_order
        ,a.t3_one_refer_order
        ,a.t4_one_refer_order
        ,a.t5_one_refer_order
        ,a.t6_one_refer_order
        ,a.t7_one_refer_order
        ,a.t_set_refer_order     --物料集T日参考订货
        ,a.t1_set_refer_order
        ,a.t2_set_refer_order
        ,a.t3_set_refer_order
        ,a.t4_set_refer_order
        ,a.t5_set_refer_order
        ,a.t6_set_refer_order
        ,a.t7_set_refer_order
        ,a.onthewaynum_new AS onthewaynum
        ,a.day_diff
        ,a.base_recommend1
        ,a.base_recommend_count
        ,a.yc_brand_code
        ,a.yc_brand_name
    FROM result a
    LEFT JOIN replace_material b  
    ON a.material_code = b.material_code
    LEFT JOIN (
        SELECT 
            c1.shopid,c1.store_code ,c2.material_replace_code
            ,CASE
                when  SUM(IF(c1.status IN ('0','3'),1,0)) = 1 THEN '正常'
                WHEN SUM(IF(c1.status IN ('0','3'),1,0)) > 1 THEN '替换物料集下多款物料开货'
                WHEN SUM(IF(c1.status IN ('0','3'),1,0)) = 0 AND SUM(c1.material_dish_status) = 0 THEN '正常(菜品下架)'
                ELSE '异常'
            END replace_material_status
            ,sum(if(IF(c1.status IN ('0','3'),1,0) = if(is_open_gyl = '是',1,0),0,1)) as material_change_num
            ,SUM(IF(c1.status IN ('0','3'),1,0)) as init_available_number
            ,if(SUM(IF(c1.status IN ('0','3'),1,0))>0,1,0) as init_available_status
            ,SUM(if(is_open_gyl = '是',1,0)) as  end_available_number 
            ,if(SUM(if(is_open_gyl = '是',1,0))>0,1,0) as end_available_status
        FROM result c1 INNER JOIN replace_material c2 ON c1.material_code = c2.material_code
        GROUP BY c1.shopid,c1.store_code ,c2.material_replace_code
    ) c  
    ON a.shopid = c.shopid
        AND b.material_replace_code = c.material_replace_code
    LEFT JOIN (
        SELECT 
            d2.shopid as pos_store_id,d2.store_code,d1.material_code,d1.source_code,d1.business_type,d1.unit_no,d1.unit_name,d3.material_replace_code
            ,ROW_NUMBER() OVER(PARTITION BY d2.shopid,NVL(d3.material_replace_code,d1.material_code) ORDER BY d1.last_modifier_time DESC) AS rn
            ,SUM(IF(d2.source_code = '',0,1)) OVER(PARTITION BY d2.shopid,NVL(d3.material_replace_code,d1.material_code)) AS sum_r
        FROM last_source_code d1
        INNER JOIN result d2
        ON  d1.customer_code = d2.customer_code 
            AND d1.material_code = d2.material_code
        LEFT JOIN replace_material d3
        ON d1.material_code = d3.material_code 
    ) d
    ON  a.shopid = d.pos_store_id 
        AND a.material_code = d.material_code
        AND d.rn = 1 
        AND d.sum_r = 0
    LEFT JOIN gq 
    ON a.customer_code = gq.customer_code
        AND a.material_code = gq.sap_code
        AND a.source_code = gq.source_code
    -- left JOIN  (
    --     select store_old_code,store_new_name  
    --     from udi.manual_feishu_jm_store_mapping 
    --     WHERE lose_date IS NULL
    -- ) newmap
    -- on newmap.store_old_code = a.store_code
),
--筛选source_code和物料集状态有问题的数据
empty_data AS (
    SELECT 
        a.shopid,
        a.store_code,
        a.material_code,
        a.order_type,a.material_name,
        a.replace_material_status,
        a.material_replace_code,
        a.source_code,
        a.status
    FROM final_data a
    JOIN (
        SELECT DISTINCT 
            material_replace_code,
            shopid
        FROM final_data a1
        WHERE 
            NOT EXISTS (
                SELECT 1
                FROM final_data a2
                WHERE a2.material_replace_code = a1.material_replace_code
                    AND a2.shopid = a1.shopid
                    AND (a2.source_code <> '' OR a2.replace_material_status = '正常') 
            )
    ) b 
    ON a.material_replace_code = b.material_replace_code 
        AND a.shopid = b.shopid
    WHERE a.source_code = ''
        AND a.replace_material_status <> '正常'
        and a.status in ('1','2')
    GROUP BY 
        a.shopid,
        a.store_code,
        a.material_code,
        a.order_type,a.material_name,
        a.replace_material_status,
        a.material_replace_code,
        a.source_code,
        a.status
),
base_unit_source AS (
    SELECT 
        sap_code as material_code
        ,source_code
        ,unit_code
        ,unit_name
    FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf
    WHERE ds = MAX_PT('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf')
      AND corp_code = '0N10000001' 
),
unit_source as (
    SELECT 
        material_code,
        source_code,
        unit_code,
        unit_name
    FROM (
        SELECT 
            *,
            ROW_NUMBER() OVER (PARTITION BY material_code ORDER BY source_code) AS rn
        FROM base_unit_source
    ) subquery
    WHERE rn = 1
),
relate_source as (
    select a.material_code,a.unit_code,a.unit_name,a.source_code,
        COALESCE(b.material_replace_code,a.material_code) as materia_relate_id,
        ROW_NUMBER() OVER (PARTITION BY COALESCE(b.material_replace_code,a.material_code) 
        ORDER BY a.source_code ) AS rn
    from unit_source a
    left join replace_material b
    on a.material_code = b.material_code
    GROUP BY a.material_code,a.unit_code,a.unit_name,a.source_code,
        COALESCE(b.material_replace_code,a.material_code)
),
only_unit_source as (
    SELECT 
        ed.shopid as pos_store_id,
        ed.material_code,
        ed.order_type,
        ed.material_name,
        ed.replace_material_status,
        ed.material_replace_code,
        ed.source_code,
        ed.status,
        rs.unit_code as related_unit_code,
        rs.unit_name as related_unit_name,
        rs.source_code AS related_source_code,
        ROW_NUMBER() OVER (PARTITION BY ed.shopid, ed.material_replace_code 
            ORDER BY CASE WHEN rs.source_code IS NOT NULL THEN 1 ELSE 2 END, ed.material_code) AS rn_per_group,
        CASE 
            WHEN COUNT(CASE WHEN rs.source_code IS NULL THEN 1 END) OVER (PARTITION BY ed.shopid, ed.material_replace_code) 
            = COUNT(*) OVER (PARTITION BY ed.shopid, ed.material_replace_code) 
            THEN 1 
            ELSE 0 
        END AS all_source_empty
    FROM empty_data ed
    LEFT JOIN relate_source rs
    ON ed.material_code = rs.material_code
),
theory_stock as (
    select pos_store_id,
        material_code,
        max(ro_opendate_inventory_num) as theory_stock
    from argo_2.dwd_algo_theory_stock_df
    where ds = MAX_PT('argo_2.dwd_algo_theory_stock_df')
    GROUP BY pos_store_id,material_code
),
fr_dif AS (
    SELECT pos_store_id as shop_id,CAST (MAX(day_diff) AS STRING ) AS day_diff 
    FROM argo_2.dws_algo_day_diff_df
    WHERE ds = max_pt('argo_2.dws_algo_day_diff_df')
    GROUP BY pos_store_id
),
date_type as (
    select REPLACE(SUBSTR(use_date,1,10),'-','') as date_key,
        date_attribute as day_type --日期属性,1:高峰,2:低峰
    from argo_2.ads_alg_ieos_marketing_calendar_df
    where ds=max_pt('argo_2.ads_alg_ieos_marketing_calendar_df')
)
,
package_material as (
        select pos_store_id,material_code from (
            select a.store_code,material_code,nvl(b.pos_store_id,c.pos_store_id) as pos_store_id,nvl(b.store_name,c.store_name) as store_name
            from alg_prd.ads_forecast_pk_dish_material_flag_df a 
            left join store b on a.store_code = b.store_code
            left join store c on a.store_code = c.store_old_code
            where a.ds = '${todayhh}'
            GROUP BY a.store_code,material_code,b.pos_store_id,b.store_name,c.pos_store_id,c.store_name
        )
        GROUP BY pos_store_id,material_code
)
,smooth_order as (
    select pos_store_id,material_code
    from argo_2.ads_jxc_algo_smooth_ordering_multi_round_df
    where ds = max_pt('argo_2.ads_jxc_algo_smooth_ordering_multi_round_df')
    and add_num is not null 
    and add_num > 0
)
,ultra_short_shelf as (
    select pos_store_id,material_code,t_minus1_expired_num,t_expired_base_unit_num,t1_expired_base_unit_num,t2_expired_base_unit_num,t3_expired_base_unit_num,t4_expired_base_unit_num,
        t5_expired_base_unit_num,t6_expired_base_unit_num,t7_expired_base_unit_num,is_over_short_shelf_life
    from argo_2.dwd_jxc_ultra_short_shelf_life_df
    where ds = max_pt('argo_2.dwd_jxc_ultra_short_shelf_life_df')
)
,one_tb_fo AS (
    SELECT pos_store_id
          ,material_code
          ,MAX(IF(busi_date = '${today}',table_use,0)  ) AS table_use_1
          ,MAX(IF(busi_date = '${today+1}',table_use,0)) AS table_use_2
          ,MAX(IF(busi_date = '${today+2}',table_use,0)) AS table_use_3
          ,MAX(IF(busi_date = '${today+3}',table_use,0)) AS table_use_4
          ,MAX(IF(busi_date = '${today+4}',table_use,0)) AS table_use_5
          ,MAX(IF(busi_date = '${today+5}',table_use,0)) AS table_use_6
          ,MAX(IF(busi_date = '${today+6}',table_use,0)) AS table_use_7
    FROM argo_2.dwd_small_forecast_df
    WHERE ds = MAX_PT('argo_2.dwd_small_forecast_df')
    GROUP BY pos_store_id
          ,material_code
)
,cutoff_view as (
    select pos_store_id,material_code,'是' as cutoff_flag
    from argo_2.dwd_jxc_cutoff_material_deal_df
    where ds = max_pt('argo_2.dwd_jxc_cutoff_material_deal_df')
    group by pos_store_id,material_code
)
insert overwrite table argo_2.dwd_algo_material_recommend_check_df PARTITION (ds = '${todayhh}')
SELECT 
    a.city_name,
    a.store_code,
    a.shop_name,
    a.parent_category_name,
    a.parent_category_id,
    a.category_name,
    a.category_id,
    a.material_code,
    a.material_name,
    a.real_qty_last5,
    a.open_num_last7,
    a.forecast_qty_2,
    case 
        when a.parent_category_name in ('保鲜','果蔬') and a.status not in ('0','3')
            then 0 
        else nvl(a.recommendnum_base,0)
    end as recommendnum_base,
    a.sorting_inventory,
    nvl(a.change_amount,0), -- 近两个盘点日盘差之和
    a.sorting_inventory_last1,
    nvl(a.change_amount_last1, 0),
    IF(xlt.material_code IS NOT NULL,xlt.re_low_table2,nvl(a.open_num_low, 0)),
    IF(xlt.material_code IS NOT NULL,xlt.re_top_table2,nvl(a.open_num_high, 0)),
    a.material_base_unit_code,
    CASE 
        WHEN a.recommendunit IS NOT NULL 
            AND a.recommendunit <> '' 
            AND a.material_base_unit_name IS NULL 
            THEN COALESCE(l.unit_name, a.material_base_unit_name)
        ELSE a.material_base_unit_name
    END AS material_base_unit_name,
    a.safe_inventory,
    nvl(a.available_stock, 0),
    a.version,
    if(a.business_type='',null,a.business_type),
    a.divides,
    a.safe_day,
    a.add_last1,
    nvl(a.reduce_last1, 0),
    a.sell_num,
    nvl(a.trans_inventory_all, 0),
    nvl(a.sell_num_low, 0),
    nvl(a.sell_num_hight, 0),
    a.safe_inventory_avg,
    a.forecast_inventory_avg, 
    a.recommendnum_hc,
    a.status,
    nvl(a.real_calc_sell, 0),
    a.forecast,
    case 
        when a.parent_category_name in ('保鲜','果蔬') and a.status not in ('0','3')
            then 0 
        else a.recommendnum
    end as recommendnum_1,
    -- 处理 recommendunit 字段，当数据在source_code问题数据中时使用 ous 表中的值
    CASE 
        WHEN ous.rn_per_group = 1 AND ous.related_unit_name IS NOT NULL THEN ous.related_unit_name
        else if(a.recommendunit='',null,a.recommendunit)
    END AS recommendunit,
    nvl(a.max_qty,0),
    a.shopid,
    -- 处理 source_code 字段，当数据在source_code问题数据中时使用 ous 表中的值
    CASE 
        WHEN ous.rn_per_group = 1 AND ous.related_source_code IS NOT NULL THEN ous.related_source_code
        else if(a.source_code='',null,a.source_code)
    END AS source_code,
    nvl(a.real_inventory, 0),
    nvl(a.receive, 0),
    nvl(a.trans_inventory_all_real, 0),
    nvl(a.trans_inventory_today, 0),
    nvl(a.trans_inventory_tomorrow, 0),
    a.material_replace_code,
    a.is_short_sku,
    a.expiration_date,
    a.max_inventory_date, -- 最近盘点日
    a.date_of_stocking,
    a.non_daily_leading_time,
    a.recent_order_forbid_date_cnt,
    a.inventory_level,
    a.store_delivery_type,
    case 
        when xlt.lg IS NOT NULL then xlt.lg
        when NVL(dish_dd,0) > 0 then '新品订货'
        when EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            ) then '消耗品策略'
        when pm.material_code IS NOT NULL then '套餐品订货'
        when smooth_order.material_code is not null then '平滑订货'
        when b.hecha_group in ('A', 'B') then '参考门店订货'
        else a.order_type
    end as order_type,
    lower(a.hood_sign) as hood_sign,
    a.deliver_date,
    a.short_insurance_inventory,
    a.leading_time,
    sell_num_avg_today,
    sell_num_avg_tomorrow,
    sell_num_avg_after_tomorrow,
    sell_num_avg_yesterday,
    nvl(a.sell_num_avg_begin_inventory, 0),
    sell_num_avg_sellday,
    trans_sell_num_avg,
    CASE 
        WHEN a.recommendunit IS NOT NULL 
            AND a.recommendunit <> '' 
            AND a.material_base_unit_name IS NULL 
            THEN NVL(l.unit_molecule /l.unit_denominator,1)
        ELSE a.spec_proportion
    END AS spec_proportion,
    real_order_num,
    min_target_inventory,
    max_target_inventory,
    is_weekend,
    redeuce_today,
    is_thaw_time,
    is_chao_ma,
    NVL(one_tb_fo.table_use_1,forecast_today) AS forecast_today,
    NVL(one_tb_fo.table_use_2,forecast_tomorrow) AS forecast_tomorrow,
    NVL(one_tb_fo.table_use_3,forecast_after_tomorrow) AS forecast_after_tomorrow,
    rule_value,
    beginning_inventory,
    data_id,
    next_order_date,
    is_order_day,
    sales_days,
    is_open_gyl,
    is_sale,
    CASE 
        WHEN ous.rn_per_group = 1 AND ous.related_unit_code IS NOT NULL THEN ous.related_unit_code
        else if(a.recommendunitcode='',null,a.recommendunitcode)
    end as recommendunitcode,
    a.turnover_day,
    CASE
        WHEN ous.all_source_empty = 1 THEN '查询不到物料sourcecode'
        WHEN a.data_status = '特殊品类无预测' 
            AND EXISTS(SELECT 1 
                FROM argo_2.src_scm_material_configuration_item_df AS xlt
                WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
                AND a.material_code = xlt.material_code
                AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
                ) THEN '其他'
        ELSE a.data_status 
    END AS data_status,
    a.replace_material_status,
    a.area,
    a.order_inspection,
    is_distribute,
    a.if_manual_buffer,
    NVL(one_tb_fo.table_use_4,a.forecast_today_4) AS forecast_today_4,
    NVL(one_tb_fo.table_use_5,a.forecast_today_5) AS forecast_today_5,
    NVL(one_tb_fo.table_use_6,a.forecast_today_6) AS forecast_today_6,
    NVL(one_tb_fo.table_use_7,a.forecast_today_7) AS forecast_today_7,
    a.forecast_yesterday,
    a.calc_date_sale_log,
    a.foc_rate,
    a.hood_order_type,
    a.order_real_json,
    min_quantity,
    nvl(fd.final_date,NVL(a.final_date,'${today+2}')) AS final_date, 
    limit_quantity_day,
    IF(xlt.material_code IS NOT NULL,xlt.low_table2,nvl(a.one_low_goods_arrived, 0)),    -- 单物料低峰到货
    IF(xlt.material_code IS NOT NULL,xlt.top_table2,nvl(a.one_tall_goods_arrived,0)),   -- 单物料高峰到货
    a.today_plan_shipment,  -- 今日预计开货
    a.recent_delivery_date,     
    a.recent_ship_num,          -- 最近一次开货的交货日期对应的订单数量
    a.recent_delivery_date1,        -- 最近一次开货的交货日期
    a.open_store_type,          -- 物料加入智能开货方式
    a.days_since_inventory,    -- 最近盘点距开货日天数
    nvl(a.days_since_opengoods,0) as days_since_opengoods,    -- 物料加入智能开货天数
    a.recent_open_days,         -- 最近开货日距开货日天数
    a.count_is_normal,            -- 物料最近盘点是否异常
    a.dish_dd,               -- 新品已售天数
    a.dish_new_online_dd,    -- 新品上线天数
    a.is_new_type,            -- 新品类型：1 有销售记录，2 有对标品，3 纯新品
    nvl(a.future_onthewaynum,0),   -- 未来在途
    a.t_one_refer_order,    -- 单物料 T 日参考订货
    a.t1_one_refer_order,
    a.t2_one_refer_order,
    a.t3_one_refer_order,
    a.t4_one_refer_order,
    a.t5_one_refer_order,
    a.t6_one_refer_order,
    a.t7_one_refer_order,
    a.t_set_refer_order,     -- 物料集 T 日参考订货
    a.t1_set_refer_order,
    a.t2_set_refer_order,
    a.t3_set_refer_order,
    a.t4_set_refer_order,
    a.t5_set_refer_order,
    a.t6_set_refer_order,
    a.t7_set_refer_order,
    -- if(a.order_type != '新品订货',a.t_one_refer_order,
    --     nvl(a.t_one_refer_order,
    --         case when (select day_type from date_type where date_key = '${today}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t_one_refer_order,
    -- if(a.order_type != '新品订货',a.t1_one_refer_order,
    --     nvl(a.t1_one_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+1}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t1_one_refer_order,
    -- if(a.order_type != '新品订货',a.t2_one_refer_order,
    --     nvl(a.t2_one_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+2}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t2_one_refer_order,
    -- if(a.order_type != '新品订货',a.t3_one_refer_order,
    --     nvl(a.t3_one_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+3}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t3_one_refer_order,
    -- if(a.order_type != '新品订货',a.t4_one_refer_order,
    --     nvl(a.t4_one_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+4}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t4_one_refer_order,
    -- if(a.order_type != '新品订货',a.t5_one_refer_order,
    --     nvl(a.t5_one_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+5}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t5_one_refer_order,
    -- if(a.order_type != '新品订货',a.t6_one_refer_order,
    --     nvl(a.t6_one_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+6}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t6_one_refer_order,
    -- if(a.order_type != '新品订货',a.t7_one_refer_order,
    --     nvl(a.t7_one_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+7}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t7_one_refer_order,
    -- if(a.order_type != '新品订货',a.t_set_refer_order,
    --     nvl(a.t_set_refer_order,
    --         case when (select day_type from date_type where date_key = '${today}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t_set_refer_order,
    -- if(a.order_type != '新品订货',a.t1_set_refer_order,
    --     nvl(a.t1_set_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+1}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t1_set_refer_order,
    -- if(a.order_type != '新品订货',a.t2_set_refer_order,
    --     nvl(a.t2_set_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+2}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t2_set_refer_order,
    -- if(a.order_type != '新品订货',a.t3_set_refer_order,
    --     nvl(a.t3_set_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+3}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t3_set_refer_order,
    -- if(a.order_type != '新品订货',a.t4_set_refer_order,
    --     nvl(a.t4_set_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+4}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t4_set_refer_order,
    -- if(a.order_type != '新品订货',a.t5_set_refer_order,
    --     nvl(a.t5_set_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+5}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t5_set_refer_order,
    -- if(a.order_type != '新品订货',a.t6_set_refer_order,
    --     nvl(a.t6_set_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+6}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t6_set_refer_order,
    -- if(a.order_type != '新品订货',a.t7_set_refer_order,
    --     nvl(a.t7_set_refer_order,
    --         case when (select day_type from date_type where date_key = '${today+7}')=2 then sn.avg_low_dailysales
    --         else sn.avg_hight_dailysales end)
    -- ) as t7_set_refer_order,
    IF(xlt.material_code IS NOT NULL,calc_inventory,ts.theory_stock) AS theory_stock,
    a.onthewaynum,
    NVL(a.day_diff,1) AS day_diff
    ,a.base_recommend1
    ,a.base_recommend_count
    ,ys.strategy_his_sales
    ,IF(EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            ),'是','否') AS wastage
    ,a.yc_brand_code
    ,a.yc_brand_name
    ,NVL(xlt.category_level2,'无') wastage_type
    ,CAST(last14.last14_arrived AS JSON) last14_arrived
    ,predict_order
    ,nvl(ultra_short_shelf.t_minus1_expired_num,0.0) as t_minus1_expired_num
    ,nvl(ultra_short_shelf.t_expired_base_unit_num,0.0) as t_expired_base_unit_num
    ,nvl(ultra_short_shelf.t1_expired_base_unit_num,0.0) as t1_expired_base_unit_num
    ,nvl(ultra_short_shelf.t2_expired_base_unit_num,0.0) as t2_expired_base_unit_num
    ,nvl(ultra_short_shelf.t3_expired_base_unit_num,0.0) as t3_expired_base_unit_num
    ,nvl(ultra_short_shelf.t4_expired_base_unit_num,0.0) as t4_expired_base_unit_num
    ,nvl(ultra_short_shelf.t5_expired_base_unit_num,0.0) as t5_expired_base_unit_num
    ,nvl(ultra_short_shelf.t6_expired_base_unit_num,0.0) as t6_expired_base_unit_num
    ,nvl(ultra_short_shelf.t7_expired_base_unit_num,0.0) as t7_expired_base_unit_num
    ,nvl(ultra_short_shelf.is_over_short_shelf_life,'否') as is_over_short_shelf_life
    ,nvl(cutoff_view.cutoff_flag,'否') as cutoff_flag
FROM final_data a
-- 左连接 only_unit_source 表，只通过物料编码关联出source_code、单位名称和编码字段
LEFT JOIN only_unit_source ous
ON a.shopid = ous.pos_store_id
    and a.material_code = ous.material_code
left join (
    select shopid,store_code,material_code,hecha_group
    from alg_prd.ads_result_doudi_order_df
    where ds = MAX_PT('alg_prd.ads_result_doudi_order_df')
    GROUP BY shopid,store_code,material_code,hecha_group
) b
on a.shopid = b.shopid
    and a.material_code = b.material_code
    and a.order_type in ('冷冻','底料','常温')
left join theory_stock ts
on a.shopid = ts.pos_store_id 
    and a.material_code = ts.material_code
LEFT JOIN unit l
ON a.material_code = l.material_code
    AND a.recommendunitcode = l.material_unit_code
left join (
    select * 
    from argo_2.dwd_jxc_store_material_strategy_his_sales_df
    where ds = MAX_PT('argo_2.dwd_jxc_store_material_strategy_his_sales_df')
) ys 
on a.shopid = ys.pos_store_id
    and a.material_code = ys.material_code
LEFT JOIN (
    SELECT shop_id,material_code
        ,MAX(top_table2) AS top_table2
        ,MAX(low_table2) AS low_table2
        ,MAX(re_top_table2) AS re_top_table2
        ,MAX(re_low_table2) AS re_low_table2
        ,MAX(calc_inventory) AS calc_inventory
        ,MAX(lg) AS lg
        ,MAX(IF(category_level2 = '桌均','营业桌数','外卖营业额')) AS category_level2
    FROM argo_2.dwd_small_start_inventory_df
    WHERE ds = MAX_PT('argo_2.dwd_small_start_inventory_df')
    GROUP BY shop_id,material_code
) AS xlt
ON a.material_code = xlt.material_code
    AND a.shopid = xlt.shop_id
-- left join sell1_new sn
-- on a.shopid = sn.shop_id
-- and a.material_code = sn.material_code
LEFT JOIN (
    SELECT a.shop_id,a.material_code
    ,'{' || WM_CONCAT(',', '"' || REPLACE(SUBSTR(a.data_time,1,10),'-','') || '":"' || a.purchase_num|| '"') 
        WITHIN GROUP (ORDER BY REPLACE(SUBSTR(a.data_time,1,10),'-','') DESC) || '}'
     AS last14_arrived
    FROM alg_prd.ads_jxc_scm_shop_material_purchase_sales_df AS a
    WHERE a.ds >= '${bizdate_14}'
    AND a.purchase_num > 0
    AND REPLACE(SUBSTR(a.data_time,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
    GROUP BY a.shop_id,a.material_code
    ) AS last14
on a.shopid = last14.shop_id
and a.material_code = last14.material_code
LEFT JOIN (
    SELECT 
		shop_id,
		material_code,
		predict_order  -- 短保品订货量预测
    FROM argo_2.dwd_short_shelf_items_order_hurdle_model_di
    WHERE ds = MAX_PT('argo_2.dwd_short_shelf_items_order_hurdle_model_di')
    GROUP BY shop_id, material_code, predict_order
) AS short_predict
on a.shopid = short_predict.shop_id
and a.material_code = short_predict.material_code
LEFT JOIN package_material pm
ON a.shopid = pm.pos_store_id
AND a.material_code = pm.material_code
left join smooth_order
on a.shopid = smooth_order.pos_store_id
and a.material_code = smooth_order.material_code
left join ultra_short_shelf
on a.shopid = ultra_short_shelf.pos_store_id
and a.material_code = ultra_short_shelf.material_code
left join one_tb_fo
on a.shopid = one_tb_fo.pos_store_id
and a.material_code = one_tb_fo.material_code
left join cutoff_view
on a.shopid = cutoff_view.pos_store_id
and a.material_code = cutoff_view.material_code
left join (
    select pos_store_id,material_code,final_date from argo_2.ads_algo_strategy_final_date_df
    where ds = MAX_PT('argo_2.ads_algo_strategy_final_date_df')
) fd 
on a.shopid = fd.pos_store_id
and a.material_code = fd.material_code

;
