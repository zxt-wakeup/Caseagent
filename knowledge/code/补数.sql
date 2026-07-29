--odps sql 
--********************************************************************--
--创建时间:2025-06-16 09:47:22
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with base as (
SELECT a.* 
FROM alg_prd_dev.ads_alg_dish_preference_label_di a 
LEFT ANTI JOIN (
    select * from alg_prd_dev.ads_alg_dish_preference_label_di
    where ds = '20250614') b
ON a.dish_code=b.dish_code and a.label_name=b.label_name
WHERE a.ds = '20250616' 
UNION 
select * from alg_prd_dev.ads_alg_dish_preference_label_di
where ds = '20250615'
UNION 
select * from alg_prd_dev.ads_alg_dish_preference_label_di
where ds = '20250614'
)
INSERT OVERWRITE  alg_prd_dev.ads_alg_dish_preference_label_di PARTITION(ds='20250617')
select 
dish_code,dish_name,material_list
 ,label_name
 ,replace(replace(label_value,'不建议吃','建议少量'),'适量吃','可以吃') label_value
from 
(select * from base) a
LEFT ANTI JOIN (select dish_code 
    from cmdm.dim_itm_dish
    where ds=MAX_PT('cmdm.dim_itm_dish') and dish_type_parent_name in ('火锅周边', '线上菜品')
    GROUP BY dish_code
    ) dish on a.dish_code=dish.dish_code
WHERE dish_name not like '%测试%'

SELECT 
 *
from 
alg_prd_dev.ads_alg_dish_preference_label_di
WHERE ds = '20250618' 

INSERT OVERWRITE  alg_prd_dev.ads_alg_dish_preference_label_di PARTITION(ds='20250618')
SELECT 
    dish_code,dish_name,material_list
    ,label_name
    ,replace(replace(label_value,'不建议吃','建议少量'),'适量吃','可以吃') label_value
FROM 
(
SELECT 
    *,ROW_NUMBER() OVER (PARTITION BY dish_code,label_name ORDER BY dish_code) AS rn
    from 
    alg_prd_dev.ads_alg_dish_preference_label_di
    WHERE ds = '20250617'
)t where rn=1

SELECT dish_code,COLLECT_SET(dish_type_parent_name) lst,SIZE(COLLECT_SET(c)) len
FROM cmdm.dim_itm_dish
where ds=MAX_PT('cmdm.dim_itm_dish')
GROUP BY dish_code
HAVING len>1

-- DROP TABLE alg_prd_dev.ads_alg_dish_preference_label_df

CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_alg_dish_preference_label_df(
    dish_code STRING COMMENT '菜品编码'
    ,dish_name STRING COMMENT '菜品名称'
    ,label_name1 STRING COMMENT '标签名称'
    ,label_value1 STRING COMMENT '标签内容'
    ,label_name2 STRING COMMENT '标签名称'
    ,label_value2 STRING COMMENT '标签内容'
    ,label_name3 STRING COMMENT '标签名称'
    ,label_value3 STRING COMMENT '标签内容'
    ,label_name4 STRING COMMENT '标签名称'
    ,label_value4 STRING COMMENT '标签内容'
)
PARTITIONED BY (ds STRING) 
STORED AS ALIORC

INSERT OVERWRITE  alg_prd_dev.ads_alg_dish_preference_label_di PARTITION(ds='20250615')
SELECT 
    dish_code,dish_name,nvl(material_list,'') material_list,label_name,replace(replace(label_value,'不推荐吃','不建议吃'),'可以吃','适量吃') label_value
FROM 
alg_prd.ads_alg_dish_preference_label_di
WHERE ds >= '20250301'

INSERT OVERWRITE  alg_prd_dev.ads_alg_dish_preference_label_di PARTITION(ds='20250616')
SELECT 
dish_code,dish_name,'' AS  material_list
 ,'健身人群' AS label_name
 ,replace(replace(label_name1,'不推荐吃','不建议吃'),'可以吃','适量吃') || '|' || label_value1 AS label_value
from 
alg_prd_dev.ads_alg_dish_preference_label_df
WHERE ds = '20250616'
UNION  
SELECT 
dish_code,dish_name,'' AS  material_list
 ,'孕妇人群' AS label_name
 ,replace(replace(label_name2,'不推荐吃','不建议吃'),'可以吃','适量吃') || '|' || label_value2 AS label_value
from 
alg_prd_dev.ads_alg_dish_preference_label_df
WHERE ds = '20250616'
UNION  
SELECT 
dish_code,dish_name,'' AS  material_list
 ,'老人群体' AS label_name
 ,replace(replace(label_name3,'不推荐吃','不建议吃'),'可以吃','适量吃') || '|' || label_value3 AS label_value
from 
alg_prd_dev.ads_alg_dish_preference_label_df
WHERE ds = '20250616'
UNION  
SELECT 
dish_code,dish_name,'' AS  material_list
 ,'三高人群' AS label_name
 ,replace(replace(label_name4,'不推荐吃','不建议吃'),'可以吃','适量吃') || '|' || label_value4 AS label_value
from 
alg_prd_dev.ads_alg_dish_preference_label_df
WHERE ds = '20250616'

INSERT OVERWRITE  alg_prd_dev.ads_alg_dish_preference_label_di PARTITION(ds='20250614')
SELECT 
dish_code,dish_name,'' material_list,label_name,
replace(replace(label_value,'不推荐吃','不建议吃'),'可以吃','适量吃') label_value
from 
alg_prd_dev.ads_alg_dish_preference_label_di
where ds = '20250616'

SELECT 
*
from 
alg_prd_dev.ads_alg_dish_preference_label_df
WHERE ds >= '20250614' and dish_code in ('90002136')






SELECT *
FROM 
cmdm.dim_itm_dish b
WHERE ds=MAX_PT('cmdm.dim_itm_dish')
    AND b.is_delete = 'N'
    AND b.is_sale = 'Y' and dish_code in ('90002136')
GROUP BY b.dish_code

select 
            a.dish_code,a.dish_name,
            CONCAT_WS(",",COLLECT_SET(material_name_b)) material_name_set
        from (
            SELECT b.dish_code
                ,MAX(dish_name) dish_name
                ,MAX(dish_show_name) dish_show_name
                ,MAX(dish_type) dish_type 
                ,MAX(dish_type_parent_name) dish_type_parent_name 
                ,MAX(dish_type_children_name) dish_type_children_name 
                ,MAX(bom_relate_id) bom_relate_id 
            FROM 
            cmdm.dim_itm_dish b
            LEFT join udi.src_aidish_pro_bom_area_df c on b.dish_code=c.dish_code
            WHERE b.ds=MAX_PT('cmdm.dim_itm_dish') and c.ds=MAX_PT('udi.src_aidish_pro_bom_area_df')
                AND b.is_delete = 'N'
                AND b.is_sale = 'Y' and dish_type_parent_name not in ('火锅周边','线上菜品')
            GROUP BY b.dish_code
        )  a 
        LEFT JOIN (
            SELECT material_name_b,bom_relate_id
            FROM                        
            udi.src_pos_pro_bom_material_pro_bom_stock_consume_df
            WHERE ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
        )b ON a.bom_relate_id=b.bom_relate_id
        GROUP BY a.dish_code,a.dish_name