--@exclude_input=alg_prd.src_feishu_dish_must_di
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd.src_aidish_pro_dish_bom_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-16 13:35:40
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH dish_on as (
    SELECT 
        proces_type,
        off_shelf_date,
        process_status_name,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        dish_category,
        material_code,
        material_name,
        if_open,
        if_replace_open,
        is_open_material,
        task_config_status,
        parent_category_name,
        category_name,
        direct_delivery_open_status,
        bom_list,
        dish_list,
        recent_open_day,
        area,
        re_name,
        is_blacklist,
        is_clutter
    FROM argo_2.dws_stagint_jxc_dish_off_detail_di
    WHERE ds = '${bizdate}' and process_status_name <> '审核通过'
    UNION 
    SELECT 
        proces_type,
        off_shelf_date,
        process_status_name,
        pos_store_id,
        store_name,
        dish_code,
        dish_name,
        dish_category,
        material_code,
        material_name,
        if_open,
        if_replace_open,
        is_open_material,
        task_config_status,
        parent_category_name,
        category_name,
        direct_delivery_open_status,
        bom_list,
        dish_list,
        recent_open_day,
        area,
        re_name,
        is_blacklist,
        is_clutter
    FROM (
        SELECT 
            *,RANK() OVER (PARTITION BY pos_store_id,dish_code ORDER BY off_shelf_date DESC ) AS rn
        FROM argo_2.dws_stagint_jxc_dish_off_detail_di
        WHERE ds = '${bizdate}' and process_status_name = '审核通过'
    )t WHERE rn=1
)
,dish_bs AS (
    SELECT split_part(txzt_text,',',1) AS shop_id
    ,split_part(txzt_text,',',2) AS shop_name
    ,split_part(txzt_text,',',3) AS dish_code
FROM (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_feishu_dish_must_di 
             WHERE ds = MAX_PT('alg_prd.src_feishu_dish_must_di')) AS a 

)


INSERT OVERWRITE TABLE argo_2.dws_jxc_dish_off_detail_di PARTITION (ds = '${bizdate}')
SELECT 
    a.proces_type,
    a.off_shelf_date,
    a.process_status_name,
    a.pos_store_id,
    a.store_name,
    a.area,
    a.dish_code,
    a.dish_name,
    a.dish_category,
    a.material_code,
    a.material_name,
    a.parent_category_name,
    a.category_name,
    a.if_open,
    a.if_replace_open,
    a.bom_list,
    a.is_open_material,
    a.direct_delivery_open_status,
    a.task_config_status,
    NVL(a.dish_list,'') || ' 关联上架菜品:' || NVL(dish_list_u,'空') AS dish_list,
    a.recent_open_day,
    a.re_name,
    '-' AS is_blacklist,
    '-' AS is_clutter, --小料台
    CASE 
        WHEN NVL(a.if_open,'否') = '否' THEN '不关注'
        WHEN a.material_code IS NOT NULL AND a.if_open = '是' AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') THEN '需关注分类'    
        WHEN a.material_code IS NOT NULL AND a.if_open = '是' AND a.dish_list IS NOT NULL 
            AND EXISTS(
                SELECT 1
                FROM alg_prd.src_aidish_pro_dish_bom_df AS z
                WHERE z.ds = MAX_PT('alg_prd.src_aidish_pro_dish_bom_df')
                AND z.main_dish_flag = 1
                AND z.change_status = 1
                AND z.area_type = '1'
                AND z.channel_code = 'POS'
                AND a.dish_code = z.dish_code
            )
            THEN '需要配置(主菜品)'     
        WHEN a.material_code IS NOT NULL AND a.if_open = '是' AND a.dish_list IS NOT NULL 
            AND NOT EXISTS(
                SELECT 1
                FROM alg_prd.src_aidish_pro_dish_bom_df AS z
                WHERE z.ds = MAX_PT('alg_prd.src_aidish_pro_dish_bom_df')
                AND z.main_dish_flag = 1
                AND z.change_status = 1
                AND z.area_type = '1'
                AND z.channel_code = 'POS'
                AND a.dish_code = z.dish_code
            )
            THEN '不需要配置'    
        WHEN a.material_code IS NOT NULL AND a.if_open = '是' AND a.dish_list IS NULL THEN '需要配置'
        WHEN a.process_status_name IN ('待审核','审核中')
            AND EXISTS(
                SELECT 1
                FROM dish_bs
                WHERE dish_bs.dish_code = a.dish_code
                AND dish_bs.shop_id = a.pos_store_id
            )
        THEN '必上菜品校验'
    END AS mat_status,
    CASE WHEN a.parent_category_name IN ('火锅底料') AND a.if_open = '否' THEN b.dish_list_u END AS dish_list_u  --替换物料
    
FROM dish_on AS a
LEFT JOIN 
(
    SELECT pos_store_id,
          material_code,
          WM_CONCAT(DISTINCT ',' ,dish_code || ':' || dish_name) AS dish_list_u
    FROM argo_2.dws_stagint_jxc_dish_on_detail_di
    WHERE ds = '${bizdate}' and proces_type LIKE '%上架%'
    GROUP BY pos_store_id, material_code
) AS b ON a.pos_store_id = b.pos_store_id AND a.material_code = b.material_code
WHERE a.proces_type LIKE '%下架%'
  AND NOT EXISTS( --剔除掉先下架后上架的菜品
        SELECT 1
        FROM argo_2.dws_stagint_jxc_dish_on_detail_di AS nt
        WHERE ds = '${bizdate}' and nt.proces_type LIKE '%上架%'
        AND nt.process_status_name = '审核通过'
        AND a.pos_store_id = nt.pos_store_id
        AND a.dish_code = nt.dish_code
        AND nt.off_shelf_date > a.off_shelf_date
  )
;


-- DROP TABLE dws_jxc_dish_off_detail_di;
-- CREATE TABLE IF NOT EXISTS dws_jxc_dish_off_detail_di(
-- 	proces_type STRING COMMENT '处理类型',
--     off_shelf_date STRING COMMENT '生效时间',
--     process_status_name STRING COMMENT '处理状态名称',
--     pos_store_id STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
--     area STRING COMMENT '大区',
--     dish_code STRING COMMENT '菜品编码',
--     dish_name STRING COMMENT '菜品名称',
--     dish_category STRING COMMENT '菜品分类',
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     parent_category_name STRING COMMENT '一级物料分类',
--     category_name STRING COMMENT '二级物料分类',
--     if_open STRING COMMENT '是否智能开货物料',
--     if_replace_open STRING COMMENT '是否配置替换物料集',
--     bom_list STRING COMMENT '替换物料集信息',
--     is_open_material STRING COMMENT '蜀海是否可开货',
--     direct_delivery_open_status STRING COMMENT '直送是否可开货',
--     task_config_status STRING COMMENT '是否可加入智能物料',
--     dish_list STRING COMMENT '物料对应其他菜品',
--     recent_open_day STRING COMMENT '最近开货日',
--     re_name STRING COMMENT '物料集信息',
--     is_blacklist STRING COMMENT '是否黑名单物料',
--     is_clutter STRING COMMENT '小料台物料',
--     mat_status STRING COMMENT '店物料处理状态',
--     dish_list_u STRING COMMENT '替换菜品'
-- ) 
-- COMMENT '菜品下架告警表-记录菜品下架的详细信息和相关物料状态'
-- PARTITIONED BY (ds STRING COMMENT '日期分区');