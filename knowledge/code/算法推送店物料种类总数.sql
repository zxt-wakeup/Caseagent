--odps sql 
--********************************************************************--
--创建时间:2025-04-10 15:52:34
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
    SELECT
  pos_store_id,
  shop_name,
  material_code,
  material_name,
  category_id,
  category_name,
  parent_category_id,
  parent_category_name,
  ds
 FROM alg_prd.ads_openstore_material_df
 WHERE ds = '2025041410'
 GROUP BY   pos_store_id,
  shop_name,
  material_code,
  material_name,
  category_id,
  category_name,
  parent_category_id,
  parent_category_name,
  ds)

,table2 as (
SELECT
  shopid,
  materia_relate_id,
  bom_name,
  material_code,
  material_name,
  dish_list,
  ds
 FROM alg_prd.ads_alg_materia_relate_di
 WHERE ds = '2025041413'
)


-- 使用 CTE 进行初始数据查询和数组转换
, table3 AS (
    SELECT
        data_id,
        pos_store_id,
        material_code,
        order_date_source,
        order_date,
        etl_time,
        split(translate(order_date, '[]"', ''), ',') AS date_array,
        hs
    FROM
        alg_prd.ads_scm_order_freq_conf_df
    WHERE
        hs = '2025041510'
)
-- 从临时结果中筛选满足条件的数据
--,table4 as (
    select count(*)
    from (SELECT
    pos_store_id,
    material_code

FROM
    table3
WHERE
    date_array[0] = '${today}'
        group by        
    pos_store_id,
    material_code);

    )


SELECT
    a.pos_store_id,
    COALESCE(b.materia_relate_id, a.material_code) AS combined_id,
    COUNT(*) AS combination_count
FROM
    table4 a
LEFT JOIN
    table2 b
ON
    a.material_code = b.material_code
    AND a.pos_store_id = b.shopid
GROUP BY
    a.pos_store_id,
    COALESCE(b.materia_relate_id, a.material_code);


with table1 as 
(SELECT
  pos_store_id,
  shop_name,
  material_code,
  material_name,
  category_id,
  category_name,
  parent_category_id,
  parent_category_name
--   material_base_unit_code,
--   material_base_unit_name
  --stock_days,
  --work_time,
  --ds
 FROM alg_prd_dev.ads_scm_order_freq_new_df
 WHERE ds = '2025041510'
 GROUP BY 
  pos_store_id,
  shop_name,
  material_code,
  material_name,
  category_id,
  category_name,
  parent_category_id,
  parent_category_name )
 ,table2 as (
SELECT
  shopid,
  materia_relate_id,
  bom_name,
  material_code,
  material_name,
  dish_list,
  ds
 FROM alg_prd.ads_alg_materia_relate_di
 WHERE ds = '2025041413'
)
,table3 as (
select 
  a.pos_store_id,
  a.shop_name,
  a.material_code,
  a.material_name,
  a.category_id,
  a.category_name,
  a.parent_category_id,
  a.parent_category_name,
  b.materia_relate_id
  from table1 a
  left join table2 b
  on a.material_code = b.material_code
  and a.pos_store_id=b.shopid
  )
,table4 as (
    SELECT 
    pos_store_id,
    shop_name,
    material_code,
    material_name,
    category_id,
    category_name,
    parent_category_id,
    parent_category_name,
    COALESCE(materia_relate_id, material_code) AS materia_relate_id
FROM 
    table3)

select pos_store_id,materia_relate_id,
COUNT(*) AS combination_count
from table4
GROUP BY 
pos_store_id,
materia_relate_id
;

with table1 as (SELECT
  pos_store_id,
  shop_name,
  material_code,
  material_name,
  category_id,
  category_name,
  parent_category_id,
  parent_category_name
--   material_base_unit_code,
--   material_base_unit_name
  --stock_days,
  --work_time,
  --ds
 FROM alg_prd_dev.ads_scm_order_freq_new_df
 --from alg_prd.ads_openstore_material_df
 WHERE ds = '2025041511'
 and parent_category_name <> '酒水'
 and parent_category_name <> '火锅底料'
 GROUP BY 
  pos_store_id,
  shop_name,
  material_code,
  material_name,
  category_id,
  category_name,
  parent_category_id,
  parent_category_name)

,table2 as (
    SELECT
  data_id,
  pos_store_id,
  material_code,
  order_date_source,
  order_date,
  etl_time,
  hs
 FROM alg_prd.ads_scm_order_freq_conf_df
 WHERE hs = '2025041511' 
)
INSERT OVERWRITE TABLE uat.ads_openstore_notin_orderfreq_test PARTITION (ds = '${todayhh}')
SELECT
    t1.*
FROM
    table1 t1
WHERE
    NOT EXISTS (
        SELECT 1
        FROM
            table2 t2
        WHERE
            t1.pos_store_id = t2.pos_store_id
            AND t1.material_code = t2.material_code
    )
;   



CREATE TABLE IF NOT EXISTS uat.ads_openstore_notin_orderfreq_test(
	pos_store_id STRING COMMENT 'pos的门店id',
	 shop_name STRING COMMENT '门店名称',
	 material_code STRING COMMENT '物料编码',
	 material_name STRING COMMENT '物料名称',
	 category_id STRING COMMENT '类别编码',
	 category_name STRING COMMENT '类别描述',
	 parent_category_id STRING COMMENT '父项类别编码',
	 parent_category_name STRING COMMENT '父项类别描述（冷冻、常温...）'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true');