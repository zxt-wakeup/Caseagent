--odps sql 
--********************************************************************--
--创建时间:2026-01-14 10:46:06
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with no_mid_gq as (
 select SUM(cnt) as 非中台门店沽清 from (
 select store_name,COUNT(1) as cnt from (
select store_name,dish_code,adb_time from (
select store_name,dish_code,adb_time
    FROM uds.ads_itm_sell_out_increase_di
    WHERE ds >= '${today-8}'
    and ds <= '${today-2}'
    and adb_time>='${today-8}'
    and adb_time<='${today-2}'
    and store_name not in (
        select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是'
    )
)
group by store_name,dish_code,adb_time
)
group by store_name
 )
)

,
tb AS (
    SELECT  store_code, store_name
    FROM    (
                SELECT  store_code, store_name, pos_store_id
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) a
    WHERE store_name  not in  (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是'
    )
)
,st AS (    
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb AS b
  ON a.store_code = b.store_code
WHERE ds >='${today-8}'
AND ds <= '${today-2}'
AND is_sale = 'Y'
AND is_delete = 'N'
GROUP BY a.ds,a.store_name,a.dish_code
UNION
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb AS b
  ON a.store_code = b.store_code
WHERE ds >= '${today-8}'
AND ds <='${today-2}'
--AND dish_type_children_name NOT LIKE '%鲜切%'
--AND dish_type_children_name NOT IN ('蔬菜类','菌菇类','鲜榨果汁','鲜品特选','鲜活海鲜','鲜蔬季','河/海鲜类')
AND is_sale = 'Y'
AND is_delete = 'N'
-- AND a.dish_code not in (select dish_code from dish_code_0306 where 是否剔除 IN ('是','果蔬'))
-- AND 实际沽清是否剔除 = '仅剔除果蔬'
GROUP BY a.ds,a.store_name,a.dish_code
)
,no_mid_sale as (
select sum(dish_cnt) as 非中台门店售卖 from (
SELECT a.ds,a.store_name,COUNT(DISTINCT a.dish_code) AS dish_cnt
FROM st AS a
group by a.ds,a.store_name
)
)
,no_mid_gq_ratio as (
SELECT
    (SELECT 非中台门店沽清 FROM no_mid_gq) AS 非中台门店沽清,
    (SELECT 非中台门店售卖 FROM no_mid_sale) AS 非中台门店售卖,
    CASE
        WHEN (SELECT 非中台门店售卖 FROM no_mid_sale) = 0 THEN 0
        ELSE (SELECT 非中台门店沽清 FROM no_mid_gq) * 1.0
           / (SELECT 非中台门店售卖 FROM no_mid_sale)
    END AS 非中台门店沽清率
)
,
mid_gq as (
 select SUM(cnt) as 中台门店沽清 from (
 select store_name,COUNT(1) as cnt from (
select store_name,dish_code,adb_time from (
select store_name,dish_code,adb_time
    FROM uds.ads_itm_sell_out_increase_di
    WHERE ds >= '${today-8}'
    and ds <= '${today-2}'
    and adb_time>='${today-8}'
    and adb_time<='${today-2}'
    and store_name in (
        select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是'
    )
)
group by store_name,dish_code,adb_time
)
group by store_name
 )
)

,
tb1 AS (
    SELECT  store_code, store_name
    FROM    (
                SELECT  store_code, store_name, pos_store_id
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) a
    WHERE store_name  in  (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是'
    )
)
,st1 AS (    
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb1 AS b
  ON a.store_code = b.store_code
WHERE ds >='${today-8}'
AND ds <= '${today-2}'
AND is_sale = 'Y'
AND is_delete = 'N'
GROUP BY a.ds,a.store_name,a.dish_code
UNION
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb1 AS b
  ON a.store_code = b.store_code
WHERE ds >= '${today-8}'
AND ds <='${today-2}'
--AND dish_type_children_name NOT LIKE '%鲜切%'
--AND dish_type_children_name NOT IN ('蔬菜类','菌菇类','鲜榨果汁','鲜品特选','鲜活海鲜','鲜蔬季','河/海鲜类')
AND is_sale = 'Y'
AND is_delete = 'N'
-- AND a.dish_code not in (select dish_code from dish_code_0306 where 是否剔除 IN ('是','果蔬'))
-- AND 实际沽清是否剔除 = '仅剔除果蔬'
GROUP BY a.ds,a.store_name,a.dish_code
)
,mid_sale as (
select sum(dish_cnt) as 中台门店售卖 from (
SELECT a.ds,a.store_name,COUNT(DISTINCT a.dish_code) AS dish_cnt
FROM st1 AS a
group by a.ds,a.store_name
)
)
,
mid_gq_ratio AS (
    SELECT
        (SELECT 中台门店沽清 FROM mid_gq) AS 中台门店沽清,
        (SELECT 中台门店售卖 FROM mid_sale) AS 中台门店售卖,
        CASE
            WHEN (SELECT 中台门店售卖 FROM mid_sale) = 0 THEN 0
            ELSE (SELECT 中台门店沽清 FROM mid_gq) * 1.0
               / (SELECT 中台门店售卖 FROM mid_sale)
        END AS 中台门店沽清率
)
--INSERT OVERWRITE TABLE argo_2.ads_argo_guqing_ratio_df PARTITION(ds='${bizdate}')
SELECT
    (SELECT 非中台门店沽清 FROM no_mid_gq_ratio) AS 非中台门店沽清,
    (SELECT 非中台门店售卖 FROM no_mid_gq_ratio) AS 非中台门店售卖,
    (SELECT 非中台门店沽清率 FROM no_mid_gq_ratio) AS 非中台门店沽清率,
    (SELECT 中台门店沽清 FROM mid_gq_ratio) AS 中台门店沽清,
    (SELECT 中台门店售卖 FROM mid_gq_ratio) AS 中台门店售卖,
    (SELECT 中台门店沽清率 FROM mid_gq_ratio) AS 中台门店沽清率;
;
