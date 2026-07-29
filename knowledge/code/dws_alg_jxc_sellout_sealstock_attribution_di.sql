--@exclude_input=alg_prd.ads_jxc_material_grading_df
--@exclude_input=udi.ods_caiwu_t006a_df
--@exclude_input=udi.src_chain_scm_material_change_record_hi
--@exclude_input=edw_prd.dwd_trd_order_task_di
--@exclude_input=alg_prd.dwd_algo_material_grading_wi
--@exclude_input=alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
--@exclude_input=udi.src_chain_mara_df
--@exclude_input=alg_prd.ads_alg_dish_bom
--@exclude_input=alg_prd.ads_scm_order_freq_conf_df
--@exclude_input=udi.src_ipms_wf_task_record_detail_di
--@exclude_input=edw_prd.dws_itm_scm_material_unit_conversion_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=alg_prd.dws_chain_scm_material_change_record_df
--@exclude_input=alg_prd.ads_algo_material_recommend_check_df
--@exclude_input=uds.ads_itm_sell_out_increase_di
--@exclude_input=alg_prd.src_scm_white_list_common_configuration_shop_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd.ads_seal_stock_all_index_di
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=alg_prd.dwd_dish_status_df
--********************************************************************--
--创建时间:2025-06-05 15:32:48
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

WITH bom_dish AS 
(
    SELECT  store_code
            ,material_code
            ,dish_code
    FROM    alg_prd.dwd_dish_status_df a
    LEFT JOIN   (
                    SELECT  dish_unicode
                            ,dish_code
                    FROM    cmdm.dim_itm_dish
                    WHERE   ds = MAX_PT('cmdm.dim_itm_dish')
                    GROUP BY dish_unicode
                             ,dish_code
                ) b
    ON      a.dish_unicode = b.dish_unicode
    WHERE   ds = MAX_PT('alg_prd.dwd_dish_status_df')
        and is_delete='N'
    GROUP BY store_code
             ,material_code
             ,dish_code
)
,sell_out_increase AS 
(
    SELECT  data_id
            ,data_time
            ,id
            ,stand_store_id
            ,store_name
            ,prov_name
            ,city_name2
            ,buss_status_descr
            ,store_owner
            ,dish_name
            ,dish_code
            ,dish_type_name1
            ,dish_type_name2
            ,create_time
            ,cancle_time
            ,employ_id
            ,employ_name
            ,etl_time
            ,store_code
            ,case when HOUR(create_time)>=8 THEN TO_CHAR(create_time,'yyyymmdd')
                else  TO_CHAR(DATEADD(create_time,-1,'dd'),'yyyymmdd')
            end  adb_time
    FROM    uds.ads_itm_sell_out_increase_di a
    WHERE   ds = ${bizdate}
    -- and  store_code='101519' and dish_code='13010040'
     --and a.dish_code='90001344' and a.store_name='东莞八店'
)
,sell_out AS 
(
    -----沽清表
    SELECT  a.*
            ,bus_open_date
            ,manager_region_name
            ,material_code
    FROM    sell_out_increase a
    INNER JOIN  (
                    --智能开货门店
                    SELECT  a.shop_id
                            ,store_name
                            ,store_code
                            ,bus_open_date
                            ,manager_region_name
                    FROM    alg_prd.src_scm_white_list_common_configuration_shop_df a
                    LEFT JOIN   (
                                    SELECT  DISTINCT store_code
                                            ,store_name
                                            ,pos_store_id AS shop_id
                                            ,bus_open_date
                                            ,manager_region_name
                                    FROM    cmdm.dim_pub_store_basic a
                                    WHERE   ds = '${bizdate}'
                                ) b
                    ON      a.shop_id = b.shop_id
                    WHERE   ds = MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
                    AND     config_id = 10062
                    AND     dr = 'N'
                ) b
    ON      a.store_code = b.store_code
    INNER JOIN bom_dish c
    ON      a.store_code = c.store_code
    AND     a.dish_code = c.dish_code
)
,base_1 AS 
(
    SELECT  a.*
            ,TO_CHAR(DATEADD(TO_DATE(a.adb_time,'yyyymmdd'),-2,'dd'),'yyyymmdd') adb_time_sub_2
            ,TO_CHAR(DATEADD(TO_DATE(a.adb_time,'yyyymmdd'),1,'dd'),'yyyymmdd') adb_time_add_1
            ,CASE   WHEN SUBSTRING(bus_open_date,7,2) IN ('02','03') THEN '3点结束批次'
                    WHEN SUBSTRING(bus_open_date,7,2) IN ('04','05','06','07','08','09') THEN '7点结束批次'
                    ELSE '其他'
            END shop_close_pici
            ,CASE   WHEN CASE   WHEN SUBSTRING(bus_open_date,7,2) IN ('02','03') THEN '3点结束批次'
                            WHEN SUBSTRING(bus_open_date,7,2) IN ('04','05','06','07','08','09') THEN '7点结束批次'
                            ELSE '其他'
                    END = '3点结束批次'
                    AND     SUBSTRING(create_time,12,2) >= '00'
                    AND     SUBSTRING(create_time,12,2) < SUBSTRING(bus_open_date,7,2) THEN '沽清剔除'
                    WHEN CASE   WHEN SUBSTRING(bus_open_date,7,2) IN ('02','03') THEN '3点结束批次'
                            WHEN SUBSTRING(bus_open_date,7,2) IN ('04','05','06','07','08','09') THEN '7点结束批次'
                            ELSE '其他'
                    END = '7点结束批次'
                    AND     SUBSTRING(create_time,12,2) >= '02'
                    AND     SUBSTRING(create_time,12,2) < SUBSTRING(bus_open_date,7,2) THEN '沽清剔除'
                    ELSE '不剔除'
            END igno_gongyinglian
            ,NVL(b.beginning_inventory,0) beginning_inventory_hc_adb_time
            ,NVL(b.recommendnum,0) recommendnum_hc_adb_time
            ,NVL(b.sell_num_low,0) sell_num_low_hc_adb_time
            ,NVL(b.sell_num_hight,0) sell_num_hight_hc_adb_time
            ,NVL(b.sell_num_avg_today,0) sell_num_avg_today_hc_adb_time
            ,NVL(b.change_amount,0) change_amount_hc_adb_time
            ,NVL(b.real_inventory,0) real_inventory_hc_adb_time
            ,COALESCE(b.material_replace_code,a.material_code) material_replace_code_hc_adb_time
            ,NVL(c.real_inventory,0) real_inventory_hc_adb_time_add_1
    FROM    sell_out a
    INNER JOIN alg_prd.ads_algo_material_recommend_check_df b
    ON      a.material_code = b.material_code
    AND     a.store_code = b.store_code
    AND     a.adb_time = SUBSTR(b.ds,1,8)
    AND     SUBSTR(b.ds,9,2) = '11'
    LEFT JOIN alg_prd.ads_algo_material_recommend_check_df c
    ON      a.material_code = c.material_code
    AND     a.store_code = c.store_code
    AND     TO_CHAR(DATEADD(TO_DATE(a.adb_time,'yyyymmdd'),1,'dd'),'yyyymmdd') = SUBSTR(c.ds,1,8)
    AND     SUBSTR(c.ds,9,2) = '11'
)
,today_qty AS 
(
    SELECT  st.store_code
            ,a.material_code
            ,busi_date
            ,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS qty
    FROM    alg_prd.dws_chain_scm_material_change_record_df a
    LEFT JOIN cmdm.dim_pub_store_basic AS st
    ON      a.shop_id = st.pos_store_id
    WHERE   a.ds = MAX_PT('alg_prd.dws_chain_scm_material_change_record_df')
    AND     st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    AND     change_type = 'REDUCE_SALE'
    AND     TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE('${today}','yyyymmdd'),-14,'dd')
    GROUP BY st.store_code
             ,a.material_code
             ,busi_date
)
,store_information AS 
(
    SELECT  store_code
            ,store_name
            ,pos_store_id AS shop_id
            ,sap_store_id
            ,code AS customer_code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = '${today}'
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = '${today}'
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = '${bizdate}'
)
,real_order_ AS 
(
    SELECT  a.customer_code
            ,b.sap_product_code material_code
            ,order_date
            ,CAST(SUM(NVL(b.real_ship_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS real_order
    FROM    (
                SELECT  order_code
                        ,customer_code
                        ,TO_CHAR(create_time,'yyyymmdd') AS order_date
                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                WHERE   ds = '${bizdate}'
                AND     hh = '23'
                AND     order_status IN ('finish','process')
            ) a
    INNER JOIN  (
                    SELECT  order_code
                            ,sap_product_code
                            ,NVL(real_ship_num,order_num) AS real_ship_num
                            ,unit_no
                    FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                    WHERE   ds = '${bizdate}'
                    AND     hh = '23'
                    AND     item_status IN ('ready','delivery','init','receipt')
                ) b
    ON      a.order_code = b.order_code
    INNER JOIN  (
                    SELECT  *
                    FROM    edw_prd.dws_itm_scm_material_unit_conversion_df
                    WHERE   ds = '${bizdate}'
                ) c
    ON      b.sap_product_code = c.material_code
    AND     b.unit_no = c.material_unit_code
    GROUP BY a.customer_code
             ,b.sap_product_code
             ,order_date
)
,real_order AS 
(
    SELECT  store_code
            ,material_code
            ,real_order
            ,order_date
    FROM    real_order_ real_order
    LEFT JOIN store_information
    ON      real_order.customer_code = store_information.customer_code
)
,order_freq AS 
(
    SELECT  store_code
            ,material_code
            ,date_str
            ,ROW_NUMBER() OVER (PARTITION BY store_code,material_code ORDER BY date_str ) AS pos
    FROM    (
                SELECT  st.store_code
                        ,material_code
                        ,TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date,'$[0]'),'yyyymmdd'),'yyyymmdd') date_str
                FROM    alg_prd.ads_scm_order_freq_conf_df a
                LEFT JOIN cmdm.dim_pub_store_basic AS st
                ON      a.pos_store_id = st.pos_store_id
                WHERE   st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                AND     SUBSTR(hs,1,8) >= TO_CHAR(DATE_SUB(TO_DATE('${today}','yyyymmdd'),30),'yyyymmdd')
                AND     SUBSTR(hs,9,2) = '11'
                AND     TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date,'$[0]'),'yyyymmdd'),'yyyymmdd') = SUBSTR(hs,1,8)
                GROUP BY st.store_code
                         ,material_code
                         ,TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date,'$[0]'),'yyyymmdd'),'yyyymmdd')
            ) t
)
,ontheway AS 
(
    SELECT  store_code
            ,material_code
            ,TO_CHAR(onthewaydate,'yyyymmdd') onthewaydate
            ,SUM(onthewaynum) onthewaynum
    FROM    alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
    WHERE   ds = MAX_PT('alg_prd.dws_stock_goods_ontheway_snapshot_hh_df')
    GROUP BY store_code
             ,material_code
             ,TO_CHAR(onthewaydate,'yyyymmdd')
)
,dish_off AS 
(
    SELECT  a.dish_code
            ,a.shop_id
            ,st.store_code
            ,a.detail_type
            ,a.status
            ,CASE   WHEN status IN (2,11,6) THEN '菜品下架完成'
                    WHEN status IN (21) THEN '菜品下架中'
            END dish_off_status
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
                        ,ROW_NUMBER() OVER (PARTITION BY shop_id,dish_code ORDER BY create_time DESC ) AS rn
                FROM    udi.src_ipms_wf_task_record_detail_di
                WHERE   ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
                AND     dr = 'N'
                AND     dish_code IS NOT NULL
                AND     dish_code <> ''
                AND     status IN (2,11,6,21)
                AND     detail_type IN ('SC23','21','08')
            ) AS a
    LEFT JOIN cmdm.dim_pub_store_basic AS st
    ON      a.shop_id = st.pos_store_id
    WHERE   rn = 1
    AND     st.store_code IS NOT NULL
    AND     st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    AND     create_time_dt > TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-14,'dd'),'yyyymmdd')
)
,material_code_dish_cnt AS 
(
    SELECT  a.store_code
            ,a.material_code
            ,CONCAT_WS(",",COLLECT_SET(b.dish_code)) dish_list
            ,SIZE(COLLECT_SET(b.dish_code)) AS dish_cnt
    FROM    base_1 a
    LEFT JOIN   (
                    SELECT  *
                    FROM    alg_prd.ads_alg_dish_bom
                    WHERE   ds = MAX_PT('alg_prd.ads_alg_dish_bom')
                ) b
    ON      a.material_code = b.material_code
    AND     a.store_code = b.store_code
    AND     a.dish_code != b.dish_code
    LEFT ANTI JOIN (
        SELECT split_part(txzt_text,',',2,2) AS dish_code 
        FROM (
            (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
            FROM alg_prd.src_forecast_blacklist_dish_type_df 
            WHERE ds = MAX_PT('alg_prd.src_forecast_blacklist_dish_type_df')))
    ) d on d.dish_code=a.dish_code
    LEFT ANTI JOIN (
        SELECT dish_code
        FROM alg_prd.dwd_dish_basck_classify_df a
        LEFT ANTI JOIN 
        (
            SELECT split_part(txzt_text,',',2,2) AS dish_code 
            FROM (
                (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                FROM alg_prd.src_forecast_special_dish_type_df 
                WHERE ds = MAX_PT('alg_prd.src_forecast_special_dish_type_df')))
        )b ON a.dish_code=b.dish_code
        WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
        AND category_id IN ('47','34','41','44','43','45','42')
        GROUP BY dish_code
    ) e ON e.dish_code=a.dish_code
    GROUP BY a.material_code
             ,a.store_code
)
,order_task AS 
(
    SELECT  store_code
            ,dish_code
            ,TO_CHAR(task_start_time,'yyyymmdd') task_start_dt
    FROM    edw_prd.dwd_trd_order_task_di
    WHERE   ds >= TO_CHAR(DATE_SUB(TO_DATE('${today}','yyyymmdd'),14),'yyyymmdd')
    GROUP BY store_code
             ,dish_code
             ,TO_CHAR(task_start_time,'yyyymmdd')
)
,dish_on AS 
(
    SELECT  a.dish_code
            ,a.shop_id
            ,st.store_code
            ,a.detail_type
            ,a.status
            ,CASE   WHEN status IN (2,11,6) THEN '菜品上架完成'
                    WHEN status IN (21) THEN '菜品上架中'
            END dish_on_status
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
                        ,ROW_NUMBER() OVER (PARTITION BY shop_id,dish_code ORDER BY create_time DESC ) AS rn
                FROM    udi.src_ipms_wf_task_record_detail_di
                WHERE   ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
                AND     dr = 'N'
                AND     dish_code IS NOT NULL
                AND     dish_code <> ''
                AND     status IN (2,11,6,21)
                AND     detail_type IN ('01','03','04','06','10','20','SC24')
            ) AS a
    LEFT JOIN cmdm.dim_pub_store_basic AS st
    ON      a.shop_id = st.pos_store_id
    WHERE   rn = 1
    AND     st.store_code IS NOT NULL
    AND     st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    AND     create_time_dt > TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-14,'dd'),'yyyymmdd')
)
,abc AS 
(
    SELECT  store_code
            ,material_code
    FROM    alg_prd.dwd_algo_material_grading_wi a
    LEFT JOIN cmdm.dim_pub_store_basic AS st
    ON      a.shop_id = st.pos_store_id
    WHERE   ws = MAX_PT('alg_prd.dwd_algo_material_grading_wi')
    AND     st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    AND     is_abc IN ('S','A')
    GROUP BY store_code
             ,material_code
)
,recommend_by_yy AS 
(
    SELECT  b.store_code
            ,b.material_code
            ,SUBSTR(hs,1,8) recommend_date
            ,SUM(NVL(a.recommend,0) * spec_proportion) AS base_recommend
    FROM    (
                SELECT  data_id
                        ,bussiness_type
                        ,source_code
                        ,status
                        ,version
                        ,IF(check_status = 2,'已核查','未核查') AS check_status
                        ,recommend
                        ,recommend_unit
                        ,deliver_date
                        ,primary_cause
                        ,secondary_cause
                        ,is_sell_out
                        ,notes
                        ,check_result
                        ,sheet_token
                        ,sheet_id
                        ,hs
                        ,type
                FROM    alg_prd.dwd_seal_stock_extract_check_df_transfer
                WHERE   SUBSTR(hs,1,8) >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-14,'dd'),'yyyymmdd')
                AND     (
                            SUBSTR(hs,9,2) = '17'
                            OR      SUBSTR(hs,9,2) = '10'
                )
                AND     check_status = '2'
                AND     type IN ('experiment02','experiment01','cutorder','vegetable')
                AND     status IN ('0','3')
            ) a
    LEFT JOIN   (
                    SELECT  *
                    FROM    alg_prd.ads_algo_material_recommend_check_df
                    WHERE   SUBSTR(ds,1,8) >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-14,'dd'),'yyyymmdd')
                ) b
    ON      a.data_id = b.data_id
    GROUP BY b.store_code
             ,b.material_code
             ,SUBSTR(hs,1,8)
)
,base_2 AS 
(
    SELECT  t1.*
            ,NVL(t3.real_order,0) real_order_order_date
            ,t3.order_date
            ,NVL(t4.qty,0) qty_adb_time
            ,t5.recommendnum recommendnum_order_date
            ,CASE   WHEN (NVL(t13.base_recommend,0) - NVL(t3.real_order,0)) > 0 THEN '门店减量'
                    WHEN (
                            NVL(t13.base_recommend,0) - NVL(t3.real_order,0)
                    ) < 0 THEN '门店加量'
                    ELSE '相等'
            END shop_order_type_new
            ,t5.final_date final_date_order_date
            ,NVL(t6.qty,0) qty_adb_time_add_1
            ,NVL(t7.onthewaynum,0) onthewaynum_adb_time
            ,t8.dish_off_status
            ,t9.dish_list
            ,NVL(t9.dish_cnt,0) dish_cnt
            ,t10.task_start_dt
            ,t11.dish_on_status
            ,IF(t12.store_code IS NOT NULL,1,0) is_sa
            ,NVL(t13.base_recommend,0) AS order_date_recommend_byyy
    FROM    (
                SELECT  *
                FROM    (
                            SELECT  a.*
                                    ,b.date_str
                                    ,ROW_NUMBER() OVER (PARTITION BY a.adb_time,a.dish_code,a.store_code,a.material_code ORDER BY b.date_str DESC ) AS rn
                            FROM    base_1 a
                            LEFT JOIN order_freq b
                            ON      a.store_code = b.store_code
                            AND     a.material_code = b.material_code
                            WHERE   a.adb_time_sub_2 >= b.date_str
                        ) t
                WHERE   rn = 1
            ) t1
    LEFT JOIN real_order t3
    ON      t1.store_code = t3.store_code
    AND     t1.material_code = t3.material_code
    AND     t1.date_str = t3.order_date
    LEFT JOIN today_qty t4
    ON      t1.store_code = t4.store_code
    AND     t1.material_code = t4.material_code
    AND     t1.adb_time = t4.busi_date
    LEFT JOIN alg_prd.ads_algo_material_recommend_check_df t5
    ON      t1.material_code = t5.material_code
    AND     t1.store_code = t5.store_code
    AND     t1.date_str = SUBSTR(t5.ds,1,8)
    AND     SUBSTR(t5.ds,9,2) = '11'
    LEFT JOIN today_qty t6
    ON      t1.store_code = t6.store_code
    AND     t1.material_code = t6.material_code
    AND     t1.adb_time_add_1 = t6.busi_date
    LEFT JOIN ontheway t7
    ON      t1.store_code = t7.store_code
    AND     t1.material_code = t7.material_code
    AND     t1.adb_time = t7.onthewaydate
    LEFT JOIN dish_off t8
    ON      t1.store_code = t8.store_code
    AND     t1.dish_code = t8.dish_code
    AND     t1.adb_time <= t8.create_time_dt
    LEFT JOIN material_code_dish_cnt t9
    ON      t1.store_code = t9.store_code
    AND     t1.material_code = t9.material_code
    LEFT JOIN order_task t10
    ON      t1.store_code = t10.store_code
    AND     t1.dish_code = t10.dish_code
    AND     t1.adb_time = t10.task_start_dt
    LEFT JOIN dish_on t11
    ON      t1.store_code = t11.store_code
    AND     t1.dish_code = t11.dish_code
    AND     TO_CHAR(DATEADD(TO_DATE(t1.adb_time,'yyyymmdd'),-3,'dd'),'yyyymmdd') <= t11.create_time_dt
    LEFT JOIN abc t12
    ON      t1.store_code = t12.store_code
    AND     t1.material_code = t12.material_code
    LEFT JOIN recommend_by_yy t13
    ON      t1.store_code = t13.store_code
    AND     t1.material_code = t13.material_code and t1.date_str=t13.recommend_date
)
,filter_base_1 AS 
(
    SELECT  *
    FROM    (
                SELECT  *
                        ,DENSE_RANK() OVER (PARTITION BY store_code,dish_code,adb_time,material_replace_code_hc_adb_time ORDER BY create_time DESC ) AS rn_1
                FROM    base_2 t1
            ) a
    WHERE   rn_1 = 1
)
,filter_base_2 AS 
(
    SELECT  *
    FROM    (
                SELECT  *
                        ,ROW_NUMBER() OVER (PARTITION BY store_code,dish_code,adb_time,material_replace_code_hc_adb_time 
                            ORDER BY order_date_recommend_byyy DESC ,real_inventory_hc_adb_time DESC ,recommendnum_hc_adb_time DESC ) AS rn_2
                FROM    filter_base_1 t1
            ) a
    WHERE   rn_2 = 1
)
,order_item AS 
(
    SELECT  d.sap_code -- sap门店编码
            ,d.short_name -- 门店简称
            ,d.customer_code -- 客户编码
            ,f.store_code -- 门店编码 
            ,f.store_name AS shopName -- 门店名称
            ,f.pos_store_id AS shopId -- pos门店id
            ,d.sap_product_code AS material_code -- 物料编码
            ,e.material_name -- 物料名称
            ,d.delivery_date -- 交货日期
            ,CAST(NVL(d.real_ship_num * e.unit_molecule / e.unit_denominator,0) AS DOUBLE) AS real_ship_num -- 在途数量
            ,e.material_base_unit_code AS onTheWayUnitCode -- 在途物料基本单位编码
            ,e.unit_name AS onTheWayUnit -- 在途物料基本单位名称
            ,d.receiver_time --收货日期
    FROM    (
                SELECT  c.sap_code -- sap门店编码
                        ,c.short_name -- 门店简称
                        ,a.customer_code -- 客户编码
                        ,b.sap_product_code -- 物料编码
                        ,a.delivery_date -- 交货日期
                        ,b.real_ship_num -- 实发数量
                        ,b.unit_no -- 物料开货单位编码
                        ,a.receiver_time
                FROM    (
                            SELECT  order_code -- 订单编码
                                    ,customer_code -- 顾客编码
                                    ,delivery_date -- 交货日期
                                    ,receiver_time
                                    ,order_status
                            FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                            WHERE   ds = ${today}
                            AND     hh = ${hour}
                            AND     TO_CHAR(receiver_time,'yyyymmdd') > TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-14,'dd'),'yyyymmdd')
                        ) a
                INNER JOIN  (
                                SELECT  order_code -- 订单编码
                                        ,sap_product_code -- 物料编码
                                        ,item_status -- 物料状态
                                        ,NVL(real_ship_num,order_num) AS real_ship_num -- 实收数量
                                        ,unit_no -- 物料开货单位编码
                                FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                                WHERE   ds = ${today}
                                AND     hh = ${hour}
                                AND     item_status NOT IN ('ready','delivery','init') -- 备货中、配送中、待处理
                            ) b
                ON      a.order_code = b.order_code
                INNER JOIN  (
                                SELECT  code -- 顾客编码
                                        ,sap_code -- sap门店编码
                                        ,short_name -- 门店简称
                                        ,level -- 门店级别
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = ${today}
                                AND     hh = ${hour}
                            ) c
                ON      a.customer_code = c.code
            ) d
    LEFT JOIN   (
                    SELECT  DISTINCT material_code -- 物料编码
                            ,material_name -- 物料名称
                            ,material_base_unit_code -- 物料基本单位
                            ,t2.unit_name -- 物料基本单位名称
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
                ) e
    ON      d.sap_product_code = e.material_code
    AND     d.unit_no = e.material_unit_code
    INNER JOIN  (
                    SELECT  pos_store_id -- pos门店id
                            ,store_code -- 门店编码
                            ,store_name -- 门店名称
                            ,sap_store_id -- sap门店id
                    FROM    cmdm.dim_pub_store_basic
                    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic ')
                ) f
    ON      d.sap_code = f.sap_store_id
)
,base_addcol_onthewaynum AS 
(
    SELECT  t1.*
            ,real_ship_num
    FROM    filter_base_2 t1
    LEFT JOIN   (
                    SELECT  t1.store_code
                            ,t1.material_code
                            ,NVL(SUM(real_ship_num),0) real_ship_num
                    FROM    filter_base_2 t1
                    LEFT JOIN order_item t2
                    ON      t1.store_code = t2.store_code
                    AND     t1.material_code = t2.material_code
                    AND     t1.adb_time_add_1 || '11' >= TO_CHAR(t2.receiver_time,'yyyymmddhh')
                    AND     t1.adb_time = TO_CHAR(t2.delivery_date,'yyyymmddhh')
                    GROUP BY t1.store_code
                             ,t1.material_code
                ) t2
    ON      t1.store_code = t2.store_code
    AND     t1.material_code = t2.material_code
)
,base_addcol_real_ship_num AS 
(
    SELECT  t1.*
            ,onthewaynum onthewaynum_date_str_adb_time
    FROM    base_addcol_onthewaynum t1
    LEFT JOIN   (
                    SELECT  t1.store_code
                            ,t1.material_code
                            ,NVL(SUM(t2.onthewaynum),0) onthewaynum
                    FROM    base_addcol_onthewaynum t1
                    LEFT JOIN ontheway t2
                    ON      t1.store_code = t2.store_code
                    AND     t1.material_code = t2.material_code
                    AND     t1.date_str > t2.onthewaydate
                    AND     t1.adb_time < t2.onthewaydate
                    GROUP BY t1.store_code
                             ,t1.material_code
                ) t2
    ON      t1.store_code = t2.store_code
    AND     t1.material_code = t2.material_code
)
,base_addcol_qty AS 
(
    SELECT  t1.*
            ,qty_final_date_adb_time
    FROM    base_addcol_real_ship_num t1
    LEFT JOIN   (
                    SELECT  t1.store_code
                            ,t1.material_code
                            ,SUM(t2.qty) AS qty_final_date_adb_time
                    FROM    base_addcol_real_ship_num t1
                    LEFT JOIN today_qty t2
                    ON      t1.store_code = t2.store_code
                    AND     t1.material_code = t2.material_code
                    AND     t1.final_date_order_date <= t2.busi_date
                    AND     t1.adb_time >= t2.busi_date
                    GROUP BY t1.store_code
                             ,t1.material_code
                ) t2
    ON      t1.store_code = t2.store_code
    AND     t1.material_code = t2.material_code
)
,other_data AS 
(
    SELECT  *
    FROM    (
                SELECT  *
                        ,ROW_NUMBER() OVER (PARTITION BY store_code,material_code ORDER BY order_data ASC ) AS rn
                FROM    alg_prd.ads_seal_stock_all_index_di
                WHERE   ds >= ${bizdate}
            ) 
    WHERE   rn = 1
)
,material_information AS 
    (SELECT 
        a.material_code,material_name,category_name,parent_category_name,category_id,parent_category_id,storage_mode_label
        ,b.material_base_unit_code,b.material_base_unit_name,'X' AS link_flag
    FROM 
        (SELECT 
            material_code,material_name,category_name,parent_category_name,category_id,parent_category_id,storage_mode_label
            ,ROW_NUMBER() OVER(PARTITION BY material_code ORDER BY material_name ) rn
        FROM 
            alg_prd.ads_jxc_material_grading_df
        WHERE ds = MAX_PT("alg_prd.ads_jxc_material_grading_df")
        ) a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code ,material_code ,unit_name AS material_base_unit_name  
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df a 
        LEFT JOIN 
            (SELECT 
                msehi AS unit_code ,MAX(mseht) AS unit_name 
            FROM udi.ods_caiwu_t006a_df 
            WHERE ds = MAX_PT('udi.ods_caiwu_t006a_df') AND spras = '1'
            GROUP BY msehi
            ) b 
        ON  a.material_base_unit_code = b.unit_code
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        GROUP BY 
            material_base_unit_code ,material_code ,unit_name 
        ) b  
    ON  a.material_code = b.material_code
    WHERE  a.rn = 1
    )
,base AS 
(
    SELECT  t1.*
            ,t2.parent_category_name
            ,t2.material_name
            ,t2.category_name
            ,t2.storage_mode_label
            ,TO_JSON(NAMED_STRUCT('order_date_recommend',t2.order_date_recommend)) other_json_col
    FROM    base_addcol_qty t1
    LEFT JOIN other_data t2
    ON      t1.store_code = t2.store_code
    AND     t1.material_code = t2.material_code
)
INSERT OVERWRITE alg_prd.dws_alg_jxc_sellout_sealstock_attribution_di PARTITION (ds = '${bizdate}')
SELECT  t1.adb_time -- 沽清日期
        ,t1.manager_region_name -- 大区经理
        ,t1.prov_name -- 省份
        ,t1.city_name2 AS city_name -- 城市
        ,t1.store_name -- 门店名称
        ,t1.store_code -- 门店编码
        ,t1.buss_status_descr -- 营业状态
        ,t1.dish_type_name1 -- 菜品大类
        ,t1.dish_type_name2 -- 菜品小类
        ,t1.dish_code -- 菜品编码
        ,t1.dish_name -- 菜品名称
        ,t1.employ_name -- 操作人
        ,t1.create_time -- 创建时间
        ,t1.cancle_time -- 取消时间
        ,t1.shop_close_pici -- 门店结束营业批次
        ,t1.igno_gongyinglian -- 是否剔除供应链逻辑
        ,t1.material_code -- 物料编码
        ,t3.material_name -- 物料名称
        ,t3.parent_category_name -- 物料分类
        ,t3.category_name -- 物料子类名称
        ,t3.storage_mode_label -- 存储模式标签
        ,t1.bus_open_date -- 营业时间
        ,t1.adb_time_sub_2 -- 沽清日期减2
        ,t1.adb_time_add_1 -- 沽清日期加1
        ,t1.beginning_inventory_hc_adb_time -- 期初库存_沽清日期
        ,t1.recommendnum_hc_adb_time -- 推荐数量_沽清日期
        ,t1.sell_num_low_hc_adb_time -- 低峰销售数量_沽清日期
        ,t1.sell_num_hight_hc_adb_time -- 高峰销售数量_沽清日期
        ,t1.sell_num_avg_today_hc_adb_time -- 参考销量_沽清日期
        ,t1.change_amount_hc_adb_time -- 盘亏数量_沽清日期
        ,t1.real_inventory_hc_adb_time -- 实时库存_沽清日期
        ,t1.material_replace_code_hc_adb_time -- 物料集编码
        ,t1.real_inventory_hc_adb_time_add_1 -- 实时库存_沽清日期加1
        ,t1.date_str -- 最近开货日
        ,t1.real_order_order_date -- 开货量_最近开货日
        ,t1.qty_adb_time -- 实际销量_沽清日期
        ,t1.recommendnum_order_date -- 推荐数量_最近开货日
        ,t1.shop_order_type_new AS shop_order_type -- 店铺订单类型
        ,t1.final_date_order_date -- 实际可用日期_最近开货日
        ,t1.qty_adb_time_add_1 -- 实际销量_沽清日期加1
        ,t1.onthewaynum_adb_time -- 在途库存_沽清日期
        ,t1.dish_off_status -- 菜品下架状态(沽清日后7天)
        ,t1.dish_list -- 物料对应其他菜品列表
        ,t1.dish_cnt -- 物料对应其他菜品数量
        ,t1.task_start_dt -- 促销活动日期
        ,t1.dish_on_status -- 菜品上架状态(沽清日前3天)
        ,t1.is_sa -- 是否SA品
        ,t1.real_ship_num -- 交货日为沽清日且次日11点前收货数量
        ,t1.qty_final_date_adb_time -- 实际可用日到沽清日到实际销量
        ,t1.onthewaynum_date_str_adb_time
        ,t1.order_date_recommend_byyy -- 订货日运营推荐量
        ,other_json_col
        ,0
FROM    base t1
LEFT JOIN other_data t2
ON      t1.store_code = t2.store_code
AND     t1.material_code = t2.material_code
LEFT JOIN material_information t3 ON  t1.material_code = t3.material_code
;
-- SELECT * FROM alg_prd_dev.dws_alg_jxc_sellout_sealstock_attribution_di
-- WHERE ds=MAX_PT('alg_prd_dev.dws_alg_jxc_sellout_sealstock_attribution_di')
-- DROP TABLE alg_prd_dev.dws_alg_jxc_sellout_sealstock_attribution_di;
-- CREATE TABLE alg_prd_dev.dws_alg_jxc_sellout_sealstock_attribution_di (
--     adb_time STRING COMMENT '沽清日期',
--     manager_region_name STRING COMMENT '大区经理',
--     prov_name STRING COMMENT '省份',
--     city_name STRING COMMENT '城市',
--     store_name STRING COMMENT '门店名称',
--     store_code STRING COMMENT '门店编码',
--     buss_status_descr STRING COMMENT '营业状态',
--     dish_type_name1 STRING COMMENT '菜品大类',
--     dish_type_name2 STRING COMMENT '菜品小类',
--     dish_code STRING COMMENT '菜品编码',
--     dish_name STRING COMMENT '菜品名称',
--     employ_name STRING COMMENT '操作人',
--     create_time STRING COMMENT '创建时间',
--     cancle_time STRING COMMENT '取消时间',
--     shop_close_pici STRING COMMENT '门店结束营业批次',
--     igno_gongyinglian STRING COMMENT '是否剔除供应链逻辑',
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     parent_category_name STRING COMMENT '物料分类',
--     category_name STRING COMMENT '物料子类名称',
--     storage_mode_label STRING COMMENT '存储模式标签',
--     bus_open_date STRING COMMENT '营业时间',
--     adb_time_sub_2 STRING COMMENT '沽清日期减2',
--     adb_time_add_1 STRING COMMENT '沽清日期加1',
--     beginning_inventory_hc_adb_time DOUBLE COMMENT '期初库存_沽清日期',
--     recommendnum_hc_adb_time DOUBLE COMMENT '推荐数量_沽清日期',
--     sell_num_low_hc_adb_time DOUBLE COMMENT '低峰销售数量_沽清日期',
--     sell_num_hight_hc_adb_time DOUBLE COMMENT '高峰销售数量_沽清日期',
--     sell_num_avg_today_hc_adb_time DOUBLE COMMENT '参考销量_沽清日期',
--     change_amount_hc_adb_time DOUBLE COMMENT '盘亏数量_沽清日期',
--     real_inventory_hc_adb_time DOUBLE COMMENT '实时库存_沽清日期',
--     material_replace_code_hc_adb_time STRING COMMENT '物料集编码',
--     real_inventory_hc_adb_time_add_1 DOUBLE COMMENT '实时库存_沽清日期加1',
--     date_str STRING COMMENT '最近开货日',
--     real_order_order_date STRING COMMENT '开货量_最近开货日',
--     qty_adb_time DOUBLE COMMENT '实际销量_沽清日期',
--     recommendnum_order_date DOUBLE COMMENT '推荐数量_最近开货日',
--     shop_order_type STRING COMMENT '店铺订单类型',
--     final_date_order_date STRING COMMENT '实际可用日期_最近开货日',
--     qty_adb_time_add_1 DOUBLE COMMENT '实际销量_沽清日期加1',
--     onthewaynum_adb_time DOUBLE COMMENT '在途库存_沽清日期',
--     dish_off_status STRING COMMENT '菜品下架状态(沽清日后7天)',
--     dish_list STRING COMMENT '物料对应其他菜品列表',
--     dish_cnt BIGINT COMMENT '物料对应其他菜品数量',
--     task_start_dt STRING COMMENT '促销活动日期',
--     dish_on_status STRING COMMENT '菜品上架状态(沽清日前3天)',
--     is_sa STRING COMMENT '是否SA品',
--     real_ship_num DOUBLE COMMENT '交货日为沽清日且次日11点前收货数量',
--     qty_final_date_adb_time DOUBLE COMMENT '实际可用日到沽清日到实际销量',
--     onthewaynum_date_str_adb_time DOUBLE COMMENT '在途库存_最近开货日到沽清日'
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC;

