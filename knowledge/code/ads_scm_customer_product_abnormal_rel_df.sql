--odps sql 
--********************************************************************--
--创建时间:2026-01-23 14:27:16
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as (
select pos_store_id,
    shop_name,
    material_code, 
    material_name,
    safe_day,
    if_clutter
    from argo_2.dwd_strategy_inputdata_merge_hf 
where ds = MAX_PT('argo_2.dwd_strategy_inputdata_merge_hf')
)
,
table2 as (
SELECT 
    shop_id,
    material_code,
    material_name,
    material_unit,
    change_time,
    old_amount,
    change_amount,
    sorting_inventory
FROM (
    SELECT 
        a.shop_id,
        a.material_code,
        a.material_name,
        material_unit,
        CAST(a.inventory_date AS datetime) AS change_time,
        ROUND(NVL(available_stock, 0), 2) AS old_amount,
        ROUND(NVL(change_amount, 0), 2) AS change_amount,
        ROUND(NVL(sorting_inventory, 0), 2) AS sorting_inventory,
        ROW_NUMBER() OVER (
            PARTITION BY shop_id, material_code 
            ORDER BY CAST(a.inventory_date AS datetime) DESC
        ) AS rn
    FROM udi.src_scm_inventory_count_details_df23 AS a
    WHERE ds = max_pt('udi.src_scm_inventory_count_details_df23')
        AND REPLACE(SUBSTR(inventory_date,1,10),'-','') >= '${bizdate_30}'
) t
WHERE rn = 1
)
--insert overwrite table argo_2.ads_scm_recent_change_tag_df PARTITION (ds = '${today}')
,table3 as (
SELECT 
    a.pos_store_id,
    a.shop_name,
    a.material_code, 
    a.material_name,
    a.safe_day,
    case 
        when a.if_clutter = '1' then '是'
        else '否'
    end as if_consumable,
    b.change_time,
    b.old_amount,
    b.change_amount,
    CASE  
        WHEN b.shop_id IS NULL THEN '近30天无盘点记录'
        WHEN ABS(b.change_amount) >= 10 
             AND ABS(b.change_amount) /NULLIF(b.old_amount, 0) > 0.3 
             THEN '最近一次盘点异常'
        ELSE '盘点正常'
    END AS change_tag
FROM table1 a 
LEFT JOIN table2 b
    ON a.pos_store_id = b.shop_id
    AND a.material_code = b.material_code
where REPLACE(SUBSTR(change_time,1,10),'-','') = '${today}'
and  EXISTS (
    SELECT 1
    FROM argo_2.src_seal_stock_scm_inventory_hi s
    WHERE s.ds = MAX_PT('argo_2.src_seal_stock_scm_inventory_hi')
      AND a.pos_store_id = s.shop_id
      AND a.material_code = s.material_code
)
)
,ranked_data AS (
    SELECT 
        pos_store_id,
        shop_name,
        material_code,
        material_name,
        safe_day,
        if_consumable,
        change_time,
        old_amount,
        change_amount,
        change_tag,
        ROW_NUMBER() OVER (
            PARTITION BY pos_store_id 
            ORDER BY ABS(change_amount) DESC
        ) AS rn
    FROM table3
    WHERE change_tag = '最近一次盘点异常'
)
,result as (
SELECT 
    pos_store_id,
    shop_name,
    material_code,
    material_name,
    safe_day,
    if_consumable,
    change_time,
    old_amount,
    change_amount,
    change_tag
FROM ranked_data
WHERE rn <= 5
ORDER BY pos_store_id, ABS(change_amount) DESC
)

INSERT OVERWRITE TABLE argo_2.ads_scm_customer_product_abnormal_rel_df PARTITION (ds = '${bizdate}')
SELECT main.id,
        main.corp_code,
        main.customer_code,
        main.source_code,
        main.sku_code,
        main.spu_code,
        main.storage_type,
        main.storage_code,
        main.storage_name,
        main.is_default,
        main.min_quantity,
        main.creator,
        main.create_time,
        main.last_modifier,
        main.last_modify_time,
        main.status,
        main.category_third_id,
        main.sku_name,
        main.sku_type,
        main.sap_code,
        main.unit_name,
        main.unit_code,
        main.sku_specs,
        main.sku_name_py_full,
        main.sku_name_py_short,
        main.business_type,
        main.category_name,
        main.sap_shop_code,
        main.shop_code,
        main.shop_id,
        main.shop_name,
        main.city_code,
        main.city_name,
        main.province_name,
        main.province_code,
        main.dr,
        CAST(UNIX_TIMESTAMP(GETDATE()) AS BIGINT) AS etl_time,
        gp.material_group_id,
        cate.category_two_id,
        cate.category_two_name,
        cate.category_one_id,
        cate.category_one_name,
        incr.category_id as own_category_id,
        incr.category_name as own_category_name,
        incr.parent_category_id own_category_parent_id,
        incr.parent_category_name AS own_category_parent_name,
        CAST(UNIX_TIMESTAMP(GETDATE()) AS BIGINT) AS version
FROM(
    SELECT *
    FROM udi.ods_chain_scm_customer_product_rel_df 
    WHERE ds = MAX_PT('udi.ods_chain_scm_customer_product_rel_df')
)main
inner join table3 t1 
ON main.shop_id = t1.pos_store_id
    AND main.sap_code = t1.material_code
LEFT JOIN argo_2.src_jxc_scm_material_group_relation_df AS gp  ---获取物料集分类
  ON main.sap_code = gp.material_code
 AND gp.ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
 AND gp.dr = 'N'
LEFT OUTER JOIN(
    -- 获取三级分类的一二级信息
    SELECT three.category_id -- 三级分类
            ,two.category_id AS category_two_id -- 二级分类id
            ,two.category_name AS category_two_name -- 二级分类名称
            ,one.category_id AS category_one_id -- 一级分类id
            ,one.category_name AS category_one_name -- 一级分类名称
    FROM(
        SELECT parent_category_id -- 二级分类
                ,category_id -- 三级分类
        FROM udi.ods_chain_t_category_df 
        WHERE ds = '${bizdate}'
    )three
    LEFT OUTER JOIN(
        SELECT category_id -- 二级分类
                ,category_name -- 二级分类
                ,parent_category_id -- 一级分类
        FROM udi.ods_chain_t_category_df 
        WHERE ds = '${bizdate}'
    )two
    ON three.parent_category_id = two.category_id
    LEFT OUTER JOIN(
        SELECT category_id -- 一级分类
                ,category_name -- 一级分类
        FROM udi.ods_chain_t_category_df 
        WHERE ds = '${bizdate}'
    )one
    ON two.parent_category_id = one.category_id   
)cate
ON main.category_third_id = cate.category_id
LEFT OUTER JOIN(
    SELECT material_code
            ,category_id
            ,category_name
            ,parent_category_id
            ,parent_category_name
    FROM udi.ods_chain_scm_material_category_rel_df
    WHERE ds = '${bizdate}'
)incr
ON main.sap_code = incr.material_code
WHERE t1.change_tag = '最近一次盘点异常'

;
INSERT INTO udi.backflow_flag PARTITION (ds = '${bizdate}')
SELECT DISTINCT 'scm_customer_product_abnormal_rel' AS key
        , etl_time AS value
FROM argo_2.ads_scm_customer_product_abnormal_rel_df
WHERE ds = '${bizdate}'
;
--     CREATE TABLE IF NOT EXISTS argo_2.ads_scm_customer_product_abnormal_rel_df(
-- 	id BIGINT COMMENT '主键',
-- 	 corp_code STRING COMMENT '租户编码',
-- 	 customer_code STRING COMMENT '客户编码',
-- 	 source_code STRING COMMENT 'gaia系统的商品编码',
-- 	 sku_code STRING COMMENT 'sku编码',
-- 	 spu_code STRING COMMENT '商品spu编码',
-- 	 storage_type STRING COMMENT '分库类型',
-- 	 storage_code BIGINT COMMENT '分库编码',
-- 	 storage_name STRING COMMENT '分库名称',
-- 	 is_default STRING COMMENT '是否通用(1:通用0:个性化)',
-- 	 min_quantity DECIMAL(11,2) COMMENT '最小起订量',
-- 	 creator STRING COMMENT '创建人',
-- 	 create_time TIMESTAMP COMMENT '创建时间',
-- 	 last_modifier STRING COMMENT '最后修改人',
-- 	 last_modify_time TIMESTAMP COMMENT '最后修改时间',
-- 	 `status` INT COMMENT '状态:1有效0无效',
-- 	 category_third_id STRING COMMENT '商品三级分类id',
-- 	 sku_name STRING COMMENT 'sku名称',
-- 	 sku_type INT COMMENT '商品类型1:自营2带仓',
-- 	 sap_code STRING COMMENT 'sap编码ipms对应上的物料编码',
-- 	 unit_name STRING COMMENT '单位名称(基本单位)',
-- 	 unit_code STRING COMMENT '单位编码(基本单位)',
-- 	 sku_specs STRING COMMENT '商品规格',
-- 	 sku_name_py_full STRING COMMENT 'sku名称拼音全拼',
-- 	 sku_name_py_short STRING COMMENT 'sku名称拼音简拼',
-- 	 business_type STRING COMMENT '业务类型：ZS/FZS',
-- 	 category_name STRING COMMENT '类目名称',
-- 	 sap_shop_code STRING COMMENT 'sap编码',
-- 	 shop_code STRING COMMENT '标准编码',
-- 	 shop_id STRING COMMENT 'pos门店id',
-- 	 shop_name STRING COMMENT 'pos门店名称',
-- 	 city_code STRING COMMENT '城市code',
-- 	 city_name STRING COMMENT '城市名字',
-- 	 province_name STRING COMMENT '省份名字',
-- 	 province_code STRING COMMENT '省份code',
-- 	 dr STRING,
-- 	 etl_time BIGINT COMMENT '版本号',
--     material_group_id STRING COMMENT '物料集id',
--     category_two_id STRING COMMENT '二级分类id',
--     category_two_name STRING COMMENT '二级分类名称',
--     category_one_id STRING COMMENT '一级分类id',
--     category_one_name STRING COMMENT '一级分类名称',
--     own_category_id STRING COMMENT '自建分类id',
--     own_category_name STRING COMMENT '自建分类名称',
--     own_category_parent_id STRING COMMENT '父级分类名称',
--     own_category_parent_name STRING COMMENT '父级分类ID',
--     version STRING
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('comment'='客户商品关系表-盘点异常数据处理');


