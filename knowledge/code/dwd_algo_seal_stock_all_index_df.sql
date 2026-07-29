--odps sql 
--********************************************************************--
--创建时间:2026-01-06 19:27:13
--创建者:童尧-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--门店维度
-- WITH store_information AS 
--     (SELECT  
--         store_code
--         ,store_name
--         ,pos_store_id AS shop_id
--         ,sap_store_id
--         ,code AS customer_code
--         ,country_name,province_name,city_name,manager_region_name,store_type,store_status_name,ds,'X' AS link_flag
--     FROM  
--         cmdm.dim_pub_store_basic a
--     LEFT JOIN   
--         (SELECT  
--             code,sap_code
--         FROM udi.ods_supc_gyl_t_base_organization_hh_df
--         WHERE   ds = '${today}'
--         AND hh = (SELECT  MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '${today}') 
--         ) b
--     ON a.sap_store_id = sap_code
--     WHERE ds = '${bizdate}'
--     )
WITH store_information AS 
    (SELECT  
        store_code
        ,store_name
        ,pos_store_id AS shop_id
        ,sap_store_id
        ,customer_code
        ,nation_name AS country_name
        ,prov_name AS province_name
        ,city_name
        ,manager_region_name
        ,IF(nation_code='CHN','大陆','非大陆') store_type
        ,sale_status_name AS store_status_name
        ,'${bizdate}' AS ds
        ,'X' AS link_flag
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    )
--物料维度
,material_information AS 
    (SELECT 
        a.material_code,material_name,category_name,parent_category_name,category_id,parent_category_id,storage_mode_label
        ,b.material_base_unit_code,b.material_base_unit_name,'X' AS link_flag
    FROM 
        (SELECT 
            material_code,material_name,category_name,parent_category_name,category_id,parent_category_id,storage_mode_label
            ,ROW_NUMBER() OVER(PARTITION BY material_code ORDER BY material_name ) rn
        FROM 
            -- alg_prd.ads_jxc_material_grading_df
            argo_2.dwd_jxc_material_grading_df
        WHERE ds = MAX_PT("argo_2.dwd_jxc_material_grading_df")
        ) a 
    -- LEFT JOIN 
    --     (SELECT 
    --         material_base_unit_code ,material_code ,unit_name AS material_base_unit_name  
    --     FROM 
    --         alg_prd.dwd_jxc_scm_stock_material_unit_df a 
        -- LEFT JOIN 
        --     (SELECT 
        --         msehi AS unit_code ,MAX(mseht) AS unit_name 
        --     FROM udi.ods_caiwu_t006a_df 
        --     WHERE ds = MAX_PT('udi.ods_caiwu_t006a_df') AND spras = '1'
        --     GROUP BY msehi
        --     ) b 
        -- ON  a.material_base_unit_code = b.unit_code
        -- WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        -- GROUP BY 
        --     material_base_unit_code ,material_code ,unit_name 
        -- ) b  
        LEFT JOIN (
            SELECT material_code,
                max(material_base_unit_code) material_base_unit_code,
                max(material_base_unit_name) material_base_unit_name
            FROM argo_2.dwd_jxc_scm_material_unit_base_df 
            WHERE ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
            GROUP BY material_code 
        ) b  
    ON  a.material_code = b.material_code
    WHERE  a.rn = 1
    )
--日期维度
-- ,date_information AS
--     (SELECT 
--         is_weekend
--         ,is_holiday
--         ,'X' AS link_flag 
--     FROM cmdm.dim_date_ya 
--     WHERE TO_CHAR(date_time,'yyyymmdd') = '${bizdate}'
--     )
,date_information AS 
    (SELECT 
        IF(week_day IN ('星期六','星期日'),1,0) AS is_weekend
        ,IF(festival_holiday is not NULL AND festival_holiday != '',1,0) AS is_holiday
        ,'X' AS link_flag
    FROM argo_2.ads_alg_ieos_marketing_calendar_df
    WHERE ds = '${bizdate}'
        AND TO_CHAR(use_date,'yyyymmdd') = '${bizdate}'
)
--ABC品
-- ,ABC_information AS 
--     (SELECT 
--         shop_id
--         ,material_code
--         ,is_abc
--     FROM alg_prd.dwd_algo_material_grading_wi 
--     WHERE ws = '${yesterday}'
--     ) 
,ABC_information AS (
    SELECT * ,pos_store_id AS shop_id
    FROM argo_2.dwd_jxc_material_grading_wi_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_material_grading_wi_df')
)

--蜀海开货状态（销售日的开货，之后要优化，取历史数据，然后关联到销售日）
-- ,product_rel_status AS 
--     (SELECT 
--         customer_code,sap_code,1 AS rel_status FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
--         WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
--         AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
--     GROUP BY 
--         customer_code,sap_code
--     )
,product_rel_status AS (
    SELECT 
        customer_code,sap_code,1 AS rel_status 
    FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf 
    WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
)

--物料对应菜品信息
,dish_information AS 
    (SELECT
        pos_store_id,
        -- store_code,
        material_code,
        CONCAT_WS(',', collect_list(CONCAT_WS("-",dish_unicode,is_sale,is_delete))) AS dish_information
    FROM
        -- alg_prd.dwd_dish_status_df WHERE ds = '${bizdate}'
        -- argo_2.dwd_dish_status_df WHERE ds = '${bizdate}'
        argo_2.dwd_dish_status_df 
    WHERE ds = MAX_PT('argo_2.dwd_dish_status_df')
    GROUP BY
        -- store_code,material_code)
        pos_store_id,material_code
)

--订货维度
,recommend_order AS 
    (SELECT DISTINCT
        SUBSTR(ds,1,8) AS ds 
        ,store_code
        ,shop_id
        ,material_code
        ,recommendnum
        ,version
        ,forecast
        -- ,NVL(leading_time,1) AS leading_time
        ,CAST(NVL(leading_time,1) AS INT) AS leading_time
        ,surplus_available_stock     -- 计算时库存
        ,theory_stock                -- 计算日理论库存
        ,trans_inventory_today       -- 今日在途
        ,trans_inventory_all_real    -- 实时在途（今日在途+应签未签）
        ,open_num_low                -- 低峰日均开货量（用来做消耗品得参考销量）
        ,open_num_high               -- 高峰日均开货量（用来做消耗品得参考销量）
        ,is_distribute
        ,IF(is_distribute = '是', 1, 0) AS  is_distribute_flag --下发运营标识
        ,is_open_gyl
        ,IF(is_open_gyl = '是', 1, 0) AS  open_gyl_flag        --蜀海可开标识
        ,wastage
        ,IF(wastage = '是', 1, 0) AS  wastage_material_flag    --消耗品标识
        ,NVL(day_diff, '1') AS day_diff        
        ,IF(NVL(day_diff, '1') = '1', 1, 0) AS  daily_material_flag      --日配物料标识
        ,status
        ,IF(status = 0 OR status = 3, 1, 0) AS  is_status
        ,1 AS is_recommend
    -- FROM alg_prd.ads_algo_material_recommend_check_df
    FROM argo_2.ads_algo_material_recommend_check_df
    WHERE 
        SUBSTR(ds,1,8) >= '${last_7}' 
        AND SUBSTR(ds,9,2) = 11
)
--期初库存，每天上午8点
-- ,inventory AS 
--     (SELECT 
--         shop_id,material_code,surplus_available_stock,ds,material_unit_code
--     FROM 
--         alg_prd.dws_stock_goods_inventory_snapshot_day_df
--     WHERE 
--         ds = '${bizdate}'
--     )
,inventory AS (
    SELECT 
        store_code
        ,pos_store_id as shop_id
        ,material_code,surplus_available_stock,ds,material_unit_code
    FROM 
        argo_2.dwd_stock_goods_inventory_snapshot_di
    WHERE 
        ds = '${yesterday08}'--每天8点的数据
)

--SAP大盘滚动计算库存
,sap_deal_inventory AS 
    (SELECT 
        sap_store_id
        ,material_code
        ,busi_date
        ,inventory 
    -- FROM alg_prd.dwd_sap_inventory_deal_df 
    FROM argo_2.dwd_sap_inventory_deal_mi 
    WHERE ms = '${bizmonth}'
    )

--实际下单（包含历史全量数据）
,real_order AS 
    (SELECT 
        a.customer_code,b.sap_product_code,order_data  
        ,cast(sum(nvl(b.real_ship_num*c.unit_molecule/c.unit_denominator,0))AS DOUBLE) as real_order         
    FROM 
        (SELECT  
            order_code,customer_code,TO_CHAR(create_time,'yyyymmdd') AS order_data
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds = '${bizdate}' AND hh = '23'
            AND order_status IN ('finish','process')
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${bizdate}' AND hh = '23'
        AND item_status IN ('ready','delivery','init','receipt')
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN 
        (SELECT * 
        FROM edw_prd.dws_itm_scm_material_unit_conversion_df 
        WHERE ds = '${bizdate}'
        ) c 
    ON b.sap_product_code = c.material_code AND b.unit_no = c.material_unit_code
    GROUP BY 
        a.customer_code,b.sap_product_code,order_data 
)
--物料出库数据（销售日（bizdate）的销售出库）
,sale AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,ABS(SUM(IF(change_type_name IN ('开货收货入库'),(change_amount * unit_molecule) / unit_denominator,0))) AS add_order_goods
        ,ABS(SUM(IF(change_type_name IN ('订单销售出库'),(change_amount * unit_molecule) / unit_denominator,0))) AS reduce_sale_out
        ,ABS(SUM(IF(change_type_name IN ('领用-员工餐','领用-锅底加汤','领用-物料消耗','领用-其他','领用-外卖成本领用'),(change_amount * unit_molecule) / unit_denominator,0))) AS collect_out
    -- FROM udi.ods_chain_scm_material_change_record_df a 
    FROM (
        select *
        from udi.ods_chain_scm_material_change_record_df
        where ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    ) a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            edw_prd.dws_itm_scm_material_unit_conversion_df
        WHERE ds = '${bizdate}'
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    -- WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    WHERE IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')) = '${bizdate}'
    GROUP BY shop_id,material_code,material_base_unit_code
    )
--盘点数据
,inventory_count AS 
    (SELECT 
        shop_id
        ,material_code
        ,SUM(change_amount) AS inventory_count_change_amount
    FROM 
        udi.ods_chain_scm_inventory_count_details_df
    WHERE ds = '${bizdate}' 
        AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = '${bizdate}'
    GROUP BY shop_id,material_code
    )
--高低峰日均销
,low_high_sell AS 
    (SELECT 
        shop_id
        ,material_code
        ,avg_hight_dailysales
        ,avg_low_dailysales
    -- FROM alg_prd.ads_algo_material_avg_dailysales_df 
    FROM argo_2.dwd_algo_material_avg_dailysales_df 
    WHERE ds = '${bizdate}'
    )
--近30天最大销量
,sell_max_30 AS 
    (SELECT 
        shop_id
        ,material_code
        ,MAX(NVL(sell_num,0)) AS sell_max_30
    FROM
        (SELECT 
            shop_id,material_code,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            AS busi_date,ABS(CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE)) as sell_num 
        -- FROM udi.ods_chain_scm_material_change_record_df a 
        FROM (
            select *
            from udi.ods_chain_scm_material_change_record_df
            WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df') AND change_type = 'REDUCE_SALE'
                AND change_time >= CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        ) a 
        LEFT JOIN (
            SELECT material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
            -- FROM alg_prd.dwd_jxc_scm_stock_material_unit_df 
            FROM argo_2.dwd_jxc_scm_material_unit_base_df 
            WHERE ds = '${bizdate}'
        ) b 
        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
        -- WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df') AND change_type = 'REDUCE_SALE'
        -- AND change_time >= CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        GROUP BY shop_id,material_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        )
    GROUP BY 
        shop_id,material_code
    ) 
--近七天均销（销售日（bizdate）最近的7日均销）
,avg_out AS 
    (SELECT 
        shop_id,material_code,AVG(ABS(sale_quantity)) AS sale_quantity
    FROM 
        (
        SELECT  shop_id
            ,material_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
            ,ROUND(SUM(NVL(change_amount,0)),2) AS sale_quantity
        FROM   udi.ods_chain_scm_material_change_record_df
        WHERE  ds = MAX_PT("udi.ods_chain_scm_material_change_record_df") 
            AND change_type = 'REDUCE_SALE' 
            AND change_time >= DATEADD(TO_DATE('${last_7}','yyyymmdd'),8,'hh')
            AND change_time <= DATEADD(TO_DATE('${today}','yyyymmdd'),8,'hh')
        GROUP BY shop_id
                ,material_code
                ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd'))
    )
    GROUP BY shop_id,material_code
    )

--运营推荐量
,recommend_by_yy AS 
    (SELECT  
            b.shop_id
            ,b.material_code
            ,SUBSTR(a.ds,1,8) recommend_date
            ,CAST(NVL(leading_time,1) AS INT) AS leading_time
            ,SUM(NVL(a.recommend,0)*spec_proportion) AS base_recommend
    FROM    
        (
        SELECT 
            data_id,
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
            ds,
            type 
        FROM argo_2.dwd_seal_stock_extract_check_df_transfer   -- 因为筛选了版本，所以这个表里面只有运营11点版本的推荐量
        WHERE SUBSTR(ds,1,8) >= '${last_7}'  AND ( SUBSTR(ds,9,2) = '17' OR SUBSTR(ds,9,2) = '10')
        AND check_status = '2'
        AND type IN ('experiment02','experiment01','cutorder','vegetable') AND status IN ('0','3')
    ) a 
    LEFT JOIN (
        SELECT * 
        FROM argo_2.ads_algo_material_recommend_check_df
        WHERE SUBSTR(ds,1,8)  >= '${last_7}'
    ) b  
    ON  a.data_id = b.data_id 
    GROUP BY  
            b.shop_id
            ,b.material_code
            ,SUBSTR(a.ds,1,8) 
            ,leading_time
    )

-- 中台修改后的推荐量
,recommend_by_zt_ori AS 
    (
        SELECT 
            yy.data_id,
            COALESCE(zt.recommend, yy.recommend) AS recommend,
            yy.recommend_unit,
            yy.ds
        FROM(
            SELECT 
                data_id,
                recommendnum1 AS recommend,
                recommendunit AS recommend_unit,
                ds
            FROM argo_2.dwd_seal_stock_check_trans_df   -- 包含中台和运营的推荐
            WHERE SUBSTR(ds,1,8) >= '${last_7}' AND SUBSTR(ds,9,2) = '23'
                AND check_status = '2'
                AND status IN ('0','3')
                AND business_version = 2   -- 运营核查数据
        ) yy
        LEFT JOIN (
            SELECT 
                REPLACE(data_id, '中台_', '') AS data_id,
                recommendnum1 AS recommend,
                recommendunit AS recommend_unit,
                ds
            FROM argo_2.dwd_seal_stock_check_trans_df   -- 包含中台和运营的推荐
            WHERE SUBSTR(ds,1,8) >= '${last_7}' AND SUBSTR(ds,9,2) = '23'
                AND check_status = '2'
                AND status IN ('0','3')
                AND business_version = 1    -- 中台核查数据
        ) zt
        ON yy.data_id = zt.data_id
)

-- 中台修改后的推荐量
,recommend_by_zt AS 
    (SELECT  
        b.shop_id
        ,b.material_code
        ,SUBSTR(a.ds,1,8) recommend_date
        ,CAST(NVL(leading_time,1) AS INT) AS leading_time
        ,SUM(NVL(a.recommend,0) * spec_proportion) AS base_recommend
    FROM recommend_by_zt_ori a
    LEFT JOIN (
        -- SELECT * 
        -- FROM argo_2.src_ieos_order_recommend_check_material_df  
        -- WHERE SUBSTR(ds,1,8) >= '${last_7}' AND SUBSTR(ds,9,2) = '23'
        SELECT * 
        FROM argo_2.ads_algo_material_recommend_check_df
        WHERE SUBSTR(ds,1,8)  >= '${last_7}'
    ) b  
    ON a.data_id = b.data_id 
    GROUP BY  
        b.shop_id
        ,b.material_code
        ,SUBSTR(a.ds,1,8) 
        ,leading_time
    )


--应签未签订单
,deal_receive_order AS 
    (SELECT 
        a.customer_code,b.sap_product_code  
        ,cast(sum(nvl(b.real_ship_num*c.unit_molecule/c.unit_denominator,0))AS DOUBLE) as deal_receive_order_nums         
    FROM (
        SELECT  
            order_code
            ,customer_code
            ,TO_CHAR(create_time,'yyyymmdd') AS order_data
            ,receiver_time
            ,delivery_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds = '${bizdate}' AND hh = '11'
            AND order_status IN ('process') 
            AND TO_CHAR(delivery_date,'yyyymmdd') < '${bizdate}'
    ) a 
    INNER JOIN (
        SELECT  
            order_code,sap_product_code ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df   -- 内销订单明细
        WHERE ds = '${bizdate}' AND hh = '23'
        AND item_status IN ('ready','delivery','init','receipt')
    ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT * 
        FROM edw_prd.dws_itm_scm_material_unit_conversion_df 
        WHERE ds = '${bizdate}'
    ) c  -- 物料规格
    ON b.sap_product_code = c.material_code AND b.unit_no = c.material_unit_code
    GROUP BY 
        a.customer_code,b.sap_product_code 
)
--开货频率
,khpl AS (    
    SELECT pos_store_id,material_code
        ,GET_JSON_OBJECT(order_date, '$[0]') AS start_date
    FROM alg_prd.ads_scm_order_freq_conf_df
    WHERE SUBSTR(hs,1,8) >= '${bizdate_10}'
    AND hs LIKE '%10'
    group by pos_store_id,material_code
            ,GET_JSON_OBJECT(order_date, '$[0]')
)

--期初库存，每天上午8点(计算日)
-- ,inventory_cal AS 
--     (SELECT 
--         ds AS data_time
--         ,shop_id
--         ,material_code
--         ,surplus_available_stock
--     FROM 
--         alg_prd.dws_stock_goods_inventory_snapshot_day_df
--     WHERE 
--         ds >= '${last_7}' 
--     )

--替换物料集
,replace_material AS (    
    SELECT DISTINCT
        ds
        ,material_group_id
        ,material_code 
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds >= '${last_7}' AND dr = 'N'
)

-- 每日销量
,sales_out AS 
    (
    SELECT
        shop_id
        ,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
        ,ABS(ROUND(SUM(NVL(change_amount,0)),2)) AS sale_quantity
    FROM  udi.ods_chain_scm_material_change_record_df
    -- FROM   udi.src_chain_scm_material_change_record_hi
    WHERE ds = MAX_PT("udi.ods_chain_scm_material_change_record_df") 
        AND change_type = 'REDUCE_SALE' 
        AND change_time >= DATEADD(TO_DATE('${last_7}','yyyymmdd'),8,'hh')
        AND change_time <= DATEADD(TO_DATE('${today}','yyyymmdd'),8,'hh')
    GROUP BY shop_id
            ,material_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd'))
)

-- 实际桌数
,table_num AS
    (
    SELECT
        a.ds
        -- ,a.store_code
        ,b.pos_store_id AS shop_id
        ,SUM(a.real_qty) AS real_table
    FROM alg_prd.ads_forecast_table_evaluation_di a
    JOIN cmdm.dim_pub_store_basic AS b
        ON a.store_code = b.store_code
    WHERE a.ds >= '${last_7}'
        AND a.model = 'final'
        AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
    GROUP BY a.ds
            -- ,a.store_code
            ,b.pos_store_id
)

-- 消耗品参考销量（高低峰桌数*桌均用量）,销售出库（实际桌数*桌均用量）
,sales_wastage AS
    (
    SELECT
        a.ds 
        ,a.shop_id
        ,a.material_code
        ,a.one_table_use                                              -- 桌均用量
        -- ,IF(
        --     b.date_attribute = '1', 
        --     NVL(a.top_table, 0) * NVL(a.one_table_use, 0) , 
        --     NVL(a.low_table, 0) * NVL(a.one_table_use, 0)
        -- ) AS reference_sales_wastage                                  -- 参考销量
        ,IF(b.date_attribute = '1', 
            r.open_num_high, r.open_num_low) AS reference_sales_wastage         -- 参考销量
        ,c.real_table
        ,(NVL(a.one_table_use, 0) * NVL(c.real_table, 0)) AS sales_out_wastage  -- 销售出库
    -- FROM alg_prd.dwd_small_start_inventory_df a
    FROM argo_2.dwd_small_start_inventory_df a
    -- JOIN alg_prd.ads_alg_ieos_marketing_calendar_df AS b
    JOIN argo_2.ads_alg_ieos_marketing_calendar_df AS b
        ON REPLACE(SUBSTR(b.use_date,1,10),'-','') = a.ds
    JOIN table_num AS c
        ON a.ds = c.ds
        AND a.shop_id = c.shop_id
    JOIN recommend_order r
        ON a.ds = r.ds 
        -- AND c.store_code = r.store_code 
        AND a.shop_id = r.shop_id
        AND a.material_code = r.material_code
    WHERE a.ds >= '${last_7}' AND b.ds = '${bizdate}'
)


-- 可以统计结果的非日配备货物料
,material_non_daily AS 
    (
    SELECT
        a.ds AS calc_date
        ,a.store_code
        -- ,b.shop_id
        ,a.shop_id
        ,b.customer_code
        ,a.material_code
        ,a.recommendnum
        ,a.leading_time
        ,a.day_diff
        ,TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), INT(NVL(a.leading_time, 1) + 1), 'dd'), 'yyyymmdd') AS sale_begin_date
        ,TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), INT(NVL(a.leading_time, 1) + CAST(a.day_diff AS int)), 'dd'), 'yyyymmdd') AS sale_end_date
        -- ,IF(a.ds>=TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), INT(NVL(a.leading_time, 1) + 1), 'dd'), 'yyyymmdd') 
        --     and a.ds<=TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), INT(NVL(a.leading_time, 1) + CAST(a.day_diff AS int)), 'dd'), 'yyyymmdd'), 1, 0) AS material_non_daily_flag
    FROM recommend_order a      
    LEFT JOIN (
        SELECT DISTINCT store_code, shop_id, customer_code
        FROM store_information  
        ) b    
    -- ON a.store_code = b.store_code    
    ON a.shop_id = b.shop_id     
    WHERE 
        a.daily_material_flag = 0
        AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), INT(NVL(a.leading_time, 1) + CAST(a.day_diff AS int)), 'dd'), 'yyyymmdd') = '${bizdate}'
)

-- 可统计的非日配物料，备货天数对应的销售出库
-- 非日配物料：销售窗口内销量汇总
,sale_out_non_daily AS (
    SELECT
        m.calc_date
        -- ,m.store_code
        ,m.shop_id
        ,m.material_code
        ,m.sale_begin_date
        ,m.sale_end_date
        ,NVL(SUM(s.sale_quantity), 0) AS sale_out_nondaily   -- 窗口内总销量
    FROM material_non_daily m
    LEFT JOIN sales_out s
        ON  m.shop_id = s.shop_id
        AND m.material_code = s.material_code
        AND s.busi_date >= m.sale_begin_date
        AND s.busi_date <= m.sale_end_date
    GROUP BY
        m.calc_date
        -- ,m.store_code
        ,m.shop_id
        ,m.material_code
        ,m.sale_begin_date
        ,m.sale_end_date
)

-- 后端回抽的数据，参考销量，在途销量（之后需要切换新系统）
,reference_sales AS 
    (SELECT 
        SUBSTR(ds,1,8) AS order_date 
        ,store_code
        ,shop_id
        ,material_code
        ,CAST(reference_sales_num AS DOUBLE)  -- 参考销量
        ,CAST(on_the_way_sales_num AS DOUBLE) -- 在途销量
        ,1 AS is_check
    -- FROM alg_prd.src_ieos_order_recommend_check_material_df
    FROM argo_2.src_ieos_order_recommend_check_material_df
    WHERE 
        SUBSTR(ds,1,8) >= '${last_7}' 
        -- AND SUBSTR(ds,9,2) IN ('11','14')
        AND SUBSTR(ds,9,2) IN ('23')
        AND version NOT LIKE '%中台运营%'
        
)

-- 理论期初库存
,simulation_inventory AS
    (
    SELECT
        a.ds AS calc_date
        ,TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), INT(NVL(a.leading_time, 1) + 1), 'dd'), 'yyyymmdd') AS sale_date      -- 销售日     
        ,a.store_code
        -- ,b.shop_id
        ,a.shop_id
        ,b.customer_code
        ,a.material_code
        ,a.leading_time
        ,CAST(a.day_diff AS int) AS day_diff
        ,IF(a.daily_material_flag = 1,
            TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), INT(NVL(a.leading_time, 1) + 1), 'dd'), 'yyyymmdd'),
            TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), INT(NVL(a.leading_time, 1) + CAST(a.day_diff AS int)), 'dd'), 'yyyymmdd')
            ) AS count_date           -- 统计日(日配的代表销售日，非日配的代表已经销售完后的日期，因为非日配需要统计备货天数内的销售出库之和)
        ,a.wastage_material_flag      -- 消耗品标识(1:消耗品, 0:非消耗品)
        ,a.daily_material_flag        -- 日配非日配(1:日配物料, 0:非日配物料)

        ,a.is_distribute_flag
        ,a.open_gyl_flag
        ,a.is_status

        ,a.surplus_available_stock    -- 计算时库存
        ,a.theory_stock               -- 计算日理论库存
        ,a.trans_inventory_all_real   -- 实时在途（等于应签未签+今日在途）
        ,a.trans_inventory_today      -- 今日在途
        ,a.is_recommend
        ,NVL(d.sale_quantity, 0) AS sale_quantity         -- 每日销量（计算日）
        ,NVL(s.sales_out_wastage, 0) AS sales_out_wastage -- 每日销量（消耗品）（计算日）
        ,NVL(w.sales_out_wastage, 0) AS sales_out_wastage_T1 -- 每日销量（消耗品）（T+1日）
        ,NVL(a.recommendnum, 0) AS recommendnum           -- 算法推荐订货
        ,NVL(f.base_recommend, 0) AS yy_recommend           -- 运营推荐订货

        ,NVL(z.base_recommend, 0) AS zt_recommend           -- 中台推荐订货

        ,NVL(c.on_the_way_sales_num,0) AS on_the_way_sales_num  -- 在途销量
        ,NVL(c.reference_sales_num,0) AS reference_sales        -- 参考销量
        -- 运营周转，非消耗品理论库存（（计算时库存+应签未签在途-今日销量）+今日在途-（在途销量-今日销量）+ 运营推荐订货。（计算时库存+应签未签在途-今日销量）<0，按0计算）
        ,(IF((NVL(a.surplus_available_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(d.sale_quantity,0))<0, 0, 
            (NVL(a.surplus_available_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(d.sale_quantity,0))))
            + NVL(a.trans_inventory_today,0) - (NVL(c.on_the_way_sales_num,0)- NVL(d.sale_quantity,0)) + NVL(f.base_recommend,0) AS simulation_inventory_nonwastage_yy
        -- 运营周转，消耗品理论库存（（计算日理论库存+应签未签在途-今日销量）+今日在途-（在途销量-今日销量）+ 运营推荐订货。（计算日理论库存+应签未签在途-今日用量）<0，按0计算）
        ,(IF((NVL(a.theory_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(s.sales_out_wastage,0))<0, 0, 
            (NVL(a.theory_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(s.sales_out_wastage,0))))
            -- + NVL(a.trans_inventory_today,0) - (NVL(c.on_the_way_sales_num,0)- NVL(s.sales_out_wastage,0)) + NVL(f.base_recommend,0) AS simulation_inventory_wastage_yy
            + NVL(a.trans_inventory_today,0) - NVL(w.sales_out_wastage,0) + NVL(f.base_recommend,0) AS simulation_inventory_wastage_yy
            
        -- 算法周转，非消耗品理论库存（（计算时库存+应签未签在途-今日销量）+今日在途-（在途销量-今日销量）+ 推荐订货。（计算时库存+应签未签在途-今日销量）<0，按0计算）
        ,(IF((NVL(a.surplus_available_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(d.sale_quantity,0))<0, 0, 
            (NVL(a.surplus_available_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(d.sale_quantity,0))))
            + NVL(a.trans_inventory_today,0) - (NVL(c.on_the_way_sales_num,0)- NVL(d.sale_quantity,0)) + NVL(a.recommendnum,0) AS simulation_inventory_nonwastage_alg
        -- 算法周转，消耗品理论库存（（计算日理论库存+应签未签在途-今日销量）+今日在途-（在途销量-今日销量）+ 推荐订货。（计算日理论库存+应签未签在途-今日用量）<0，按0计算）
        ,(IF((NVL(a.theory_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(s.sales_out_wastage,0))<0, 0, 
            (NVL(a.theory_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(s.sales_out_wastage,0))))
            -- + NVL(a.trans_inventory_today,0) - (NVL(c.on_the_way_sales_num,0)- NVL(s.sales_out_wastage,0)) + NVL(a.recommendnum,0) AS simulation_inventory_wastage_alg
            + NVL(a.trans_inventory_today,0) - NVL(w.sales_out_wastage,0) + NVL(a.recommendnum,0) AS simulation_inventory_wastage_alg

        -- 理论周转，非消耗品理论库存（（计算时库存+应签未签在途-今日销量）+今日在途-（在途销量-今日销量）+ 实际下单。（计算时库存+应签未签在途-今日销量）<0，按0计算）
        ,(IF((NVL(a.surplus_available_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(d.sale_quantity,0))<0, 0, 
            (NVL(a.surplus_available_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(d.sale_quantity,0))))
            + NVL(a.trans_inventory_today,0) - (NVL(c.on_the_way_sales_num,0)- NVL(d.sale_quantity,0)) + NVL(r.real_order,0) AS simulation_inventory_nonwastage
        -- 理论周转，消耗品理论库存（（计算日理论库存+应签未签在途-今日销量）+今日在途-（在途销量-今日销量）+ 实际下单。（计算日理论库存+应签未签在途-今日销量）<0，按0计算）
        ,(IF((NVL(a.theory_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(s.sales_out_wastage,0))<0, 0, 
            (NVL(a.theory_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(s.sales_out_wastage,0))))
            -- + NVL(a.trans_inventory_today,0) - (NVL(c.on_the_way_sales_num,0)- NVL(s.sales_out_wastage,0)) + NVL(r.real_order,0) AS simulation_inventory_wastage
            + NVL(a.trans_inventory_today,0) - NVL(w.sales_out_wastage,0) + NVL(r.real_order,0) AS simulation_inventory_wastage

        -- 中台周转，非消耗品理论库存（（计算时库存+应签未签在途-今日销量）+今日在途-（在途销量-今日销量）+ 中台下单。（计算时库存+应签未签在途-今日销量）<0，按0计算）
        ,(IF((NVL(a.surplus_available_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(d.sale_quantity,0))<0, 0, 
            (NVL(a.surplus_available_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(d.sale_quantity,0))))
            + NVL(a.trans_inventory_today,0) - (NVL(c.on_the_way_sales_num,0)- NVL(d.sale_quantity,0)) + NVL(z.base_recommend,0) AS simulation_inventory_nonwastage_zt
        -- 中台周转，消耗品理论库存（（计算日理论库存+应签未签在途-今日销量）+今日在途-（在途销量-今日销量）+ 中台下单。（计算日理论库存+应签未签在途-今日销量）<0，按0计算）
        ,(IF((NVL(a.theory_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(s.sales_out_wastage,0))<0, 0, 
            (NVL(a.theory_stock,0) + NVL(a.trans_inventory_all_real,0) - NVL(a.trans_inventory_today,0) - NVL(s.sales_out_wastage,0))))
            + NVL(a.trans_inventory_today,0) - NVL(w.sales_out_wastage,0) + NVL(z.base_recommend,0) AS simulation_inventory_wastage_zt


    FROM  
        recommend_order a      -- 核查数据
        LEFT JOIN (
            SELECT DISTINCT store_code, shop_id, customer_code
            FROM store_information  
            ) b                -- 门店数据
        -- ON a.store_code = b.store_code
        ON a.shop_id = b.shop_id
        LEFT JOIN 
            reference_sales c  -- 参考销量/在途销量
        -- ON a.ds = c.order_date AND a.store_code = c.store_code AND a.material_code = c.material_code
        ON a.ds = c.order_date AND a.shop_id = c.shop_id AND a.material_code = c.material_code
        LEFT JOIN 
            sales_out d        -- 销售出库
        -- ON a.ds = d.busi_date AND b.shop_id = d.shop_id AND a.material_code = d.material_code
        ON a.ds = d.busi_date AND a.shop_id = d.shop_id AND a.material_code = d.material_code
        LEFT JOIN 
            recommend_by_yy f  -- 运营推荐      
        -- ON a.ds = f.recommend_date AND a.store_code = f.store_code AND a.material_code = f.material_code
        ON a.ds = f.recommend_date AND a.shop_id = f.shop_id AND a.material_code = f.material_code

        LEFT JOIN 
            recommend_by_zt z  -- 中台推荐    
        ON a.ds = z.recommend_date AND a.shop_id = z.shop_id AND a.material_code = z.material_code

        LEFT JOIN 
            real_order r       -- 实际下单
        ON a.ds = r.order_data AND b.customer_code = r.customer_code AND a.material_code = r.sap_product_code
        LEFT JOIN 
            sales_wastage s    -- 参考销量/销售出库（消耗品）
        -- ON a.ds = s.ds AND b.shop_id = s.shop_id AND a.material_code = s.material_code
        ON a.ds = s.ds AND a.shop_id = s.shop_id AND a.material_code = s.material_code
        LEFT JOIN 
            sales_wastage w    -- 参考销量/销售出库（消耗品）
        -- ON TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), 1, 'dd'),'yyyymmdd') = s.ds AND b.shop_id = w.shop_id AND a.material_code = w.material_code      
        ON TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'), 1, 'dd'),'yyyymmdd') = w.ds AND a.shop_id = w.shop_id AND a.material_code = w.material_code  

)

-- 修正的理论期初库存
,simulation_inventory_new AS
    (
    SELECT
        a.calc_date
        ,a.sale_date        
        ,a.count_date
        ,a.store_code
        ,a.shop_id
        ,a.customer_code
        ,a.material_code
        ,a.leading_time
        ,a.day_diff          
        ,a.wastage_material_flag      
        ,a.daily_material_flag   

        ,a.is_distribute_flag
        ,a.open_gyl_flag
        ,a.is_status   

        ,a.surplus_available_stock    
        ,a.theory_stock               
        ,a.trans_inventory_all_real   
        ,a.trans_inventory_today      
        ,a.sale_quantity 
        ,a.sales_out_wastage
        ,a.sales_out_wastage_T1
        ,IF(a.wastage_material_flag = 1, a.sales_out_wastage, a.sale_quantity) AS sale_out   -- 日配销售出库（消耗品，和非消耗品）
        ,a.recommendnum
        ,a.yy_recommend   

        ,a.zt_recommend -- 中台推荐

        ,a.on_the_way_sales_num  
        ,a.reference_sales       
        ,a.is_recommend 
        ,IF(a.simulation_inventory_nonwastage_yy<0, 0, a.simulation_inventory_nonwastage_yy) AS simulation_inventory_nonwastage_yy
        ,IF(a.simulation_inventory_wastage_yy<0, 0, a.simulation_inventory_wastage_yy) AS simulation_inventory_wastage_yy
        ,IF(a.simulation_inventory_nonwastage_alg<0, 0, a.simulation_inventory_nonwastage_alg) AS simulation_inventory_nonwastage_alg
        ,IF(a.simulation_inventory_wastage_alg<0, 0, a.simulation_inventory_wastage_alg) AS simulation_inventory_wastage_alg
        ,IF(a.simulation_inventory_nonwastage<0, 0, a.simulation_inventory_nonwastage) AS simulation_inventory_nonwastage
        ,IF(a.simulation_inventory_wastage<0, 0, a.simulation_inventory_wastage) AS simulation_inventory_wastage

        ,IF(a.simulation_inventory_nonwastage_zt<0, 0, a.simulation_inventory_nonwastage_zt) AS simulation_inventory_nonwastage_zt
        ,IF(a.simulation_inventory_wastage_zt<0, 0, a.simulation_inventory_wastage_zt) AS simulation_inventory_wastage_zt        
    FROM  
        simulation_inventory a
)

-- 周转天数（日配：理论期初库存/参考销量，非日配：理论期初库存/参考销量*备货天数）
,turnover_day AS
   (
    SELECT
        a.calc_date
        ,a.sale_date   -- 销售日
        ,a.count_date  -- 统计日 (使用这个字段关联ds）
        ,a.store_code
        ,a.shop_id
        ,a.customer_code
        ,a.material_code
        ,a.recommendnum
        ,a.yy_recommend

        ,a.zt_recommend  -- 中台推荐

        ,a.leading_time
        ,a.day_diff
        ,a.wastage_material_flag
        ,a.daily_material_flag

        ,a.is_distribute_flag
        ,a.open_gyl_flag
        ,a.is_status

        ,a.sale_quantity
        ,a.sales_out_wastage
        ,a.sales_out_wastage_T1
        ,a.surplus_available_stock
        ,a.theory_stock
        ,a.trans_inventory_all_real
        ,a.trans_inventory_today
        ,a.on_the_way_sales_num
        ,a.sale_out   -- 日配销售出库（消耗品，和非消耗品）
        ,a.is_recommend
        ,IF(a.wastage_material_flag = 1, a.simulation_inventory_wastage_yy, a.simulation_inventory_nonwastage_yy) AS simulation_inventory_yy     -- 运营理论期初
        ,IF(a.wastage_material_flag = 1, a.simulation_inventory_wastage_alg, a.simulation_inventory_nonwastage_alg) AS simulation_inventory_algo -- 算法理论期初
        ,IF(a.wastage_material_flag = 1, a.simulation_inventory_wastage, a.simulation_inventory_nonwastage) AS simulation_inventory_theory       -- 理论期初库存

        ,IF(a.wastage_material_flag = 1, a.simulation_inventory_wastage_zt, a.simulation_inventory_nonwastage_zt) AS simulation_inventory_zt     -- 中台理论期初

        ,IF(a.wastage_material_flag = 1, b.reference_sales_wastage, a.reference_sales) AS reference_sale  -- 参考销量
        ,IF(
            a.daily_material_flag = 1,
            IF(a.wastage_material_flag = 1,
                IF(ABS(b.reference_sales_wastage) < 0.000001, '', a.simulation_inventory_wastage / b.reference_sales_wastage),
                IF(a.reference_sales = 0, '', a.simulation_inventory_nonwastage / a.reference_sales)),
            IF(a.wastage_material_flag = 1,
                IF(ABS(b.reference_sales_wastage) < 0.000001, '', a.simulation_inventory_wastage / b.reference_sales_wastage * a.day_diff),
                IF(a.reference_sales = 0, '', a.simulation_inventory_nonwastage / a.reference_sales * a.day_diff))
            ) AS simulation_turnover    -- 理论周转天数
        ,IF(
            a.daily_material_flag = 1,
            IF(a.wastage_material_flag = 1,
                IF(ABS(b.reference_sales_wastage) < 0.000001, '', a.simulation_inventory_wastage_alg / b.reference_sales_wastage),
                IF(a.reference_sales = 0, '', a.simulation_inventory_nonwastage_alg / a.reference_sales)),
            IF(a.wastage_material_flag = 1,
                IF(ABS(b.reference_sales_wastage) < 0.000001, '', a.simulation_inventory_wastage_alg / b.reference_sales_wastage * a.day_diff),
                IF(a.reference_sales = 0, '', a.simulation_inventory_nonwastage_alg / a.reference_sales * a.day_diff))
            ) AS algo_turnover         -- 算法周转天数
        ,IF(
            a.daily_material_flag = 1,
            IF(a.wastage_material_flag = 1,
                IF(ABS(b.reference_sales_wastage) < 0.000001, '', a.simulation_inventory_wastage_yy / b.reference_sales_wastage),
                IF(a.reference_sales = 0, '', a.simulation_inventory_nonwastage_yy / a.reference_sales)),
            IF(a.wastage_material_flag = 1,
                IF(ABS(b.reference_sales_wastage) < 0.000001, '', a.simulation_inventory_wastage_yy / b.reference_sales_wastage * a.day_diff),
                IF(a.reference_sales = 0, '', a.simulation_inventory_nonwastage_yy / a.reference_sales * a.day_diff))
            ) AS yy_turnover          -- 运营周转天数

        ,IF(
            a.daily_material_flag = 1,
            IF(a.wastage_material_flag = 1,
                IF(ABS(b.reference_sales_wastage) < 0.000001, '', a.simulation_inventory_wastage_zt / b.reference_sales_wastage),
                IF(a.reference_sales = 0, '', a.simulation_inventory_nonwastage_zt / a.reference_sales)),
            IF(a.wastage_material_flag = 1,
                IF(ABS(b.reference_sales_wastage) < 0.000001, '', a.simulation_inventory_wastage_zt / b.reference_sales_wastage * a.day_diff),
                IF(a.reference_sales = 0, '', a.simulation_inventory_nonwastage_zt / a.reference_sales * a.day_diff))
            ) AS zt_turnover          -- 中台周转天数

    FROM simulation_inventory_new a
    LEFT JOIN 
        sales_wastage b
    ON a.calc_date = b.ds AND a.shop_id = b.shop_id AND a.material_code = b.material_code
)

-- 统计指标
,result AS
   (
    SELECT
        a.calc_date                      -- 计算日
        ,a.sale_date                     -- 销售日
        ,a.count_date                    -- 统计日
        ,a.store_code  
        ,a.shop_id
        ,a.customer_code
        ,a.material_code
        ,a.recommendnum                  -- 算法推荐
        ,a.yy_recommend                  -- 运营推荐

        ,a.zt_recommend                  -- 中台推荐

        ,a.leading_time
        ,a.day_diff                      -- 备货天数
        ,a.wastage_material_flag
        ,a.daily_material_flag

        ,a.is_distribute_flag
        ,a.open_gyl_flag
        ,a.is_status

        ,a.simulation_inventory_yy       -- 运营理论期初
        ,a.simulation_inventory_algo     -- 算法理论期初
        ,a.simulation_inventory_theory   -- 理论期初
        ,a.simulation_inventory_zt       -- 中台理论期初

        ,a.reference_sale                -- 参考销量
        ,a.simulation_turnover           -- 理论周转天数
        ,a.algo_turnover                 -- 算法周转天数
        ,a.yy_turnover                   -- 运营周转天数
        ,a.zt_turnover                   -- 中台周转天数

        ,s.sale_out                      -- 日配销售出库（销售日）
        ,b.sale_out_nondaily             -- 非日配销售出库（销售日）
        ,a.surplus_available_stock
        ,a.theory_stock
        ,a.trans_inventory_all_real
        ,a.trans_inventory_today
        ,a.on_the_way_sales_num
        ,NVL(c.real_order,0) AS real_order
        ,NVL(r.material_group_id, a.material_code) AS material_group_id
        ,CAST(IF(k.start_date IS NOT NULL,'1','0') AS INT) AS is_order_data_goods

        ,a.sale_out AS sale_out_calc  -- 计算日销售出库（消耗品，和非消耗品）
        ,a.sales_out_wastage_T1    -- T+1日消耗品销售出库
        ,a.is_recommend
    FROM turnover_day a
    LEFT JOIN 
        sale_out_non_daily b
    -- ON a.store_code = b.store_code AND a.material_code = b.material_code
    ON a.shop_id = b.shop_id AND a.material_code = b.material_code AND a.calc_date = b.calc_date
    LEFT JOIN 
        real_order c
    ON  a.calc_date = c.order_data AND a.customer_code = c.customer_code AND a.material_code = c.sap_product_code
    LEFT JOIN 
        simulation_inventory_new s
    -- ON  a.sale_date = s.calc_date AND a.store_code = s.store_code AND a.material_code = s.material_code
    ON  a.sale_date = s.calc_date AND a.shop_id = s.shop_id AND a.material_code = s.material_code
    LEFT JOIN 
        replace_material r
    ON a.material_code = r.material_code AND a.calc_date = TO_CHAR(DATEADD(TO_DATE(r.ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
    LEFT JOIN 
        khpl k
    ON a.calc_date = k.start_date AND a.material_code = k.material_code AND a.shop_id = k.pos_store_id
)


-------------------------- 
INSERT OVERWRITE TABLE argo_2.dwd_algo_seal_stock_all_index_df PARTITION (ds = '${bizdate}')
SELECT
    UUID() AS data_id
    ,TO_DATE('${bizdate}','yyyymmdd') AS adb_time
    ,GETDATE() AS etl_time
    ,store_information.store_name
    ,store_information.store_code
    ,store_information.shop_id
    ,store_information.sap_store_id
    ,store_information.customer_code
    ,store_information.country_name
    ,store_information.province_name
    ,store_information.city_name
    ,store_information.manager_region_name
    ,store_information.store_type
    ,store_information.store_status_name
    ,material_information.material_code
    ,material_information.material_name
    ,material_information.parent_category_name
    ,material_information.parent_category_id
    ,material_information.category_name
    ,material_information.category_id
    ,material_information.storage_mode_label
    ,material_information.material_base_unit_name
    ,material_information.material_base_unit_code
    ,ABC_information.is_abc

    -- ,NVL(product_rel_status.rel_status,0) AS rel_status
    ,NVL(result.open_gyl_flag, 0) AS rel_status   -- 蜀海是否可开货

    ,dish_information.dish_information
    ,date_information.is_weekend
    ,date_information.is_holiday
    ,NVL(recommend_order.is_recommend,0) AS is_recommend
    ,2 AS is_hx
    ,recommend_order.forecast
    ,recommend_order.version
    ,recommend_order.recommendnum
    ,NVL(real_order.real_order,0) AS real_order
    ,NVL(inventory.surplus_available_stock,0) + NVL(deal_receive_order.deal_receive_order_nums,0) AS inventory
    ,ROUND(NVL(sap_deal_inventory.inventory,0),2) AS sap_deal_inventory
    ,ROUND(NVL(inventory_count.inventory_count_change_amount,0),2) AS inventory_count_change_amount
    ,ROUND(NVL(low_high_sell.avg_hight_dailysales,0),2) AS avg_hight_dailysales
    ,ROUND(NVL(low_high_sell.avg_low_dailysales,0),2) AS avg_low_dailysales
    ,ROUND(NVL(sell_max_30.sell_max_30,0),2) AS sell_max_30
    ,ROUND(NVL(sale.add_order_goods ,0),2) AS add_order_goods
    ,ROUND(NVL(sale.reduce_sale_out ,0),2) AS reduce_sale_out
    ,ROUND(NVL(sale.collect_out ,0),2) AS collect_out

    -- ,NVL(order_date_recommend.recommendnum,0) AS order_date_recommend   -- 订货日推荐下单
    ,NVL(result.recommendnum,0) AS order_date_recommend  
    -- ,NVL(order_date_real.real_order,0) AS order_date_real_order  -- 订货日实际下单
    ,NVL(result.real_order,0) AS order_date_real_order

    ,NVL(inventory.surplus_available_stock,0) + NVL(deal_receive_order.deal_receive_order_nums,0) + (NVL(order_date_recommend.recommendnum,0) - NVL(order_date_real.real_order,0)) AS simulation_inventory
    ,NVL(avg_out.sale_quantity,0) AS avg_sale

    -- ,TO_CHAR(DATEADD(TO_DATE(store_information.ds,'yyyymmdd'),-(INT(NVL(order_date_recommend.leading_time,1)+1)),'dd'),'yyyymmdd') AS order_data
    ,result.calc_date AS order_data

    -- ,NVL(order_date_recommend_byyy.base_recommend,0) AS order_date_recommend_byyy
    ,NVL(result.yy_recommend,0) AS order_date_recommend_byyy   -- 订货日运营推荐量
    
    ,NVL(recommend_byyy.base_recommend,0) AS recommend_byyy
    ,CAST(order_date_real.order_data AS INT) AS order_data_goods
    -- ,CAST(IF(khpl.start_date IS NOT NULL,'1','0') AS INT) AS is_order_data_goods  --订货日是否开货
    ,result.is_order_data_goods AS is_order_data_goods

    ,result.wastage_material_flag AS wastage_material_flag  -- 消耗品标识
    ,result.daily_material_flag AS daily_material_flag      -- 日配物料标识
    ,result.is_distribute_flag AS is_distribute_flag        -- 下发运营标识
    ,result.is_status AS is_status
    ,ROUND(NVL(result.simulation_inventory_yy, 0), 2) AS simulation_inventory_yy  -- 运营理论期初
    ,ROUND(NVL(result.simulation_inventory_algo, 0), 2) AS simulation_inventory_algo  -- 算法理论期初
    ,ROUND(NVL(result.simulation_inventory_theory, 0), 2) AS simulation_inventory_theory  -- 理论期初
    ,result.reference_sale AS reference_sale  -- 参考销量
    ,result.day_diff AS day_diff
    ,ROUND(NVL(result.simulation_turnover, 0), 2) AS simulation_turnover  -- 理论周转天数
    ,ROUND(NVL(result.algo_turnover, 0), 2) AS algo_turnover  -- 算法周转天数
    ,ROUND(NVL(result.yy_turnover, 0), 2) AS yy_turnover      -- 运营周转天数
    ,ROUND(NVL(result.sale_out, 0), 2) AS sale_out             
    ,ROUND(NVL(result.sale_out_nondaily, 0), 2) AS sale_out_nondaily
    -- ,IF((NVL(order_date_recommend.open_gyl_flag, 0) <> 0 AND khpl.start_date IS NOT NULL AND NVL(order_date_recommend.is_status, 0) <> 0), 1, 0) AS sample_statistical
    ,IF((NVL(result.open_gyl_flag, 0) <> 0 AND NVL(result.is_order_data_goods, 0) <> 0 AND NVL(result.is_status, 0) <> 0 AND NVL(result.is_distribute_flag, 0) <> 0) , 1, 0) AS sample_statistical
    -- ,replace_material.material_group_id AS material_group_id
    ,result.material_group_id AS material_group_id
    ,result.surplus_available_stock AS surplus_available_stock   -- 计算时库存
    ,result.theory_stock AS theory_stock                         -- 计算日理论库存
    ,result.trans_inventory_all_real AS trans_inventory_all_real -- 实时在途
    ,result.trans_inventory_today AS trans_inventory_today       -- 今日在途
    ,result.on_the_way_sales_num AS on_the_way_sales_num         -- 在途销量
    -- 算法采纳
    ,IF(
        result.daily_material_flag = 1,
        IF((NVL(result.recommendnum,0)=1 AND NVL(result.real_order,0)=0) OR (NVL(result.recommendnum,0) = NVL(result.real_order,0)) OR 
            ((NVL(result.recommendnum,0) > NVL(result.real_order,0)) AND (ROUND(NVL(result.algo_turnover, 0), 2) - ROUND(NVL(result.simulation_turnover, 0), 2) < 1)) OR 
            ((NVL(result.recommendnum,0) < NVL(result.real_order,0)) AND (ROUND(NVL(result.simulation_inventory_algo, 0), 2) > ROUND(NVL(result.sale_out ,0),2))), 1, 0),
        IF((NVL(result.recommendnum,0)=1 AND NVL(result.real_order,0)=0) OR (NVL(result.recommendnum,0) = NVL(result.real_order,0)) OR 
            ((NVL(result.recommendnum,0) > NVL(result.real_order,0)) AND (ROUND(NVL(result.algo_turnover, 0), 2) - ROUND(NVL(result.simulation_turnover, 0), 2) < ((result.day_diff-1)*0.2+1))) OR 
            ((NVL(result.recommendnum,0) < NVL(result.real_order,0)) AND (ROUND(NVL(result.simulation_inventory_algo, 0), 2) > ROUND(NVL(result.sale_out_nondaily ,0),2))), 1, 0)        
        ) AS algo_acceptance
    -- 运营采纳
    ,IF(
        result.daily_material_flag = 1,
        IF((NVL(result.yy_recommend,0)=1 AND NVL(result.real_order,0)=0) OR (NVL(result.yy_recommend,0) = NVL(result.real_order,0)) OR 
            ((NVL(result.yy_recommend,0) > NVL(result.real_order,0)) AND (ROUND(NVL(result.yy_turnover, 0), 2) - ROUND(NVL(result.simulation_turnover, 0), 2) < 1)) OR 
            ((NVL(result.yy_recommend,0) < NVL(result.real_order,0)) AND (ROUND(NVL(result.simulation_inventory_yy, 0), 2) > ROUND(NVL(result.sale_out ,0),2))), 1, 0),
        IF((NVL(result.yy_recommend,0)=1 AND NVL(result.real_order,0)=0) OR (NVL(result.yy_recommend,0) = NVL(result.real_order,0)) OR 
            ((NVL(result.yy_recommend,0) > NVL(result.real_order,0)) AND (ROUND(NVL(result.yy_turnover, 0), 2) - ROUND(NVL(result.simulation_turnover, 0), 2) < ((result.day_diff-1)*0.2+1))) OR 
            ((NVL(result.yy_recommend,0) < NVL(result.real_order,0)) AND (ROUND(NVL(result.simulation_inventory_yy, 0), 2) > ROUND(NVL(result.sale_out_nondaily ,0),2))), 1, 0)        
        ) AS yy_acceptance

    ,result.sale_out_calc AS sale_out_calc
    ,result.sales_out_wastage_T1 AS sales_out_wastage_T1

    ,CAST(NVL(result.zt_recommend,0) AS DOUBLE) AS order_date_recommend_byzt  -- 订货日中台推荐量
    ,CAST(ROUND(NVL(result.simulation_inventory_zt, 0), 2) AS DOUBLE) AS simulation_inventory_zt  --中台理论期初
    ,CAST(ROUND(NVL(result.zt_turnover, 0), 2) AS DOUBLE) AS zt_turnover   -- 中台周转天数
    -- 中台采纳
    ,IF(
        result.daily_material_flag = 1,
        IF((NVL(result.zt_recommend,0)=1 AND NVL(result.real_order,0)=0) OR (NVL(result.zt_recommend,0) = NVL(result.real_order,0)) OR 
            ((NVL(result.zt_recommend,0) > NVL(result.real_order,0)) AND (ROUND(NVL(result.zt_turnover, 0), 2) - ROUND(NVL(result.simulation_turnover, 0), 2) < 1)) OR 
            ((NVL(result.zt_recommend,0) < NVL(result.real_order,0)) AND (ROUND(NVL(result.simulation_inventory_zt, 0), 2) > ROUND(NVL(result.sale_out ,0),2))), 1, 0),
        IF((NVL(result.zt_recommend,0)=1 AND NVL(result.real_order,0)=0) OR (NVL(result.zt_recommend,0) = NVL(result.real_order,0)) OR 
            ((NVL(result.zt_recommend,0) > NVL(result.real_order,0)) AND (ROUND(NVL(result.zt_turnover, 0), 2) - ROUND(NVL(result.simulation_turnover, 0), 2) < ((result.day_diff-1)*0.2+1))) OR 
            ((NVL(result.zt_recommend,0) < NVL(result.real_order,0)) AND (ROUND(NVL(result.simulation_inventory_zt, 0), 2) > ROUND(NVL(result.sale_out_nondaily ,0),2))), 1, 0)        
        ) AS zt_acceptance
FROM 
    store_information 
INNER JOIN 
    material_information 
ON  store_information.link_flag = material_information.link_flag
LEFT JOIN 
    date_information
ON  store_information.link_flag = date_information.link_flag
LEFT JOIN 
    ABC_information
ON  store_information.shop_id = ABC_information.shop_id AND material_information.material_code = ABC_information.material_code
-- 蜀海可开使用核查表的字段
-- LEFT JOIN
--     product_rel_status
-- ON  store_information.customer_code = product_rel_status.customer_code AND material_information.material_code = product_rel_status.sap_code
LEFT JOIN 
    dish_information
-- ON  store_information.store_code = dish_information.store_code AND material_information.material_code = dish_information.material_code
ON  store_information.shop_id = dish_information.pos_store_id AND material_information.material_code = dish_information.material_code
LEFT JOIN 
    recommend_order
-- ON  store_information.store_code = recommend_order.store_code AND material_information.material_code = recommend_order.material_code
ON  store_information.shop_id = recommend_order.shop_id AND material_information.material_code = recommend_order.material_code
AND store_information.ds = recommend_order.ds
LEFT JOIN 
    real_order
ON  store_information.customer_code = real_order.customer_code AND material_information.material_code = real_order.sap_product_code
AND store_information.ds = real_order.order_data
LEFT JOIN 
    inventory
ON  store_information.shop_id = inventory.shop_id AND material_information.material_code = inventory.material_code
LEFT JOIN 
    inventory_count
ON  store_information.shop_id = inventory_count.shop_id AND material_information.material_code = inventory_count.material_code
LEFT JOIN 
    low_high_sell
ON  store_information.shop_id = low_high_sell.shop_id AND material_information.material_code = low_high_sell.material_code
LEFT JOIN 
    sell_max_30
ON  store_information.shop_id = sell_max_30.shop_id AND material_information.material_code = sell_max_30.material_code
LEFT JOIN 
    sale
ON  store_information.shop_id = sale.shop_id AND material_information.material_code = sale.material_code
LEFT JOIN 
    recommend_order order_date_recommend
-- ON  store_information.store_code = order_date_recommend.store_code AND material_information.material_code = order_date_recommend.material_code
ON  store_information.shop_id = order_date_recommend.shop_id AND material_information.material_code = order_date_recommend.material_code
AND store_information.ds = TO_CHAR(DATEADD(TO_DATE(order_date_recommend.ds,'yyyymmdd'),INT(NVL(order_date_recommend.leading_time,1)+1),'dd'),'yyyymmdd')
LEFT JOIN 
    recommend_by_yy  order_date_recommend_byyy
-- ON  store_information.store_code = order_date_recommend_byyy.store_code AND material_information.material_code = order_date_recommend_byyy.material_code
ON  store_information.shop_id = order_date_recommend_byyy.shop_id AND material_information.material_code = order_date_recommend_byyy.material_code
AND store_information.ds = TO_CHAR(DATEADD(TO_DATE(order_date_recommend_byyy.recommend_date,'yyyymmdd'),INT(NVL(order_date_recommend.leading_time,1)+1),'dd'),'yyyymmdd')
LEFT JOIN 
    recommend_by_yy  recommend_byyy
-- ON  store_information.store_code = recommend_byyy.store_code AND material_information.material_code = recommend_byyy.material_code
ON  store_information.shop_id = recommend_byyy.shop_id AND material_information.material_code = recommend_byyy.material_code
AND store_information.ds = recommend_byyy.recommend_date

-- LEFT JOIN 
--     recommend_by_zt  recommend_byzt
-- ON  store_information.shop_id = recommend_byyy.shop_id AND material_information.material_code = recommend_byyy.material_code
-- AND store_information.ds = recommend_byyy.recommend_date

LEFT JOIN 
    real_order order_date_real
ON  store_information.customer_code = order_date_real.customer_code AND material_information.material_code = order_date_real.sap_product_code
AND store_information.ds = TO_CHAR(DATEADD(TO_DATE(order_date_real.order_data,'yyyymmdd'),INT(NVL(order_date_recommend.leading_time,1)+1),'dd'),'yyyymmdd')
LEFT JOIN 
    sap_deal_inventory 
ON  store_information.sap_store_id = sap_deal_inventory.sap_store_id AND material_information.material_code = sap_deal_inventory.material_code
AND store_information.ds = sap_deal_inventory.busi_date
LEFT JOIN 
    avg_out
ON  store_information.shop_id = avg_out.shop_id AND order_date_recommend.material_code = avg_out.material_code
LEFT JOIN 
    deal_receive_order
ON  store_information.customer_code = deal_receive_order.customer_code AND material_information.material_code = deal_receive_order.sap_product_code

LEFT JOIN 
    khpl
ON material_information.material_code = khpl.material_code AND store_information.shop_id = khpl.pos_store_id
--   AND order_date_real.order_data = khpl.start_date
AND khpl.start_date = TO_CHAR(DATEADD(TO_DATE(store_information.ds,'yyyymmdd'),-(INT(NVL(order_date_recommend.leading_time,1)+1)),'dd'),'yyyymmdd')

LEFT JOIN 
    result
-- ON  store_information.ds = result.count_date AND store_information.store_code = result.store_code AND material_information.material_code = result.material_code
ON  store_information.ds = result.count_date AND store_information.shop_id = result.shop_id AND material_information.material_code = result.material_code
WHERE
    -- order_date_recommend.is_recommend = 1 AND reference_sales.is_check = 1
    result.is_recommend = 1

;

-- INSERT OVERWRITE TABLE argo_2_dev.dwd_algo_seal_stock_all_index_df PARTITION (ds = '${bizdate}')
-- SELECT  data_id
--         ,adb_time
--         ,etl_time
--         ,store_name
--         ,store_code
--         ,shop_id
--         ,sap_store_id
--         ,customer_code
--         ,country_name
--         ,province_name
--         ,city_name
--         ,manager_region_name
--         ,store_type
--         ,store_status_name
--         ,material_code
--         ,material_name
--         ,parent_category_name
--         ,parent_category_id
--         ,category_name
--         ,category_id
--         ,storage_mode_label
--         ,material_base_unit_name
--         ,material_base_unit_code
--         ,is_abc
--         ,rel_status
--         ,dish_information
--         ,is_weekend
--         ,is_holiday
--         ,is_recommend
--         ,is_hx
--         ,forecast
--         ,version
--         ,recommendnum
--         ,real_order
--         ,inventory
--         ,sap_deal_inventory
--         ,inventory_count_change_amount
--         ,avg_hight_dailysales
--         ,avg_low_dailysales
--         ,sell_max_30
--         ,add_order_goods
--         ,reduce_sale_out
--         ,collect_out
--         ,order_date_recommend
--         ,order_date_real_order
--         ,simulation_inventory
--         ,avg_sale
--         ,order_data
--         ,order_date_recommend_byyy
--         ,recommend_byyy
--         ,order_data_goods
--         ,is_order_data_goods
--         ,wastage_material_flag
--         ,daily_material_flag
--         ,is_distribute_flag
--         ,is_status
--         ,simulation_inventory_yy
--         ,simulation_inventory_algo
--         ,simulation_inventory_theory
--         ,reference_sale
--         ,day_diff
--         ,simulation_turnover
--         ,algo_turnover
--         ,yy_turnover
--         ,sale_out
--         ,sale_out_nondaily
--         ,sample_statistical
--         ,material_group_id
--         ,surplus_available_stock
--         ,theory_stock
--         ,trans_inventory_all_real
--         ,trans_inventory_today
--         ,on_the_way_sales_num
--         ,algo_acceptance
--         ,yy_acceptance
--         ,sale_out_calc
--         ,sales_out_wastage_t1
-- FROM    argo_2.dwd_algo_seal_stock_all_index_df
-- WHERE   ds = '${bizdate}'
-- ; 