--@exclude_input=alg_prd.dws_forecast_dish_sale_result_di
--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di
--odps sql 
--********************************************************************--
--create time:2025-10-27 17:09:09
--********************************************************************--
--预测菜品转物料
--菜品_非锅底 转换分支
SET odps.service.mode = off
;

-- create table if not EXISTS argo_2.dwd_forecast_dish_sale_data_df(
--     pos_store_id string comment 'pos门店id'      --pos门店id
--     ,store_code string comment '门店编码'        --门店编码
--     ,material_code string comment '物料编码'    --物料编码
--     ,material_name string comment '物料名称'    --物料名称
--     ,material_base_unit_code string comment '物料基本单位' --库存名称
--     ,biz_date string comment '销售日'       --销售日
--     ,forecast_qty string comment '预测量'  --预测数量
--     ,forecast_version string comment '版本' --版本
--     ,`source` string comment '来源'          --来源
--     ,calc_date string comment '计算日'      --计算日
--     ,etl_time string comment '数据时间'
--     ,flag INT 
-- )
-- COMMENT '菜品销量预测数据_自动开货_物料级别'
-- PARTITIONED BY
-- (
--   ds string comment '日期',
--   `type` string comment '类型'
-- );
-- create table if not EXISTS argo_2.dwd_jxc_d_bom_hf(
--     pos_store_id string comment 'pos门店id',
--     store_code string comment '门店编码',
--     bom_relate_id string comment 'bom关系id',
--     dish_code string comment '菜品编码',
--     rn string
-- )
-- COMMENT '门店菜品bom信息，查case'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- );
-- create table if not EXISTS argo_2.dwd_jxc_loss_hf(
--     dish_code string comment '菜品编码',
--     material_code string comment '物料编码',
--     max_loss_rate string comment '最大损耗率',
--     loss_rate string comment '损耗率'
-- )
-- COMMENT '菜品损耗率，查case'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- );
-- create table if not EXISTS argo_2.dwd_jxc_priority_hf(
--     pos_store_id string comment 'pos门店id',
--     store_code string comment '门店编码',
--     material_code string comment '物料编码',
--     dish_unicode string comment '菜品短编码',
--     materia_relate_id string comment '物料关系id'
-- )
-- COMMENT '物料订货优先级，查case'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- );
-- create table if not EXISTS argo_2.dwd_jxc_tb_fgd_hf(
--     pos_store_id string comment 'pos门店id',
--     store_code string comment '门店编码',
--     dish_code string comment '菜品编码',
--     material_code string comment '物料编码',
--     material_name string comment '物料名称',
--     standard_name string comment '规格名称',
--     stock_usage string comment '库存单位用量',
--     stock_unit_code string comment '库存单位编码',
--     stock_unit string comment '库存单位名称', --物料单位
--     dish_unicode string comment '菜品短编码',
--     standard_relate_id string comment '规格关系id',
--     materia_relate_id string comment '物料关系id',
--     priority string comment '优先级'
-- )
-- COMMENT '非锅底菜品物料规格，查case'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- );
WITH ------门店区域BOM
md AS 
(
    SELECT  store_code
            ,store_old_code
            ,pos_store_id
            ,store_name
            ,store_old_name
            ,NVL(city_code,1) AS city_id
            ,1 AS cou
    FROM    argo_2.ads_algo_gyl_base_organization_day_df
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    AND     nation_code = 'CHN'
)
,dwd_jxc_d_bom_hf AS 
(
    SELECT  pos_store_id
            ,store_code
            ,bom_relate_id
            ,dish_code
            ,1 AS rn
    FROM    argo_2.dwd_bom_relate_view_df
    WHERE   ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
) ------损耗率
--写入小时分区，为了查case使用
,dwd_jxc_loss_hf AS 
(
    SELECT  dish_code
            ,material_code
            ,MAX(loss_rate) max_loss_rate
            ,ROUND(1 - MAX(loss_rate) / 100,2) AS loss_rate
    FROM    udi.ods_chain_pro_dish_loss_record_df
    WHERE   ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
    AND     loss_rate > 0
    AND     dr = 'N'
    GROUP BY dish_code
             ,material_code
) ------优先级
--写入小时分区，为了查case使用
,dwd_jxc_priority_hf AS 
(
    SELECT  pos_store_id
            ,store_code
            ,material_code
            ,dish_unicode
            ,materia_relate_id
    FROM    argo_2.dwd_material_relate_priority_df
    WHERE   ds = MAX_PT("argo_2.dwd_material_relate_priority_df")
    AND     rn = 1
)
,table2 AS 
(
    SELECT  id
            ,relate_id
            ,bom_relate_id
            ,material_name
            ,material_code
            ,updated_name
            ,updated_time
            ,updated_code
            ,dr
            ,change_status
            ,channel_code
            ,taste_relate_id
            ,bom_material_type
            ,deduct_id
            ,ds
    FROM    udi.src_pos_pro_bom_material_df
    WHERE   ds = '${bizdate}'
    AND     dr = 'Y'
)
------非锅底类菜品
,tb_fgd AS 
(
    SELECT  pos_store_id
            ,store_code
            ,dish_code
            ,material_code
            ,material_name
            ,standard_name
            ,stock_usage
            ,stock_unit_code
            ,stock_unit --物料单位
            ,dish_unicode
            ,standard_relate_id
            ,materia_relate_id
            ,priority
    FROM    (
                SELECT  a.pos_store_id
                        ,a.store_code
                        ,a.dish_code
                        ,b.material_code
                        ,b.material_name
                        ,b.standard_name
                        ,b.stock_usage
                        ,b.stock_unit_code
                        ,b.stock_unit --物料单位
                        ,b.dish_unicode
                        ,b.standard_relate_id
                        ,materia_relate_id
                        ,priority
                        ,ROW_NUMBER() OVER (PARTITION BY a.pos_store_id,dish_unicode,b.material_code ORDER BY CAST(b.stock_usage AS DOUBLE) DESC ) rn1
                FROM    (
                            SELECT  pos_store_id
                                    ,store_code
                                    ,bom_relate_id
                                    ,dish_code
                            FROM    dwd_jxc_d_bom_hf
                        ) a
                INNER JOIN  (
                                SELECT  bom_relate_id
                                        ,materia_relate_id
                                        ,material_code
                                        ,material_name
                                        ,standard_name
                                        ,standard_relate_id
                                        ,stock_usage
                                        ,stock_unit
                                        ,stock_unit_code
                                        ,dish_unicode
                                        ,priority
                                FROM    udi.src_aidish_pro_bom_stock_consume_df a
                                WHERE   ds = '${bizdate}'
                                AND     status = 'Y'
                                AND     dr = 'N'
                                AND     NOT 
EXISTS(
                                            SELECT  1
                                            FROM    table2
                                            WHERE   a.materia_relate_id = table2.relate_id
                                        ) 
                            ) b
                ON      a.bom_relate_id = b.bom_relate_id -- AND a.rn = 1
            ) 
    WHERE   rn1 = 1
)
,fgd AS 
(
    SELECT  pos_store_id
            ,store_code --门店编码
            ,material_code --物料编码
            ,MAX(material_name) AS material_name --物料名称
            ,material_base_unit_code --库存名称
            ,adb_time AS biz_date --销售日
            ,CAST(SUM(IF(NVL(forecast_qty,0.01) >= 0,NVL(forecast_qty,0.01),0.01) * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0) = 0,0,NVL(MAX(unit_molecule),0) / MAX(unit_denominator)) AS FLOAT) AS forecast_qty --预测量
            ,version AS forecast_version --版本
            ,'final' AS source --来源
            ,ds AS calc_date --计算日
            ,GETDATE() AS etl_time --数据时间
    FROM    (
                SELECT  a.pos_store_id
                        ,a.store_code
                        ,tb2.material_code
                        ,tb2.material_name
                        ,c.material_base_unit_code
                        ,a.adb_time
                        ,ROUND(forecast_qty / NVL(loss.loss_rate,1),2) AS forecast_qty
                        ,tb2.stock_usage
                        ,c.unit_denominator
                        ,c.unit_molecule
                        ,a.version
                        ,j.ds
                FROM    (
                            SELECT  COALESCE(md1.store_code,md2.store_code) AS store_code --门店编码
                                    ,COALESCE(md1.pos_store_id,md2.pos_store_id) AS pos_store_id
                                    ,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode
                                    ,adb_time
                                    ,dish_code
                                    ,SUM(IF(a.dish_type_children_code = '4567',forecast_qty * 1.03,forecast_qty)) AS forecast_qty
                                    ,version
                                    ,ds
                            FROM    alg_prd.ads_forecast_dish_sale_evaluation_di AS a
                            LEFT JOIN md md1
                            ON      a.store_code = md1.store_code
                            LEFT JOIN md md2
                            ON      a.store_code = md2.store_old_code
                            WHERE   ds > '${bizdate}'
                            AND     ds <= '${bizdate_8}'
                            AND     model = 'final'
                            AND     a.dish_unicode NOT IN ('1007115')
                            AND     dish_type_children_code <> '19999'
                            AND     REPLACE(a.dish_unicode,'pg_','') NOT IN (
                                        SELECT  dish_unicode
                                        FROM    alg_prd.ads_forecast_dish_sale_evaluation_di
                                        WHERE   ds > '${bizdate}'
                                        AND     ds <= '${bizdate_8}'
                                        AND     model = 'final'
                                        AND     dish_type_children_code = '19999'
                                        GROUP BY dish_unicode
                                    ) 
                            AND     NOT 
EXISTS(
                                        SELECT  1 --排除掉虎皮凤爪 选择口味的店
                                        FROM    argo_2.dwd_pot_dish_month_ratio_df AS kw
                                        WHERE   kw.ds = MAX_PT('argo_2.dwd_pot_dish_month_ratio_df')
                                        AND     kw.dish_unicode = '1002416'
                                        AND     kw.dish_unicode = a.dish_unicode
                                        AND     kw.pos_store_id = COALESCE(md1.pos_store_id,md2.pos_store_id)
                                    ) 
                            GROUP BY COALESCE(md1.pos_store_id,md2.pos_store_id)
                                     ,COALESCE(md1.store_code,md2.store_code)
                                     ,REPLACE(a.dish_unicode,'pg_','')
                                     ,dish_code
                                     ,adb_time
                                     ,version
                                     ,ds
                        ) AS a
                LEFT JOIN tb_fgd AS tb2
                ON      a.dish_unicode = tb2.dish_unicode
                AND     a.pos_store_id = tb2.pos_store_id
                LEFT JOIN   (
                                SELECT  dish_code
                                        ,material_code
                                        ,max_loss_rate
                                        ,loss_rate
                                FROM    dwd_jxc_loss_hf
                            ) loss
                ON      loss.dish_code = a.dish_code
                AND     loss.material_code = tb2.material_code
                JOIN    (
                            SELECT  forecast_date
                                    ,ds
                            FROM    (
                                        SELECT  forecast_date
                                                ,ds
                                                ,ROW_NUMBER() OVER (PARTITION BY forecast_date ORDER BY ds DESC ) rn1
                                        FROM    alg_prd.dws_forecast_dish_sale_result_di
                                        WHERE   ds = MAX_PT('alg_prd.dws_forecast_dish_sale_result_di')
                                        AND     forecast_date > '${bizdate}'
                                        AND     forecast_date <= '${bizdate_8}'
                                        GROUP BY forecast_date
                                                 ,ds
                                    ) 
                            WHERE   rn1 = 1
                        ) AS j
                ON      j.forecast_date = a.ds
                JOIN    (
                            SELECT  material_code
                                    ,material_unit_code
                                    ,material_base_unit_code
                                    ,unit_denominator
                                    ,unit_molecule
                            FROM    argo_2.dwd_jxc_scm_material_unit_base_df
                            WHERE   ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
                        ) AS c --基本单位
                ON      tb2.material_code = c.material_code
                AND     tb2.stock_unit_code = c.material_unit_code
                AND     CAST(IF(NVL(forecast_qty,0) >= 0,NVL(forecast_qty,0),0) * NVL(tb2.stock_usage,0) AS FLOAT) >= 0
                JOIN    (
                            SELECT  pos_store_id
                                    ,store_code
                                    ,material_code
                                    ,dish_unicode
                                    ,materia_relate_id
                            FROM    dwd_jxc_priority_hf
                        ) e
                ON      tb2.material_code = e.material_code
                AND     a.pos_store_id = e.pos_store_id
                AND     REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode
                AND     tb2.materia_relate_id = e.materia_relate_id
            ) 
    GROUP BY pos_store_id
             ,store_code
             ,material_code
             ,material_base_unit_code
             ,adb_time
             ,version
             ,ds
)
INSERT OVERWRITE TABLE argo_2.dwd_forecast_dish_sale_data_df PARTITION (ds = '${bizdate}',type = 'dish')
SELECT  fgd.pos_store_id --pos门店id
        ,fgd.store_code --门店编码
        ,fgd.material_code --物料编码
        ,fgd.material_name --物料名称
        ,fgd.material_base_unit_code --库存名称
        ,fgd.biz_date --销售日
        ,CAST(CASE   WHEN fgd.material_code = '4001081'
                    AND fgd.pos_store_id IN (
                            SELECT  pos_store_id
                            FROM    md
                            WHERE   store_name LIKE '%北京%'
                                OR store_old_name LIKE '%北京%'
                        )  THEN NVL(fgd.forecast_qty * 1.3,0)
                WHEN fgd.material_code = '4700060' THEN NVL(fgd.forecast_qty * 1.2,0)
                ELSE NVL(fgd.forecast_qty,0)
        END AS FLOAT) AS forecast_qty
        ,fgd.forecast_version --版本
        ,fgd.source --来源
        ,fgd.calc_date --计算日
        ,GETDATE() AS etl_time
        ,100 AS flag
FROM    fgd
;
