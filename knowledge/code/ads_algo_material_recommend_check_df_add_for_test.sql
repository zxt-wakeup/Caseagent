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
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;

WITH  today_real_trans AS 
    (SELECT 
        store_code as s1,material_code as m1,
        onthewaynum AS onthewaynum  
    FROM 
        alg_prd.dws_stock_opengoods_ontheway_material_replace_df 
        WHERE ds = ${todayhh}
        and REPLACE(SUBSTR(onthewaydate,1,10),'-','') = ${today}
    )
,
store AS 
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
    SELECT bp_material_code material_code,store_code,data_status
    FROM  alg_prd.dws_algo_material_relate_order_status_df
    WHERE ds=MAX_PT('alg_prd.dws_algo_material_relate_order_status_df'))
,tsp AS (    
        SELECT a.shopid,a.material_code
        FROM alg_prd.ads_alg_materia_relate_di AS a
        WHERE a.ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
        GROUP BY a.shopid,a.material_code
)
,dish_off as (
    with relate_id AS 
    (SELECT 
        store_code
        ,relate.material_code
        ,dish_code
    FROM
        (SELECT 
            b.store_code,a.bom_relate_id,a.dish_code,a.area_type
            ,ROW_NUMBER() OVER(PARTITION BY b.store_code,a.dish_code ORDER BY a.area_type DESC) rn 
        FROM 
            (SELECT 
                area_code,area_name,bom_relate_id,dish_code,area_type,'X' AS flag
            FROM 
                udi.src_aidish_pro_bom_area_df b
            WHERE 
                ds = MAX_PT ('udi.src_aidish_pro_bom_area_df')
            AND change_status = "1" AND channel_code IN ('SFWM','POS') AND dr ='N'
            AND      NOT EXISTS (
            SELECT 'X'
            FROM 
                (SELECT dish_code FROM cmdm.dim_itm_dish WHERE ds = MAX_PT('cmdm.dim_itm_dish') AND dish_name LIKE '%测试%' GROUP BY dish_code) a
            WHERE a.dish_code = b.dish_code) 
            ) a 
        INNER JOIN 
            (SELECT 
                a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou,'X' AS flag
            FROM 
                cmdm.dim_pub_store_basic_lite a
            LEFT JOIN 
                udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
            AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
            WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
            AND a.store_type = '大陆'
            ) b 
        ON a.flag = b.flag
        AND ((a.area_code = b.pos_store_id AND a.area_type = 3) OR (a.area_code = b.city_id AND a.area_type = 2) OR (IF(a.area_code = '',1,1) = b.cou AND a.area_type = 1) )
        ) bom_relate
    INNER JOIN 
        (SELECT a.bom_relate_id,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.material_name,a.relate_id 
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
    GROUP BY 
     store_code,relate.material_code,dish_code)
    ,dish_bom as (
        SELECT 
            t1.store_code,
            t1.dish_code,
            t1.material_code,
            is_delete,is_sale
        FROM 
        (
            SELECT 
            a.store_code,a.material_code,a.dish_code,is_delete,is_sale
            FROM relate_id a 
            INNER JOIN 
            (
                SELECT b.store_code,dish_code,is_delete,is_sale
                from cmdm.dim_itm_dish a 
                LEFT JOIN cmdm.dim_pub_store_basic b on a.pos_store_id = b.pos_store_id
                where a.ds=MAX_PT('cmdm.dim_itm_dish') and b.ds=MAX_PT('cmdm.dim_pub_store_basic') 
                and b.store_code is not null and a.dish_unicode is not null and a.dish_unicode<>'' 
                and dish_name NOT LIKE '%测试%' 
                GROUP BY b.store_code,dish_code,is_delete,is_sale
            ) b ON a.dish_code = b.dish_code and a.store_code = b.store_code
        )t1
        GROUP BY t1.store_code,t1.material_code,t1.dish_code,is_delete,is_sale
    )
    ,task_record_detail_dish_off AS (
        SELECT 
            t1.dish_code,t1.shop_id,t2.store_code,t2.material_code,dish_off_status
        FROM 
        (
            SELECT a.dish_code
                ,a.shop_id
                ,st.store_code
                ,a.detail_type
                ,a.status
                ,case when status in (2,11,6) THEN '菜品下架完成'
                    when status in (21) THEN '菜品下架中' END dish_off_status
                ,create_time_dt
                FROM    (
                SELECT  shop_id
                        ,status
                        ,dish_code
                        ,dr
                        ,detail_type
                        ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))),'yyyymmdd') create_time_dt
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT))),'yyyymmdd') modify_time_dt
                        ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_code ORDER BY create_time desc) AS rn 
                FROM    udi.src_ipms_wf_task_record_detail_di 
                WHERE   ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
                AND     dr = 'N'
                AND     dish_code IS NOT NULL AND dish_code<>''
                ) AS a
                LEFT JOIN cmdm.dim_pub_store_basic AS st  
                    ON a.shop_id = st.pos_store_id
                WHERE rn=1 
                    and status in (2,11,6,21)
                    and detail_type IN ('SC23','21','08') and st.store_code is NOT NULL  AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                    AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-7,'dd'),'yyyymmdd')
        )t1
        LEFT JOIN dish_bom t2 ON t1.dish_code=t2.dish_code and t1.store_code=t2.store_code
    )
    ,task_record_detail_dish_on AS (
        SELECT 
            t1.dish_code,t1.shop_id,t2.store_code,t2.material_code,dish_on_status
        FROM 
        (
            SELECT a.dish_code
                ,a.shop_id
                ,st.store_code
                ,a.detail_type
                ,a.status
                ,case when status in (2,11,6) THEN '菜品上架完成'
                    when status in (21) THEN '菜品上架中' END dish_on_status
                ,create_time_dt
                FROM    (
                SELECT  shop_id
                        ,status
                        ,dish_code
                        ,dr
                        ,detail_type
                        ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))),'yyyymmdd') create_time_dt
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT))),'yyyymmdd') modify_time_dt
                        ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_code ORDER BY create_time desc) AS rn 
                FROM    udi.src_ipms_wf_task_record_detail_di 
                WHERE   ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
                AND     dr = 'N'
                AND     dish_code IS NOT NULL AND dish_code<>''
                ) AS a
                LEFT JOIN cmdm.dim_pub_store_basic AS st  
                    ON a.shop_id = st.pos_store_id
                WHERE rn=1 
                    and status in (2,11,6,21)
                    and detail_type IN ('01','03','04','06','10','20','SC24') and st.store_code is NOT NULL  AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                    AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
        )t1
        LEFT JOIN dish_bom t2 ON t1.dish_code=t2.dish_code and t1.store_code=t2.store_code
    )

    SELECT 
        a.store_code,a.material_code,a.dish_off_status,
        COLLECT_SET(b.dish_code) AS dish_code_list
    FROM 
    task_record_detail_dish_off a
    LEFT JOIN (
        SELECT store_code,material_code,dish_code 
        from
        (
            select store_code,material_code,dish_code 
            from dish_bom
            WHERE is_delete='N' and is_sale='Y'
            GROUP BY store_code,material_code,dish_code
            UNION 
            select store_code,material_code,dish_code 
            from task_record_detail_dish_on
            GROUP BY store_code,material_code,dish_code
        )t GROUP BY store_code,material_code,dish_code 
    ) b ON a.material_code=b.material_code and a.store_code=b.store_code and a.dish_code<>b.dish_code
    LEFT ANTI JOIN (select dish_code from task_record_detail_dish_off group by dish_code) c 
    ON c.dish_code=b.dish_code
    WHERE a.material_code IS NOT NULL 
    GROUP BY a.store_code,a.material_code,a.dish_off_status
    HAVING SIZE(dish_code_list)=0
)
,material_recommend_old AS (
    SELECT 
        DATEADD(TO_DATE('${today}','yyyymmdd'),CAST(GET_JSON_OBJECT(calc_log,'$.fc_inv.leading_time') AS int)+1,'dd') AS sale_date
        ,a.shopid,shopname,a.material_code,a.material_name,a.store_code,business_type,unitdenominator,unitmolecule
        ,orderdate,recommendunit,recommendunitcode,version,status,sourcecode AS source_code
        ,case when status IN ('0','3') AND d.dish_off_status is not null THEN 0 ELSE recommendnum END recommendnum
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory') AS safe_inventory
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.divides') AS divides
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.safe_day') AS safe_day
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_short_sku') AS is_short_sku
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.expiration_date') AS expiration_date
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') AS trans_inventory_all -- 早截单 15点 其余 8点无需特殊化
        ,if(NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") !='早截单' ,
            NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today}', ".unsigned_inventory")),0),
            NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today}', ".unsigne_inventory_signfor")),0)) AS trans_inventory_today
        ,nvl(c.onthewaynum,0) as trans_inventory_today1
        , if(NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") !='早截单' ,
            NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+1}', ".unsigned_inventory")),0),
            NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+1}', ".unsigne_inventory_signfor")),0)) AS trans_inventory_tomorrow
        -- ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+1}', ".unsigned_inventory")),0) AS trans_inventory_tomorrow
        ,if(NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") !='早截单' ,
            NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+2}', ".unsigned_inventory")),0),
            NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+2}', ".unsigne_inventory_signfor")),0)) AS trans_inventory_t2
        -- ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+2}', ".unsigned_inventory")),0) AS trans_inventory_t2
        ,if(NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") !='早截单' ,
            NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+3}', ".unsigned_inventory")),0),
            NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+3}', ".unsigne_inventory_signfor")),0)) AS trans_inventory_t3
        -- ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+3}', ".unsigned_inventory")),0) AS trans_inventory_t3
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
        ,sourcecode,calc_log
        ,d.dish_off_status as d_dish_off_status
        ,xp.material_code as xp_material_code
        ,thd.data_status as thd_data_status
        ,tsp.material_code as tsp_material_code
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
          ON a.store_code = thd.store_code
            AND a.material_code = thd.material_code
        LEFT JOIN tsp
          ON a.shopid = tsp.shopid
            AND a.material_code = tsp.material_code
        LEFT JOIN alg_prd.dwd_dishnew_bom_material_df AS xp
          ON a.store_code = xp.store_code
         AND a.material_code = xp.material_code
         AND xp.ds = MAX_PT('alg_prd.dwd_dishnew_bom_material_df')
        left JOIN today_real_trans c
        on c.s1 = a.store_code and c.m1 = a.material_code
        LEFT JOIN dish_off d
        on a.store_code=d.store_code and a.material_code=d.material_code
    WHERE
        a.ds = 'result'
        -- a.ds = '20250508'
        -- and a.version = '20250508110000'
)
,material_recommend AS (
    SELECT 
        *
        ,CASE 
            WHEN status IN ('0','3') AND d_dish_off_status is not null THEN d_dish_off_status
            WHEN status IN ('0','3') THEN '正常'
            WHEN NOT EXISTS(
                 SELECT 1
                 FROM (
                     SELECT store.store_code,ll.product_id
                        FROM alg_prd.dwd_algo_material_price_df AS ll
                        JOIN store 
                          ON ll.customer_id = store.customer_code
                        WHERE ll.ds = MAX_PT('alg_prd.dwd_algo_material_price_df')
                    ) AS ll
                 WHERE ll.store_code = a.store_code
                   AND ll.product_id = a.sourcecode
                ) 
                THEN '物料无价格信息'
            WHEN sourcecode IS NULL OR sourcecode = '' THEN '蜀海不可开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_not_order_day') = 'true' THEN '配置今日不开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = 0 THEN '菜品未售卖'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = -1 THEN '缺失BOM数据'
            WHEN IF(IF(a.is_order_day = '是',DATEDIFF(TO_DATE(a.next_order_date,'yyyymmdd'),TO_DATE(SUBSTR(IF(a.order_type = '早截单','${today+1}','${today}'),1,8),'yyyymmdd'),'dd'),0)<0,0,IF(a.is_order_day = '是',DATEDIFF(TO_DATE(a.next_order_date,'yyyymmdd'),TO_DATE(SUBSTR(IF(a.order_type = '早截单','${today+1}','${today}'),1,8),'yyyymmdd'),'dd'),0))=90
                THEN '备货天数异常'
            WHEN xp_material_code IS NOT NULL THEN '新品菜品无预测'
            WHEN thd_data_status IS NOT NULL THEN thd_data_status
            WHEN tsp_material_code IS NULL THEN '特殊品类无预测'
            ELSE '其他'
        END AS data_status
    from material_recommend_old a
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
        alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df
    WHERE 
        ds = '${today}'
    )

,open1 AS
    (SELECT 
            shop_id,material_code,
            set_low_goods_arrived,
            set_tall_goods_arrived,
            one_low_goods_arrived,
            one_tall_goods_arrived
        FROM alg_prd.dws_chain_scm_material_wlj_dwl_df a 
        WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_wlj_dwl_df')
    )
,today_plan_ship as
    (SELECT
    material_code,
    store_code, 	
    today_plan_shipment 
    from alg_prd.ads_algo_today_plan_shipment_df
    where ds =MAX_PT('alg_prd.ads_algo_today_plan_shipment_df')
    )
,recent_date as(
    select material_code,
            store_code,
            replace(SUBSTR(recent_delivery_date,1,10),'-','') as recent_delivery_date1,
            recent_ship_num,
            null as recent_delivery_date
    from alg_prd.ads_algo_recent_delivery_df 
    where ds=MAX_PT('alg_prd.ads_algo_recent_delivery_df')
)
,openstore_type as(
    select 
        store_code,
        material_code,
       open_store_type,          --物料加入智能开货方式
        days_since_inventory,    --最近盘点距开货日天数
        days_since_opengoods,    --物料加入智能开货天数
        recent_open_days         --最近开货日距开货日天数
from alg_prd.ads_algo_open_store_type_df
where ds =MAX_PT('alg_prd.ads_algo_open_store_type_df')
)
,inv_count_isnormal as(
    select store_code,
            material_code,
            is_normal as count_is_normal            --物料最近盘点是否异常
    from alg_prd.ads_algo_inventory_count_isnormal_df
    where ds =MAX_PT('alg_prd.ads_algo_inventory_count_isnormal_df')
)
,dish_new_type as (
    select store_code,
            material_code,
            dish_dd,               --新品已售天数
            dish_new_online_dd,    --新品上线天数
            is_new_type            --新品类型：1有销售记录，2有对标品，3纯新品
            from alg_prd.ads_algo_dish_new_days_type_df
    where ds=MAX_PT('alg_prd.ads_algo_dish_new_days_type_df')
)
,future_onthewaynum as (
    SELECT 
    store_code,
    shopname,
    material_code,
    SUM(onthewaynum) AS future_onthewaynum
FROM (
    -- 子查询筛选出满足条件的记录
    SELECT 
        store_code,
        shopname,
        material_code,
        onthewaynum,
        onthewaydate
    FROM 
        alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
    WHERE 
        ds = '${today}'
        AND hh = '${hh}'
        AND TO_CHAR(onthewaydate, 'yyyymmdd') > '${today}'
) subquery
GROUP BY 
    store_code,
    shopname,
    material_code
)
,future_refer_order as(
    select store_code,
    material_code,
    t_one_refer_order,t1_one_refer_order,t2_one_refer_order,t3_one_refer_order,
    t4_one_refer_order,t5_one_refer_order,t6_one_refer_order,t7_one_refer_order,
    t_set_refer_order,t1_set_refer_order,t2_set_refer_order,t3_set_refer_order,
    t4_set_refer_order,t5_set_refer_order,t6_set_refer_order,t7_set_refer_order
    from alg_prd.ads_algo_future_refer_order_df
    where ds=MAX_PT('alg_prd.ads_algo_future_refer_order_df')
)
,open2 AS 
    (SELECT
                shop_id,
                material_code,
                material_base_unit_code,
                max(t_7_arrive) as open_num_today
                FROM alg_prd.ods_change_record_static_hf
                WHERE ds = '${todayhh}' and t_7_arrive is not null
                GROUP BY shop_id,material_code,material_base_unit_code
    )
,open3 AS 
    (SELECT
            shop_id,
            material_code,
            material_base_unit_code,
            'add' as type,
            max(t_1_arrive) as open_num_today
            FROM alg_prd.ods_change_record_static_hf
            WHERE ds = '${todayhh}' and t_1_arrive is not null
            GROUP BY shop_id,material_code,material_base_unit_code
        UNION 
    SELECT
            shop_id,
            material_code,
            material_base_unit_code,
            'reduce' as type,
            max(t_1_out) as open_num_today
            FROM alg_prd.ods_change_record_static_hf
            WHERE ds = '${todayhh}' and t_1_out is not null
            GROUP BY shop_id,material_code,material_base_unit_code  
    )
,open3_new AS 
    (SELECT
            shop_id,
            material_code,
            max(replace_yesterday_out) as change_amount
            FROM alg_prd.ods_change_record_static_hf
            WHERE ds = '${todayhh}' and replace_yesterday_out is not null
            GROUP BY shop_id,material_code
    )
,open4 AS 
    (SELECT
            shop_id,
            material_code,
            material_base_unit_code,
            'add' as type,
            max(t_arrive) as open_num_today
            FROM alg_prd.ods_change_record_static_hf
            WHERE ds = '${todayhh}' and t_arrive is not null
            GROUP BY shop_id,material_code,material_base_unit_code
        UNION 
    SELECT
            shop_id,
            material_code,
            material_base_unit_code,
            'reduce' as type,
            max(t_out) as open_num_today
            FROM alg_prd.ods_change_record_static_hf
            WHERE ds = '${todayhh}' and t_out is not null
            GROUP BY shop_id,material_code,material_base_unit_code 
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
            shop_id,
            material_code,
            max(replace_max30_in) as max_qty
            FROM alg_prd.ods_change_record_static_hf
            WHERE ds = '${todayhh}' and replace_max30_in is not null
            GROUP BY shop_id,material_code
    )
,real_trans AS 
    (SELECT 
        store_code,material_code,SUM(onthewaynum) AS onthewaynum  
    FROM 
        alg_prd.dws_stock_goods_ontheway_snapshot_hh_df WHERE ds = '${today}' 
    AND hh = '${hh}'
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
    (SELECT t.store_code,
       CONCAT('{',
              WM_CONCAT(',', t.ratio) WITHIN GROUP(ORDER BY t.fcst_ds),
              '}') AS if_manual_buffer
  FROM (SELECT a.store_code,
               a.fcst_ds,
               CONCAT('\'', a.fcst_ds, '\':', NVL(a.fcst_ratio, 0)) AS ratio
          FROM alg_prd.ads_sales_fcst_store_table_dly_bias_df a
         WHERE a.ds = '${bizdate}'
           AND a.fcst_ds >= '${today-2}'
           AND a.fcst_ds <= '${today+7}') t
 GROUP BY t.store_code)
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
        alg_prd.dws_stock_goods_inventory_snapshot_hh_df
    WHERE 
        ds =${todayhh}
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
    ,a.trans_inventory_today1 as trans_inventory_today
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
left JOIN 
    today_plan_ship tps
on a.store_code = tps.store_code   
and a.material_code = tps.material_code 
left JOIN 
    recent_date rd
on a.store_code = rd.store_code   
and a.material_code = rd.material_code 
left JOIN 
    openstore_type opt
on a.store_code = opt.store_code   
and a.material_code = opt.material_code 
left join 
    inv_count_isnormal icin
on a.store_code = icin.store_code   
and a.material_code = icin.material_code 
left join 
    dish_new_type dnt
on a.store_code = dnt.store_code   
and a.material_code = dnt.material_code 
left join 
    future_onthewaynum fo
on a.store_code = fo.store_code   
and a.material_code = fo.material_code 
left join 
    future_refer_order fro
on a.store_code = fro.store_code   
and a.material_code = fro.material_code 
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
ON  store.store_code = ae.store_code
LEFT JOIN 
    yesterday_forecast af 
ON  store.store_code = af.store_code AND a.material_code = af.material_code
LEFT JOIN 
    forecase_rate ag 
ON  store.store_code = ag.store_code AND a.material_code = ag.material_code
LEFT JOIN 
    real_inventory aj
ON  a.shopid = aj.shop_id AND a.material_code = aj.material_code 
    )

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

,final_data as (SELECT 
    a.customer_code
    ,city_name
    ,a.store_code
    ,if(newmap.store_new_name is not null,newmap.store_new_name,shopname) as shop_name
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
left JOIN  (select store_old_code,store_new_name  from udi.manual_feishu_jm_store_mapping WHERE lose_date IS NULL) newmap
on newmap.store_old_code =  a.store_code
)
--筛选source_code和物料集状态有问题的数据
,empty_data AS (
SELECT 
    a.store_code,
    a.material_code,
    a.order_type,a.material_name,
    a.replace_material_status,
    a.material_replace_code,
    a.source_code,
    a.status
FROM 
    final_data a
JOIN (
    SELECT DISTINCT 
        material_replace_code,
        store_code
    FROM 
        final_data a1
    WHERE 
        NOT EXISTS (
            SELECT 1
            FROM final_data a2
            WHERE 
                a2.material_replace_code = a1.material_replace_code
                AND a2.store_code = a1.store_code
                AND (a2.source_code <> '' OR a2.replace_material_status = '正常') 
                
        )
) b ON a.material_replace_code = b.material_replace_code AND a.store_code = b.store_code
WHERE 
    a.source_code = ''
    AND a.replace_material_status <> '正常'
    and a.status in ('1','2')
GROUP BY 
    a.store_code,
    a.material_code,
    a.order_type,a.material_name,
    a.replace_material_status,
    a.material_replace_code,
    a.source_code,
    a.status
)
,base_unit_source AS (
    SELECT 
          sap_code as material_code
          ,source_code
        ,unit_code
          ,unit_name
    FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
    WHERE ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
      AND corp_code = '0N10000001' 
)
,unit_source as (
SELECT 
    --customer_code,
    material_code,
    source_code,
    unit_code,
    unit_name
FROM (
    SELECT 
        *,
        ROW_NUMBER() OVER (PARTITION BY material_code ORDER BY source_code) AS rn
    FROM 
        base_unit_source
) subquery
WHERE 
    rn = 1
)
,relate_source as (
    select a.material_code,a.unit_code,a.unit_name,a.source_code,
    COALESCE(b.material_replace_code,a.material_code) as materia_relate_id,
        ROW_NUMBER() OVER (PARTITION BY COALESCE(b.material_replace_code,a.material_code) 
        ORDER BY a.source_code ) AS rn
from unit_source a
left join replace_material b
on a.material_code = b.material_code
GROUP BY a.material_code,a.unit_code,a.unit_name,a.source_code,
    COALESCE(b.material_replace_code,a.material_code)
)

,only_unit_source as (
    SELECT 
    ed.store_code,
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
    ROW_NUMBER() OVER (PARTITION BY ed.store_code, ed.material_replace_code 
        ORDER BY CASE WHEN rs.source_code IS NOT NULL THEN 1 ELSE 2 END, ed.material_code) AS rn_per_group,
    CASE 
        WHEN COUNT(CASE WHEN rs.source_code IS NULL THEN 1 END) OVER (PARTITION BY ed.store_code, ed.material_replace_code) 
        = COUNT(*) OVER (PARTITION BY ed.store_code, ed.material_replace_code) 
        THEN 1 
        ELSE 0 
    END AS all_source_empty
    FROM 
        empty_data ed
    LEFT JOIN 
        relate_source rs
    ON 
        ed.material_code = rs.material_code
        --AND ed.material_replace_code = rs.materia_relate_id;
)
INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds = '${todayhh}')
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
    a.recommendnum_base,
    a.sorting_inventory,
    a.change_amount, -- 近两个盘点日盘差之和
    a.sorting_inventory_last1,
    a.change_amount_last1,
    a.open_num_low,
    a.open_num_high,
    a.material_base_unit_code,
    a.material_base_unit_name,
    a.safe_inventory,
    a.available_stock,
    a.version,
    a.business_type,
    a.divides,
    a.safe_day,
    a.add_last1,
    a.reduce_last1,
    a.sell_num,
    a.trans_inventory_all,
    a.sell_num_low,
    a.sell_num_hight,
    a.safe_inventory_avg,
    a.forecast_inventory_avg, 
    a.recommendnum_hc,
    a.status,
    a.real_calc_sell,
    a.forecast,
    a.recommendnum,
    -- 处理 recommendunit 字段，当数据在source_code问题数据中时使用 ous 表中的值
    CASE 
        WHEN ous.rn_per_group = 1 AND ous.related_unit_name IS NOT NULL THEN ous.related_unit_name
        else a.recommendunit
    END AS recommendunit,
    a.max_qty,
    a.shopid,
    -- 处理 source_code 字段，当数据在source_code问题数据中时使用 ous 表中的值
    CASE 
        WHEN ous.rn_per_group = 1 AND ous.related_source_code IS NOT NULL THEN ous.related_source_code
        else a.source_code
    END AS source_code,
    a.real_inventory,
    a.receive,
    a.trans_inventory_all_real,
    a.trans_inventory_today,
    a.trans_inventory_tomorrow,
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
    sell_num_avg_begin_inventory,
    sell_num_avg_sellday,
    trans_sell_num_avg,
    spec_proportion,
    real_order_num,
    min_target_inventory,
    max_target_inventory,
    is_weekend,
    redeuce_today,
    is_thaw_time,
    is_chao_ma,
    forecast_today,
    forecast_tomorrow,
    forecast_after_tomorrow,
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
        else a.recommendunitcode
    end as recommendunitcode,
    a.turnover_day,
    CASE
        WHEN ous.all_source_empty = 1 THEN '查询不到物料sourcecode'
        ELSE a.data_status 
    END AS data_status,
    a.replace_material_status,
    a.area,
    a.order_inspection,
    is_distribute,
    a.if_manual_buffer,
    a.forecast_today_4,
    a.forecast_today_5,
    a.forecast_today_6,
    a.forecast_today_7,
    a.forecast_yesterday,
    a.calc_date_sale_log,
    a.foc_rate,
    a.hood_order_type,
    a.order_real_json,
    min_quantity,
    a.final_date, 
    limit_quantity_day,
    a.one_low_goods_arrived,    -- 单物料低峰到货
    a.one_tall_goods_arrived,   -- 单物料高峰到货
    a.today_plan_shipment,  -- 今日预计开货
    a.recent_delivery_date,     
    a.recent_ship_num,          -- 最近一次开货的交货日期对应的订单数量
    a.recent_delivery_date1,        -- 最近一次开货的交货日期
    a.open_store_type,          -- 物料加入智能开货方式
    a.days_since_inventory,    -- 最近盘点距开货日天数
    a.days_since_opengoods,    -- 物料加入智能开货天数
    a.recent_open_days,         -- 最近开货日距开货日天数
    a.count_is_normal,            -- 物料最近盘点是否异常
    a.dish_dd,               -- 新品已售天数
    a.dish_new_online_dd,    -- 新品上线天数
    a.is_new_type,            -- 新品类型：1 有销售记录，2 有对标品，3 纯新品
    a.future_onthewaynum,   -- 未来在途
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
    a.t7_set_refer_order
FROM 
    final_data a
-- 左连接 only_unit_source 表，只通过物料编码关联出source_code、单位名称和编码字段
LEFT JOIN 
    only_unit_source ous
    ON 
    a.store_code = ous.store_code
    and a.material_code = ous.material_code
left join (
    select store_code,material_code,hecha_group
    from alg_prd.ads_result_doudi_order_df
    where ds = MAX_PT('alg_prd.ads_result_doudi_order_df')
    GROUP BY store_code,material_code,hecha_group
) b
    on a.store_code = b.store_code
    and a.material_code = b.material_code
    and a.order_type in ('冷冻','底料','常温')

    ;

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
        ,one_low_goods_arrived    --单物料低峰到货
        ,one_tall_goods_arrived   --单物料高峰到货
        ,today_plan_shipment      --今日预计开货
        ,recent_delivery_date    --最近一次开货的交货日期
        ,recent_ship_num          -- 最近一次开货的交货日期对应的订单数量
        ,recent_delivery_date1   --最近一次开货的交货日期
        ,open_store_type          --物料加入智能开货方式
        ,days_since_inventory    --最近盘点距开货日天数
        ,days_since_opengoods   --物料加入智能开货天数
        ,recent_open_days         --最近开货日距开货日天数
        ,count_is_normal            --物料最近盘点是否异常
        ,dish_dd               --新品已售天数
        ,dish_new_online_dd    --新品上线天数
        ,is_new_type            --新品类型：1有销售记录，2有对标品，3纯新品
        ,future_onthewaynum   --未来在途
        ,t_one_refer_order    --单物料T日参考订货
        ,t1_one_refer_order
        ,t2_one_refer_order
        ,t3_one_refer_order
        ,t4_one_refer_order
        ,t5_one_refer_order
        ,t6_one_refer_order
        ,t7_one_refer_order
        ,t_set_refer_order     --物料集T日参考订货
        ,t1_set_refer_order
        ,t2_set_refer_order
        ,t3_set_refer_order
        ,t4_set_refer_order
        ,t5_set_refer_order
        ,t6_set_refer_order
        ,t7_set_refer_order
    FROM 
        alg_prd_dev.ads_algo_material_recommend_check_df
    WHERE 
        ds = '${todayhh}'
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

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds = '${todayhh}')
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
        ,one_low_goods_arrived    --单物料低峰到货
        ,one_tall_goods_arrived   --单物料高峰到货
        ,today_plan_shipment      --今日预计开货
        ,recent_delivery_date    --最近一次开货的交货日期
        ,recent_ship_num          -- 最近一次开货的交货日期对应的订单数量
        ,recent_delivery_date1   --最近一次开货的交货日期
        ,open_store_type          --物料加入智能开货方式
        ,days_since_inventory    --最近盘点距开货日天数
        ,days_since_opengoods   --物料加入智能开货天数
        ,recent_open_days         --最近开货日距开货日天数
        ,count_is_normal            --物料最近盘点是否异常
        ,dish_dd               --新品已售天数
        ,dish_new_online_dd    --新品上线天数
        ,is_new_type            --新品类型：1有销售记录，2有对标品，3纯新品
        ,future_onthewaynum   --未来在途
        ,t_one_refer_order    --单物料T日参考订货
        ,t1_one_refer_order
        ,t2_one_refer_order
        ,t3_one_refer_order
        ,t4_one_refer_order
        ,t5_one_refer_order
        ,t6_one_refer_order
        ,t7_one_refer_order
        ,t_set_refer_order     --物料集T日参考订货
        ,t1_set_refer_order
        ,t2_set_refer_order
        ,t3_set_refer_order
        ,t4_set_refer_order
        ,t5_set_refer_order
        ,t6_set_refer_order
        ,t7_set_refer_order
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
ON  b.material_code_b = c.material_code 
    AND a.material_base_unit_name = c.material_unit_name 
    AND a.material_base_unit_code = c.material_unit_code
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
        ,calc_date_sale_log,foc_rate,hood_order_type,order_real_json,min_quantity,final_date,limit_quantity_day
        ,one_low_goods_arrived    --单物料低峰到货
        ,one_tall_goods_arrived   --单物料高峰到货
        ,today_plan_shipment      --今日预计开货
        ,recent_delivery_date    --最近一次开货的交货日期
        ,recent_ship_num          -- 最近一次开货的交货日期对应的订单数量
        ,recent_delivery_date1   --最近一次开货的交货日期
        ,open_store_type          --物料加入智能开货方式
        ,days_since_inventory    --最近盘点距开货日天数
        ,days_since_opengoods   --物料加入智能开货天数
        ,recent_open_days         --最近开货日距开货日天数
        ,count_is_normal            --物料最近盘点是否异常
        ,dish_dd               --新品已售天数
        ,dish_new_online_dd    --新品上线天数
        ,is_new_type            --新品类型：1有销售记录，2有对标品，3纯新品
        ,future_onthewaynum   --未来在途
        ,t_one_refer_order    --单物料T日参考订货
        ,t1_one_refer_order
        ,t2_one_refer_order
        ,t3_one_refer_order
        ,t4_one_refer_order
        ,t5_one_refer_order
        ,t6_one_refer_order
        ,t7_one_refer_order
        ,t_set_refer_order     --物料集T日参考订货
        ,t1_set_refer_order
        ,t2_set_refer_order
        ,t3_set_refer_order
        ,t4_set_refer_order
        ,t5_set_refer_order
        ,t6_set_refer_order
        ,t7_set_refer_order


