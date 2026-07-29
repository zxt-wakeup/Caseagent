--odps sql 
--********************************************************************--
--创建时间:2025-05-20 16:57:34
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH base as (
    SELECT store_code,COALESCE(material_group_name, a.material_code) material_replace_code
    from  alg_prd.ads_algo_material_recommend_check_df a
    LEFT JOIN 
    (
        SELECT
        a.material_code,
        max(a.material_group_id) material_group_id,
        max(b.group_name) material_group_name
        FROM alg_prd.src_jxc_scm_material_group_relation_df a
        left join 
        (select *
        from alg_prd.src_jxc_scm_material_group_df
        where ds=MAX_PT('alg_prd.src_jxc_scm_material_group_df')
        and dr = 'N') b
        on a.material_group_id=b.id
        WHERE a.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
        and a.dr='N'
        GROUP BY a.material_code
    )b ON a.material_code=b.material_code
    where ds=${todayhh} and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
    and parent_category_name !='成品菜' and is_order_day='是'
    and replace_material_status not like '%正常%' and status in (1,2)
    GROUP BY store_code,COALESCE(material_group_name, a.material_code)
)

SELECT material_replace_code,
    count(distinct store_code) error_store_cnt,
    round(count(distinct store_code)/(
        SELECT 
            COUNT(1) cnt
        FROM base
    ),2) AS error_rate
from base
GROUP BY material_replace_code
ORDER BY error_store_cnt DESC
limit 10

-- 1193
SELECT count(DISTINCT store_code,store_name) AS store_cnt
FROM 
-- alg_prd.ads_algo_freq_store_category_detail
alg_prd.ads_algo_yy_config_category_details 
WHERE ds=${todayhh}
;
select store_code,store_name,count(*)
from alg_prd.ads_algo_yy_config_category_details 
WHERE ds=${todayhh}
GROUP BY store_code,store_name
HAVING count(*)>1;
-- 1160
SELECT COUNT(DISTINCT pos_store_id) pos_store_id_cnt
from alg_prd.ads_openstore_material_df
WHERE ds=${todayhh};

WITH base AS  (
    SELECT 
        pos_store_id,COALESCE(c.material_group_id, a.material_code)
    FROM 
    (
        SELECT
        pos_store_id,
        material_code
        FROM alg_prd.ads_scm_order_freq_conf_df
        WHERE hs = ${todayhh}
            and JSON_EXISTS(JSON_PARSE(order_date_source),'$."${today}"')
        GROUP BY pos_store_id,
        material_code
    )a 
    LEFT ANTI JOIN 
    (
        SELECT  *
        FROM alg_prd.src_jxc_scm_open_goods_shop_material_df Y
        where ds=MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
            AND y.black_list_status = 1
            AND y.deleted = 0
    )b ON a.pos_store_id=b.shop_id AND  a.material_code=b.material_code
    LEFT JOIN 
    (
        SELECT
        a.id,
        a.material_group_id,
        a.material_id,
        b.group_code,
        b.group_name,
        a.sap_unit_name,
        a.sap_unit_code,
        a.material_code,
        a.material_name,
        a.ds
        FROM alg_prd.src_jxc_scm_material_group_relation_df a
        left join 
        (select *
        from alg_prd.src_jxc_scm_material_group_df
        where ds=MAX_PT('alg_prd.src_jxc_scm_material_group_df')
        and dr = 'N') b
        on a.material_group_id=b.id
        WHERE a.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
        and a.dr='N'
    )c ON a.material_code=c.material_code
    GROUP BY pos_store_id,COALESCE(c.material_group_id, a.material_code)
)
SELECT count(1) from base


SELECT  replace_material_status
from  alg_prd.ads_algo_material_recommend_check_df 
where ds=${todayhh}  and is_distribute='是' 
GROUP BY replace_material_status


with table1 as (
    SELECT
  pos_store_id,
  material_code
 FROM alg_prd.ads_scm_order_freq_conf_df
 WHERE hs = MAX_PT('alg_prd.ads_scm_order_freq_conf_df')
    and JSON_EXISTS(JSON_PARSE(order_date_source),'$."${today}"')
 GROUP BY pos_store_id,
  material_code)

-- 过滤黑名单的数据
,table2 as (select 
    a.pos_store_id
    ,a.material_code 
    from table1 a
WHERE   
NOT EXISTS(
            SELECT  1
            FROM    alg_prd.src_jxc_scm_open_goods_shop_material_df Y
            where   ds=MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
            and     a.pos_store_id = y.shop_id
            AND     a.material_code = y.material_code
            AND     y.black_list_status = 1
            AND     y.deleted = 0)
)
SELECT count(DISTINCT pos_store_id)
FROM table2

SELECT  COUNT(DISTINCT shop_id) hc_pos_store_id_cnt
from  alg_prd.ads_algo_material_recommend_check_df 
where ds=${todayhh}  and is_distribute='是' and is_order_day='是'
and parent_category_name is not null and parent_category_name !='成品菜'

SELECT mbr_id,nvl(dish_code_list,'') dish_code_list
from 
(
    select * from alg_prd.ads_alg_dish_recommend_base_data_itemcf_df
    where ds='${bizdate}'
)t 
where dish_list_size>=2 

SELECT COALESCE(material_replace_code, material_code) material_replace_code,count(distinct store_code) error_store_cnt,
    round(count(distinct store_code)/(
        SELECT 
            COUNT(1) cnt
        FROM 
        (
            SELECT store_code,COALESCE(material_replace_code, material_code) material_replace_code
            from  alg_prd.ads_algo_material_recommend_check_df 
            where ds=2025052810 and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
            and parent_category_name !='成品菜' and is_order_day='是'
            and replace_material_status not like '%正常%' and status in (1,2)
            GROUP BY store_code,COALESCE(material_replace_code, material_code)
        )a 
    ),2) AS error_rate
from  alg_prd.ads_algo_material_recommend_check_df 
where ds=2025052810 and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
and parent_category_name !='成品菜' and is_order_day='是'
and replace_material_status not like '%正常%' and status in (1,2)
GROUP BY COALESCE(material_replace_code, material_code)
ORDER BY error_store_cnt DESC
limit 10
        


















SELECT parent_category_name,ds,count(1) as cnt
 from  alg_prd.ads_algo_material_recommend_check_df 
 where ds>=2025050110 and SUBSTR(ds,9,10) in (10,11,12,14,15)  and is_distribute='是' 
 and parent_category_name is not null and parent_category_name !='成品菜'
 group by parent_category_name,ds;



SELECT status,ds,count(1) as cnt
from  alg_prd.ads_algo_material_recommend_check_df 
where ds>=2025050110 and SUBSTR(ds,9,10) in (10,11,12,14,15)  and is_distribute='是' 
and status is not null and parent_category_name !='成品菜'
group by status,ds;


SELECT count(1)
from  alg_prd.ads_algo_material_recommend_check_df 
where ds=2025052111 and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
    and parent_category_name !='成品菜'
    and replace_material_status not like '%正常%' and status in (1,2)

--- 异常门店物料集
SELECT material_replace_code,count(distinct store_code) error_store_cnt,
    count(distinct store_code)/(
        SELECT 
            COUNT(1) cnt
        FROM 
        (
            SELECT store_code,material_replace_code
            from  alg_prd.ads_algo_material_recommend_check_df 
            where ds=2025052111 and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
            and parent_category_name !='成品菜'
            and replace_material_status not like '%正常%' and status in (1,2)
            GROUP BY store_code,material_replace_code
        )a 
    ) AS error_rate
from  alg_prd.ads_algo_material_recommend_check_df 
where ds=2025052111 and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
and parent_category_name !='成品菜'
and replace_material_status not like '%正常%' and status in (1,2)
GROUP BY material_replace_code
ORDER BY error_store_cnt DESC

--- 异常门店物料集数量
SELECT 
    COUNT(1) cnt
FROM 
(
    SELECT store_code,material_replace_code
    from  alg_prd.ads_algo_material_recommend_check_df 
    where ds=2025052111 and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
    and parent_category_name !='成品菜'
    and replace_material_status not like '%正常%' and status in (1,2)
    GROUP BY store_code,material_replace_code
)a 

--- 总门店物料集数量
SELECT 
    COUNT(1) cnt
FROM 
(
    SELECT store_code,material_replace_code
    from  alg_prd.ads_algo_material_recommend_check_df 
    where ds=2025052111 and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
    and parent_category_name !='成品菜'
    GROUP BY store_code,material_replace_code
)a ;




SELECT COUNT(DISTINCT pos_store_id) pos_store_id_cnt
from alg_prd.ads_openstore_material_df
WHERE ds = MAX_PT('alg_prd.ads_openstore_material_df');

SELECT parent_category_name,ds
    ,SUM(recommendnum) recommendnum_old
FROM  alg_prd.ads_algo_material_recommend_check_df 
where 
    SUBSTR(ds,1,8)>TO_CHAR(DATE_SUB(TO_DATE(${today}, 'yyyymmdd'), 7),'yyyymmdd')  
    and SUBSTR(ds,9,10) in (11) and is_distribute='是' 
    and parent_category_name !='成品菜'
GROUP BY parent_category_name,ds
ORDER BY parent_category_name,ds;
    
2025-05-26 18:04:04
todayhh: 2025052510
hh: 10

    SELECT 
         a.parent_category_name,recommendnum_now,recommendnum_old
        ,ROUND(recommendnum_now-recommendnum_old,2) AS diff
        ,ROUND(recommendnum_now-recommendnum_old,2) / recommendnum_old AS rate
        ,b.ds
    FROM 
    (
        SELECT parent_category_name,ds
            ,SUM(recommendnum) recommendnum_now
        FROM  alg_prd.ads_algo_material_recommend_check_df 
        where 
            ds=2025052510
            and SUBSTR(ds,9,10) in (10,11,13,14) and is_distribute='是' 
            and parent_category_name !='成品菜'
        GROUP BY parent_category_name,ds
        ORDER BY parent_category_name,ds
    )a 
    LEFT JOIN 
    (
        SELECT parent_category_name
            ,SUM(recommendnum) recommendnum_old,ds
        FROM  alg_prd.ads_algo_material_recommend_check_df 
        where 
            SUBSTR(ds,1,8)>TO_CHAR(DATE_SUB(TO_DATE(SUBSTR(2025052510,1,8), 'yyyymmdd'), 7),'yyyymmdd')  
            and SUBSTR(ds,9,10) in (10,11,13,14) and is_distribute='是' 
            and parent_category_name !='成品菜'
        GROUP BY parent_category_name,ds
        ORDER BY parent_category_name,ds
    )b ON a.parent_category_name=b.parent_category_name
    ORDER BY a.parent_category_name,b.ds



SELECT store_code,material_replace_code,is_order_day
from  alg_prd.ads_algo_material_recommend_check_df 
where ds=2025051510 and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
and parent_category_name !='成品菜' and is_order_day='是'

SELECT count(1) materia_group_cnt
FROM 
(
SELECT a.store_code,a.materia_group_code
FROM alg_prd.ads_algo_yy_config_category_details a
INNER JOIN 
(
    select *
    from alg_prd.ads_algo_freq_store_category_detail b
    where b.ds = MAX_PT('alg_prd.ads_algo_freq_store_category_detail')
)b ON a.store_code=b.store_code and a.materia_group_code=b.materia_group_code
INNER JOIN 
(
    SELECT *
    FROM 
    alg_prd.ads_scm_order_freq_conf_df
    WHERE hs=MAX_PT('alg_prd.ads_scm_order_freq_conf_df')
    and JSON_EXISTS(JSON_PARSE(order_date_source),'$."${today}"')
)c ON a.pos_store_id=c.pos_store_id and a.material_code=c.material_code
and  a.ds = MAX_PT('alg_prd.ads_algo_yy_config_category_details')
GROUP BY a.store_code,a.materia_group_code
)a

SELECT *
FROM 
alg_prd.ads_scm_order_freq_conf_df
WHERE hs=MAX_PT('alg_prd.ads_scm_order_freq_conf_df')
 and JSON_EXISTS(JSON_PARSE(order_date_source),'$."20250527"')
limit 100

SELECT JSON_EXISTS(JSON '{"20250527":1, "b":2}', '$."20250527"');
