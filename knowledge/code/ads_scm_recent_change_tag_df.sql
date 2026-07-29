--odps sql 
--********************************************************************--
--创建时间:2026-01-19 15:56:03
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
insert overwrite table argo_2.ads_scm_recent_change_tag_df PARTITION (ds = '${today}')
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
--where a.shop_name = '北京新四十三店'

;

-- CREATE TABLE IF NOT EXISTS argo_2.ads_scm_recent_change_tag_df(
-- 	pos_store_id STRING COMMENT '门店id',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料名称',
-- 	 material_name STRING COMMENT '物料编码',
-- 	 safe_day STRING COMMENT '保质期',
-- 	 if_consumable STRING COMMENT '消耗品标识',
--      change_time STRING COMMENT '最近一次盘点时间',
--      old_amount STRING COMMENT '盘点前可用库存',
--      change_amount STRING COMMENT '盘差',
--      change_tag STRING COMMENT '盘点标识'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='消耗品盘点异常') 
-- LIFECYCLE 300;


-- select * from argo_2.ads_scm_recent_change_tag_df
-- where ds = MAX_PT('argo_2.ads_scm_recent_change_tag_df')
-- and shop_name = '北京新四十三店';