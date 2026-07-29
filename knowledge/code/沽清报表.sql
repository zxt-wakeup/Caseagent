--odps sql 
--********************************************************************--
--创建时间:2025-06-03 07:03:01
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;




with today_qty as (
    SELECT 
        st.store_code,a.material_code,busi_date,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS qty
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a
    LEFT JOIN cmdm.dim_pub_store_basic AS st on a.shop_id=st.pos_store_id
    WHERE a.ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df') and st.ds= MAX_PT('cmdm.dim_pub_store_basic')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE('${today}','yyyymmdd'),-14,'dd')
    and store_code='115407' and material_code='4042140' 
    GROUP BY 
        st.store_code,a.material_code,busi_date
)

SELECT * 
FROM today_qty t1 
WHERE 
store_code='115407' and material_code='4042140' 


SELECT 
    shop_id,material_code,material_base_unit_code,'add' AS type
    ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
FROM udi.src_chain_scm_material_change_record_hi a 
LEFT JOIN 
    (SELECT 
        material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df
    WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) b 
ON a.material_code = b.material AND a.material_unit_code = b.material_unit
WHERE ds >='${today-14}'
AND change_type = 'ADD_ORDER_GOODS'
AND change_time                             
BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
AND CONCAT(TO_CHAR(TO_DATE('${today-6}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')


SELECT 
    TO_CHAR(change_time,'yyyymmdd') ds,shop_code,material_code
    ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today 
FROM udi.src_chain_scm_material_change_record_hi a 
LEFT JOIN 
    (SELECT 
        material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df
    WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) b 
ON a.material_code = b.material AND a.material_unit_code = b.material_unit
WHERE ds >='${today-14}' 
AND change_type = 'ADD_ORDER_GOODS'
GROUP BY shop_code,material_code,TO_CHAR(change_time,'yyyymmdd')



with sell_out as 
(
    SELECT 
        a.adb_time,
        TO_CHAR(DATEADD(TO_DATE(a.adb_time,'yyyymmdd'),-2,'dd'),'yyyymmdd')  adb_time_2,
        a.manager_region_name,
        a.prov_name,
        a.city_name,
        a.store_name,
        a.store_code,
        a.buss_status_descr,
        a.dish_type_name1,
        a.dish_type_name2,
        a.dish_code,
        a.dish_name,
        a.employ_name,
        a.create_time,
        a.cancle_time,
        a.shop_close_pici,
        a.igno_gongyinglian,
        a.material_code,
        a.material_name,
        a.parent_category_name,
        a.category_name,
        a.storage_mode_label,
        a.order_data,
        a.order_date_recommend,
        a.order_date_recommend_byyy,
        a.order_date_real_order,
        a.shop_order_type,
        a.real_inventory,
        a.sell_num_low,
        a.sell_num_hight,
        a.trans_inventory_all_real,
        a.trans_inventory_today,
        a.reduce_last1,
        a.reduce_last1_sellout_time,
        a.real_inventory_sellout_time
        ,b.beginning_inventory beginning_inventory_hc_adb_time
        ,b.recommendnum recommendnum_hc_adb_time
        ,b.sell_num_low sell_num_low_hc_adb_time
        ,b.sell_num_hight sell_num_hight_hc_adb_time
        ,b.sell_num_avg_today sell_num_avg_today_hc_adb_time
        ,b.change_amount change_amount_hc_adb_time
        ,b.real_inventory real_inventory_hc_adb_time
        ,COALESCE(b.material_replace_code,a.material_code) material_replace_code_hc_adb_time
    FROM 
    ( 
        SELECT 
            *,ROW_NUMBER() OVER (PARTITION BY a.adb_time,a.dish_code,a.store_code,a.material_code ORDER BY create_time desc) AS rn
        FROM alg_prd.ads_sellout_sealstock_index_di a
        WHERE 
            ds >= TO_CHAR(DATEADD(TO_DATE('20250619','yyyymmdd'),-8,'dd'), 'yyyymmdd') 
            AND igno_gongyinglian='不剔除' and shop_order_type!='无推荐' 
            and dish_code='90001344' and store_name='东莞八店' and adb_time='20250613'
    ) a 
    INNER JOIN alg_prd.ads_algo_material_recommend_check_df b 
    ON a.material_code = b.material_code AND a.store_code = b.store_code AND a.adb_time = substr(b.ds, 1, 8)
    and substr(b.ds, 9, 2) = '11'
    WHERE rn=1
)
,today_qty as (
    SELECT 
        st.store_code,a.material_code,busi_date,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS qty
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a
    LEFT JOIN cmdm.dim_pub_store_basic AS st on a.shop_id=st.pos_store_id
    WHERE a.ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df') and st.ds= MAX_PT('cmdm.dim_pub_store_basic')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE('20250619','yyyymmdd'),-14,'dd')
    GROUP BY 
        st.store_code,a.material_code,busi_date
    )
,store_information AS 
    (SELECT  
        store_code,store_name,pos_store_id AS shop_id,sap_store_id,code AS customer_code
    FROM  
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   ds = '20250619'
        AND hh = (SELECT  MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '20250619') 
        ) b
    ON a.sap_store_id = sap_code
    WHERE ds = '20250618'
    )
,real_order_ AS 
    (SELECT 
        a.customer_code,b.sap_product_code material_code,order_date
        ,cast(sum(nvl(b.real_ship_num*c.unit_molecule/c.unit_denominator,0))AS DOUBLE) as real_order         
    FROM 
        (SELECT  
            order_code,customer_code,TO_CHAR(create_time,'yyyymmdd') AS order_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '20250618' AND hh = '23'
        AND order_status IN ('finish','process')
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '20250618' AND hh = '23'
        AND item_status IN ('ready','delivery','init','receipt')
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN 
        (SELECT * FROM edw_prd.dws_itm_scm_material_unit_conversion_df WHERE ds = '20250618') c 
    ON b.sap_product_code = c.material_code AND b.unit_no = c.material_unit_code
    GROUP BY 
        a.customer_code,b.sap_product_code,order_date 
    )
,real_order as (
    SELECT 
    store_code,material_code,real_order,order_date
    FROM real_order_ real_order
    LEFT JOIN store_information 
    ON real_order.customer_code = store_information.customer_code
)
,order_freq as (
    SELECT 
    store_code,
    material_code,
    date_str,
    ROW_NUMBER() OVER(PARTITION BY store_code,material_code ORDER BY date_str) AS pos
    FROM 
    (
        SELECT 
            st.store_code,
            material_code,
            TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),'yyyymmdd')  date_str
            FROM 
            alg_prd.ads_scm_order_freq_conf_df a
            LEFT JOIN cmdm.dim_pub_store_basic AS st 
            on a.pos_store_id=st.pos_store_id
        WHERE  st.ds= MAX_PT('cmdm.dim_pub_store_basic')
            and SUBSTR(hs,1,8) >= TO_CHAR(DATE_SUB(TO_DATE('20250619', 'yyyymmdd'), 30), 'yyyymmdd')  and SUBSTR(hs,9,2)='11'
            and TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),'yyyymmdd')=SUBSTR(hs,1,8) 
        GROUP BY st.store_code,
            material_code,
            TO_CHAR(TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),'yyyymmdd')
    )t
)       
,base_ as (
    SELECT 
        t1.*,
        t2.date_str,
        nvl(t3.real_order,0) real_order_order_date,t3.order_date,nvl(t4.qty,0) qty_adb_time,t5.recommendnum recommendnum_order_date,
        case when (nvl(t5.recommendnum,0) - nvl(t3.real_order,0)) > 0 THEN '门店减量'
            when (nvl(t5.recommendnum,0) - nvl(t3.real_order,0)) < 0 THEN '门店加量'
        ELSE '相等' END shop_order_type_new,
        t5.final_date final_date_order_date
    FROM 
    sell_out t1
    LEFT JOIN 
    (
        SELECT 
        *
        FROM (
            SELECT a.*,b.date_str,
                ROW_NUMBER() OVER (PARTITION BY a.adb_time,a.dish_code,a.store_code,a.material_code ORDER BY b.date_str desc) AS rn
            FROM sell_out a 
            LEFT JOIN order_freq b 
            ON a.store_code = b.store_code AND a.material_code = b.material_code
            where a.adb_time_2>=b.date_str
        )t 
        where rn=1
    ) t2 ON t1.store_code=t2.store_code AND t1.material_code=t2.material_code
    LEFT JOIN real_order t3 ON t1.store_code=t3.store_code AND t1.material_code=t3.material_code and t2.date_str=t3.order_date
    LEFT JOIN today_qty t4 ON t1.store_code=t4.store_code AND t1.material_code=t4.material_code and t1.adb_time=t4.busi_date
    LEFT JOIN alg_prd.ads_algo_material_recommend_check_df t5 
    ON t1.material_code = t5.material_code AND t1.store_code = t5.store_code AND t2.date_str = substr(t5.ds, 1, 8)
    and substr(t5.ds, 9, 2) = '11'
)
,filter_base_1 as (
    SELECT *
    FROM 
    (
        SELECT 
            *,
            DENSE_RANK() OVER (PARTITION BY store_code,dish_code,adb_time,material_replace_code_hc_adb_time ORDER BY create_time DESC ) AS rn_1
        FROM base_ t1
    )a 
    WHERE rn_1=1
)
,filter_base_2 as (
    SELECT *
    FROM 
    (
        SELECT 
            *,
            ROW_NUMBER() OVER (PARTITION BY store_code,dish_code,adb_time,material_replace_code_hc_adb_time ORDER BY real_inventory_hc_adb_time DESC ) AS rn_2
        FROM filter_base_1 t1
    )a 
    WHERE rn_2=1
)
,base as (
    SELECT * 
    FROM filter_base_2
)
,reason_1 as (
    select adb_time,store_code,material_code,dish_code
    from base
    where DATEDIFF(TO_DATE(cancle_time,'yyyy-mm-dd hh:mi:ss'),TO_DATE(create_time,'yyyy-mm-dd hh:mi:ss'),'mi')<=15
    GROUP BY adb_time,store_code,material_code,dish_code
)
,reason_2 as (
    WITH dish_off AS (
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
            AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('20250619','yyyymmdd'),-14,'dd'),'yyyymmdd')
    )
    ,material_code_dish_cnt as (
        SELECT a.store_code,a.material_code,COLLECT_SET(b.dish_code) dish_list,SIZE(COLLECT_SET(b.dish_code)) AS dish_cnt
        FROM base a
        LEFT JOIN (
            select * from alg_prd.ads_alg_dish_bom
            where ds = MAX_PT('alg_prd.ads_alg_dish_bom')
            ) b
            ON a.material_code = b.material_code 
                AND a.store_code=b.store_code AND a.dish_code!=b.dish_code
        GROUP BY a.material_code,a.store_code
        HAVING dish_cnt=0
    )
    SELECT 
        t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1 
    INNER JOIN dish_off t2 ON t1.store_code=t2.store_code AND t1.dish_code=t2.dish_code AND t1.adb_time<=t2.create_time_dt
    INNER JOIN material_code_dish_cnt t3 ON t1.store_code=t3.store_code AND t1.material_code=t3.material_code 
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_3 as (
    SELECT t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1 
    INNER JOIN alg_prd.src_feishu_sellout_sealstock_attribution_config_df t2 
    ON t1.dish_code = t2.dish_code
    WHERE t2.ds=MAX_PT('alg_prd.src_feishu_sellout_sealstock_attribution_config_df')
        and t2.type_name='门店菜品替换'
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_4 as (
    SELECT t1.adb_time,t1.store_code,t1.dish_code
    FROM 
    base t1 
    INNER JOIN 
    edw_prd.dwd_trd_order_task_di t2
    ON t1.store_code=t2.store_code AND t1.dish_code=t2.dish_code and t1.adb_time=TO_CHAR(t2.task_start_time,'yyyymmdd')
    WHERE t2.ds>=TO_CHAR(DATE_SUB(TO_DATE('20250619', 'yyyymmdd'), 14), 'yyyymmdd')
    GROUP BY t1.adb_time,t1.store_code,t1.dish_code
)
,reason_5 as (
    SELECT t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1 
    INNER JOIN alg_prd.src_feishu_sellout_sealstock_attribution_config_df t2 
    ON t1.dish_code = t2.dish_code
    WHERE t2.ds=MAX_PT('alg_prd.src_feishu_sellout_sealstock_attribution_config_df')
        and t2.type_name='日清菜品'
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_6 as (
    with dish_on as (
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
            AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('20250619','yyyymmdd'),-14,'dd'),'yyyymmdd')
    )
    SELECT 
        t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1
    INNER JOIN dish_on t2 ON t1.store_code=t2.store_code AND t1.dish_code=t2.dish_code AND TO_CHAR(DATEADD(TO_DATE(t1.adb_time,'yyyymmdd'),-3,'dd'),'yyyymmdd')<t2.create_time_dt
    WHERE t1.sell_num_low_hc_adb_time=0 and t1.sell_num_hight_hc_adb_time=0
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_7 as (
    WITH ontheway as (
        SELECT t1.store_code,t1.material_code,sum(t2.onthewaynum) AS onthewaynum
        FROM base t1
        INNER JOIN
            (
                SELECT store_code,material_code,TO_CHAR(onthewaydate,'yyyymmdd') onthewaydate,onthewaynum,ds
                FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df 
                WHERE ds=MAX_PT('alg_prd.dws_stock_goods_ontheway_snapshot_hh_df')
            )t2 
        ON t1.store_code=t2.store_code AND t1.material_code=t2.material_code 
            and t1.date_str>t2.onthewaydate AND t1.adb_time<t2.onthewaydate
        GROUP BY t1.store_code,t1.material_code
    )
    SELECT 
    t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM 
    base t1 
    LEFT JOIN 
    (
        SELECT 
            t1.store_code,
            t1.material_code,
            SUM(t2.qty) AS qty
        FROM base t1
        LEFT JOIN today_qty t2 
        ON t1.store_code=t2.store_code AND t1.material_code=t2.material_code and t1.final_date_order_date<=t2.busi_date AND t1.adb_time>=t2.busi_date
        GROUP BY t1.store_code,t1.material_code
    )t2 ON t1.store_code=t2.store_code AND t1.material_code=t2.material_code
    LEFT JOIN ontheway t3 ON t1.store_code=t3.store_code AND t1.material_code=t3.material_code
    WHERE (
            (t1.real_order_order_date > t2.qty and t1.real_order_order_date > t1.sell_num_avg_today_hc_adb_time) 
            OR  ((t1.real_inventory_hc_adb_time+nvl(t3.onthewaynum,0))>t2.qty AND (t1.real_inventory_hc_adb_time +nvl(t3.onthewaynum,0))>t1.sell_num_avg_today_hc_adb_time)
        )
        OR (DATEDIFF(TO_DATE(cancle_time,'yyyy-mm-dd hh:mi:ss'),TO_DATE(create_time,'yyyy-mm-dd hh:mi:ss'),'mi')>=15
            AND HOUR(cancle_time)>=9 and HOUR(cancle_time)<=21 )
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_8 as (
    SELECT 
        t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1
    WHERE t1.shop_order_type_new='门店减量'
      AND (t1.beginning_inventory_hc_adb_time + t1.recommendnum_hc_adb_time) > t1.qty_adb_time 
      AND (t1.beginning_inventory_hc_adb_time + t1.real_order_order_date) <= t1.qty_adb_time
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_9 as (
    SELECT 
        t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1
    LEFT JOIN today_qty t2 
    ON t1.store_code=t2.store_code AND t1.material_code=t2.material_code and t1.date_str<=t2.busi_date AND t1.adb_time>=t2.busi_date
    LEFT JOIN alg_prd.ads_algo_material_recommend_check_df t3 
    ON t1.material_code = t3.material_code AND t1.store_code = t3.store_code AND t2.busi_date = substr(t3.ds, 1, 8) and substr(t3.ds, 9, 2) = '11'
    WHERE (1.5 * t3.sell_num_hight) < t2.qty OR  t3.max_qty < t2.qty 
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_10 as (
    SELECT t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM 
    base t1
    WHERE TO_CHAR(DATE_SUB(TO_DATE(t1.adb_time, 'yyyymmdd'), 15), 'yyyymmdd')>= t1.date_str
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_11 as (
    SELECT 
        t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1
    LEFT JOIN today_qty t2 
    ON t1.store_code=t2.store_code AND t1.material_code=t2.material_code and t1.date_str<=t2.busi_date AND t1.adb_time>=t2.busi_date
    LEFT JOIN alg_prd.ads_algo_material_recommend_check_df t3 
    ON t1.material_code = t3.material_code AND t1.store_code = t3.store_code AND t2.busi_date = substr(t3.ds, 1, 8) and substr(t3.ds, 9, 2) = '11'
    WHERE t3.change_amount<0 and t3.change_amount > (t3.sell_num_avg_today-t2.qty)
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,reason_12 as (
    with abc as (
    SELECT store_code,material_code
    FROM alg_prd.dwd_algo_material_grading_wi a 
    LEFT JOIN cmdm.dim_pub_store_basic AS st 
    on a.shop_id=st.pos_store_id
    WHERE ws=MAX_PT('alg_prd.dwd_algo_material_grading_wi') AND st.ds= MAX_PT('cmdm.dim_pub_store_basic')
        AND is_abc in ('S','A')
    GROUP BY store_code,material_code
    )
    SELECT 
        t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
    FROM base t1
    LEFT ANTI JOIN abc t2 ON t1.store_code=t2.store_code AND t1.material_code=t2.material_code
    WHERE HOUR(create_time)<20 and (HOUR(cancle_time)<HOUR(create_time))
        and ABS((t1.qty_adb_time-t1.sell_num_avg_today_hc_adb_time)/t1.sell_num_avg_today_hc_adb_time) < 0.1
    GROUP BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code
)
,result as (
    SELECT 
        t1.adb_time,
        manager_region_name,
        prov_name,
        city_name,
        store_name,
        t1.store_code,
        buss_status_descr,
        dish_type_name1,
        dish_type_name2,
        t1.dish_code,
        dish_name,
        employ_name,
        create_time,
        cancle_time,
        shop_close_pici,
        igno_gongyinglian,
        t1.material_code,
        material_name,
        parent_category_name,
        category_name,
        storage_mode_label,
        order_data,
        order_date_recommend,
        order_date_recommend_byyy,
        order_date_real_order,
        shop_order_type,
        real_inventory,
        sell_num_low,
        sell_num_hight,
        trans_inventory_all_real,
        trans_inventory_today,
        reduce_last1,
        reduce_last1_sellout_time,
        real_inventory_sellout_time,
        beginning_inventory_hc_adb_time,
        recommendnum_hc_adb_time,
        sell_num_low_hc_adb_time,
        sell_num_hight_hc_adb_time,
        sell_num_avg_today_hc_adb_time,
        change_amount_hc_adb_time,
        real_inventory_hc_adb_time,
        date_str,
        real_order_order_date,
        qty_adb_time,
        recommendnum_order_date,
        shop_order_type_new,
        final_date_order_date,
        CASE WHEN reason_1.store_code IS NOT NULL THEN '门店问题-门店误操作'
            WHEN reason_2.store_code IS NOT NULL THEN '售完下架-售完下架'
            WHEN reason_3.store_code IS NOT NULL THEN '门店问题-菜品替换'
            WHEN reason_4.store_code IS NOT NULL THEN '其他-公司促销活动'
            WHEN reason_5.store_code IS NOT NULL THEN '日清菜品-日清菜品'
            WHEN reason_6.store_code IS NOT NULL THEN '门店问题-延迟上架'
            WHEN reason_7.store_code IS NOT NULL THEN '门店问题-备菜计划不足'
            WHEN reason_8.store_code IS NOT NULL THEN '门店问题-门店减量'
            WHEN reason_9.store_code IS NOT NULL THEN '正向销售波动-正向销售波动'
            WHEN reason_10.store_code IS NOT NULL THEN '门店问题-门店漏开'
            WHEN reason_11.store_code IS NOT NULL THEN '门店问题-库存问题'
            WHEN reason_12.store_code IS NOT NULL THEN '其他-低销品控制损耗'
        ELSE '其他'
        END AS reason,
        material_replace_code_hc_adb_time
    FROM 
        base t1 
    LEFT JOIN reason_1 ON t1.store_code = reason_1.store_code AND t1.material_code = reason_1.material_code AND t1.adb_time=reason_1.adb_time AND t1.dish_code=reason_1.dish_code
    LEFT JOIN reason_2 ON t1.store_code = reason_2.store_code AND t1.material_code = reason_2.material_code AND t1.adb_time=reason_2.adb_time AND t1.dish_code=reason_2.dish_code
    LEFT JOIN reason_3 ON t1.store_code = reason_3.store_code AND t1.material_code = reason_3.material_code AND t1.adb_time=reason_3.adb_time AND t1.dish_code=reason_3.dish_code
    LEFT JOIN reason_4 ON t1.store_code = reason_4.store_code AND t1.dish_code = reason_4.dish_code AND t1.adb_time=reason_4.adb_time AND t1.dish_code=reason_4.dish_code
    LEFT JOIN reason_5 ON t1.store_code = reason_5.store_code AND t1.material_code = reason_5.material_code AND t1.adb_time=reason_5.adb_time AND t1.dish_code=reason_5.dish_code
    LEFT JOIN reason_6 ON t1.store_code = reason_6.store_code AND t1.material_code = reason_6.material_code AND t1.adb_time=reason_6.adb_time AND t1.dish_code=reason_6.dish_code
    LEFT JOIN reason_7 ON t1.store_code = reason_7.store_code AND t1.material_code = reason_7.material_code AND t1.adb_time=reason_7.adb_time AND t1.dish_code=reason_7.dish_code
    LEFT JOIN reason_8 ON t1.store_code = reason_8.store_code AND t1.material_code = reason_8.material_code AND t1.adb_time=reason_8.adb_time AND t1.dish_code=reason_8.dish_code
    LEFT JOIN reason_9 ON t1.store_code = reason_9.store_code AND t1.material_code = reason_9.material_code AND t1.adb_time=reason_9.adb_time AND t1.dish_code=reason_9.dish_code
    LEFT JOIN reason_10 ON t1.store_code = reason_10.store_code AND t1.material_code = reason_10.material_code AND t1.adb_time=reason_10.adb_time AND t1.dish_code=reason_10.dish_code
    LEFT JOIN reason_11 ON t1.store_code = reason_11.store_code AND t1.material_code = reason_11.material_code AND t1.adb_time=reason_11.adb_time AND t1.dish_code=reason_11.dish_code
    LEFT JOIN reason_12 ON t1.store_code = reason_12.store_code AND t1.material_code = reason_12.material_code AND t1.adb_time=reason_12.adb_time AND t1.dish_code=reason_12.dish_code
)
SELECT * from result