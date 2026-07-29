--odps sql 
--********************************************************************--
--创建时间:2026-06-25 09:58:15
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- ********************************************************************--
-- author:张敏-宋振组
-- create time:2026-06-16 16:05:42
-- ********************************************************************--
-- =============================================================
-- Phase A 预计算：Stage2 非智能开货 KG 订货量 (fei_kg_order_qty)
-- 产出表：argo_2.mid_smooth_ordering_fei_kg_df
-- 依赖：不依赖今日推荐量，可与推荐模型并行执行
-- 参数：${bizdate}（yyyymmdd）
-- =============================================================
SET odps.sql.type.system.odps2 = true
;
-- 提取源：argo_2/DWD/dwd_jxc_smooth_ordering_store_date_df.sql L261-L448
-- final: fei_kg_order_qty CTE (pos_store_id, fei_kg_order_num)
-- 逻辑：逆向工程——从 SUP 历史订单推断非智能开货的 KG 订货量
--       订货量 → 排除智能开货物料 → 重量转 KG → 门店日期 sum → 桌数分档 → 众数聚合
WITH unit AS 
(
    SELECT  *
    FROM    argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE   ds = '${bizdate}'--unit 取昨天的分区
)
,order_d AS 
(
    SELECT  c.pos_store_id
            ,b.sap_product_code material_code
            ,MAX(product_name) product_name
            ,create_time
            ,b.unit_no
            ,unit_name
            ,SUM(order_num) order_num
    FROM    (
                SELECT  order_code
                        ,customer_code
                        ,TO_CHAR(create_time,'yyyymmdd') create_time
                FROM    udi.ods_supc_gyl_t_hi_order_hh_df --当天9点的分区
                WHERE   ds = '${today}'
                AND     hh = '9'
                AND     order_status <> 'cancel'
            ) a
    INNER JOIN  (
                    SELECT  order_code
                            ,sap_product_code
                            ,product_name
                            ,unit_no
                            ,unit_name
                            ,NVL(real_ship_num,order_num) order_num
                    FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                    WHERE   ds = '${today}' -- 当天9点的分区
                    AND     hh = '9'
                    AND     item_status <> 'cancel'
                ) b
    ON      a.order_code = b.order_code
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df c
    ON      a.customer_code = c.customer_code
    AND     c.ds = CONCAT(create_time,'11')
    WHERE   create_time >= TO_CHAR(DATE_ADD(TO_DATE('${today}','yyyymmdd'),-30),'yyyymmdd')
    AND     create_time < '${today}'
    and  c.pos_store_id = '40590FF86A7CD7B9000163E06628F045'
    GROUP BY c.pos_store_id
             ,b.sap_product_code
             ,create_time
             ,b.unit_no
             ,unit_name
)
-- ,fei_znkh AS 
-- (
    SELECT  t1.pos_store_id
            ,t1.material_code
            ,t1.product_name
            ,t1.create_time
            ,unit_no
            ,unit_name
            ,t1.order_num
    FROM    order_d t1
    LEFT JOIN argo_2.dwd_jxc_store_material_base_df t2
    ON      t1.pos_store_id = t2.pos_store_id
    AND     t1.material_code = t2.material_code
    AND     CONCAT(t1.create_time,'11') = t2.ds
    WHERE   t2.pos_store_id IS NULL
    AND t1.pos_store_id = '40590FF86A7CD7B9000163E06628F045'
)
,fei_weight_theo_shipment AS 
(
    SELECT  pos_store_id
            ,a.material_code
            ,product_name
            ,create_time
            ,unit_no
            ,unit_name
            ,order_num
            ,base_order_num / b.unit_molecule * b.unit_denominator AS kg_order_num
            ,b.material_unit_name AS kg_material_unit_name
            ,b.material_unit_code AS kg_material_unit_code
    FROM    (
                SELECT  pos_store_id
                        ,fei_znkh.material_code
                        ,product_name
                        ,create_time
                        ,unit_no
                        ,unit_name
                        ,order_num
                        ,order_num * unit_molecule / unit_denominator AS base_order_num
                FROM    fei_znkh
                LEFT JOIN unit
                ON      fei_znkh.unit_no = unit.material_unit_code
                AND     fei_znkh.material_code = unit.material_code
            ) a
    LEFT JOIN   (
                    SELECT  material_code
                            ,material_unit_name
                            ,material_unit_code
                            ,unit_molecule
                            ,unit_denominator
                    FROM    (
                                SELECT  material_code
                                        ,material_unit_name
                                        ,material_unit_code
                                        ,unit_molecule
                                        ,unit_denominator
                                        ,ROW_NUMBER() OVER (PARTITION BY material_code ORDER BY r DESC ) rn
                                FROM    (
                                            SELECT  material_code
                                                    ,material_unit_name
                                                    ,material_unit_code
                                                    ,unit_molecule
                                                    ,unit_denominator
                                                    ,CASE   WHEN material_unit_name = '千克' THEN 7
                                                            WHEN material_unit_name = '公斤' THEN 6
                                                            WHEN material_unit_name = '斤' THEN 5
                                                            WHEN material_unit_name = '克' THEN 4
                                                            WHEN material_unit_name = '升' THEN 3
                                                            WHEN material_unit_name = '公升' THEN 2
                                                            WHEN material_unit_name = '毫升' THEN 1
                                                            ELSE 0
                                                    END AS r
                                            FROM    unit
                                            WHERE   material_unit_name IN ('公斤','千克','克','斤','升','毫升','公升')
                                        ) 
                            ) 
                    WHERE   rn = 1
                ) b
    ON      a.material_code = b.material_code
)
,fei_kg_theo_shipment AS 
(
    SELECT  pos_store_id
            ,material_code
            ,create_time
            ,IF(kg_order_num IS NULL,order_num,
               CASE    WHEN kg_material_unit_name = '斤' THEN kg_order_num / 2
                       WHEN kg_material_unit_name = '克' THEN kg_order_num / 1000
                       WHEN kg_material_unit_name = '毫升' THEN kg_order_num / 1000
                       ELSE kg_order_num
               END
            ) fei_kg_order_num
            ,IF(kg_order_num IS NULL,unit_no,'KG') fei_unit_code
            ,IF(kg_order_num IS NULL,unit_name,"千克") fei_unit_name
    FROM    fei_weight_theo_shipment
)
,fei_store_kg_order AS 
(
    SELECT  pos_store_id
            ,create_time
            ,fei_unit_code
            ,SUM(fei_kg_order_num) fei_kg_order_num
    FROM    fei_kg_theo_shipment
    WHERE   fei_unit_code = 'KG'
    GROUP BY pos_store_id
             ,create_time
             ,fei_unit_code
)
,table_num AS 
(
    SELECT  t2.pos_store_id
            ,ds
            ,SUM(table_num) real_table_qty
    FROM    uds.ads_trd_yqkr_daily_report_di t1
    LEFT JOIN   (
                    SELECT  shop_id
                            ,MAX(pos_store_id) pos_store_id
                    FROM    argo_2.dwd_algo_table_forecast_day_di
                    WHERE   ds = '${bizdate}'
                    GROUP BY shop_id
                ) t2
    ON      t1.shop_id = t2.shop_id
    WHERE   t1.ds >= TO_CHAR(DATE_ADD(TO_DATE('${today}','yyyymmdd'),-30),'yyyymmdd')
    AND     ds < '${today}'
    GROUP BY t2.pos_store_id
             ,ds
    UNION
    SELECT  COALESCE(b.pos_store_id,b1.pos_store_id) pos_store_id
            ,a.ds
            ,SUM(real_qty) real_table_qty
    FROM    alg_prd.ads_forecast_table_evaluation_all_di a
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b
    ON      a.store_code = b.store_code
    AND     b.ds = '${today}10'
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b1
    ON      a.store_code = b1.store_old_code
    AND     b1.ds = '${today}10'
    WHERE   a.ds >= TO_CHAR(DATE_ADD(TO_DATE('${today}','yyyymmdd'),-30),'yyyymmdd')
    AND     a.ds < '${today}'
    AND     calc_date_t = 0
    AND     model_name = 'final'
    GROUP BY COALESCE(b.pos_store_id,b1.pos_store_id)
             ,a.ds
    HAVING  COALESCE(b.pos_store_id,b1.pos_store_id) IS NOT NULL
)
,fei_store_table_order_num AS 
(
    SELECT  a.pos_store_id
            ,a.create_time
            ,a.fei_kg_order_num
            ,b.real_table_qty
    FROM    fei_store_kg_order a
    INNER JOIN table_num b
    ON      a.pos_store_id = b.pos_store_id
    AND     TO_CHAR(DATE_ADD(TO_DATE(a.create_time,'yyyymmdd'),1),'yyyymmdd') = b.ds
)
,fei_store_table_min_order_num AS 
(
    SELECT  pos_store_id
            ,MIN(fei_kg_order_num) fei_kg_order_num
    FROM    (
                SELECT  pos_store_id
                        ,table_num
                        ,fei_kg_order_num
                        ,cnt
                FROM    (
                            SELECT  pos_store_id
                                    ,table_num
                                    ,fei_kg_order_num
                                    ,cnt
                                    ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,table_num ORDER BY cnt DESC ) rn
                            FROM    (
                                        SELECT  pos_store_id
                                                ,floor(real_table_qty / 100) * 100 AS table_num
                                                ,floor(fei_kg_order_num / 100) * 100 AS fei_kg_order_num
                                                ,COUNT(1) cnt
                                        FROM    fei_store_table_order_num
                                        GROUP BY pos_store_id
                                                 ,floor(real_table_qty / 100) * 100
                                                 ,floor(fei_kg_order_num / 100) * 100
                                        HAVING  pos_store_id IS NOT NULL
                                        AND     floor(real_table_qty / 100) * 100 > 0
                                        AND     floor(fei_kg_order_num / 100) * 100 > 0
                                    ) 
                            WHERE   table_num = 200
                            OR      table_num = 300
                        ) 
                WHERE   rn = 1
            ) 
    GROUP BY pos_store_id
)
,fei_store_most_order_num AS 
(
    SELECT  pos_store_id
            ,fei_kg_order_num
            ,cnt
    FROM    (
                SELECT  pos_store_id
                        ,fei_kg_order_num
                        ,cnt
                        ,ROW_NUMBER() OVER (PARTITION BY pos_store_id ORDER BY cnt DESC ) rn
                FROM    (
                            SELECT  pos_store_id
                                    ,floor(fei_kg_order_num / 100) * 100 AS fei_kg_order_num
                                    ,COUNT(1) cnt
                            FROM    fei_store_kg_order
                            GROUP BY pos_store_id
                                     ,floor(fei_kg_order_num / 100) * 100
                            HAVING  pos_store_id IS NOT NULL
                            AND     floor(fei_kg_order_num / 100) * 100 > 0
                        ) 
            ) 
    WHERE   rn = 1
)
INSERT OVERWRITE TABLE  argo_2_dev.dwd_smooth_mid_ordering_fei_kg_df_zhangmin_test PARTITION (ds = '${bizdate}11')
SELECT  pos_store_id
        ,MIN(fei_kg_order_num) fei_kg_order_num
FROM    (
            SELECT  pos_store_id
                    ,fei_kg_order_num
            FROM    fei_store_table_min_order_num
            UNION ALL
            SELECT  pos_store_id
                    ,fei_kg_order_num
            FROM    fei_store_most_order_num
        ) 
GROUP BY pos_store_id
;