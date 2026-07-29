--odps sql 
--********************************************************************--
--创建时间:2026-07-20 17:32:10
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH details AS 
(
    SELECT  a.shop_id
            ,a.material_code
            ,a.busi_date AS ds
            ,ABS(a.change_amount) AS sale_quantity
            ,a.material_unit_name AS material_base_unit_name
            ,a.material_unit_code AS material_base_unit_code
            ,c.week_day
            ,c.date_attribute
            ,c.sales_blacklist
            ,IF(d.is_type IS NULL,0,1) AS is_new
    FROM    argo_2.dws_chain_scm_material_change_record_df a
    LEFT ANTI JOIN alg_prd.ods_black_list_day b
    ON      b.ds = a.busi_date
    AND     b.source IN ('manual','low_sale','cp')
    AND     b.store_code = '*'
    AND     b.category = '*'
    AND     b.dish_code = '*'
    LEFT JOIN   (
                    SELECT  TO_CHAR(use_date,'yyyymmdd') use_date
                            ,week_day
                            ,date_attribute
                            ,sales_blacklist
                    FROM    argo_2.ads_alg_ieos_marketing_calendar_df
                    WHERE   ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
                ) c
    ON      c.use_date = a.busi_date
    LEFT JOIN argo_2.dws_algo_new_material_sale_trend_df d
    ON      d.ds = MAX_PT('argo_2.dws_algo_new_material_sale_trend_df')
    AND     d.pos_store_id = a.shop_id
    AND     d.material_code = a.material_code
    LEFT JOIN   (
                    SELECT  *
                    FROM    argo_2.dws_chain_scm_material_change_stat_percentiles_df
                    WHERE   ds = MAX_PT('argo_2.dws_chain_scm_material_change_stat_percentiles_df')
                    AND     category_name LIKE '%酒%'
                    AND     is_new = '0'
                ) e
    ON      a.shop_id = e.pos_store_id
    AND     a.material_code = e.material_code
    WHERE   a.ds = MAX_PT('argo_2.dws_chain_scm_material_change_record_df')
    AND     a.change_type = 'REDUCE_SALE'
    AND     TO_DATE(a.busi_date,'yyyymmdd') BETWEEN TO_DATE('${today-42}','yyyymmdd') AND TO_DATE('${today}','yyyymmdd')
    AND     (
                e.material_code IS NULL
                OR      ABS(NVL(change_amount,0)) / e.sales_threshold_1 <= 3
                OR      ABS(NVL(change_amount,0)) <= e.sales_threshold_2
    )
)
,out_qty AS 
(
    SELECT  a.*
            ,ROW_NUMBER() OVER (PARTITION BY a.shop_id,a.material_code,a.week_day ORDER BY a.ds DESC ) AS rn
    FROM    details a
    WHERE   (
                NVL(sales_blacklist,0) = 0
                AND     a.is_new = 0
    )
    OR      a.is_new = 1
)
,out_qty_base AS 
(
    SELECT  shop_id
            ,material_code
            ,ds
            ,sale_quantity
            ,material_base_unit_name
            ,material_base_unit_code
            ,rn
            ,date_attribute
            ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY sale_quantity ) AS rn2
            ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY sale_quantity DESC ) AS rn3
    FROM    out_qty
    WHERE   rn <= 2
)
,out_qty_mean AS 
(
    SELECT  a.shop_id
            ,a.material_code
            ,material_base_unit_name
            ,material_base_unit_code
            ,ROUND(AVG(a.sale_quantity),2) AS out_qty_mean
            ,ROUND(STDDEV(a.sale_quantity),2) AS out_qty_std
    FROM    out_qty_base a
    WHERE   a.rn = 1
    GROUP BY a.shop_id
             ,a.material_code
             ,a.material_base_unit_name
             ,a.material_base_unit_code
)
,out_qty_min AS 
(
    SELECT  a.shop_id
            ,a.material_code
            ,ROUND(AVG(a.sale_quantity),2) AS out_qty_min
            ,ROUND(STDDEV(a.sale_quantity),2) AS out_qty_std_min
    FROM    out_qty_base a
    WHERE   a.date_attribute = 2 --2代表低峰
    GROUP BY a.shop_id
             ,a.material_code
)
,out_qty_max AS 
(
    SELECT  a.shop_id
            ,a.material_code
            ,ROUND(AVG(a.sale_quantity),2) AS out_qty_max
            ,ROUND(STDDEV(a.sale_quantity),2) AS out_qty_std_max
    FROM    out_qty_base a
    WHERE   a.date_attribute = 1 --2代表高峰
    GROUP BY a.shop_id
             ,a.material_code
)
,name AS 
(
    SELECT  a.shop_id
            ,MAX(a.shop_name) AS shop_name
            ,NVL(c.material_code,a.material_code) AS material_code
            ,MAX(NVL(c.material_name,a.material_name)) AS material_name
    FROM    (
                SELECT  shop_id
                        ,MAX(shop_name) AS shop_name
                        ,material_code
                        ,MAX(material_name) AS material_name
                FROM    udi.ods_chain_scm_material_change_record_df
                WHERE   ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
                AND     change_type = 'REDUCE_SALE'
                AND     change_time BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-42}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
                AND     IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) != '20241231'
                GROUP BY shop_id
                         ,material_code
            ) a
    LEFT JOIN   (
                    SELECT  material_code
                            ,MAX(material_group_id) AS material_replace_code
                    FROM    argo_2.src_jxc_scm_material_group_relation_df
                    WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
                    AND     dr = 'N'
                    GROUP BY material_code
                ) b
    ON      a.material_code = b.material_code
    LEFT JOIN   (
                    SELECT  material_code
                            ,MAX(material_group_id) AS material_replace_code
                            ,MAX(material_name) AS material_name
                    FROM    argo_2.src_jxc_scm_material_group_relation_df
                    WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
                    AND     dr = 'N'
                    GROUP BY material_code
                ) c
    ON      b.material_replace_code = c.material_replace_code
    GROUP BY a.shop_id
             ,NVL(c.material_code,a.material_code)
)
INSERT OVERWRITE TABLE argo_2_dev.ads_algo_material_avg_dailysales_fix_df_zhangmin_test PARTITION (ds = '${bizdate}')
SELECT  a.shop_id
        ,a.shop_name
        ,a.material_name
        ,a.material_code
        ,b.out_qty_mean
        ,b.material_base_unit_name
        ,b.material_base_unit_code
        ,CAST(TO_CHAR(GETDATE(),'yyyymmddhhmiss') AS BIGINT) AS version
        ,IF(d.out_qty_max = 0,c.out_qty_min,d.out_qty_max) AS avg_hight_dailysales
        ,IF(c.out_qty_min = 0,d.out_qty_max,c.out_qty_min) AS avg_low_dailysales
        ,IF(d.out_qty_std_max = 0,c.out_qty_std_min,d.out_qty_std_max) AS std_hight_dailysales
        ,IF(c.out_qty_std_min = 0,d.out_qty_std_max,c.out_qty_std_min) AS std_low_dailysales
FROM    name a
LEFT JOIN out_qty_mean b
ON      b.shop_id = a.shop_id
AND     b.material_code = a.material_code
LEFT JOIN out_qty_min c
ON      c.shop_id = a.shop_id
AND     c.material_code = a.material_code
LEFT JOIN out_qty_max d
ON      d.shop_id = a.shop_id
AND     d.material_code = a.material_code
;

