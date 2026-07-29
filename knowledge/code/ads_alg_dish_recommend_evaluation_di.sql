--odps sql 
--********************************************************************--
--创建时间:2025-07-02 15:18:05
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT 
    ds,
    count(mbr_id) as show_pv,
    count(if(is_click=1,mbr_id,NULL)) AS click,
    count(if(is_order=1,mbr_id,NULL)) AS order,
    count(if(is_click=1,mbr_id,NULL)) / count(mbr_id) AS ctr,
    count(if(is_order=1,mbr_id,NULL)) / count(mbr_id) AS cvr,
    count(distinct mbr_id) AS show_uv,
    count(distinct if(is_click=1,mbr_id,NULL)) AS click_uv,
    count(distinct if(is_order=1,mbr_id,NULL)) AS order_uv,
    count(distinct dish_code) AS show_dish_cnt,
    COLLECT_SET(dish_code|| '#' || dish_name) AS show_dish_list,
    count(distinct if(is_click=1,dish_code,NULL)) AS click_dish_cnt,
    COLLECT_SET(if(is_click=1,dish_code|| '#' || dish_name,NULL)) AS click_dish_list,
    count(distinct if(is_order=1,dish_code,NULL)) AS order_dish_cnt,
    COLLECT_SET(if(is_order=1,dish_code|| '#' || dish_name,NULL)) AS order_dish_list
FROM 
alg_prd.dws_alg_dish_recommend_evaluation_di
WHERE ds = '${bizdate}'
GROUP BY ds


SELECT 
    store_name
FROM alg_prd.dwd_alg_dish_recommend_event_show_di
WHERE ds = '20250630' 
GROUP BY store_name


SELECT store_code,store_name
    ,COLLECT_SET(a.dish_name) dish_lst
    ,SIZE(COLLECT_SET(a.dish_name)) dish_cnt
from cmdm.dim_itm_dish a 
INNER JOIN (
    select dish_code
    from alg_prd.src_feishu_taste_dish_df
    where ds=MAX_PT('alg_prd.src_feishu_taste_dish_df')
        and dish_category_code IN ('3003')
    group by dish_code
)b ON a.dish_code=b.dish_code
INNER JOIN (
    SELECT 
        pos_store_id
    FROM alg_prd.dwd_alg_dish_recommend_event_show_di
    WHERE ds = '20250630' 
    GROUP BY pos_store_id
)c ON a.pos_store_id=c.pos_store_id
where a.ds=MAX_PT('cmdm.dim_itm_dish') 
and a.dish_code is not null and a.dish_code<>'' 
and dish_name NOT LIKE '%测试%'  and is_delete='N' and is_sale='Y'
GROUP BY store_code,store_name
ORDER BY dish_cnt DESC



SELECT 
    *
FROM alg_prd.dwd_alg_dish_recommend_event_show_di
WHERE ds = '20250630' 
and store_code='128180'