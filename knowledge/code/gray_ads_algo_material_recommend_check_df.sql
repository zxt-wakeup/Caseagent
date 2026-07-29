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

WITH material_recommend AS 
(
    SELECT 
        shopid,shopname,material_code,material_name,store_code,business_type,unitdenominator,unitmolecule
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
        ,NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_beginning_inventory'),0) AS new_beginning_inventory
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.min_target_inventory') AS min_target_inventory
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.max_target_inventory') AS max_target_inventory
        ,GET_JSON_OBJECT(calc_log,'$.is_thaw_time') as is_thaw_time
        ,GET_JSON_OBJECT(calc_log,'$.is_chao_ma') as is_chao_ma
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today}'),'$.forecast_qty') as forecast_today
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+1}'),'$.forecast_qty') as forecast_tomorrow
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'), '$.${today+2}'),'$.forecast_qty') as forecast_after_tomorrow
    FROM 
        alg_prd_dev.ads_material_recommend_num_di 
    WHERE
        ds = '20231121' 
        AND version = '20231121103604'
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
        shop_id,material_code,material_base_unit_code
        ,IF(WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) < 5 AND WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) > 1,1,0) AS flag
        ,SUM(open_num_today)/IF(IF(WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) < 5 AND WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) > 1,1,0)=1,3,4) AS open_num_today
    FROM 
        (SELECT 
            shop_id,material_code,material_base_unit_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            AS busi_date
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
        AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
        GROUP BY shop_id,material_code,material_base_unit_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        )
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) < 5 AND WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) > 1,1,0)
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
,sell1 AS
    (SELECT 
        shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
    FROM 
        alg_prd.ads_algo_material_avg_dailysales_df 
    WHERE 
        ds = MAX_PT ('alg_prd.ads_algo_material_avg_dailysales_df')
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
,store AS 
    (SELECT 
        store_code,store_name,pos_store_id,sap_store_id,code,city_name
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

,max_30 AS 
    (SELECT 
        shop_id,material_code,ROUND(MAX(NVL(out_num_today,0)),2) AS max_qty
    FROM
        (SELECT 
            shop_id,material_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            AS busi_date
            ,ABS(CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE)) as out_num_today 
        FROM udi.ods_chain_scm_material_change_record_df a 
        LEFT JOIN 
            (SELECT 
                material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
            FROM 
                alg_prd.dwd_jxc_scm_stock_material_unit_df
            WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
            ) b 
        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
        AND change_type = 'REDUCE_SALE'
        AND change_time >= CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        GROUP BY shop_id,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        )
    GROUP BY 
        shop_id,material_code
    )
,real_trans AS 
    (SELECT 
        store_code,material_code,SUM(onthewaynum) AS onthewaynum  
    FROM 
        alg_prd.dws_stock_opengoods_ontheway_hh_df WHERE ds = '${today}' 
    AND hh = (SELECT max(CAST(hh AS INT)) FROM alg_prd.dws_stock_opengoods_ontheway_hh_df WHERE ds = '${today}')
    GROUP BY 
        store_code,material_code
    )
,replace_material AS 
    (SELECT 
        material_code,MAX(material_replace_code) AS material_replace_code
    FROM alg_prd.src_algo_material_recommend_replace_df
    WHERE ds = MAX_PT ('alg_prd.src_algo_material_recommend_replace_df')
    GROUP BY material_code
    ) 
,result AS 
    (
    SELECT
    store.city_name
    ,a.store_code
    ,a.shopname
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
    ,NVL(n.open_num_today,0) AS reduce_last1
    ,NVL(n2.open_num_today,0) AS redeuce_today
    ,IF(WEEKDAY(TO_DATE('${today}','yyyymmdd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)) + IF(WEEKDAY(TO_DATE('${today+1}','yyyymmdd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0))
     AS sell_num
    ,a.trans_inventory_all
    ,NVL(o.avg_low_dailysales,0) AS sell_num_low
    ,NVL(o.avg_hight_dailysales,0) AS sell_num_hight
    ,IF(a.safe_day >= 1,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),1,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 2,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),2,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 3,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),3,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 4,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),4,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) +
     IF(a.safe_day >= 5,IF(WEEKDAY(DATEADD(TO_DATE('${today+1}','yyyymmdd'),5,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) 
     AS safe_inventory_avg
    ,NVL(f.sorting_inventory,0) + NVL(m.open_num_today,0) - NVL(n.open_num_today,0) + NVL(a.trans_inventory_all,0) 
     - (IF(WEEKDAY(TO_DATE('${today}','yyyymmdd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)) + IF(WEEKDAY(TO_DATE('${today+1}','yyyymmdd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)))
     AS forecast_inventory_avg
    ,l.unit_molecule
    ,l.unit_denominator
    ,a.status
    ,a.real_calc_sell
    ,a.forecast
    ,a.recommendnum
    ,a.recommendunit
    ,x.max_qty
    ,a.shopid
    ,a.source_code
    ,a.real_inventory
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
    ,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),0,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0))
        AS sell_num_avg_today
    ,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0))
        AS sell_num_avg_tomorrow
    ,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),2,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0))
        AS sell_num_avg_after_tomorrow
    ,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0))
        AS sell_num_avg_yesterday
    ,IF(a.leading_time >= 1,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),0,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) +
     IF(a.leading_time >= 1,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) +
     IF(a.leading_time >= 2,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),2,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) +
     IF(a.leading_time >= 3,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),3,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) 
        AS trans_sell_num_avg
    ,NVL(i.available_stock,0) + NVL(a.trans_inventory_today,0)
    + IF(a.leading_time >= 2,NVL(a.trans_inventory_tomorrow,0),0) + IF(a.leading_time >= 3,NVL(a.trans_inventory_t2,0),0)
    - IF(a.leading_time >= 1,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),0,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) 
    - IF(a.leading_time >= 1,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) 
    - IF(a.leading_time >= 2,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),2,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0)
    - IF(a.leading_time >= 3,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),3,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0)),0) 
    + NVL(((a.recommendnum * l.unit_molecule) / l.unit_denominator),0)
        AS sell_num_avg_begin_inventory
    ,NVL(unitmolecule / unitdenominator,0) AS spec_proportion
    ,IF(WEEKDAY(DATEADD(TO_DATE('${today}','yyyymmdd'),CAST(a.leading_time AS int)+1,'dd')) < 4,NVL(o.avg_low_dailysales,0),NVL(o.avg_hight_dailysales,0))
        AS sell_num_avg_sellday
    ,a.recommendnum AS real_order_num
    ,NVL(a.min_target_inventory,0) AS min_target_inventory
    ,NVL(a.max_target_inventory,0) AS max_target_inventory
    ,IF(WEEKDAY(TO_DATE('${today}','yyyymmdd')) < 4,'工作日','非工作日') AS is_weekend
    ,a.is_thaw_time
    ,a.is_chao_ma
    ,a.forecast_today
    ,a.forecast_tomorrow
    ,a.forecast_after_tomorrow
    ,a.new_beginning_inventory as beginning_inventory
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
    open4 n2
ON  a.shopid = n2.shop_id
AND a.material_code = n2.material_code
AND n2.type = 'reduce'
LEFT JOIN 
    sell1 o 
ON  a.shopid = o.shop_id
AND a.material_code = o.material_code
LEFT JOIN 
    max_30 x 
ON  a.shopid = x.shop_id
AND a.material_code = x.material_code 
LEFT JOIN
    real_trans y 
ON  a.store_code = y.store_code
AND a.material_code = y.material_code    
    )

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds = '${todayhh}')
SELECT 
    city_name
    ,store_code
    ,shopname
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
    ,IF(forecast_inventory_avg<0,0,forecast_inventory_avg) AS forecast_inventory_avg 
    ,IF(safe_inventory_avg <= forecast_inventory_avg,0,
        (CEILING(((safe_inventory_avg - IF(forecast_inventory_avg<0,0,forecast_inventory_avg) ) * unit_denominator) /unit_molecule) * unit_molecule) / unit_denominator)
     AS recommendnum_hc
    ,status
    ,real_calc_sell
    ,forecast
    ,recommendnum
    ,recommendunit
    ,max_qty
    ,shopid
    ,source_code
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
    ,redeuce_today -- t日出库
    ,is_thaw_time -- 是否解冻
    ,is_chao_ma -- 是否抄码
    ,forecast_today
    ,forecast_tomorrow
    ,forecast_after_tomorrow
    ,"" as rule_value
    ,beginning_inventory
    ,"" as data_id
FROM 
    result a
LEFT JOIN 
    replace_material b  
ON  a.material_code = b.material_code
;
