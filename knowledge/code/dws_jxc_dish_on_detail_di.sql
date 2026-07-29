--@exclude_input=alg_prd.src_feishu_not_open_mat_di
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
    FROM argo_2.dws_stagint_jxc_dish_on_detail_di
    WHERE ds = '${bizdate}' and process_status_name <> '审核通过'
    UNION 
    SELECT 
        proces_type proces_type,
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
        FROM argo_2.dws_stagint_jxc_dish_on_detail_di
        WHERE ds = '${bizdate}' and process_status_name = '审核通过'
    )t WHERE rn=1
)
,bmd AS (
        SELECT split_part(txzt_text,',',1) AS pos_store_id
        ,split_part(txzt_text,',',2) AS shop_name
        ,split_part(txzt_text,',',3) AS parent_category_name
        ,split_part(txzt_text,',',4) AS material_code
        -- ,b.pos_store_id
    FROM (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                FROM alg_prd.src_feishu_not_open_mat_di 
                WHERE ds = MAX_PT('alg_prd.src_feishu_not_open_mat_di')) AS a  
)

INSERT OVERWRITE TABLE argo_2.dws_jxc_dish_on_detail_di PARTITION (ds = '${bizdate}')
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
    a.dish_list,
    a.recent_open_day,
    a.re_name,
    a.is_blacklist,
    a.is_clutter,
    CASE 
        WHEN a.proces_type IN ('新品上架','赠品上架') AND a.dish_code IS NULL THEN '请关注'
        WHEN a.proces_type IN ('门店上架')  
            AND EXISTS(
                    SELECT 1
                    FROM bmd
                    WHERE a.pos_store_id = bmd.pos_store_id
                    AND a.parent_category_name = bmd.parent_category_name
                    AND a.material_code = bmd.material_code
                    AND a.parent_category_name = '果蔬'
                ) THEN '不开蔬菜门店(物料维度)'
        WHEN a.proces_type IN ('门店上架')  
            AND EXISTS(
                    SELECT 1
                    FROM bmd
                    WHERE a.pos_store_id = bmd.pos_store_id
                    AND a.parent_category_name = bmd.parent_category_name
                    --AND bmd.material_code IS NULL
                    AND a.parent_category_name = '果蔬'
                ) THEN '不开蔬菜门店(分类维度)'
        WHEN a.proces_type IN ('门店上架')  
            AND EXISTS(
                    SELECT 1
                    FROM bmd
                    WHERE a.pos_store_id = bmd.pos_store_id
                    AND a.parent_category_name = bmd.parent_category_name
                    AND a.material_code = bmd.material_code
                    AND a.parent_category_name IN ('常温','冷冻','保鲜','粮油干货')
                ) THEN '不开常温、粮油干货、冷冻、保鲜门店(物料维度)'
        WHEN a.proces_type IN ('门店上架')  
            AND EXISTS(
                    SELECT 1
                    FROM bmd
                    WHERE a.pos_store_id = bmd.pos_store_id
                    AND a.parent_category_name = bmd.parent_category_name
                    --AND bmd.material_code IS NULL
                    AND a.parent_category_name IN ('常温','冷冻','保鲜','粮油干货')
                ) THEN '不开常温、粮油干货、冷冻、保鲜门店(分类维度)'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum = 0 THEN '物料集疑似非智能'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '是' THEN '需要配置'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' AND NVL(is_open_material,'否') = '否' THEN '已配置（不可开）'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND a.if_open = '是' AND is_open_material = '是' THEN '已配置'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND NVL(is_open_material,'否') = '否' THEN '建议配置(不可开)'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND NVL(is_open_material,'否') = '否' THEN '疑似非智能物料'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' THEN '需关注分类'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 1 AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '是' THEN '需关注分类'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '是' AND c.material_code IS NOT NULL THEN '需要配置'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '是' AND c.material_code IS NULL THEN '建议配置(可开)'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' AND is_open_material = '是' AND c.material_code IS NOT NULL THEN '已配置'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' AND NVL(is_open_material,'否') = '否' THEN '已配置（不可开）'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '是' AND c.material_code IS NULL THEN '建议配置(可开)'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' AND is_open_material = '是' AND c.material_code IS NULL THEN '已配置'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '否' AND c.material_code IS NOT NULL THEN '最近物料不可开'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' AND is_open_material = '否' AND c.material_code IS NOT NULL THEN '最近物料不可开(已配)'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' AND is_open_material = '否' AND c.material_code IS NULL THEN '建议配置(不可开)'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '否' THEN '疑似非智能物料'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum > 1 AND a.parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') AND NVL(a.if_open,'否') = '是' THEN '需关注分类'
        WHEN a.proces_type IN ('门店上架') AND b.task_sum >= 1 AND b.open_sum = 0 THEN '延迟处理'  
    END AS mat_status,
    '' AS dish_list_u  --替换物料
FROM dish_on AS a
LEFT JOIN 
(
    SELECT pos_store_id,dish_code,re_name,
            SUM(IF(task_config_status = '是',1,0)) AS task_sum,
            SUM(IF(is_open_material = '是',1,0)) AS open_sum
    FROM dish_on
    WHERE proces_type LIKE '%上架%'
    GROUP BY pos_store_id,dish_code,re_name
) AS b ON a.pos_store_id = b.pos_store_id AND a.dish_code = b.dish_code AND a.re_name = b.re_name
LEFT JOIN (
    SELECT pos_store_id,
            dish_code,
            re_name,
            material_code,
            if_open
    FROM (
        SELECT pos_store_id,
            dish_code,
            re_name,
            if_open,
            material_code,
            row_number() OVER (PARTITION BY pos_store_id,dish_code,re_name ORDER BY NVL(recent_open_day,'00000000') DESC) rn
    FROM dish_on
    WHERE proces_type LIKE '%上架%'
    )t WHERE rn = 1
) AS c ON a.pos_store_id = c.pos_store_id AND a.dish_code = c.dish_code AND a.re_name = c.re_name AND a.material_code = c.material_code
WHERE a.proces_type LIKE '%上架%'
  AND NOT EXISTS( --剔除掉先上架后下架的菜品
        SELECT 1
        FROM argo_2.dws_stagint_jxc_dish_off_detail_di AS nt
        WHERE ds='${bizdate}'
        AND nt.proces_type LIKE '%下架%' 
        AND nt.process_status_name = '审核通过'
        AND a.pos_store_id = nt.pos_store_id
        AND a.dish_code = nt.dish_code
        AND nt.off_shelf_date > a.off_shelf_date
  )



-- DROP TABLE dws_jxc_dish_on_detail_di;
-- CREATE TABLE IF NOT EXISTS dws_jxc_dish_on_detail_di(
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
-- COMMENT '菜品上架告警表-记录菜品上架的详细信息和相关物料状态'
-- PARTITIONED BY (ds STRING COMMENT '日期分区');