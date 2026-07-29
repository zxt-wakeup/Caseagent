

WITH 
dws_chain_scm_material_record_df_view as (
WITH replace_material AS (
    SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
),
loss AS (
    SELECT material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
    FROM udi.ods_chain_pro_dish_loss_record_df
    WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
        AND loss_rate > 0
        AND dr = 'N'
    GROUP BY material_code
),
material_change_base AS (
    SELECT a.shop_id,
        a.material_code,
        a.material_unit,
        a.material_unit_code,
        change_type,
        IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
        TO_CHAR(change_time, 'yyyymmdd'),
        TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
        ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
    ON b.ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
        AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT pos_store_id, material_code, 'X' AS flag
                FROM argo_2.dwd_dish_status_df
               WHERE ds = MAX_PT("argo_2.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY pos_store_id, material_code
    ) c
    ON c.pos_store_id = a.shop_id
        AND c.material_code = a.material_code
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
        AND a.change_time >= TO_DATE('${today_42}', 'yyyymmdd')
        -- AND NOT EXISTS
        --     (SELECT 1
        --                 FROM (SELECT pos_store_id,
        --                             dish_code,
        --                             SUM(IF(is_sale = 'Y' AND is_delete = 'N', 1, 0)) AS dish_status
        --                         FROM cmdm.dim_itm_dish
        --                     WHERE ds = MAX_PT("cmdm.dim_itm_dish")
        --                     GROUP BY pos_store_id, dish_code
        --                     union 
        --                     select shop_id as pos_store_id,dish_code,
        --                         sum(if(eff_status=1 and state=1,1,0)) as dish_status
        --                     from argo_2.ads_yc_store_dish_df
        --                     where ds = max_pt('argo_2.ads_yc_store_dish_df')
        --                     group by shop_id,dish_code
        --                     ) d
        --             WHERE dish_status = 0
        --                 AND a.shop_id = d.pos_store_id
        --                 AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
        --                                         ',',
        --                                         1),
        --                         'xxxx') = d.dish_code)
    GROUP BY a.shop_id,
        a.material_code,
        a.material_unit,
        a.material_unit_code,
        change_type,
        IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd'))
),
material_change AS (
    SELECT 
        a.shop_id,d.store_name AS shop_name,a.material_code,a.material_unit AS material_unit,a.material_unit_code,a.change_type
        ,c.material_replace_code,a.busi_date,a.change_amount,c.conversion_scale
    FROM material_change_base a 
    LEFT JOIN loss
    ON a.material_code = loss.material_code
    LEFT JOIN replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN (
        SELECT pos_store_id,store_name
        FROM argo_2.ads_algo_gyl_base_organization_day_df 
        WHERE ds = MAX_PT ('argo_2.ads_algo_gyl_base_organization_day_df')
    ) d 
    ON a.shop_id = d.pos_store_id
)

-- 非替换物理集物料
SELECT 
    UUID(),shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
    ,busi_date,change_type,change_amount
    ,'1' AS is_type
FROM material_change
WHERE NVL(material_replace_code,'X') = 'X'
UNION ALL 
-- 替换物料集物料
SELECT 
    UUID(),a.shop_id,a.shop_name,b.material_code,b.sap_unit_name AS material_base_unit_name,b.sap_unit_code AS material_base_unit_code,a.material_replace_code
    ,a.busi_date,a.change_type
    ,ROUND(a.change_amount / b.conversion_scale,2) AS change_amount
    ,'2' AS is_type
FROM (
    SELECT 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
        ,SUM(NVL(a.change_amount*a.conversion_scale,0)) AS change_amount
    FROM material_change a 
    WHERE NVL(a.material_replace_code,'X') <> 'X'
    GROUP BY 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
) a 
LEFT JOIN replace_material b  
ON a.material_replace_code = b.material_replace_code
LEFT JOIN loss
ON b.material_code = loss.material_code
UNION ALL 
-- 单物料
SELECT 
    UUID(),shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
    ,busi_date,change_type,change_amount
    ,'3' AS is_type
FROM material_change
WHERE NVL(material_replace_code,'X') <> 'X'


)

-- select *
-- from dws_chain_scm_material_record_df_view
-- where shop_id = '468B36AE681C7692000163E32A492014'
-- and material_code='3720471'

,







--新增需修正节假日逻辑
holiday_base AS (
    SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS busi_date,
            TO_DATE(REPLACE(SUBSTR(use_date,1,10),'-',''), 'yyyymmdd') AS holiday_dt,
            NVL(festival_holiday,'') AS festival_holiday,
            date_attribute
    FROM argo_2.ads_alg_ieos_marketing_calendar_df
    WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
        AND date_attribute = 1
        AND NVL(festival_holiday,'') <> ''
),
holiday_grp AS (
    SELECT busi_date,
            holiday_dt,
            festival_holiday,
            date_attribute,
            DATEADD(holiday_dt, -ROW_NUMBER() OVER (ORDER BY holiday_dt), 'dd') AS grp_key
    FROM holiday_base
),
holiday_span AS (
    SELECT busi_date,
            festival_holiday,
            date_attribute,
            COUNT(1) OVER (PARTITION BY grp_key) AS holiday_span_days
    FROM holiday_grp
),
calendar_dim AS (
    SELECT busi_date,
            NVL(festival_holiday,'') AS festival_holiday,
            NVL(holiday_span_days, 0) AS holiday_span_days,
            CASE
                WHEN NVL(festival_holiday,'') LIKE '%元旦%'
                    OR NVL(festival_holiday,'') LIKE '%情人节%'
                    OR NVL(festival_holiday,'') LIKE '%三八%'
                    OR NVL(festival_holiday,'') LIKE '%妇女节%'
                    OR NVL(festival_holiday,'') LIKE '%七夕%'
                    OR NVL(h.holiday_span_days, 0) >= 3
                THEN 1
                ELSE 0
            END AS holiday_adjust_flag
    FROM holiday_span h
)
,avg_dailysales as (
    select shop_id,material_code,avg_hight_dailysales,avg_low_dailysales,ds
    from argo_2.ads_algo_material_avg_dailysales_fix_df
    where ds >= '${today_42}'
)
,s_14 AS (
    SELECT pos_store_id shop_id,material_code,available_stock AS one_stock
    FROM argo_2.dwd_stock_goods_inventory_snapshot_di
    WHERE ds = '${today_42}'||'11'
        AND REPLACE(SUBSTR(change_time,1,10),'-','') = '${today_42}'
),
s_bz AS (
    SELECT pos_store_id shop_id,material_code,available_stock AS evening_stock
    FROM argo_2.dwd_stock_goods_inventory_snapshot_di
    WHERE ds = '${bizdate}'||'11'
    AND REPLACE(SUBSTR(change_time,1,10),'-','') = '${bizdate}'
),
cz_xs AS (
    SELECT a.shop_id,a.material_code
        ,NVL(a.one_stock,0)
        ,NVL(b.evening_stock,0)
        ,(NVL(b.evening_stock,0) -NVL(a.one_stock,0))*0.053 AS lss_stock
        ,(NVL(b.evening_stock,0) -NVL(a.one_stock,0))*0.0957 AS top_stock
    FROM s_14 AS a
    JOIN s_bz as b
    on a.shop_id = b.shop_id
        AND a.material_code = b.material_code
),
ly AS (
    SELECT shop_id
        ,material_code
        ,replace(SUBSTR(update_time,1,10),'-','') AS update_time
    FROM udi.ods_chain_scm_inventory_count_details_df
    WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
        AND count_type = '5'
    GROUP BY shop_id,material_code,replace(SUBSTR(update_time,1,10),'-','')
),
tb AS (
    SELECT a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.is_dh_ds
        ,a.busi_date
        ,a.is_working_day
        ,if(calendar_dim.holiday_adjust_flag = 1,a.add_order_goods * (1 - (REDUCE_SALE-nvl(if(a.date_attribute = 1,avg_hight_dailysales,avg_low_dailysales),REDUCE_SALE))/REDUCE_SALE),a.add_order_goods) as add_order_goods --到货
        ,CASE WHEN ABS(lss_stock)/REDUCE_SALE < 0.2 AND ABS(top_stock)/REDUCE_SALE < 0.2
        THEN IF(is_working_day = 0,REDUCE_SALE + lss_stock,REDUCE_SALE + top_stock)
        ELSE a.REDUCE_SALE END AS REDUCE_SALE  --销售

        -- ,re2
        ,date_attribute
        ,calendar_dim.holiday_adjust_flag
        ,a.add_order_goods aa
        ,REDUCE_SALE as rr
        ,avg_hight_dailysales
        ,avg_low_dailysales
    FROM (
        SELECT a.shop_id
            ,a.shop_name
            ,a.material_code
            ,TO_CHAR(DATEADD(TO_DATE(a.busi_date,'yyyymmdd'),2,'dd'),'yyyymmdd') AS is_dh_ds
            ,a.busi_date,d.is_working_day,date_attribute
            ,SUM(IF(a.change_type in ('ADD_ALLOCATE','ADD_ORDER_GOODS','REDUCE_ALLOCATE_CHARGE_AGAINST','ADD_ORDER_GOODS_COMPENSATE','SCM_BORROW_REPAY_ORDER_0_PROFIT','SCM_BORROW_REPAY_ORDER_1_PROFIT','RETURN_RELEASE',
'SCM_SHUHAI_TRANSFER_IN','SCM_SHUHAI_TRANSFER_GOODS_IN','SCM_SHUHAI_TRANSFER_AGAINST_OUT','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_OUT','REDUCE_ALLOCATE','REDUCE_GOODS_REFUND','RETURN_OCCUPIED','ADD_ORDER_GOODS_CHARGE_AGAINST','ADD_ALLOCATE_CHARGE_AGAINST','SCM_BORROW_REPAY_ORDER_0_LOSS','SCM_BORROW_REPAY_ORDER_1_LOSS',
'SCM_SHUHAI_TRANSFER_AGAINST_IN','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_IN','SCM_SHUHAI_TRANSFER_OUT','SCM_SHUHAI_TRANSFER_GOODS_OUT'),a.change_amount,0)
            ) AS add_order_goods
            ,SUM(IF(
                -- a.change_type IN ('REDUCE_SALE')
                -- OR (ly.update_time IS NOT NULL AND
                        a.change_type IN ('REDUCE_SALE')
                                -- )
                ,ABS(a.change_amount),0)
            ) AS REDUCE_SALE --销售
            -- ,SUM(IF(
            --     a.change_type IN ('REDUCE_SALE')
            --     OR (ly.update_time IS NOT NULL AND
            --             a.change_type IN ('SCM_COLLECT_TYPE_08_CHARGE_AGAINST'
            --                     ,'SCM_COLLECT_TYPE_09_CHARGE_AGAINST'
            --                     ,'SCM_COLLECT_TYPE_10_CHARGE_AGAINST'
            --                     ,'SCM_COLLECT_TYPE_11_CHARGE_AGAINST'
            --                     ,'SCM_COLLECT_TYPE_12_CHARGE_AGAINST')
            --                     )
            --     ,ABS(a.change_amount),0)) re2
        FROM (
            select *
            from dws_chain_scm_material_record_df_view
            WHERE --ds = '${bizdate}'
                -- and busi_date >= '${today_42}'
                 change_type IN (
                    -- 'ADD_ORDER_GOODS','REDUCE_SALE'
                    -- ,'SCM_COLLECT_TYPE_08_CHARGE_AGAINST'
                    -- ,'SCM_COLLECT_TYPE_09_CHARGE_AGAINST'
                    -- ,'SCM_COLLECT_TYPE_10_CHARGE_AGAINST'
                    -- ,'SCM_COLLECT_TYPE_11_CHARGE_AGAINST'
                    -- ,'SCM_COLLECT_TYPE_12_CHARGE_AGAINST' --领用
                    'ADD_ALLOCATE','ADD_ORDER_GOODS','REDUCE_ALLOCATE_CHARGE_AGAINST','ADD_ORDER_GOODS_COMPENSATE','SCM_BORROW_REPAY_ORDER_0_PROFIT','SCM_BORROW_REPAY_ORDER_1_PROFIT','RETURN_RELEASE',
'SCM_SHUHAI_TRANSFER_IN','SCM_SHUHAI_TRANSFER_GOODS_IN','SCM_SHUHAI_TRANSFER_AGAINST_OUT','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_OUT'
                    'REDUCE_ALLOCATE','REDUCE_GOODS_REFUND','RETURN_OCCUPIED','ADD_ORDER_GOODS_CHARGE_AGAINST','ADD_ALLOCATE_CHARGE_AGAINST','SCM_BORROW_REPAY_ORDER_0_LOSS','SCM_BORROW_REPAY_ORDER_1_LOSS',
'SCM_SHUHAI_TRANSFER_AGAINST_IN','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_IN','SCM_SHUHAI_TRANSFER_OUT','SCM_SHUHAI_TRANSFER_GOODS_OUT','REDUCE_SALE'
                )
                AND is_type IN ('1','2')
        ) AS a
        JOIN (
            SELECT replace(SUBSTR(use_date,1,10),'-','') AS date_time,use_date,date_attribute
                ,CASE WHEN date_attribute = 2 THEN 0
                    WHEN date_attribute = 1 AND festival_holiday NOT LIKE '%天%' AND NVL(festival_holiday,'') <> '' THEN 2
                    ELSE 1
                END AS is_working_day
            FROM argo_2.ads_alg_ieos_marketing_calendar_df  --营销日历
            WHERE ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
        ) AS d
        ON a.busi_date = d.date_time
            -- AND d.is_working_day IN (0,1) --这里和高低峰均销保持一致，剔除节假日
        LEFT JOIN ly 
        ON a.shop_id = ly.shop_id
            AND a.material_code = ly.material_code
            AND a.busi_date = ly.update_time
        group by a.shop_id
            ,a.shop_name
            ,a.material_code
            ,a.busi_date,d.is_working_day,d.date_attribute
    ) AS a 
    LEFT JOIN cz_xs AS b
        ON a.shop_id = b.shop_id
    AND a.material_code = b.material_code 
    left join calendar_dim 
    on a.busi_date = calendar_dim.busi_date
    left join avg_dailysales
    on a.shop_id = avg_dailysales.shop_id
    and a.material_code = avg_dailysales.material_code
    and a.busi_date = avg_dailysales.ds
)
select * from tb where shop_id = '468B36AE681C7692000163E32A492014'
and material_code='3720471';
,
tb_d AS (
    SELECT a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.is_dh_ds
        ,a.busi_date
        ,a.is_working_day
        ,if(calendar_dim.holiday_adjust_flag = 1,a.add_order_goods * (1 - (REDUCE_SALE-nvl(if(a.date_attribute = 1,avg_hight_dailysales,avg_low_dailysales),REDUCE_SALE))/REDUCE_SALE),a.add_order_goods) as add_order_goods --到货
        --,a.REDUCE_SALE AS QQQ
        ,CASE WHEN ABS(lss_stock)/REDUCE_SALE < 0.2 AND ABS(top_stock)/REDUCE_SALE < 0.2
            THEN IF(is_working_day = 0,REDUCE_SALE + lss_stock,REDUCE_SALE + top_stock)
            ELSE a.REDUCE_SALE 
            END AS REDUCE_SALE  --销售
    FROM (
        SELECT a.shop_id
            ,a.shop_name
            ,a.material_code
            ,TO_CHAR(DATEADD(TO_DATE(a.busi_date,'yyyymmdd'),2,'dd'),'yyyymmdd') AS is_dh_ds
            ,a.busi_date,d.is_working_day,date_attribute
            ,SUM(IF(a.change_type in ('ADD_ALLOCATE','ADD_ORDER_GOODS','REDUCE_ALLOCATE_CHARGE_AGAINST','ADD_ORDER_GOODS_COMPENSATE','SCM_BORROW_REPAY_ORDER_0_PROFIT','SCM_BORROW_REPAY_ORDER_1_PROFIT','RETURN_RELEASE',
'SCM_SHUHAI_TRANSFER_IN','SCM_SHUHAI_TRANSFER_GOODS_IN','SCM_SHUHAI_TRANSFER_AGAINST_OUT','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_OUT','REDUCE_ALLOCATE','REDUCE_GOODS_REFUND','RETURN_OCCUPIED','ADD_ORDER_GOODS_CHARGE_AGAINST','ADD_ALLOCATE_CHARGE_AGAINST','SCM_BORROW_REPAY_ORDER_0_LOSS','SCM_BORROW_REPAY_ORDER_1_LOSS',
'SCM_SHUHAI_TRANSFER_AGAINST_IN','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_IN','SCM_SHUHAI_TRANSFER_OUT','SCM_SHUHAI_TRANSFER_GOODS_OUT'),a.change_amount,0)) AS add_order_goods
            ,SUM(IF(
                -- a.change_type = 'REDUCE_SALE'                                    
                -- OR (ly.update_time IS NOT NULL AND
                        a.change_type IN ('REDUCE_SALE')
                                -- )
            ,ABS(a.change_amount),0)) AS REDUCE_SALE--销售
        FROM (
            select *
            from dws_chain_scm_material_record_df_view
            WHERE --ds = '${bizdate}'
                -- and busi_date >= '${today_42}'
                 change_type IN (
                    -- 'ADD_ORDER_GOODS','REDUCE_SALE'
                    --                 ,'SCM_COLLECT_TYPE_08_CHARGE_AGAINST'
                    --                 ,'SCM_COLLECT_TYPE_09_CHARGE_AGAINST'
                    --                 ,'SCM_COLLECT_TYPE_10_CHARGE_AGAINST'
                    --                 ,'SCM_COLLECT_TYPE_11_CHARGE_AGAINST'
                    --                 ,'SCM_COLLECT_TYPE_12_CHARGE_AGAINST' --领用
                    'ADD_ALLOCATE','ADD_ORDER_GOODS','REDUCE_ALLOCATE_CHARGE_AGAINST','ADD_ORDER_GOODS_COMPENSATE','SCM_BORROW_REPAY_ORDER_0_PROFIT','SCM_BORROW_REPAY_ORDER_1_PROFIT','RETURN_RELEASE',
'SCM_SHUHAI_TRANSFER_IN','SCM_SHUHAI_TRANSFER_GOODS_IN','SCM_SHUHAI_TRANSFER_AGAINST_OUT','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_OUT'
                    'REDUCE_ALLOCATE','REDUCE_GOODS_REFUND','RETURN_OCCUPIED','ADD_ORDER_GOODS_CHARGE_AGAINST','ADD_ALLOCATE_CHARGE_AGAINST','SCM_BORROW_REPAY_ORDER_0_LOSS','SCM_BORROW_REPAY_ORDER_1_LOSS',
'SCM_SHUHAI_TRANSFER_AGAINST_IN','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_IN','SCM_SHUHAI_TRANSFER_OUT','SCM_SHUHAI_TRANSFER_GOODS_OUT','REDUCE_SALE'
                    )
                AND is_type IN ('1','3')
        ) AS a
        JOIN (                            
            SELECT replace(SUBSTR(use_date,1,10),'-','') AS date_time,use_date,date_attribute
                ,CASE WHEN date_attribute = 2 THEN 0
                        WHEN date_attribute = 1 AND festival_holiday NOT LIKE '%天%' AND NVL(festival_holiday,'') <> '' THEN 2
                        ELSE 1
                END AS is_working_day
            FROM argo_2.ads_alg_ieos_marketing_calendar_df  --营销日历
            WHERE ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
        ) AS d
        ON a.busi_date = d.date_time
            -- AND d.is_working_day IN (0,1) --这里和高低峰均销保持一致，剔除节假日
        LEFT JOIN ly 
        ON a.shop_id = ly.shop_id
            AND a.material_code = ly.material_code
            AND a.busi_date = ly.update_time
        group by a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.busi_date,d.is_working_day,d.date_attribute
    ) AS a 
    LEFT JOIN cz_xs AS b
    ON a.shop_id = b.shop_id
        AND a.material_code = b.material_code  
    left join calendar_dim 
    on a.busi_date = calendar_dim.busi_date
    left join avg_dailysales
    on a.shop_id = avg_dailysales.shop_id
    and a.material_code = avg_dailysales.material_code
    and a.busi_date = avg_dailysales.ds          
),
--全国 单物料
tb1_qg_d AS ( --将高低峰及节假日的平均销售数据和平均到货数据求出来
    SELECT material_code
        ,is_working_day
        ,SUM(add_order_goods)/COUNT(1) AS add_order_goods --到货
        ,SUM(REDUCE_SALE)/COUNT(1) AS reduce_sale         --销售
    FROM tb_d
    GROUP BY material_code
        ,is_working_day
),
--全国 单物料
qg_d AS (
    SELECT hz.material_code 
        ,(NVL(d.reduce_sale,0)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
            *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS d_add_order_goods --低峰到货

        ,(NVL(g1.reduce_sale,g2.reduce_sale)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
            *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS g_add_order_goods --高峰到货
    FROM (
        SELECT material_code 
        FROM tb1_qg_d
        GROUP BY material_code
    ) hz
    LEFT JOIN tb1_qg_d AS d
    ON hz.material_code = d.material_code
        AND d.is_working_day = '0'
    LEFT JOIN tb1_qg_d AS g1
    ON hz.material_code = g1.material_code
        AND g1.is_working_day = '1'
    LEFT JOIN tb1_qg_d AS g2
    ON hz.material_code = g2.material_code
        AND g2.is_working_day = '2'
),
--单店 单物料
tb1_d_yc AS ( --将高低峰及节假日的平均销售数据和平均到货数据求出来
    SELECT shop_id
        ,material_code
        ,IF(SUM(add_order_goods)/SUM(REDUCE_SALE)>3 OR SUM(add_order_goods)/SUM(REDUCE_SALE)<0.3,1,0) AS yc --比例异常
    FROM tb_d
    GROUP BY shop_id
        ,material_code
),
--单店 单物料
tb1_d AS ( --将高低峰及节假日的平均销售数据和平均到货数据求出来
    SELECT shop_id
        ,shop_name
        ,material_code
        ,is_working_day
        ,SUM(add_order_goods)/COUNT(1) AS add_order_goods --到货
        ,SUM(REDUCE_SALE)/COUNT(1) AS reduce_sale         --销售
    FROM tb_d
    GROUP BY shop_id
        ,shop_name
        ,material_code
        ,is_working_day
),
hz_d AS (
    SELECT shop_id
        ,shop_name
        ,material_code 
    FROM tb1_d
    GROUP BY shop_id
        ,shop_name
        ,material_code
),
--单店 单物料
dd_d AS (
    SELECT hz.shop_id
        ,hz.shop_name
        ,hz.material_code 
        ,(NVL(d.reduce_sale,0)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
            *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS d_add_order_goods --低峰到货
        ,(NVL(g1.reduce_sale,g2.reduce_sale)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
            *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS g_add_order_goods --高峰到货
    FROM hz_d AS hz
    LEFT JOIN tb1_d AS d
    ON hz.shop_id = d.shop_id
        AND hz.material_code = d.material_code
        AND d.is_working_day = '0'
    LEFT JOIN tb1_d AS g1
    ON hz.shop_id = g1.shop_id
        AND hz.material_code = g1.material_code
        AND g1.is_working_day = '1'
    LEFT JOIN tb1_d AS g2
    ON hz.shop_id = g2.shop_id
        AND hz.material_code = g2.material_code
        AND g2.is_working_day = '2'
),
--全国
tb1_qg AS ( --将高低峰及节假日的平均销售数据和平均到货数据求出来
    SELECT material_code
        ,is_working_day
        ,SUM(add_order_goods)/COUNT(1) AS add_order_goods --到货
        ,SUM(REDUCE_SALE)/COUNT(1) AS reduce_sale         --销售
    FROM tb
    GROUP BY material_code
        ,is_working_day
), 
--全国
qg AS (
    SELECT hz.material_code 
        ,(NVL(d.reduce_sale,0)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
            *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS d_add_order_goods --低峰到货
        ,(NVL(g1.reduce_sale,g2.reduce_sale)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
            *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS g_add_order_goods --高峰到货
    FROM (
        SELECT material_code 
        FROM tb1_qg
        GROUP BY material_code
    ) hz
    LEFT JOIN tb1_qg AS d
    ON hz.material_code = d.material_code
        AND d.is_working_day = '0'
    LEFT JOIN tb1_qg AS g1
    ON hz.material_code = g1.material_code
        AND g1.is_working_day = '1'
    LEFT JOIN tb1_qg AS g2
    ON hz.material_code = g2.material_code
        AND g2.is_working_day = '2'
),
--单店 物料集
tb1_yc AS ( --将高低峰及节假日的平均销售数据和平均到货数据求出来
    SELECT shop_id
        ,material_code
        ,IF(SUM(add_order_goods)/SUM(REDUCE_SALE)>3 OR SUM(add_order_goods)/SUM(REDUCE_SALE)<0.3,1,0) AS yc --比例异常
    FROM tb
    GROUP BY shop_id
        ,material_code
),
--单店 物料集
tb1 AS ( --将高低峰及节假日的平均销售数据和平均到货数据求出来
    SELECT shop_id
        ,shop_name
        ,material_code
        ,is_working_day
        ,SUM(add_order_goods)/COUNT(1) AS add_order_goods --到货
        ,SUM(REDUCE_SALE)/COUNT(1) AS reduce_sale         --销售
    FROM tb
    GROUP BY shop_id
        ,shop_name
        ,material_code
        ,is_working_day
),
hz AS (
    SELECT shop_id
        ,shop_name
        ,material_code 
    FROM tb1
    GROUP BY shop_id
        ,shop_name
        ,material_code
),
--单店 物料集
dd AS (
    SELECT hz.shop_id
        ,hz.shop_name
        ,hz.material_code 
        ,(NVL(d.reduce_sale,0)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
            *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS d_add_order_goods --低峰到货
        ,(NVL(g1.reduce_sale,g2.reduce_sale)/(NVL(d.reduce_sale,0)+NVL(g1.reduce_sale,g2.reduce_sale)))
            *(NVL(d.add_order_goods,0)+NVL(g1.add_order_goods,g2.add_order_goods)) AS g_add_order_goods --高峰到货
    FROM hz
    LEFT JOIN tb1 AS d
    ON hz.shop_id = d.shop_id
        AND hz.material_code = d.material_code
        AND d.is_working_day = '0'
    LEFT JOIN tb1 AS g1
    ON hz.shop_id = g1.shop_id
        AND hz.material_code = g1.material_code
        AND g1.is_working_day = '1'
    LEFT JOIN tb1 AS g2
    ON hz.shop_id = g2.shop_id
        AND hz.material_code = g2.material_code
        AND g2.is_working_day = '2'
),
dwl AS (
    SELECT dd.shop_id
        ,dd.shop_name
        ,dd.material_code 
        ,NVL(qg.d_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)) AS qg_df  --低峰比例
        ,NVL(qg.g_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)) AS qg_gf  --高峰比例
        ,NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0) AS gdf_dh  --高低峰到货
        ,IF(NVL(dd.d_add_order_goods,0)=0 OR tb1_d_yc.yc= 1,qg.d_add_order_goods  ---这加一个到货/销售 阈值超过3倍也改成用全国
                ,IF(NVL(dd.d_add_order_goods,0)/dd.g_add_order_goods>0.2,dd.d_add_order_goods
                        ,(NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0))
                            * 
                            (NVL(qg.d_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)))
                        ) 
        ) AS d_add_order_goods --低峰到货
        ,IF(NVL(dd.d_add_order_goods,0)=0,qg.g_add_order_goods
                ,IF(NVL(dd.d_add_order_goods,0)/dd.g_add_order_goods>0.2,dd.g_add_order_goods
                        ,(NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0))
                            * 
                            (NVL(qg.g_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)))
                        )
        ) AS g_add_order_goods --高峰到货
    FROM dd_d AS dd
    LEFT JOIN qg_d AS qg
    ON dd.material_code = qg.material_code
    LEFT JOIN tb1_d_yc AS tb1_d_yc
    ON dd.material_code = tb1_d_yc.material_code
        AND dd.shop_id = tb1_d_yc.shop_id
       
),
wlj AS (
    SELECT dd.shop_id
      ,dd.shop_name
      ,dd.material_code 
      ,NVL(qg.d_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)) AS qg_df  --低峰比例
      ,NVL(qg.g_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)) AS qg_gf  --高峰比例
      ,NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0) AS gdf_dh  --高低峰到货
      ,IF(NVL(dd.d_add_order_goods,0)=0 OR tb1_yc.yc = 1,qg.d_add_order_goods  ---这加一个到货/销售 阈值超过3倍也改成用全国
            ,IF(NVL(dd.d_add_order_goods,0)/dd.g_add_order_goods>0.2,dd.d_add_order_goods
                    ,(NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0))
                        * 
                        (NVL(qg.d_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)))
                    ) 
        ) AS d_add_order_goods --低峰到货
      ,IF(NVL(dd.d_add_order_goods,0)=0,qg.g_add_order_goods
            ,IF(NVL(dd.d_add_order_goods,0)/dd.g_add_order_goods>0.2,dd.g_add_order_goods
                    ,(NVL(dd.d_add_order_goods,0) + NVL(dd.g_add_order_goods,0))
                        * 
                        (NVL(qg.g_add_order_goods,0)/(NVL(qg.d_add_order_goods,0)+NVL(qg.g_add_order_goods,0)))
                    )
        ) AS g_add_order_goods --高峰到货
    FROM dd 
    LEFT JOIN qg
    ON dd.material_code = qg.material_code
    LEFT JOIN tb1_yc
    ON dd.material_code = tb1_yc.material_code
        AND dd.shop_id = tb1_yc.shop_id
)


,check as (
    --昨日核查表里的低峰参考销量，高峰参考销量，还有个最近订货日距开货日天数，最近开货日交货数量，再拉一个近半个月的订货总量
    select shop_id,material_code,sell_num_low,sell_num_hight,recent_open_days,recent_ship_num
    from argo_2.dwd_algo_material_recommend_check_df
    where ds = '2026042811'
)
,tb_all_order as (
    select shop_id,material_code,sum(add_order_goods) add_order_goods
    from tb
    group by shop_id,material_code
)
,tb_d_all_order as (
    select shop_id,material_code,sum(add_order_goods) add_order_goods
    from tb_d
    group by shop_id,material_code
)
, yz as (
    select shop_id,material_code,set_low_goods_arrived,set_tall_goods_arrived,one_low_goods_arrived,one_tall_goods_arrived
    from argo_2.dws_chain_scm_material_wlj_dwl_df
    where ds = '20260427'
)

insert overwrite table argo_2_dev.lj_test_future_order PARTITION (ds = '20260428')
SELECT sm.shop_id
    ,sm.store_name
    ,sm.material_code 
    ,sm.material_name
    ,IF(ROUND(wlj.d_add_order_goods,2)>ROUND(wlj.g_add_order_goods,2),ROUND(wlj.g_add_order_goods,2),ROUND(wlj.d_add_order_goods,2)
        )  AS set_low_goods_arrived --物料集低峰到货
    ,IF(ROUND(wlj.d_add_order_goods,2)<ROUND(wlj.g_add_order_goods,2),ROUND(wlj.g_add_order_goods,2),ROUND(wlj.d_add_order_goods,2)
        )  AS set_tall_goods_arrived --物料集高峰到货
    ,IF(ROUND(dwl.d_add_order_goods,2)>ROUND(dwl.g_add_order_goods,2),ROUND(dwl.g_add_order_goods,2),ROUND(dwl.d_add_order_goods,2)
    )  AS one_low_goods_arrived --单物料低峰到货
    ,IF(ROUND(dwl.d_add_order_goods,2)<ROUND(dwl.g_add_order_goods,2),ROUND(dwl.g_add_order_goods,2),ROUND(dwl.d_add_order_goods,2)
    )  AS one_tall_goods_arrived --单物料高峰到货
    ,sell_num_low,sell_num_hight,recent_open_days,recent_ship_num,toj.add_order_goods as j_all_order,tbd.add_order_goods as d_all_order
    ,yz.set_low_goods_arrived,yz.set_tall_goods_arrived,yz.one_low_goods_arrived,yz.one_tall_goods_arrived
FROM (
    select pos_store_id as shop_id,store_name,material_code,material_name
    from argo_2.dwd_jxc_store_material_base_df
    where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
) sm
left join wlj
on wlj.shop_id = sm.shop_id
and wlj.material_code = sm.material_code
LEFT JOIN dwl
ON sm.shop_id = dwl.shop_id
   AND sm.material_code = dwl.material_code
left join check 
on sm.shop_id = check.shop_id
and sm.material_code = check.material_code
left join tb_all_order toj
on sm.shop_id = toj.shop_id
and sm.material_code = toj.material_code
left join tb_d_all_order tbd
on sm.shop_id = tbd.shop_id
and sm.material_code = tbd.material_code
left join yz
on sm.shop_id = yz.shop_id
and sm.material_code = yz.material_code
where recent_open_days is not null and cast(recent_open_days as int) <> 0 and cast(recent_open_days as int) <= 14
and not EXISTS (
    select 1 
    from argo_2.dwd_small_start_inventory_df xhp
    where ds = max_pt('argo_2.dwd_small_start_inventory_df')
    and sm.shop_id = xhp.shop_id and sm.material_code = xhp.material_code
)
;