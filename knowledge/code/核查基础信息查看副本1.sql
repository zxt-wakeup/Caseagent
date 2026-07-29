--odps sql 
--********************************************************************--
--创建时间:2023-07-27 10:41:18
--创建者:李越 
--所属主题：
--功能说明：开货推荐核查所需数据
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_material_recommend_check_df_hzy_test(
-- 	city_name STRING COMMENT '城市',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 parent_category_name STRING COMMENT '一级分类',
-- 	 parent_category_id STRING COMMENT '一级分类编码',
-- 	 category_name STRING COMMENT '二级分类',
-- 	 category_id STRING COMMENT '二级分类编码',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 real_qty_last5 BIGINT COMMENT 'T-5日实际营业桌数',
-- 	 open_num_last7 DOUBLE COMMENT 'T-7日实际开货数量',
-- 	 forecast_qty_2 BIGINT COMMENT 'T+2日预计桌数',
-- 	 recommendnum DOUBLE COMMENT 'T日推荐开货数量',
-- 	 sorting_inventory DOUBLE COMMENT 'T日盘点数',
-- 	 change_amount DOUBLE COMMENT 'T日盘差',
-- 	 sorting_inventory_last1 DOUBLE COMMENT 'T-1日盘点数',
-- 	 change_amount_last1 DOUBLE COMMENT 'T-1日盘差',
-- 	 open_num_low DOUBLE COMMENT '低峰日均开货量',
-- 	 open_num_high DOUBLE COMMENT '高峰日均开货量',
-- 	 material_base_unit_code STRING COMMENT '基本单位编码',
-- 	 material_base_unit_name STRING COMMENT '基本单位',
-- 	 safe_inventory DOUBLE COMMENT '安全库存',
-- 	 surplus_available_stock DOUBLE COMMENT '计算时库存',
-- 	 `version` STRING COMMENT '版本号',
-- 	 business_type STRING COMMENT '是否直送',
-- 	 divides STRING COMMENT 'ABC品',
-- 	 safe_day INT COMMENT '安全天数',
-- 	 add_last1 DOUBLE COMMENT 'T-1到货',
-- 	 reduce_last1 DOUBLE COMMENT 'T-1出库',
-- 	 sell_num DOUBLE COMMENT 'T&T+1理论出库数量',
-- 	 trans_inventory_all DOUBLE COMMENT '在途库存',
-- 	 sell_num_low DOUBLE COMMENT '低峰销量',
-- 	 sell_num_hight DOUBLE COMMENT '高峰销量',
-- 	 safe_inventory_avg DOUBLE COMMENT '周转需求库存',
-- 	 forecast_inventory_avg DOUBLE COMMENT '预估可用库存',
-- 	 recommendnum_hc DOUBLE COMMENT '核查开货数量',
-- 	 `status` INT COMMENT '数据状态',
-- 	 real_calc_sell DOUBLE COMMENT '今日实际出库',
-- 	 forecast STRING COMMENT '预测值',
-- 	 recommendnum_1 DOUBLE COMMENT '推荐数量',
-- 	 recommendunit STRING COMMENT '推荐单位',
-- 	 max_qty DOUBLE COMMENT '近30天最大日出库',
-- 	 shop_id STRING,
-- 	 source_code STRING,
-- 	 real_inventory DOUBLE COMMENT '真实库存',
-- 	 receive DOUBLE COMMENT '今日领用',
-- 	 trans_inventory_all_real DOUBLE COMMENT '实时在途',
-- 	 trans_inventory_today DOUBLE COMMENT '今日在途',
-- 	 trans_inventory_tomorrow DOUBLE COMMENT '今日开货',
-- 	 material_replace_code STRING COMMENT '物料替换关系',
-- 	 is_short_sku DOUBLE COMMENT '是否短保品',
-- 	 expiration_date DOUBLE COMMENT '保质期',
-- 	 max_inventory_date STRING COMMENT '最近盘点日',
-- 	 date_of_stocking STRING COMMENT '合计开货天数',
-- 	 non_daily_leading_time STRING COMMENT '非日配到货天数',
-- 	 recent_order_forbid_date_cnt STRING COMMENT '备货天数',
-- 	 inventory_level STRING COMMENT '库存水位线',
-- 	 store_delivery_type STRING COMMENT '门店类型',
-- 	 order_type STRING COMMENT '订货方式',
-- 	 hood_sign STRING COMMENT '是否兜底策略',
-- 	 deliver_date STRING COMMENT '预计交货日期',
-- 	 short_insurance_inventory DOUBLE COMMENT '短保品理论库存',
-- 	 leading_time STRING COMMENT '备货周期',
-- 	 sell_num_avg_today DOUBLE COMMENT 'T日高低峰参考均销量',
-- 	 sell_num_avg_tomorrow DOUBLE COMMENT 'T+1日高低峰参考均销量',
-- 	 sell_num_avg_after_tomorrow DOUBLE COMMENT 'T+2日高低峰参考均销量',
-- 	 sell_num_avg_yesterday DOUBLE COMMENT 'T-1日高低峰参考均销量',
-- 	 sell_num_avg_begin_inventory DOUBLE COMMENT '销售日期初量(销量用均值)',
-- 	 sell_num_avg_sellday DOUBLE COMMENT '销售日高低峰销量',
-- 	 trans_sell_num_avg DOUBLE COMMENT '在途周期消耗量',
-- 	 spec_proportion DOUBLE COMMENT '开货规格',
-- 	 real_order_num DOUBLE COMMENT '最终订货量',
-- 	 min_target_inventory DOUBLE COMMENT '最小目标库存',
-- 	 max_target_inventory DOUBLE COMMENT '最大目标库存',
-- 	 is_weekend STRING COMMENT '日期性质',
-- 	 redeuce_today STRING COMMENT 'T日出库',
-- 	 is_thaw_time STRING COMMENT '是否解冻品',
-- 	 is_chao_ma STRING COMMENT '是否抄码品',
-- 	 forecast_today STRING COMMENT '今日预测',
-- 	 forecast_tomorrow STRING COMMENT '明日预测',
-- 	 forecast_after_tomorrow STRING COMMENT '后日预测',
-- 	 rule_value STRING COMMENT '核查规则',
-- 	 beginning_inventory STRING COMMENT '期初库存',
-- 	 data_id STRING COMMENT '唯一主键',
-- 	 next_order_date STRING COMMENT '非日配门店下个订货日',
-- 	 is_order_day STRING COMMENT '今日是否开货',
-- 	 sales_days STRING COMMENT '售卖天数',
-- 	 is_open_gyl STRING COMMENT '物料是否可开货',
-- 	 is_sale STRING COMMENT '菜品是否下架',
-- 	 recommendunitcode STRING COMMENT '推荐单位编码',
-- 	 turnover_day STRING COMMENT '理论周转天数（理论期初/高低峰销量）',
-- 	 data_status STRING,
-- 	 replace_material_status STRING COMMENT '正常，异常，该物料未配置替换物料集',
-- 	 area STRING COMMENT '仓信息',
-- 	 order_inspection STRING COMMENT '订货数据检测结果',
-- 	 is_distribute STRING COMMENT '数据是否下发核查表',
-- 	 if_manual_buffer STRING COMMENT '预测干预情况',
-- 	 forecast_today_4 STRING COMMENT '订货日第4天预测',
-- 	 forecast_today_5 STRING COMMENT '订货日第5天预测',
-- 	 forecast_today_6 STRING COMMENT '订货日第6天预测',
-- 	 forecast_today_7 STRING COMMENT '订货日第7天预测',
-- 	 forecast_yesterday STRING COMMENT '订货日昨天预测（昨天为销售日时出的预测）',
-- 	 calc_date_sale_log STRING COMMENT '订货日未来7天参考日均销量',
-- 	 foc_rate STRING COMMENT '未来销量波动情况',
-- 	 hood_order_type STRING COMMENT '短保品订货标识',
-- 	 order_real_json STRING COMMENT '短保品近期下单数',
-- 	 min_quantity STRING COMMENT '最小起订量',
-- 	 final_date STRING COMMENT '实际可用日期',
-- 	 limit_quantity_day STRING COMMENT '每日限购数量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='智能开货店物料核查表');
--- 数据留存
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;
drop table if  EXISTS hzy_linshi_hecha1219;
create table hzy_linshi_hecha1219 as 
WITH store AS 
    (SELECT 
        store_code,store_name,pos_store_id,sap_store_id,code AS customer_code,city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = '${today}' 
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '${today}') 
        ) b 
    ON a.sap_store_id = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
,customer_product AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    ) 
,thd AS (
        SELECT a.shopid,a.material_code
        FROM alg_prd.ads_alg_materia_relate_di AS a
        JOIN (SELECT shopid,materia_relate_id
            FROM alg_prd.ads_alg_materia_relate_di AS a
                INNER JOIN 
                    store c  
                ON  a.shopid = c.pos_store_id
                INNER JOIN 
                    customer_product cp1
                ON  c.customer_code = cp1.customer_code
                AND a.material_code = cp1.sap_code
            WHERE ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
            --AND shopid = '45E66B47D4F7EC3C000163E06011D03D'
            GROUP BY shopid,materia_relate_id HAVING COUNT(1) = 1) AS b
        ON a.materia_relate_id = b.materia_relate_id
        AND a.shopid = b.shopid
        WHERE a.ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
        GROUP BY a.shopid,a.material_code)
,material_recommend AS (
    SELECT 
        DATEADD(TO_DATE('${today}','yyyymmdd'),CAST(GET_JSON_OBJECT(calc_log,'$.fc_inv.leading_time') AS int)+1,'dd') AS sale_date
        ,a.shopid,shopname,a.material_code,a.material_name,a.store_code,business_type,unitdenominator,unitmolecule
        ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,sourcecode AS source_code
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory') AS safe_inventory
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.divides') AS divides
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.safe_day') AS safe_day
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_short_sku') AS is_short_sku
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.expiration_date') AS expiration_date
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') AS trans_inventory_all
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today}', ".unsigned_inventory")),0) AS trans_inventory_today
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+1}', ".unsigned_inventory")),0) AS trans_inventory_tomorrow
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+2}', ".unsigned_inventory")),0) AS trans_inventory_t2
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+3}', ".unsigned_inventory")),0) AS trans_inventory_t3
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.real_calc_sell') AS real_calc_sell
        ,CONCAT('${today}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today}'),'$.forecast_qty'),','
        ,'${today+1}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+1}'),'$.forecast_qty'),','
        ,'${today+2}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+2}'),'$.forecast_qty'),','
        ,'${today+3}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+3}'),'$.forecast_qty'),','
        ,'${today+4}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+4}'),'$.forecast_qty'),','
        ,'${today+5}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+5}'),'$.forecast_qty'))
             AS forecast
        ,GET_JSON_OBJECT(calc_log,'$.real_inventory') AS real_inventory
        ,GET_JSON_OBJECT(calc_log,'$.receive') AS receive
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_beginning_inventory'),0) AS new_beginning_inventory
        ,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.non_daily_leading_time'),0) + NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt'),0) AS date_of_stocking
        ,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.non_daily_leading_time'),0) AS non_daily_leading_time
        ,NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt'),0) AS recent_order_forbid_date_cnt
        ,NVL(GET_JSON_OBJECT(calc_log,'$.deduct.inventory_level'),0) AS inventory_level
        ,NVL(GET_JSON_OBJECT(calc_log,'$.store_delivery_type'),"") AS store_delivery_type
        ,NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") AS order_type
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.hood_sign'),"false") AS hood_sign
        ,GET_JSON_OBJECT(calc_log,'$.str_deliver_date') AS deliver_date
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.residue') AS short_insurance_inventory
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.leading_time') AS leading_time
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.min_target_inventory') AS min_target_inventory
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.max_target_inventory') AS max_target_inventory
        ,GET_JSON_OBJECT(calc_log,'$.is_work_time') as is_thaw_time
        ,GET_JSON_OBJECT(calc_log,'$.is_chao_ma') as is_chao_ma
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today}'),'$.forecast_qty') as forecast_today
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+1}'),'$.forecast_qty') as forecast_tomorrow
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+2}'),'$.forecast_qty') as forecast_after_tomorrow
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+3}'),'$.forecast_qty') as forecast_today_4
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+4}'),'$.forecast_qty') as forecast_today_5
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+5}'),'$.forecast_qty') as forecast_today_6
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+6}'),'$.forecast_qty') as forecast_today_7
        ,NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.next_order_date'),0) AS next_order_date
        ,IF (GET_JSON_OBJECT(calc_log,'$.tgt_inv.order_forbid_date_list') LIKE IF(NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") = '早截单','%${today+1}%','%${today}%'),'否','是') AS is_order_day
        ,CASE WHEN status IN ('0','3') THEN '正常'
            WHEN sourcecode IS NULL OR sourcecode = '' THEN '蜀海不可开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_not_order_day') = 'true' THEN '配置今日不开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = 0 THEN '菜品未售卖'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = -1 THEN '缺失BOM数据'
            WHEN xp.material_code IS NOT NULL THEN '新品菜品无预测'
            WHEN thd.material_code IS NULL THEN '替换物料的其他物料开货'
            ELSE '其他'
        END AS data_status
        ,IF (GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = 0,0,1) AS material_dish_status
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.sale_date_sale'),0) AS sale_date_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.calc_date_sale'),0) AS calc_date_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.tomorrow_sale'),0) AS tomorrow_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.after_tomorrow_sale'),0) AS after_tomorrow_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.yesterday_sale'),0) AS yesterday_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.calc_date_sale_log'),0) AS calc_date_sale_log
        ,GET_JSON_OBJECT(calc_log,'$.hood.hood_order_type') AS hood_order_type
        ,GET_JSON_OBJECT(calc_log,'$.hood.order_real_json') AS order_real_json
        ,GET_JSON_OBJECT(calc_log,'$.rslt_spec.min_quantity') AS min_quantity
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date') as final_date
        ,DATEDIFF(FROM_UNIXTIME(unix_timestamp(GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date'), 'yyyyMMdd')), FROM_UNIXTIME(unix_timestamp('${today}', 'yyyyMMdd'))) - 1 as cal_leading_time

    FROM 
        alg_prd.ads_material_recommend_num_di AS a
        LEFT JOIN thd
          ON a.shopid = thd.shopid
         AND a.material_code = thd.material_code
        LEFT JOIN alg_prd.dwd_dishnew_bom_material_df AS xp
          ON a.store_code = xp.store_code
         AND a.material_code = xp.material_code
         AND xp.ds = MAX_PT('alg_prd.dwd_dishnew_bom_material_df')
    WHERE
        a.ds = '20241219' and a.version = '20241219110000'  
)
,busi_table AS 
    (SELECT 
        store_code,ds,SUM(NVL(real_qty,0)) AS real_qty,SUM(NVL(forecast_qty,0)) AS forecast_qty
    FROM alg_prd.ads_forecast_table_evaluation_all_di
    WHERE ds >= '${today-6}' AND model = 'final' AND calc_date_t = 0 
    GROUP BY 
        store_code,ds
    )
,inventory AS 
    (SELECT 
        shop_id,material_code,available_stock,ds
    FROM 
        alg_prd.dwd_seal_stock_scm_inventory_df
    WHERE 
        ds = '${today}'
    )
,open1 AS
    (SELECT 
            shop_id,material_code
            ,IF(WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) >= 3 AND WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) <= 5,1,0) AS flag
            ,SUM(change_amount) / COUNT(1) AS open_num_today
        FROM alg_prd.dws_chain_scm_material_change_record_df a 
        WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
        AND change_type = 'ADD_ORDER_GOODS'
        AND busi_date >= '${today-14}' AND busi_date <= '${bizdate}'
        GROUP BY 
            shop_id,material_code
            ,IF(WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) >= 3 AND WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) <= 5,1,0)
    )
,open2 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type = 'ADD_ORDER_GOODS'
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today-6}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY shop_id,material_code,material_base_unit_code
    )
,open3 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
    )
,open3_new AS 
    (SELECT 
        shop_id,material_code,ROUND(ABS(NVL(change_amount,0)),2) AS change_amount
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND busi_date = '${bizdate}'
    )
,open4 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today+1}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
    )
,sell1_new AS --节假日修正高低峰
    (SELECT 
        shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
    FROM 
        alg_prd.ads_algo_material_avg_dailysales_fix_df 
    WHERE 
        ds = MAX_PT ('alg_prd.ads_algo_material_avg_dailysales_fix_df')
    )
,inventory_count AS 
    (SELECT 
        shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code
        ,sorting_inventory,change_amount
    FROM 
        (SELECT 
            shop_id,inventory_date,sorting_inventory,change_amount,material_code
            ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
        )
    WHERE rn = 1    
    )
,inventory_count_two AS (
    SELECT
    t1.shop_id,MAX(t1.inventory_date) AS inventory_date,t1.material_code,sum(change_amount) as change_amount
    FROM
    (
        SELECT 
        shop_id,inventory_date,material_code
        FROM 
        (SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code
            ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY SUBSTR(REPLACE(inventory_date,'-',''),1,8) DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
          --AND shop_id = 'C13352589C000000A60000000016E000'
          --AND material_code = '4733327'
          GROUP BY shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8),material_code
        )
        WHERE rn <= 2
    ) t1
    JOIN 
    (
        SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,change_amount
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
    ) t2
    ON  t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
    group by t1.shop_id,t1.material_code 
)
,inventory_count1 AS (
    SELECT
    t1.shop_id,t1.inventory_date,t1.material_code,sorting_inventory,sum(change_amount) as change_amount
    FROM
    (
        SELECT 
        shop_id,inventory_date,material_code,sorting_inventory
        FROM 
        (SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,sorting_inventory,material_code
            ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
        )
        WHERE rn = 1   
    ) t1
    JOIN 
    (
        SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,change_amount
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
    ) t2
    ON  t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
    group by t1.shop_id,t1.inventory_date,t1.material_code,t1.sorting_inventory 
)
,unit AS 
    (SELECT 
        material_unit_code,material_code,unit_denominator ,unit_molecule,material_base_unit_code,unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    WHERE 
        ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    )
, material_category AS 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    )
,max_30 AS 
    (SELECT 
        shop_id,material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm')
    GROUP BY 
        shop_id,material_code
    )
,real_trans AS 
    (SELECT 
        store_code,material_code,SUM(onthewaynum) AS onthewaynum  
    FROM 
        alg_prd.dws_stock_opengoods_ontheway_hh_df WHERE ds = '${today}' 
    AND hh = (SELECT max(CAST(hh AS INT)) FROM alg_prd.dws_stock_opengoods_ontheway_hh_df WHERE ds = '${today}')
    AND TO_CHAR(onthewaydate,'yyyymmdd') >= '${today-6}'
    GROUP BY 
        store_code,material_code
    )
,replace_material AS 
    (SELECT
    material_code,MAX(material_group_id) AS material_replace_code
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    GROUP BY material_code
    ) 
,dish_status AS 
    (SELECT store_code,material_code,SUM(IF(is_sale = 'Y' AND is_delete = 'N',0,1)) AS is_sale

    FROm alg_prd.dwd_dish_status_df
    WHERE ds = MAX_PT ('alg_prd.dwd_dish_status_df')
    GROUP BY 
        store_code,material_code)
,holiday AS 
    (SELECT  IF(day_of_week_name IN ('星期五','星期六','星期日') AND is_working_day = 0,1,0) + int(is_holiday) AS holiday_flag,date_time AS sale_date
    FROM    cmdm.dim_date_ya)
,shop_area AS 
    (SELECT shop_id,MAX(area) AS area
    FROM 
        udi.ods_chain_scm_white_shop_list_receive_df
    WHERE ds = MAX_PT ('udi.ods_chain_scm_white_shop_list_receive_df')
    GROUP BY shop_id
    )
--近5天算法和运营都未推荐，但是门店有开货的数据
,check_index_data AS 
    (SELECT 
        shop_id,material_code,'Y' AS flag
    FROM 
        (SELECT 
            shop_id,material_code,ds
            ,IF(SUM(recommendnum) > 0,1,0) AS is_algo_recommend
            ,IF(SUM(recommend_byyy) > 0,1,0) AS is_per_recommend
            ,IF(SUM(real_order) > 0,1,0) AS is_real_order
        FROM 
            alg_prd.ads_seal_stock_all_index_di 
        WHERE 
            ds > '${today-6}'
        GROUP BY 
            shop_id,material_code,ds
        )
    GROUP BY 
        shop_id,material_code
    HAVING SUM(is_algo_recommend) = 0 AND SUM(is_per_recommend) = 0 AND SUM(is_real_order) >= 2
    )
,manual_buffer AS 
    (SELECT * FROM alg_prd.dwd_dishnew_bom_material_df WHERE ds = MAX_PT("alg_prd.dwd_dishnew_bom_material_df")
    )
--昨天销量预测
,yesterday_forecast AS 
    (SELECT store_code,material_code,forecast_qty FROM alg_prd.ads_forecast_dish_sale_data_di WHERE ds = '${today-3}' AND biz_date = '${yesterday}')
--销售日销量波动
,forecase_rate AS 
    (SELECT 
        a.store_code,a.material_code,a.biz_date
        ,a.forecast_qty,IF(d.holiday_flag > 0,c.avg_hight_dailysales,c.avg_low_dailysales) AS avg_sale
        ,ROUND((a.forecast_qty - IF(d.holiday_flag > 0,c.avg_hight_dailysales,c.avg_low_dailysales)) / IF(d.holiday_flag > 0,c.avg_hight_dailysales,c.avg_low_dailysales),2)
        AS foc_rate
    FROM 
        (SELECT  store_code,material_code,biz_date,forecast_qty
        FROM    alg_prd.ads_forecast_dish_sale_data_di
        WHERE   ds = '${bizdate}'
        AND biz_date = TO_CHAR(DATEADD(TO_DATE(ds, 'yyyymmdd'),3,'dd'),'yyyymmdd')
        ) a 
    INNER JOIN 
        (SELECT store_code,pos_store_id FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT("cmdm.dim_pub_store_basic")) b 
    ON  a.store_code = b.store_code
    INNER JOIN 
        (SELECT 
            shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
        FROM 
            alg_prd.ads_algo_material_avg_dailysales_fix_df 
        WHERE 
            ds = MAX_PT ('alg_prd.ads_algo_material_avg_dailysales_fix_df')
        ) c  
    ON  b.pos_store_id = c.shop_id AND a.material_code = c.material_code
    INNER JOIN
        (SELECT  
            IF(day_of_week_name IN ('星期五','星期六','星期日') AND is_working_day = 0,1,0) + int(is_holiday) AS holiday_flag,date_time AS sale_date
        FROM    cmdm.dim_date_ya
        ) d  
    ON  TO_DATE(a.biz_date,'yyyymmdd') = d.sale_date
    )
,last_source_code AS 
    (SELECT 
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
    )
,real_inventory AS
    (SELECT 
        shop_id,material_code, available_stock
    FROM 
        alg_prd.src_seal_stock_scm_inventory_12_df
    WHERE 
        ds = '${today}'
    AND dr = 'N'    
    )
,result AS 
    (
    SELECT
    store.city_name
    ,a.store_code
    ,a.shopname
    ,store.customer_code
    ,j.parent_category_name
    ,j.parent_category_id
    ,j.category_name
    ,j.category_id
    ,a.material_code
    ,a.material_name
    ,b.real_qty AS real_qty_last5
    ,NVL(k.open_num_today,0) AS open_num_last7
    ,c.forecast_qty AS forecast_qty_2
    ,(a.recommendnum * l.unit_molecule) / l.unit_denominator AS recommendnum_base
    ,NVL(e.sorting_inventory,0) AS sorting_inventory
    --,NVL(e.change_amount,0) AS change_amount
    ,NVL(c_two.change_amount,0) AS change_amount
    ,NVL(c_two.inventory_date,0) AS max_inventory_date    
    ,NVL(f.sorting_inventory,0) AS sorting_inventory_last1
    ,NVL(f.change_amount,0) AS change_amount_last1
    ,NVL(g.open_num_today,0) AS open_num_low
    ,NVL(h.open_num_today,0) AS open_num_high
    ,l.material_base_unit_code
    ,l.unit_name AS material_base_unit_name
    ,a.safe_inventory
    ,i.available_stock
    ,a.version
    ,a.business_type
    ,IF(a.divides = 'N','C',a.divides) AS divides
    ,CAST(a.safe_day AS int) AS safe_day
    ,NVL(m.open_num_today,0) AS add_last1
    ,NVL(n1.change_amount,0) AS reduce_last1
    ,IF(WEEKDAY(TO_DATE('${today}','yyyymmdd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)) + IF(WEEKDAY(TO_DATE('${today+1}','yyyymmdd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0))
     AS sell_num
    ,a.trans_inventory_all
    ,NVL(o_new.avg_low_dailysales,0) AS sell_num_low
    ,NVL(o_new.avg_hight_dailysales,0) AS sell_num_hight
    ,IF(a.safe_day >= 1,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),1,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 2,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),2,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 3,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),3,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 4,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),4,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 5,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),5,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0) 
     AS safe_inventory_avg
    ,NVL(f.sorting_inventory,0) + NVL(m.open_num_today,0) - NVL(n.open_num_today,0) + NVL(a.trans_inventory_all,0) 
     - (IF(WEEKDAY(TO_DATE('${today}','yyyymmdd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)) + IF(WEEKDAY(TO_DATE('${today+1}','yyyymmdd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)))
     AS forecast_inventory_avg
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
    ,a.trans_inventory_today
    ,a.trans_inventory_tomorrow
    ,if(a.is_short_sku='true',1,0) as is_short_sku
    ,NVL(a.expiration_date,-1) as expiration_date
    ,NVL(a.date_of_stocking,-1) as date_of_stocking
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
    ,i.available_stock as available_stock1,
    a.trans_inventory_all as trans_inventory_all1,
    a.trans_inventory_tomorrow as trans_inventory_tomorrow1,
    a.trans_inventory_t2 as trans_inventory_t21,
    a.trans_inventory_t3 as trans_inventory_t31,
    a.calc_date_sale as calc_date_sale1,
    a.tomorrow_sale as  tomorrow_sale1,
    a.after_tomorrow_sale as after_tomorrow_sale1,
    a.recommendnum as recommendnum1,
    l.unit_molecule as unit_molecule1,
    l.unit_denominator as unit_denominator1,
    o_new.avg_low_dailysales as avg_low_dailysales1,
    o_new.avg_hight_dailysales as avg_hight_dailysales1,
    a.cal_leading_time
    ,if(NVL(i.available_stock,0) 
    + (NVL(a.trans_inventory_all,0) - NVL(a.trans_inventory_tomorrow,0) - NVL(a.trans_inventory_t2,0) - NVL(a.trans_inventory_t3,0))
    + IF(a.leading_time >= 2,NVL(a.trans_inventory_tomorrow,0),0) + IF(a.leading_time >= 3,NVL(a.trans_inventory_t2,0),0)
    - IF(a.leading_time >= 1,a.calc_date_sale,0) 
    - IF(a.leading_time >= 1,a.tomorrow_sale,0) 
    - IF(a.leading_time >= 2,a.after_tomorrow_sale,0)
    - IF(a.leading_time >= 3,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),3,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0)<0,
    0,
    NVL(i.available_stock,0) 
    + (NVL(a.trans_inventory_all,0) - NVL(a.trans_inventory_tomorrow,0) - NVL(a.trans_inventory_t2,0) - NVL(a.trans_inventory_t3,0))
    + IF(a.leading_time >= 2,NVL(a.trans_inventory_tomorrow,0),0) + IF(a.leading_time >= 3,NVL(a.trans_inventory_t2,0),0)
    - IF(a.leading_time >= 1,a.calc_date_sale,0) 
    - IF(a.leading_time >= 1,a.tomorrow_sale,0) 
    - IF(a.leading_time >= 2,a.after_tomorrow_sale,0)
    - IF(a.leading_time >= 3,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),3,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0))
    + NVL(((a.recommendnum * l.unit_molecule) / l.unit_denominator),0)
        AS sell_num_avg_begin_inventory_old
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
    ,a.sale_date_sale AS sell_num_avg_sellday
    ,a.recommendnum AS real_order_num
    ,NVL(a.min_target_inventory,0) AS min_target_inventory
    ,NVL(a.max_target_inventory,0) AS max_target_inventory
    ,IF(ab.holiday_flag > 0,'非工作日','工作日') AS is_weekend
    ,NVL(n2.open_num_today,0) AS redeuce_today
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
    ,IF(NVL(ad.flag,'N') = 'Y' AND NVL(a.recommendnum,0) = 0,'疑似检测到多日订货数据异常','') AS order_inspection
    ,IF(ae.if_buffer = '1','人工干预','') AS if_manual_buffer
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
FROM 
    material_recommend a
LEFT JOIN 
    store 
ON  a.store_code = store.store_code
LEFT JOIN 
    busi_table b 
ON  a.store_code = b.store_code
AND a.orderdate  = TO_CHAR(DATEADD(TO_DATE(b.ds,'yyyymmdd'),5,'dd'),'yyyymmdd')   
LEFT JOIN 
    busi_table c
ON  a.store_code = c.store_code
AND a.orderdate  = TO_CHAR(DATEADD(TO_DATE(c.ds,'yyyymmdd'),-2,'dd'),'yyyymmdd')   
LEFT JOIN 
    open2 k 
ON  a.material_code = k.material_code
AND a.shopid = k.shop_id
LEFT JOIN 
    inventory_count_two AS c_two
ON  a.shopid = c_two.shop_id
AND a.material_code = c_two.material_code
LEFT JOIN 
    inventory_count1 e 
ON  a.shopid = e.shop_id
AND a.orderdate = e.inventory_date
AND a.material_code = e.material_code
LEFT JOIN 
    inventory_count1 f
ON  a.shopid = f.shop_id
AND a.orderdate  = TO_CHAR(DATEADD(TO_DATE(f.inventory_date,'yyyymmdd'),1,'dd'),'yyyymmdd')  
AND a.material_code = f.material_code
LEFT JOIN   
    open1 g 
ON  a.shopid = g.shop_id
AND a.material_code = g.material_code
AND g.flag = 0
LEFT JOIN   
    open1 h 
ON  a.shopid = h.shop_id
AND a.material_code = h.material_code
AND h.flag = 1
LEFT JOIN 
    inventory i 
ON  a.shopid = i.shop_id
AND a.material_code = i.material_code 
LEFT JOIN
    material_category j
ON  a.material_code = j.material_code
LEFT JOIN
    unit l 
ON  a.recommendunitcode = l.material_unit_code
AND a.material_code = l.material_code
LEFT JOIN 
    open3 m 
ON  a.shopid = m.shop_id
AND a.material_code = m.material_code
AND m.type = 'add'
LEFT JOIN 
    open3 n 
ON  a.shopid = n.shop_id
AND a.material_code = n.material_code
AND n.type = 'reduce'
LEFT JOIN 
    open3_new n1 
ON  a.shopid = n1.shop_id
AND a.material_code = n1.material_code
LEFT JOIN 
    open4 n2
ON  a.shopid = n2.shop_id
AND a.material_code = n2.material_code
AND n2.type = 'reduce'
LEFT JOIN 
    sell1_new o_new
ON  a.shopid = o_new.shop_id
AND a.material_code = o_new.material_code
LEFT JOIN 
    max_30 x 
ON  a.shopid = x.shop_id
AND a.material_code = x.material_code 
LEFT JOIN
    real_trans y 
ON  a.store_code = y.store_code
AND a.material_code = y.material_code
LEFT JOIN 
    customer_product z 
ON  store.customer_code = z.customer_code AND a.material_code = z.sap_code   
LEFT JOIN 
    dish_status aa 
ON  store.store_code = aa.store_code AND a.material_code = aa.material_code
LEFT JOIN 
    holiday ab 
ON  a.sale_date = ab.sale_date
LEFT JOIN 
    shop_area ac 
ON  a.shopid = ac.shop_id
LEFT JOIN 
    check_index_data ad 
ON  a.shopid = ad.shop_id AND a.material_code = ad.material_code
LEFT JOIN 
    manual_buffer ae 
ON  store.store_code = ae.store_code AND a.material_code = ae.material_code
LEFT JOIN 
    yesterday_forecast af 
ON  store.store_code = af.store_code AND a.material_code = af.material_code
LEFT JOIN 
    forecase_rate ag 
ON  store.store_code = ag.store_code AND a.material_code = ag.material_code
LEFT JOIN 
    real_inventory aj
ON  a.shopid = aj.shop_id AND a.material_code = aj.material_code 
where  j.parent_category_name = '冷冻')
select * from result;

--- 

set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;
WITH store AS 
    (SELECT 
        store_code,store_name,pos_store_id,sap_store_id,code AS customer_code,city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = '${today}' 
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '${today}') 
        ) b 
    ON a.sap_store_id = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
,customer_product AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    ) 
,thd AS (
        SELECT a.shopid,a.material_code
        FROM alg_prd.ads_alg_materia_relate_di AS a
        JOIN (SELECT shopid,materia_relate_id
            FROM alg_prd.ads_alg_materia_relate_di AS a
                INNER JOIN 
                    store c  
                ON  a.shopid = c.pos_store_id
                INNER JOIN 
                    customer_product cp1
                ON  c.customer_code = cp1.customer_code
                AND a.material_code = cp1.sap_code
            WHERE ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
            --AND shopid = '45E66B47D4F7EC3C000163E06011D03D'
            GROUP BY shopid,materia_relate_id HAVING COUNT(1) = 1) AS b
        ON a.materia_relate_id = b.materia_relate_id
        AND a.shopid = b.shopid
        WHERE a.ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
        GROUP BY a.shopid,a.material_code)
,material_recommend AS (
    SELECT 
        DATEADD(TO_DATE('${today}','yyyymmdd'),CAST(GET_JSON_OBJECT(calc_log,'$.fc_inv.leading_time') AS int)+1,'dd') AS sale_date
        ,a.shopid,shopname,a.material_code,a.material_name,a.store_code,business_type,unitdenominator,unitmolecule
        ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,sourcecode AS source_code
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory') AS safe_inventory
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.divides') AS divides
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.safe_day') AS safe_day
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_short_sku') AS is_short_sku
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.expiration_date') AS expiration_date
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') AS trans_inventory_all
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today}', ".unsigned_inventory")),0) AS trans_inventory_today
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+1}', ".unsigned_inventory")),0) AS trans_inventory_tomorrow
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+2}', ".unsigned_inventory")),0) AS trans_inventory_t2
        ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+3}', ".unsigned_inventory")),0) AS trans_inventory_t3
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.real_calc_sell') AS real_calc_sell
        ,CONCAT('${today}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today}'),'$.forecast_qty'),','
        ,'${today+1}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+1}'),'$.forecast_qty'),','
        ,'${today+2}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+2}'),'$.forecast_qty'),','
        ,'${today+3}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+3}'),'$.forecast_qty'),','
        ,'${today+4}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+4}'),'$.forecast_qty'),','
        ,'${today+5}',':',GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+5}'),'$.forecast_qty'))
             AS forecast
        ,GET_JSON_OBJECT(calc_log,'$.real_inventory') AS real_inventory
        ,GET_JSON_OBJECT(calc_log,'$.receive') AS receive
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_beginning_inventory'),0) AS new_beginning_inventory
        ,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.non_daily_leading_time'),0) + NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt'),0) AS date_of_stocking
        ,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.non_daily_leading_time'),0) AS non_daily_leading_time
        ,NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt'),0) AS recent_order_forbid_date_cnt
        ,NVL(GET_JSON_OBJECT(calc_log,'$.deduct.inventory_level'),0) AS inventory_level
        ,NVL(GET_JSON_OBJECT(calc_log,'$.store_delivery_type'),"") AS store_delivery_type
        ,NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") AS order_type
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.hood_sign'),"false") AS hood_sign
        ,GET_JSON_OBJECT(calc_log,'$.str_deliver_date') AS deliver_date
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.residue') AS short_insurance_inventory
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.leading_time') AS leading_time
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.min_target_inventory') AS min_target_inventory
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.max_target_inventory') AS max_target_inventory
        ,GET_JSON_OBJECT(calc_log,'$.is_work_time') as is_thaw_time
        ,GET_JSON_OBJECT(calc_log,'$.is_chao_ma') as is_chao_ma
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today}'),'$.forecast_qty') as forecast_today
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+1}'),'$.forecast_qty') as forecast_tomorrow
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+2}'),'$.forecast_qty') as forecast_after_tomorrow
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+3}'),'$.forecast_qty') as forecast_today_4
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+4}'),'$.forecast_qty') as forecast_today_5
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+5}'),'$.forecast_qty') as forecast_today_6
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+6}'),'$.forecast_qty') as forecast_today_7
        ,NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.next_order_date'),0) AS next_order_date
        ,IF (GET_JSON_OBJECT(calc_log,'$.tgt_inv.order_forbid_date_list') LIKE IF(NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") = '早截单','%${today+1}%','%${today}%'),'否','是') AS is_order_day
        ,CASE WHEN status IN ('0','3') THEN '正常'
            WHEN sourcecode IS NULL OR sourcecode = '' THEN '蜀海不可开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_not_order_day') = 'true' THEN '配置今日不开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = 0 THEN '菜品未售卖'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = -1 THEN '缺失BOM数据'
            WHEN xp.material_code IS NOT NULL THEN '新品菜品无预测'
            WHEN thd.material_code IS NULL THEN '替换物料的其他物料开货'
            ELSE '其他'
        END AS data_status
        ,IF (GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = 0,0,1) AS material_dish_status
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.sale_date_sale'),0) AS sale_date_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.calc_date_sale'),0) AS calc_date_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.tomorrow_sale'),0) AS tomorrow_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.after_tomorrow_sale'),0) AS after_tomorrow_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.yesterday_sale'),0) AS yesterday_sale
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.calc_date_sale_log'),0) AS calc_date_sale_log
        ,GET_JSON_OBJECT(calc_log,'$.hood.hood_order_type') AS hood_order_type
        ,GET_JSON_OBJECT(calc_log,'$.hood.order_real_json') AS order_real_json
        ,GET_JSON_OBJECT(calc_log,'$.rslt_spec.min_quantity') AS min_quantity
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date') as final_date
        ,DATEDIFF(FROM_UNIXTIME(unix_timestamp(GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date'), 'yyyyMMdd')), FROM_UNIXTIME(unix_timestamp('${today}', 'yyyyMMdd'))) - 1 as cal_leading_time

    FROM 
        alg_prd.ads_material_recommend_num_di AS a
        LEFT JOIN thd
          ON a.shopid = thd.shopid
         AND a.material_code = thd.material_code
        LEFT JOIN alg_prd.dwd_dishnew_bom_material_df AS xp
          ON a.store_code = xp.store_code
         AND a.material_code = xp.material_code
         AND xp.ds = MAX_PT('alg_prd.dwd_dishnew_bom_material_df')
    WHERE
        a.ds = '20241219' and a.version = '20241219110000'  
)
,busi_table AS 
    (SELECT 
        store_code,ds,SUM(NVL(real_qty,0)) AS real_qty,SUM(NVL(forecast_qty,0)) AS forecast_qty
    FROM alg_prd.ads_forecast_table_evaluation_all_di
    WHERE ds >= '${today-6}' AND model = 'final' AND calc_date_t = 0 
    GROUP BY 
        store_code,ds
    )
,inventory AS 
    (SELECT 
        shop_id,material_code,available_stock,ds
    FROM 
        alg_prd.dwd_seal_stock_scm_inventory_df
    WHERE 
        ds = '${today}'
    )
,open1 AS
    (SELECT 
            shop_id,material_code
            ,IF(WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) >= 3 AND WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) <= 5,1,0) AS flag
            ,SUM(change_amount) / COUNT(1) AS open_num_today
        FROM alg_prd.dws_chain_scm_material_change_record_df a 
        WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
        AND change_type = 'ADD_ORDER_GOODS'
        AND busi_date >= '${today-14}' AND busi_date <= '${bizdate}'
        GROUP BY 
            shop_id,material_code
            ,IF(WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) >= 3 AND WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) <= 5,1,0)
    )
,open2 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type = 'ADD_ORDER_GOODS'
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today-6}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY shop_id,material_code,material_base_unit_code
    )
,open3 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
    )
,open3_new AS 
    (SELECT 
        shop_id,material_code,ROUND(ABS(NVL(change_amount,0)),2) AS change_amount
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND busi_date = '${bizdate}'
    )
,open4 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today+1}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
    )
,sell1_new AS --节假日修正高低峰
    (SELECT 
        shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
    FROM 
        alg_prd.ads_algo_material_avg_dailysales_fix_df 
    WHERE 
        ds = MAX_PT ('alg_prd.ads_algo_material_avg_dailysales_fix_df')
    )
,inventory_count AS 
    (SELECT 
        shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code
        ,sorting_inventory,change_amount
    FROM 
        (SELECT 
            shop_id,inventory_date,sorting_inventory,change_amount,material_code
            ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
        )
    WHERE rn = 1    
    )
,inventory_count_two AS (
    SELECT
    t1.shop_id,MAX(t1.inventory_date) AS inventory_date,t1.material_code,sum(change_amount) as change_amount
    FROM
    (
        SELECT 
        shop_id,inventory_date,material_code
        FROM 
        (SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code
            ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY SUBSTR(REPLACE(inventory_date,'-',''),1,8) DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
          --AND shop_id = 'C13352589C000000A60000000016E000'
          --AND material_code = '4733327'
          GROUP BY shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8),material_code
        )
        WHERE rn <= 2
    ) t1
    JOIN 
    (
        SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,change_amount
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
    ) t2
    ON  t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
    group by t1.shop_id,t1.material_code 
)
,inventory_count1 AS (
    SELECT
    t1.shop_id,t1.inventory_date,t1.material_code,sorting_inventory,sum(change_amount) as change_amount
    FROM
    (
        SELECT 
        shop_id,inventory_date,material_code,sorting_inventory
        FROM 
        (SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,sorting_inventory,material_code
            ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
        )
        WHERE rn = 1   
    ) t1
    JOIN 
    (
        SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,change_amount
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
    ) t2
    ON  t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
    group by t1.shop_id,t1.inventory_date,t1.material_code,t1.sorting_inventory 
)
,unit AS 
    (SELECT 
        material_unit_code,material_code,unit_denominator ,unit_molecule,material_base_unit_code,unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    WHERE 
        ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    )
, material_category AS 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    )
,max_30 AS 
    (SELECT 
        shop_id,material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm')
    GROUP BY 
        shop_id,material_code
    )
,real_trans AS 
    (SELECT 
        store_code,material_code,SUM(onthewaynum) AS onthewaynum  
    FROM 
        alg_prd.dws_stock_opengoods_ontheway_hh_df WHERE ds = '${today}' 
    AND hh = (SELECT max(CAST(hh AS INT)) FROM alg_prd.dws_stock_opengoods_ontheway_hh_df WHERE ds = '${today}')
    AND TO_CHAR(onthewaydate,'yyyymmdd') >= '${today-6}'
    GROUP BY 
        store_code,material_code
    )
,replace_material AS 
    (SELECT
    material_code,MAX(material_group_id) AS material_replace_code
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    GROUP BY material_code
    ) 
,dish_status AS 
    (SELECT store_code,material_code,SUM(IF(is_sale = 'Y' AND is_delete = 'N',0,1)) AS is_sale

    FROm alg_prd.dwd_dish_status_df
    WHERE ds = MAX_PT ('alg_prd.dwd_dish_status_df')
    GROUP BY 
        store_code,material_code)
,holiday AS 
    (SELECT  IF(day_of_week_name IN ('星期五','星期六','星期日') AND is_working_day = 0,1,0) + int(is_holiday) AS holiday_flag,date_time AS sale_date
    FROM    cmdm.dim_date_ya)
,shop_area AS 
    (SELECT shop_id,MAX(area) AS area
    FROM 
        udi.ods_chain_scm_white_shop_list_receive_df
    WHERE ds = MAX_PT ('udi.ods_chain_scm_white_shop_list_receive_df')
    GROUP BY shop_id
    )
--近5天算法和运营都未推荐，但是门店有开货的数据
,check_index_data AS 
    (SELECT 
        shop_id,material_code,'Y' AS flag
    FROM 
        (SELECT 
            shop_id,material_code,ds
            ,IF(SUM(recommendnum) > 0,1,0) AS is_algo_recommend
            ,IF(SUM(recommend_byyy) > 0,1,0) AS is_per_recommend
            ,IF(SUM(real_order) > 0,1,0) AS is_real_order
        FROM 
            alg_prd.ads_seal_stock_all_index_di 
        WHERE 
            ds > '${today-6}'
        GROUP BY 
            shop_id,material_code,ds
        )
    GROUP BY 
        shop_id,material_code
    HAVING SUM(is_algo_recommend) = 0 AND SUM(is_per_recommend) = 0 AND SUM(is_real_order) >= 2
    )
,manual_buffer AS 
    (SELECT * FROM alg_prd.dwd_dishnew_bom_material_df WHERE ds = MAX_PT("alg_prd.dwd_dishnew_bom_material_df")
    )
--昨天销量预测
,yesterday_forecast AS 
    (SELECT store_code,material_code,forecast_qty FROM alg_prd.ads_forecast_dish_sale_data_di WHERE ds = '${today-3}' AND biz_date = '${yesterday}')
--销售日销量波动
,forecase_rate AS 
    (SELECT 
        a.store_code,a.material_code,a.biz_date
        ,a.forecast_qty,IF(d.holiday_flag > 0,c.avg_hight_dailysales,c.avg_low_dailysales) AS avg_sale
        ,ROUND((a.forecast_qty - IF(d.holiday_flag > 0,c.avg_hight_dailysales,c.avg_low_dailysales)) / IF(d.holiday_flag > 0,c.avg_hight_dailysales,c.avg_low_dailysales),2)
        AS foc_rate
    FROM 
        (SELECT  store_code,material_code,biz_date,forecast_qty
        FROM    alg_prd.ads_forecast_dish_sale_data_di
        WHERE   ds = '${bizdate}'
        AND biz_date = TO_CHAR(DATEADD(TO_DATE(ds, 'yyyymmdd'),3,'dd'),'yyyymmdd')
        ) a 
    INNER JOIN 
        (SELECT store_code,pos_store_id FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT("cmdm.dim_pub_store_basic")) b 
    ON  a.store_code = b.store_code
    INNER JOIN 
        (SELECT 
            shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
        FROM 
            alg_prd.ads_algo_material_avg_dailysales_fix_df 
        WHERE 
            ds = MAX_PT ('alg_prd.ads_algo_material_avg_dailysales_fix_df')
        ) c  
    ON  b.pos_store_id = c.shop_id AND a.material_code = c.material_code
    INNER JOIN
        (SELECT  
            IF(day_of_week_name IN ('星期五','星期六','星期日') AND is_working_day = 0,1,0) + int(is_holiday) AS holiday_flag,date_time AS sale_date
        FROM    cmdm.dim_date_ya
        ) d  
    ON  TO_DATE(a.biz_date,'yyyymmdd') = d.sale_date
    )
,last_source_code AS 
    (SELECT 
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
    )
,real_inventory AS
    (SELECT 
        shop_id,material_code, available_stock
    FROM 
        alg_prd.src_seal_stock_scm_inventory_12_df
    WHERE 
        ds = '${today}'
    AND dr = 'N'    
    )
,result AS 
    (
    SELECT
    store.city_name
    ,a.store_code
    ,a.shopname
    ,store.customer_code
    ,j.parent_category_name
    ,j.parent_category_id
    ,j.category_name
    ,j.category_id
    ,a.material_code
    ,a.material_name
    ,b.real_qty AS real_qty_last5
    ,NVL(k.open_num_today,0) AS open_num_last7
    ,c.forecast_qty AS forecast_qty_2
    ,(a.recommendnum * l.unit_molecule) / l.unit_denominator AS recommendnum_base
    ,NVL(e.sorting_inventory,0) AS sorting_inventory
    --,NVL(e.change_amount,0) AS change_amount
    ,NVL(c_two.change_amount,0) AS change_amount
    ,NVL(c_two.inventory_date,0) AS max_inventory_date    
    ,NVL(f.sorting_inventory,0) AS sorting_inventory_last1
    ,NVL(f.change_amount,0) AS change_amount_last1
    ,NVL(g.open_num_today,0) AS open_num_low
    ,NVL(h.open_num_today,0) AS open_num_high
    ,l.material_base_unit_code
    ,l.unit_name AS material_base_unit_name
    ,a.safe_inventory
    ,i.available_stock
    ,a.version
    ,a.business_type
    ,IF(a.divides = 'N','C',a.divides) AS divides
    ,CAST(a.safe_day AS int) AS safe_day
    ,NVL(m.open_num_today,0) AS add_last1
    ,NVL(n1.change_amount,0) AS reduce_last1
    ,IF(WEEKDAY(TO_DATE('${today}','yyyymmdd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)) + IF(WEEKDAY(TO_DATE('${today+1}','yyyymmdd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0))
     AS sell_num
    ,a.trans_inventory_all
    ,NVL(o_new.avg_low_dailysales,0) AS sell_num_low
    ,NVL(o_new.avg_hight_dailysales,0) AS sell_num_hight
    ,IF(a.safe_day >= 1,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),1,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 2,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),2,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 3,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),3,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 4,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),4,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 5,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),5,'dd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)),0) 
     AS safe_inventory_avg
    ,NVL(f.sorting_inventory,0) + NVL(m.open_num_today,0) - NVL(n.open_num_today,0) + NVL(a.trans_inventory_all,0) 
     - (IF(WEEKDAY(TO_DATE('${today}','yyyymmdd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)) + IF(WEEKDAY(TO_DATE('${today+1}','yyyymmdd')) < 4,NVL(o_new.avg_low_dailysales,0),NVL(o_new.avg_hight_dailysales,0)))
     AS forecast_inventory_avg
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
    ,a.trans_inventory_today
    ,a.trans_inventory_tomorrow
    ,if(a.is_short_sku='true',1,0) as is_short_sku
    ,NVL(a.expiration_date,-1) as expiration_date
    ,NVL(a.date_of_stocking,-1) as date_of_stocking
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
    ,a.sale_date_sale AS sell_num_avg_sellday
    ,a.recommendnum AS real_order_num
    ,NVL(a.min_target_inventory,0) AS min_target_inventory
    ,NVL(a.max_target_inventory,0) AS max_target_inventory
    ,IF(ab.holiday_flag > 0,'非工作日','工作日') AS is_weekend
    ,NVL(n2.open_num_today,0) AS redeuce_today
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
    ,IF(NVL(ad.flag,'N') = 'Y' AND NVL(a.recommendnum,0) = 0,'疑似检测到多日订货数据异常','') AS order_inspection
    ,IF(ae.if_buffer = '1','人工干预','') AS if_manual_buffer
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
FROM 
    material_recommend a
LEFT JOIN 
    store 
ON  a.store_code = store.store_code
LEFT JOIN 
    busi_table b 
ON  a.store_code = b.store_code
AND a.orderdate  = TO_CHAR(DATEADD(TO_DATE(b.ds,'yyyymmdd'),5,'dd'),'yyyymmdd')   
LEFT JOIN 
    busi_table c
ON  a.store_code = c.store_code
AND a.orderdate  = TO_CHAR(DATEADD(TO_DATE(c.ds,'yyyymmdd'),-2,'dd'),'yyyymmdd')   
LEFT JOIN 
    open2 k 
ON  a.material_code = k.material_code
AND a.shopid = k.shop_id
LEFT JOIN 
    inventory_count_two AS c_two
ON  a.shopid = c_two.shop_id
AND a.material_code = c_two.material_code
LEFT JOIN 
    inventory_count1 e 
ON  a.shopid = e.shop_id
AND a.orderdate = e.inventory_date
AND a.material_code = e.material_code
LEFT JOIN 
    inventory_count1 f
ON  a.shopid = f.shop_id
AND a.orderdate  = TO_CHAR(DATEADD(TO_DATE(f.inventory_date,'yyyymmdd'),1,'dd'),'yyyymmdd')  
AND a.material_code = f.material_code
LEFT JOIN   
    open1 g 
ON  a.shopid = g.shop_id
AND a.material_code = g.material_code
AND g.flag = 0
LEFT JOIN   
    open1 h 
ON  a.shopid = h.shop_id
AND a.material_code = h.material_code
AND h.flag = 1
LEFT JOIN 
    inventory i 
ON  a.shopid = i.shop_id
AND a.material_code = i.material_code 
LEFT JOIN
    material_category j
ON  a.material_code = j.material_code
LEFT JOIN
    unit l 
ON  a.recommendunitcode = l.material_unit_code
AND a.material_code = l.material_code
LEFT JOIN 
    open3 m 
ON  a.shopid = m.shop_id
AND a.material_code = m.material_code
AND m.type = 'add'
LEFT JOIN 
    open3 n 
ON  a.shopid = n.shop_id
AND a.material_code = n.material_code
AND n.type = 'reduce'
LEFT JOIN 
    open3_new n1 
ON  a.shopid = n1.shop_id
AND a.material_code = n1.material_code
LEFT JOIN 
    open4 n2
ON  a.shopid = n2.shop_id
AND a.material_code = n2.material_code
AND n2.type = 'reduce'
LEFT JOIN 
    sell1_new o_new
ON  a.shopid = o_new.shop_id
AND a.material_code = o_new.material_code
LEFT JOIN 
    max_30 x 
ON  a.shopid = x.shop_id
AND a.material_code = x.material_code 
LEFT JOIN
    real_trans y 
ON  a.store_code = y.store_code
AND a.material_code = y.material_code
LEFT JOIN 
    customer_product z 
ON  store.customer_code = z.customer_code AND a.material_code = z.sap_code   
LEFT JOIN 
    dish_status aa 
ON  store.store_code = aa.store_code AND a.material_code = aa.material_code
LEFT JOIN 
    holiday ab 
ON  a.sale_date = ab.sale_date
LEFT JOIN 
    shop_area ac 
ON  a.shopid = ac.shop_id
LEFT JOIN 
    check_index_data ad 
ON  a.shopid = ad.shop_id AND a.material_code = ad.material_code
LEFT JOIN 
    manual_buffer ae 
ON  store.store_code = ae.store_code AND a.material_code = ae.material_code
LEFT JOIN 
    yesterday_forecast af 
ON  store.store_code = af.store_code AND a.material_code = af.material_code
LEFT JOIN 
    forecase_rate ag 
ON  store.store_code = ag.store_code AND a.material_code = ag.material_code
LEFT JOIN 
    real_inventory aj
ON  a.shopid = aj.shop_id AND a.material_code = aj.material_code 
where  j.parent_category_name = '冷冻')

,gq AS (
    SELECT customer_code
          ,sap_code
          ,source_code
          ,limit_quantity_day  --每天限购数量
          ,limit_quantity_end_date --限购失效日期
FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
WHERE ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
  AND corp_code = '0N10000001'
)

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df_hzy_test PARTITION (ds = '${todayhh}')
SELECT 
    city_name
    ,a.store_code
    ,IF(shopname = '西安三十一店','海昇西安品牌一店',shopname) AS shopname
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
    ,IF(safe_inventory_avg <= forecast_inventory_avg,0,
        (CEILING(((safe_inventory_avg - IF(forecast_inventory_avg<0,0,forecast_inventory_avg) ) * unit_denominator) /unit_molecule) * unit_molecule) / unit_denominator)
     AS recommendnum_hc
    ,status
    ,real_calc_sell
    ,forecast
    ,recommendnum
    ,NVL(d.unit_name,a.recommendunit) AS recommendunit
    ,max_qty
    ,shopid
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
    ,ROUND(sell_num_avg_begin_inventory/sell_num_avg_sellday,2) AS turnover_day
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
FROM 
    result a
LEFT JOIN 
    replace_material b  
ON  a.material_code = b.material_code
LEFT JOIN   
    (SELECT 
        c1.store_code ,c2.material_replace_code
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
    GROUP BY c1.store_code ,c2.material_replace_code
    ) c  
ON  a.store_code = c.store_code
AND b.material_replace_code = c.material_replace_code
LEFT JOIN 
    (SELECT 
        d2.store_code,d1.material_code,d1.source_code,d1.business_type,d1.unit_no,d1.unit_name,d3.material_replace_code
        ,ROW_NUMBER() OVER(PARTITION BY d2.store_code,NVL(d3.material_replace_code,d1.material_code) ORDER BY d1.last_modifier_time DESC) AS rn
        ,SUM(IF(d2.source_code = '',0,1)) OVER(PARTITION BY d2.store_code,NVL(d3.material_replace_code,d1.material_code)) AS sum_r
    FROM 
        last_source_code d1
    INNER JOIN 
        result d2
    ON  d1.customer_code = d2.customer_code AND d1.material_code = d2.material_code
    LEFT JOIN 
        replace_material d3
    ON d1.material_code = d3.material_code 
    ) d
ON  a.store_code = d.store_code AND a.material_code = d.material_code
AND d.rn = 1 AND d.sum_r = 0
    LEFT JOIN gq 
    ON a.customer_code = gq.customer_code
AND a.material_code = gq.sap_code
AND a.source_code = gq.source_code
;

--- 

--odps sql 
--********************************************************************--
--创建时间:2023-09-14 10:04:16
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH base AS 
    (SELECT
        city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,material_code,material_name,real_qty_last5,
        open_num_last7,forecast_qty_2,recommendnum,sorting_inventory,change_amount,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,
        material_base_unit_code,material_base_unit_name,safe_inventory,surplus_available_stock,version,business_type,divides,safe_day,add_last1,reduce_last1,sell_num,
        trans_inventory_all,sell_num_low,sell_num_hight,safe_inventory_avg,forecast_inventory_avg,recommendnum_hc,status,real_calc_sell,forecast,recommendnum_1,recommendunit,
        max_qty,shop_id,source_code,real_inventory,receive,trans_inventory_all_real,trans_inventory_today,trans_inventory_tomorrow,material_replace_code,is_short_sku,
        expiration_date,max_inventory_date,date_of_stocking,
        non_daily_leading_time,recent_order_forbid_date_cnt,inventory_level,store_delivery_type,order_type,hood_sign
        ,deliver_date,short_insurance_inventory,leading_time,sell_num_avg_today,sell_num_avg_tomorrow,sell_num_avg_after_tomorrow,sell_num_avg_yesterday
        ,sell_num_avg_begin_inventory,sell_num_avg_sellday,trans_sell_num_avg,spec_proportion,real_order_num,min_target_inventory,max_target_inventory
        ,is_weekend,redeuce_today,is_thaw_time,is_chao_ma,forecast_today,forecast_tomorrow,forecast_after_tomorrow,rule_value
        ,beginning_inventory,data_id,next_order_date,is_order_day,sales_days,is_open_gyl,is_sale,recommendunitcode,turnover_day
        ,data_status,replace_material_status,area,order_inspection,is_distribute,if_manual_buffer,forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7
        ,forecast_yesterday
        ,calc_date_sale_log,foc_rate,hood_order_type,order_real_json,min_quantity,final_date
        ,limit_quantity_day
    FROM 
        alg_prd_dev.ads_algo_material_recommend_check_df_hzy_test where ds = '${todayhh}'
    )
,unit AS 
    (SELECT 
        material_unit_code,c.unit_name AS material_unit_name,material_code,unit_denominator ,unit_molecule,material_base_unit_code,b.unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) c 
    ON  a.material_unit_code = c.unit_code
    WHERE 
        ds = '${bizdate}'
    )

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df_hzy_test PARTITION (ds = '${todayhh}')
SELECT 
    city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,a.material_code,material_name,real_qty_last5,
        open_num_last7,forecast_qty_2,recommendnum,sorting_inventory,
        IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.change_amount),ROUND(SUM(NVL((b.change_amount * unit_denominator / unit_molecule),0)),2)) AS change_amount
        ,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,
        a.material_base_unit_code,material_base_unit_name,safe_inventory,surplus_available_stock,version,business_type,divides,safe_day,add_last1,
        a.reduce_last1
        ,sell_num,trans_inventory_all
        ,sell_num_low,sell_num_hight,safe_inventory_avg,forecast_inventory_avg,recommendnum_hc,status,
        IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.real_calc_sell),ROUND(SUM(NVL((b.real_calc_sell * unit_denominator / unit_molecule),0)),2)) AS real_calc_sell
        ,forecast,recommendnum_1,recommendunit,a.max_qty
        ,shop_id,source_code,
        IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.real_inventory),ROUND(SUM(NVL((b.real_inventory * unit_denominator / unit_molecule),0)),2)) AS real_inventory
        ,IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.receive),ROUND(SUM(NVL((b.receive * unit_denominator / unit_molecule),0)),2)) AS receive,
        IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.trans_inventory_all_real),ROUND(SUM(NVL((b.trans_inventory_all_real * unit_denominator / unit_molecule),0)),2)) AS trans_inventory_all_real
        ,trans_inventory_today,trans_inventory_tomorrow
        ,material_replace_code,is_short_sku,
        expiration_date,max_inventory_date,date_of_stocking,non_daily_leading_time,recent_order_forbid_date_cnt
        ,inventory_level,store_delivery_type,order_type,hood_sign,deliver_date
        ,IF(NVL(a.material_replace_code,'X') = 'X',SUM(a.short_insurance_inventory),ROUND(SUM(NVL((b.short_insurance_inventory * unit_denominator / unit_molecule),0)),2)) AS short_insurance_inventory
        ,leading_time,sell_num_avg_today,sell_num_avg_tomorrow,sell_num_avg_after_tomorrow,sell_num_avg_yesterday
        ,sell_num_avg_begin_inventory,sell_num_avg_sellday,trans_sell_num_avg,spec_proportion,real_order_num,min_target_inventory,max_target_inventory
        ,is_weekend,redeuce_today,is_thaw_time,is_chao_ma,forecast_today,forecast_tomorrow,forecast_after_tomorrow,rule_value
        ,beginning_inventory,data_id,next_order_date,is_order_day,sales_days,is_open_gyl,is_sale,recommendunitcode,turnover_day
        ,data_status,replace_material_status,area,order_inspection,is_distribute,if_manual_buffer,forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7
        ,forecast_yesterday
        ,calc_date_sale_log,foc_rate,hood_order_type,order_real_json,min_quantity,a.final_date
        ,limit_quantity_day
FROM 
    base a 
LEFT JOIN 
    (SELECT shop_id AS shop_id_b,material_replace_code AS material_replace_code_b
    ,material_code AS material_code_b,change_amount
    ,real_calc_sell,IF(real_inventory < 0 ,0,real_inventory) AS real_inventory,receive,trans_inventory_all_real
    ,short_insurance_inventory
    FROM base
    WHERE NVL(material_replace_code,'X') <> 'X'
    ) b  
ON  a.material_replace_code = b.material_replace_code_b
AND a.shop_id = b.shop_id_b
LEFT JOIN 
    unit c 
ON  b.material_code_b = c.material_code AND a.material_base_unit_name = c.material_unit_name
GROUP BY 
    city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,a.material_code,material_name,real_qty_last5,
        open_num_last7,forecast_qty_2,recommendnum,sorting_inventory,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,
        a.material_base_unit_code,material_base_unit_name,safe_inventory,surplus_available_stock,version,business_type,divides,safe_day,add_last1,sell_num,
        sell_num_low,sell_num_hight,safe_inventory_avg,forecast_inventory_avg,recommendnum_hc,status,forecast,recommendnum_1,recommendunit,
        shop_id,source_code,material_replace_code,is_short_sku,
        expiration_date,max_inventory_date,date_of_stocking,non_daily_leading_time,recent_order_forbid_date_cnt,inventory_level,store_delivery_type,
        order_type,hood_sign,deliver_date,leading_time,sell_num_avg_today,sell_num_avg_tomorrow,sell_num_avg_after_tomorrow,sell_num_avg_yesterday
        ,sell_num_avg_begin_inventory,sell_num_avg_sellday,trans_sell_num_avg,spec_proportion,real_order_num,min_target_inventory,max_target_inventory
        ,is_weekend,redeuce_today,is_thaw_time,is_chao_ma,forecast_today,forecast_tomorrow,forecast_after_tomorrow,rule_value
        ,beginning_inventory,data_id,next_order_date,is_order_day,sales_days,is_open_gyl,is_sale,recommendunitcode,turnover_day
        ,data_status,replace_material_status,a.max_qty,a.reduce_last1,area,trans_inventory_today,trans_inventory_tomorrow
        ,trans_inventory_all,order_inspection,is_distribute,if_manual_buffer,forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7
        ,forecast_yesterday
        ,calc_date_sale_log,foc_rate,hood_order_type,order_real_json,min_quantity,final_date,limit_quantity_day;


-- --
-- create table ads_algo_material_recommend_check_df_hzy_test_1117b as 
-- select material_code,material_name,store_name,
--     surplus_available_stock as 计算时库存,
--     trans_inventory_all as 在途库存
--     ,sell_num_low as 低峰日均销
--     ,sell_num_hight as 高峰日均销
--     ,reduce_last1 as 昨日销量
--     ,trans_inventory_today as 今日在途
--     ,final_date as 实际可用日期
--     ,sell_num_avg_begin_inventory as 销售日期初量
--     ,recent_order_forbid_date_cnt as 备货天数
--     ,recommendnum_1 as 推荐数量
--     ,recommendunit as 推荐单位
--     ,recommendnum as 推荐量基本单位
-- from alg_prd_dev.ads_algo_material_recommend_check_df_hzy_test where parent_category_name = '冷冻' and ds = '${todayhh}';

--
DROP TABLE if EXISTS ads_algo_material_recommend_check_df_hzy_test_1117b;
create table ads_algo_material_recommend_check_df_hzy_test_1117b as 
select material_code,material_name,store_name,
    surplus_available_stock as 计算时库存,
    trans_inventory_all as 在途库存
    ,sell_num_low as 低峰日均销
    ,sell_num_hight as 高峰日均销
    ,reduce_last1 as 昨日销量
    ,trans_inventory_today as 今日在途
    ,final_date as 实际可用日期
    ,sell_num_avg_begin_inventory as 销售日期初量
    ,recent_order_forbid_date_cnt as 备货天数
    ,recommendnum_1 as 推荐数量
    ,recommendunit as 推荐单位
    ,recommendnum as 推荐量基本单位
from alg_prd_dev.ads_algo_material_recommend_check_df_hzy_test where parent_category_name = '冷冻' and ds = '${todayhh}';


--
select * from alg_prd_dev.hzy_linshi_hecha1219 where shopname='海口二店' and material_code='4025936';

-- 
select * from alg_prd_dev.ads_algo_material_recommend_check_df_hzy_test_1117b where store_name='安吉一店';


---
SELECT  city_name
        ,store_code
        ,store_name
        ,parent_category_name
        ,parent_category_id
        ,category_name
        ,category_id
        ,material_code
        ,material_name
        ,real_qty_last5
        ,open_num_last7
        ,forecast_qty_2
        ,recommendnum
        ,sorting_inventory
        ,change_amount
        ,sorting_inventory_last1
        ,change_amount_last1
        ,open_num_low
        ,open_num_high
        ,material_base_unit_code
        ,material_base_unit_name
        ,safe_inventory
        ,surplus_available_stock
        ,version
        ,business_type
        ,divides
        ,safe_day
        ,add_last1
        ,reduce_last1
        ,sell_num
        ,trans_inventory_all
        ,sell_num_low
        ,sell_num_hight
        ,safe_inventory_avg
        ,forecast_inventory_avg
        ,recommendnum_hc
        ,status
        ,real_calc_sell
        ,forecast
        ,recommendnum_1
        ,recommendunit
        ,max_qty
        ,shop_id
        ,source_code
        ,real_inventory
        ,receive
        ,trans_inventory_all_real
        ,trans_inventory_today
        ,trans_inventory_tomorrow
        ,material_replace_code
        ,is_short_sku
        ,expiration_date
        ,max_inventory_date
        ,date_of_stocking
        ,non_daily_leading_time
        ,recent_order_forbid_date_cnt
        ,inventory_level
        ,store_delivery_type
        ,order_type
        ,hood_sign
        ,deliver_date
        ,short_insurance_inventory
        ,leading_time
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
        ,data_id
        ,next_order_date
        ,is_order_day
        ,sales_days
        ,is_open_gyl
        ,is_sale
        ,recommendunitcode
        ,turnover_day
        ,data_status
        ,replace_material_status
        ,area
        ,order_inspection
        ,is_distribute
        ,if_manual_buffer
        ,forecast_today_4
        ,forecast_today_5
        ,forecast_today_6
        ,forecast_today_7
        ,forecast_yesterday
        ,calc_date_sale_log
        ,foc_rate
        ,hood_order_type
        ,order_real_json
        ,min_quantity
        ,final_date
        ,limit_quantity_day
        ,ds
FROM    alg_prd.ads_algo_material_recommend_check_df
WHERE   store_name = '广州二店'
AND     material_code = '4030791'
AND     ds = 2024121911
GROUP BY 
;




-- 
select * 
FROM    alg_prd.ads_algo_material_recommend_check_df
WHERE   store_name = '抚州一店'
AND     material_code = '3001899'
AND     ds = 2024121213;
--


-- 
select * 
FROM    alg_prd.ads_algo_material_recommend_check_df
WHERE   store_name = '抚州一店'
AND     material_replace_code ='40057'
AND     ds = 2024121213;
---

select * from alg_prd.ads_forecast_dish_sale_data_fusion_di where ds = 20241212 and store_code='108576' and material_code='3001899';

--
select * from alg_prd_dev.ads_algo_material_recommend_check_df where ds= 2024111111 and parent_category_name='冷冻';

--
SELECT  status,COUNT(1)
FROM    alg_prd.ads_material_recommend_num_di
WHERE   ds = 'result' 
GROUP BY status;    
--
SELECT  *
FROM    alg_prd.ads_material_recommend_num_di
WHERE   ds = 'result' limit 100;

--
SELECT  status,COUNT(1) FROM 
alg_prd.ads_algo_material_recommend_check_df where ds= 2024121511
GROUP BY status;    

--
select * from    cmdm.dim_date_ya where date_key = '2024/12/25';
--

CREATE table hzy_lisnhi_fuben_doudi1221 as 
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
  learning_about_humanity,
  inventory_y,
  order_real_json,
  order_real_rate,
  order_date_real_order,
  ds
 FROM alg_prd.src_algo_material_inspec_hood_df
 WHERE ds = '20241221';

--
 SELECT * from  alg_prd.src_algo_material_inspec_hood_df
 WHERE ds = '20241222' limit 100;

-- 
 SELECT COUNT(1) from hzy_lisnhi_fuben_doudi1221;

 --
 CREATE table hzy_linshi_data_1221 as
 SELECT * FROM alg_prd.dwd_algo_material_recommend_input_data_di WHERE hi = 2024122116 LIMIT 10000;



 ---

SELECT
  COUNT(1)
 FROM alg_prd.dwd_seal_stock_extract_check_df_transfer
 WHERE hs = '2024122217' 
 AND type = 'experiment01' and status in ('0','3');