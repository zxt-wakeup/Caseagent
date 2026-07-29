--@exclude_input=argo_2.ads_argo_dish_profit_abcde_di
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
-- 目标：获取门店-物料-营业日粒度的“最后一次盘点时间”。
-- 这里的盘点动作通过库存变更类型识别：
-- 1. REDUCE_INVENTORY_LOSS：盘亏
-- 2. ADD_INVENTORY_PROFIT：盘盈
-- 同时只保留带 WASTAGE 标记的物料。
set odps.sql.allow.fullscan=false;
WITH pd_new AS (
SELECT  a.shop_id --盘点
        ,a.material_code
        ,MAX(a.change_time) AS change_time --最后变更时间
        ,IF(CAST(SUBSTR(a.change_time,12,2) AS BIGINT) >= 8,TO_CHAR(a.change_time,'yyyymmdd'),TO_CHAR(DATEADD(a.change_time,-1,'dd'),'yyyymmdd')) AS busi_date
FROM    (
            SELECT  *
            FROM    udi.ods_chain_scm_material_change_record_df
            WHERE   ds = '${bizdate}'
            AND     change_time > TO_DATE('${start_date}','yyyymmdd')
            AND     change_time <= TO_DATE('${today}','yyyymmdd')
        ) a
INNER JOIN  (
                SELECT  *
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
            ) b
ON      b.pos_store_id = a.shop_id
LEFT JOIN   (
                SELECT  pos_store_id
                        ,material_code
                        ,'X' AS flag
                FROM    argo_2.dwd_dish_status_df
                WHERE   ds = MAX_PT("argo_2.dwd_dish_status_df")
                AND     is_sale = 'Y'
                AND     is_delete = 'N'
                GROUP BY pos_store_id
                         ,material_code
            ) c
ON      a.shop_id = c.pos_store_id
AND     c.material_code = a.material_code
WHERE   a.change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')--盘点
AND     
EXISTS(
            SELECT  1
            FROM    argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE   xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
            AND     a.material_code = xlt.material_code
            AND     xlt.dr = 'N'
            AND     xlt.config_type = 'LABEL'
            AND     xlt.config_value = 'WASTAGE'
        ) 
GROUP BY a.shop_id
         ,         --盘点
                  a.material_code
         ,IF(CAST(SUBSTR(a.change_time,12,2) AS BIGINT) >= 8,TO_CHAR(a.change_time,'yyyymmdd'),TO_CHAR(DATEADD(a.change_time,-1,'dd'),'yyyymmdd'))

),
detail AS 
(
    SELECT  a.shop_id  --门店
            ,a.shop_name
            ,a.material_code --物料编码
            ,a.material_name
            ,SUM(change_amount) AS change_amount
            ,SUM(old_amount) AS old_amount
            ,1 - SUM(change_amount) / SUM(old_amount) AS change_accu_ratio
            ,MAX(a.change_time) AS change_time -- 当天最后一次盘点变更时间
            -- 业务日切到早上 8 点：
            -- 8 点前发生的盘点记到上一营业日，8 点及以后记到当天。
            ,IF(CAST(SUBSTR(a.change_time,12,2) AS BIGINT) >= 8,TO_CHAR(a.change_time,'yyyymmdd'),TO_CHAR(DATEADD(a.change_time,-1,'dd'),'yyyymmdd')) AS busi_date
    FROM    (
                -- 先从库存流水中取出门店、物料、变更时间明细。
                SELECT  shop_id --门店id
                        ,shop_name
                        ,shop_code
                        ,material_code --物料编码
                        ,material_name
                        ,change_time --变更时间
                        ,change_type
                        ,change_amount --变更数量，
                        ,old_amount --变更前数量
                        ,ds
                FROM    udi.ods_chain_scm_material_change_record_df
                WHERE   ds = '${bizdate}'
                AND change_time > TO_DATE('${start_date}','yyyymmdd')
                AND  change_time <= TO_DATE('${today}','yyyymmdd') -- 只取盘点相关的两类库存调整流水：盘亏 / 盘盈。
            ) a
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b --门店编码基本信息表-关联三方门店
    ON      b.ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
    AND     b.pos_store_id = a.shop_id
    JOIN    pd_new --限制为每日最后一次盘点
    ON      a.shop_id = pd_new.shop_id
    AND     a.material_code = pd_new.material_code
    AND     a.change_time = pd_new.change_time
    LEFT JOIN   (
                    -- 门店当前在售且未删除的物料状态。
                    -- 这里虽然结果未直接出现在 select 中，但可以作为后续扩展筛选的预留关联。
                    SELECT  pos_store_id
                            ,material_code
                            ,'X' AS flag
                    FROM    argo_2.dwd_dish_status_df --物料对应菜品预售状态
                    WHERE   ds = MAX_PT("argo_2.dwd_dish_status_df")
                    AND     is_sale = 'Y' --在售
                    AND     is_delete = 'N' --没有删除
                    GROUP BY pos_store_id
                             ,material_code
                ) c
    ON      a.shop_id = c.pos_store_id
    AND     c.material_code = a.material_code
    WHERE   a.change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT') -- 只保留配置了 WASTAGE 标签的物料。
    -- AND --消耗品    
-- EXISTS(
--                 SELECT  1
--                 FROM    argo_2.src_scm_material_configuration_item_df AS xlt
--                 WHERE   xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df') --获取表中最大的分区
--                 AND     a.material_code = xlt.material_code --物料在最大的分区中
--                 AND     xlt.dr = 'N'
--                 AND     xlt.config_type = 'LABEL'
--                 AND     xlt.config_value = 'WASTAGE'
--             )  -- 同一门店、物料、营业日下取最大变更时间，得到“该营业日最后一次盘点”。
    GROUP BY a.shop_id --门店
             ,a.shop_name
             ,a.material_code --物料编码
             ,a.material_name
             ,IF(CAST(SUBSTR(a.change_time,12,2) AS BIGINT) >= 8,TO_CHAR(a.change_time,'yyyymmdd'),TO_CHAR(DATEADD(a.change_time,-1,'dd'),'yyyymmdd'))
            
)
,
--中台+智能开货门店
valid_stores AS 
(
    SELECT  t1.pos_store_id
            ,t1.store_name
    FROM    (
                SELECT  DISTINCT pos_store_id
                        ,store_name
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) t1
    INNER JOIN  (
                    SELECT  store_name
                    FROM    argo_2.src_feishu_argo_mid_store_df
                    WHERE   ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
                    AND     flag = '是'
                ) t2
    ON      t1.store_name = t2.store_name
    GROUP BY t1.pos_store_id
            ,t1.store_name
),
material_band AS (
SELECT
    pos_store_id,
    material_code,
    MIN(abc_band) AS material_band
FROM (
    SELECT DISTINCT
        m.pos_store_id,
        m.material_code,
        d.abc_band
    FROM argo_2.dwd_dish_status_df m
     JOIN argo_2.ads_argo_dish_profit_abcde_di d
        ON m.dish_unicode = d.dish_unicode
        AND d.ds = MAX_PT('argo_2.ads_argo_dish_profit_abcde_di')   -- 取菜品表最大分区
    WHERE m.ds = MAX_PT('argo_2.dwd_dish_status_df')                -- 取物料关系表最大分区
      AND m.is_sale = 'Y'
      AND m.is_delete = 'N'
) t
GROUP BY pos_store_id, material_code
)
INSERT OVERWRITE TABLE argo_2.ads_material_configuration_monitor_df PARTITION (ds = '${bizdate}')
SELECT  busi_date
        ,change_time
        ,shop_id --门店
        ,shop_name
        ,a.material_code --物料编码
        ,material_name
        ,change_amount
        ,old_amount
        ,change_accu_ratio
        -- 业务日切到早上 8 点：
        -- 8 点前发生的盘点记到上一营业日，8 点及以后记到当天。
        ,CASE   WHEN change_accu_ratio < '${change_accu_ratio}' THEN 1
                ELSE 0
        END AS warning,
        coalesce(b.material_band,'E') AS band
        ,'${bizdate}' AS calc_date
FROM    detail a LEFT JOIN 
material_band b on a.material_code = b.material_code  AND a.shop_id = b.pos_store_id
where shop_name in (SELECT store_name from valid_stores)

--   CREATE TABLE IF NOT EXISTS argo_2_dev.ads_turnover_monitor_df (
--     stat_date           STRING COMMENT '统计日期（最近一天）',
--     dimension           STRING COMMENT '监控维度',
--     store_code          STRING COMMENT '门店编码',
--     store_name          STRING COMMENT '门店名称',
--     category_code       STRING COMMENT '品类编码',
--     category_name       STRING COMMENT '品类名称',
--     material_code       STRING COMMENT '物料编码',
--     material_name       STRING COMMENT '物料名称',
--     recent_turnover_days DECIMAL(10,4) COMMENT '最近一天周转天数',
--     history_turnover_days DECIMAL(10,4) COMMENT '历史7天周转天数',
--     change_rate         DECIMAL(10,4) COMMENT '波动率（绝对值）',
--     threshold_pct       DECIMAL(10,4) COMMENT '预警阈值',
--     warning             INT COMMENT '预警标记（1=波动超阈值）',
--     etl_time            STRING COMMENT '数据写入时间'
-- )
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='指标计算中台门店表_周转天数监控');
-- ALTER TABLE argo_2.ads_turnover_monitor_df 
-- ADD COLUMNS (
--     band  STRING COMMENT '利润band'
-- );