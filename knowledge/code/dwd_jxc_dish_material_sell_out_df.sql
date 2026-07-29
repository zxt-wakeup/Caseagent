--odps sql 
--********************************************************************--
--创建时间:2026-05-19 11:15:38
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：参数：${today} 业务日 yyyymmdd；${bizdate} BOM/物料集分区日
--加工逻辑：目标表：argo_2_dev.dwd_jxc_dish_material_sell_out_df（建表见 dwd_jxc_dish_material_sell_out.sql）
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_dish_material_sell_out_df(
--     store_code STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
--     pos_store_id STRING COMMENT 'pos门店id',
--     dish_code STRING COMMENT '菜品编码',
--     dish_name STRING COMMENT '菜品名称',
--     dish_unicode STRING COMMENT '菜品unicode',
--     category_id STRING COMMENT '菜品分类id',
--     create_time STRING COMMENT '售罄开始时间',
--     sellout_hour BIGINT COMMENT '售罄小时(半点进位)',
--     cancle_time STRING COMMENT '售罄取消时间',
--     bom_path STRING COMMENT 'BOM路径: fgd/gd_kw/gd_fkw',
--     taste_relate_id STRING COMMENT '口味关联id(锅底有口味)',
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     bom_material_usage DOUBLE COMMENT 'BOM物料用量',
--     unit_conversion_rate DOUBLE COMMENT '库存单位换算系数'
-- )
-- COMMENT '门店菜品售罄物料BOM明细'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- )
-- LIFECYCLE 60
-- ;

WITH
sellout_store_dish AS (
    SELECT  data_time
            ,store_code
            ,store_name
            ,dish_name
            ,dish_code
            ,create_time
            ,cancle_time
    FROM    uds.ads_itm_sell_out_increase_di
    WHERE   ds = '${today}'
    AND     TO_CHAR(create_time, 'yyyymmdd') = '${today}'
    AND     buss_status_descr = '营业'
)
,store_org AS (
    SELECT  store_code
            ,pos_store_id
    FROM    (
                SELECT  store_code
                        ,pos_store_id
                        ,ROW_NUMBER() OVER (
                            PARTITION BY store_code
                            ORDER BY pos_store_id
                        ) AS rn
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                AND     store_code IS NOT NULL
                AND     pos_store_id IS NOT NULL
            ) t
    WHERE   rn = 1
)
,dish_base AS (
    SELECT  dish_code
            ,MAX(dish_name) AS dish_name
            ,MAX(dish_unicode) AS dish_unicode
    FROM    cmdm.dim_itm_dish
    WHERE   ds = MAX_PT('cmdm.dim_itm_dish')
    AND     dish_unicode IS NOT NULL
    GROUP BY dish_code
)
,dish_classify AS (
    SELECT  pos_store_id
            ,dish_code
            ,MAX(category_id) AS category_id
    FROM    argo_2.dwd_dish_basck_classify_df
    WHERE   ds = MAX_PT('argo_2.dwd_dish_basck_classify_df')
    GROUP BY pos_store_id
             ,dish_code
)
,sellout_dish_classify AS (
    SELECT  s.data_time
            ,s.store_code
            ,s.store_name
            ,s.dish_name
            ,s.dish_code
            ,s.create_time
            ,s.cancle_time
            ,so.pos_store_id
            ,REPLACE(NVL(d.dish_unicode, ''), 'pg_', '') AS dish_unicode
            ,cls.category_id
    FROM    sellout_store_dish s
    LEFT JOIN store_org so
    ON      s.store_code = so.store_code
    LEFT JOIN dish_base d
    ON      s.dish_code = d.dish_code
    LEFT JOIN dish_classify cls
    ON      so.pos_store_id = cls.pos_store_id
    AND     s.dish_code = cls.dish_code
)
,bom_relate AS (
    SELECT  pos_store_id
            ,store_code
            ,dish_code
            ,bom_relate_id
    FROM    argo_2.dwd_bom_relate_view_df
    WHERE   ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
    GROUP BY pos_store_id
             ,store_code
             ,dish_code
             ,bom_relate_id
)
,bom_stock_consume AS (
    SELECT  bom_relate_id
            ,dish_unicode
            ,material_code
            ,material_name
            ,stock_usage
            ,stock_unit_code
    FROM    udi.src_aidish_pro_bom_stock_consume_df
    WHERE   ds = '${today}'
    AND     status = 'Y'
    AND     dr = 'N'
    AND     stock_usage > 0
)

-- 路径1：非锅底 tb_fgd
,bom_fgd_raw AS (
    SELECT  rel.store_code
            ,rel.dish_code
            ,REPLACE(mat.dish_unicode, 'pg_', '') AS dish_unicode
            ,mat.material_code
            ,mat.material_name
            ,mat.stock_usage
            ,mat.stock_unit_code
            ,ROW_NUMBER() OVER (
                PARTITION BY rel.pos_store_id
                            ,REPLACE(mat.dish_unicode, 'pg_', '')
                            ,mat.material_code
                ORDER BY CAST(mat.stock_usage AS INT) DESC
            ) AS rn
    FROM    bom_relate rel
    INNER JOIN bom_stock_consume mat
    ON      rel.bom_relate_id = mat.bom_relate_id
)
,bom_fgd AS (
    SELECT  store_code
            ,dish_code
            ,dish_unicode
            ,material_code
            ,material_name
            ,stock_usage
            ,stock_unit_code
            ,CAST(NULL AS STRING) AS taste_relate_id
            ,'fgd' AS bom_path
    FROM    bom_fgd_raw
    WHERE   rn = 1
)

-- 路径2：锅底-有口味 tb_gd_kw
,bom_gd_kw_inner AS (
    SELECT  rel.store_code
            ,rel.dish_code
            ,rel.pos_store_id
            ,wl.taste_relate_id
            ,wl.materia_relate_id
            ,REPLACE(wl.dish_unicode, 'pg_', '') AS dish_unicode
            ,wl.material_code
            ,wl.material_name
            ,wl.stock_usage
            ,wl.stock_unit_code
    FROM    bom_relate rel
    INNER JOIN (
                SELECT  bom_relate_id
                        ,taste_relate_id
                        ,materia_relate_id
                        ,material_code
                        ,material_name
                        ,stock_usage
                        ,stock_unit_code
                        ,dish_unicode
                FROM    udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
                WHERE   ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
                AND     bom_material_type = '2'
                AND     stock_usage > 0
            ) wl
    ON      rel.bom_relate_id = wl.bom_relate_id
)
,bom_gd_kw_raw AS (
    SELECT  store_code
            ,dish_code
            ,dish_unicode
            ,material_code
            ,material_name
            ,stock_usage
            ,stock_unit_code
            ,taste_relate_id
            ,ROW_NUMBER() OVER (
                PARTITION BY pos_store_id
                            ,dish_unicode
                            ,material_code
                            ,materia_relate_id
                            ,taste_relate_id
                ORDER BY CAST(stock_usage AS INT) DESC
            ) AS rn
    FROM    bom_gd_kw_inner
)
,bom_gd_kw AS (
    SELECT  store_code
            ,dish_code
            ,dish_unicode
            ,material_code
            ,material_name
            ,stock_usage
            ,stock_unit_code
            ,taste_relate_id
            ,'gd_kw' AS bom_path
    FROM    bom_gd_kw_raw
    WHERE   rn = 1
)

-- 路径3：锅底-无口味 tb_gd_fkw
,bom_gd_fkw_bridge AS (
    SELECT  rel.pos_store_id
            ,rel.store_code
            ,rel.dish_code
            ,rel.bom_relate_id
    FROM    bom_relate rel
    INNER JOIN (
                SELECT  bom_relate_id
                FROM    udi.src_ipms_pro_bom_material_df
                WHERE   dr = 'N'
                AND     ds = '${today}'
                AND     bom_material_type = '1'
                GROUP BY bom_relate_id
            ) wl
    ON      rel.bom_relate_id = wl.bom_relate_id
)
,bom_gd_fkw_raw AS (
    SELECT  br.store_code
            ,br.dish_code
            ,REPLACE(mat.dish_unicode, 'pg_', '') AS dish_unicode
            ,mat.material_code
            ,mat.material_name
            ,mat.stock_usage
            ,mat.stock_unit_code
            ,ROW_NUMBER() OVER (
                PARTITION BY br.pos_store_id
                            ,REPLACE(mat.dish_unicode, 'pg_', '')
                            ,mat.material_code
                ORDER BY CAST(mat.stock_usage AS INT) DESC
            ) AS rn
    FROM    bom_gd_fkw_bridge br
    INNER JOIN bom_stock_consume mat
    ON      br.bom_relate_id = mat.bom_relate_id
)
,bom_gd_fkw AS (
    SELECT  store_code
            ,dish_code
            ,dish_unicode
            ,material_code
            ,material_name
            ,stock_usage
            ,stock_unit_code
            ,CAST(NULL AS STRING) AS taste_relate_id
            ,'gd_fkw' AS bom_path
    FROM    bom_gd_fkw_raw
    WHERE   rn = 1
)
,bom_material_union AS (
    SELECT  store_code
            ,dish_code
            ,dish_unicode
            ,material_code
            ,material_name
            ,stock_usage
            ,stock_unit_code
            ,taste_relate_id
            ,bom_path
    FROM    bom_fgd
    UNION ALL
    SELECT  store_code
            ,dish_code
            ,dish_unicode
            ,material_code
            ,material_name
            ,stock_usage
            ,stock_unit_code
            ,taste_relate_id
            ,bom_path
    FROM    bom_gd_kw
    UNION ALL
    SELECT  store_code
            ,dish_code
            ,dish_unicode
            ,material_code
            ,material_name
            ,stock_usage
            ,stock_unit_code
            ,taste_relate_id
            ,bom_path
    FROM    bom_gd_fkw
)
,bom_material_detail AS (
    SELECT  bom.store_code
            ,bom.dish_code
            ,bom.dish_unicode
            ,bom.material_code
            ,bom.material_name
            ,bom.stock_usage AS bom_material_usage
            ,bom.taste_relate_id
            ,bom.bom_path
            ,IF(
                NVL(unit.unit_denominator, 0) = 0,
                0,
                NVL(unit.unit_molecule, 0) / unit.unit_denominator
            ) AS unit_conversion_rate
    FROM    bom_material_union bom
    LEFT JOIN argo_2.dwd_jxc_scm_material_unit_base_df unit
    ON      bom.material_code = unit.material_code
    AND     bom.stock_unit_code = unit.material_unit_code
    AND     unit.ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
)
,sellout_material_result AS (
    SELECT  s.data_time
            ,s.store_code
            ,s.store_name
            ,s.pos_store_id
            ,s.dish_code
            ,s.dish_name
            ,s.dish_unicode
            ,s.category_id
            ,TO_CHAR(s.create_time, 'yyyy-mm-dd hh:mi:ss') AS create_time
            ,CAST(
                CASE
                    WHEN MINUTE(s.create_time) >= 30 THEN HOUR(DATEADD(s.create_time, 1, 'hh'))
                    ELSE HOUR(s.create_time)
                END AS BIGINT
            ) AS sellout_hour
            ,TO_CHAR(s.cancle_time, 'yyyy-mm-dd hh:mi:ss') AS cancle_time
            ,b.bom_path
            ,b.taste_relate_id
            ,b.material_code
            ,b.material_name
            ,CAST(b.bom_material_usage AS DOUBLE) AS bom_material_usage
            ,CAST(b.unit_conversion_rate AS DOUBLE) AS unit_conversion_rate
    FROM    sellout_dish_classify s
    LEFT JOIN bom_material_detail b
    ON      s.store_code = b.store_code
    AND     s.dish_unicode = b.dish_unicode
    AND     (
                (
                    b.bom_path = 'fgd'
                    AND     NVL(s.category_id, '') <> '19999'
                    AND     s.dish_unicode NOT IN ('1007115', '1002416')
                )
                OR (
                    b.bom_path = 'gd_kw'
                    AND     (
                                s.category_id = '19999'
                                OR      s.dish_unicode = '1002416'
                            )
                )
                OR (
                    b.bom_path = 'gd_fkw'
                    AND     s.category_id = '19999'
                )
            )
)

INSERT OVERWRITE TABLE argo_2_dev.dwd_jxc_dish_material_sell_out_df PARTITION (ds = '${today}')
SELECT  store_code
        ,store_name
        ,pos_store_id
        ,dish_code
        ,dish_name
        ,dish_unicode
        ,category_id
        ,create_time
        ,sellout_hour
        ,cancle_time
        ,bom_path
        ,taste_relate_id
        ,material_code
        ,material_name
        ,bom_material_usage
        ,unit_conversion_rate
FROM    sellout_material_result
;
