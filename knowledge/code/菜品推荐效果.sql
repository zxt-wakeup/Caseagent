--odps sql 
--********************************************************************--
--创建时间:2025-08-06 18:10:38
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
select 
    count(1)
from udi.src_emr_events_di 
where CONCAT(ys, ms, ds) = '${bizdate}' 
    and GET_JSON_OBJECT(value,'$.event_name')='dc_after_order_dish_show'





with base_1 as (
    SELECT pos_store_id,mbr_id
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds >='20251013' and ds<='20251019' --and label_id='3003'
        GROUP BY pos_store_id,mbr_id
),
base_2 as (
    SELECT pos_store_id,mbr_id  
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >='20251013' and ds<='20251019'  and pos_store_id!='' --and label_id='3003'
        GROUP BY pos_store_id,mbr_id  

)

SELECT 
    COUNT(distinct a.mbr_id) AS fm_uv
    ,COUNT(distinct b.mbr_id) AS fz_uv
    ,COUNT(distinct b.mbr_id)/COUNT(distinct a.mbr_id) AS rate
FROM base_1 a 
LEFT join base_2 b ON a.mbr_id=b.mbr_id 




SELECT 
    count(distinct t1.mbr_id) show_uv,
    count(distinct t2.mbr_id) click_uv,
    count(distinct t2.mbr_id)/count(distinct t1.mbr_id) rate
FROM 
(
    select *
    from (
        SELECT *
            ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,bill_no,dish_code,mbr_id,label_id ORDER BY ts DESC) AS rn
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds = '20250813' and label_id=3003
    )
    where rn=1
)t1 
LEFT JOIN 
(
    SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
    FROM alg_prd.dwd_alg_dish_recommend_event_click_di
    WHERE ds = '20250813' and add_result='加' and is_success='成功' and label_id=3003
    GROUP BY pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name

)t2 ON t1.pos_store_id=t2.pos_store_id and t1.bill_no=t2.bill_no and t1.dish_code=t2.dish_code and t1.mbr_id=t2.mbr_id
    and t1.label_id=t2.label_id and t1.label_name=t2.label_name














with base_1 as (
    SELECT 
        a.mbr_id,dish_category_code
    from
        edw_prd.dwd_trd_order_di a
    INNER JOIN (
        select mbr_id,dish_category_code
        from volce_cdp.ads_cdp_mbr_order_dish_preference_df
        where ds = '20250803'
    )b ON a.mbr_id=b.mbr_id
    where ds>='20250804' and ds<='20250810'
    GROUP BY a.mbr_id,dish_category_code
),
base_2 as (
    SELECT 
        a.mbr_id,dish_category_code
    from
        edw_prd.dwd_trd_order_di a
    INNER JOIN (
        select mbr_id,dish_category_code
        from volce_cdp.ads_cdp_mbr_order_dish_preference_df
        where ds = '20250803'
    )b ON a.mbr_id=b.mbr_id
    INNER JOIN 
    (
        select dish_code
        from alg_prd.src_feishu_taste_dish_df
        where ds=MAX_PT('alg_prd.src_feishu_taste_dish_df') and dish_category_code in ('3003')
        group by dish_code
    )c ON a.dish_code=c.dish_code
    where ds>='20250804' and ds<='20250810'
    GROUP BY a.mbr_id,dish_category_code
)

SELECT 
    a.dish_category_code
    ,COUNT(distinct a.mbr_id) AS fm_uv
    ,COUNT(distinct b.mbr_id) AS fz_uv
    ,COUNT(distinct b.mbr_id)/COUNT(distinct a.mbr_id) AS rate
FROM base_1 a 
LEFT join base_2 b ON a.mbr_id=b.mbr_id and a.dish_category_code=b.dish_category_code
GROUP BY a.dish_category_code

---------------------------------------------------------------


with base_1 as (
    SELECT 
        a.mbr_id,dish_category_code
    from
        edw_prd.dwd_trd_order_di a
    INNER JOIN (
        select mbr_id,dish_category_code
        from volce_cdp.ads_cdp_mbr_order_dish_preference_df
        where ds = '20250803'
    )b ON a.mbr_id=b.mbr_id
    INNER JOIN (
        SELECT mbr_id
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds >=20250804 and ds<='20250810' and label_id='3003'
        GROUP BY mbr_id
    )c ON a.mbr_id=c.mbr_id
    where ds>='20250804' and ds<='20250810'
    GROUP BY a.mbr_id,dish_category_code
),
base_2 as (
    SELECT 
        a.mbr_id,dish_category_code
    from
        edw_prd.dwd_trd_order_di a
    INNER JOIN (
        select mbr_id,dish_category_code
        from volce_cdp.ads_cdp_mbr_order_dish_preference_df
        where ds = '20250803'
    )b ON a.mbr_id=b.mbr_id
    INNER JOIN 
    (
        select dish_code
        from alg_prd.src_feishu_taste_dish_df
        where ds=MAX_PT('alg_prd.src_feishu_taste_dish_df') and dish_category_code in ('3003')
        group by dish_code
    )c ON a.dish_code=c.dish_code
    INNER JOIN (
        SELECT mbr_id
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds >=20250804 and ds<='20250810' and label_id='3003'
        GROUP BY mbr_id
    )d ON a.mbr_id=d.mbr_id
    where ds>='20250804' and ds<='20250810'
    GROUP BY a.mbr_id,dish_category_code
)

SELECT 
    a.dish_category_code
    ,COUNT(distinct a.mbr_id) AS fm_uv
    ,COUNT(distinct b.mbr_id) AS fz_uv
    ,COUNT(distinct b.mbr_id)/COUNT(distinct a.mbr_id) AS rate
FROM base_1 a 
LEFT join base_2 b ON a.mbr_id=b.mbr_id and a.dish_category_code=b.dish_category_code
GROUP BY a.dish_category_code




















SELECT mbr_label,count(1)
FROM 
volce_cdp.ads_alg_dish_recommend_df
where ds=MAX_PT('volce_cdp.ads_alg_dish_recommend_df')
GROUP BY mbr_label


select ds,count(1)
    from (
        SELECT *
            ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,bill_no,dish_code,mbr_id,label_id ORDER BY ts DESC) AS rn
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds =20250813 and label_id='3003'
    )
    where rn=1
    GROUP BY ds


WITH test_user as (
    select *
    from (
        SELECT *
            ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,bill_no,dish_code,mbr_id,label_id ORDER BY ts DESC) AS rn
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds >=20250801 and label_id='3003'
    )
    where rn=1
)

SELECT 
    COUNT(DISTINCT a.mbr_id) AS show_uv
    ,COUNT(DISTINCT b.mbr_id) AS order_uv
    ,COUNT(DISTINCT b.mbr_id)/COUNT(DISTINCT a.mbr_id) AS rate
FROM test_user a 
LEFT JOIN 
(
    SELECT mbr_id
    from edw_prd.dwd_trd_order_di a
    INNER JOIN 
    (
        select dish_code
        from test_user
        GROUP BY dish_code
    )b on a.dish_code=b.dish_code
    where a.ds >=20250726
    GROUP BY mbr_id
)b ON a.mbr_id=b.mbr_id






WITH test_user as (
    select *
    from (
        SELECT *
            ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,bill_no,dish_code,mbr_id,label_id ORDER BY ts DESC) AS rn
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds >=20250726 and label_id='3003'
    )
    where rn=1
),
compare_user as (
    SELECT a.mbr_id
    FROM 
    (
        select mbr_id
        from volce_cdp.ads_cdp_mbr_order_dish_preference_df
        where ds = 20250726
        and dish_category_code in ('3003')
        and is_pref_flag = 1 
        GROUP BY mbr_id
    )a 
    INNER JOIN 
    (
        select a.mbr_id
        from edw_prd.dwd_trd_order_di a
        INNER JOIN 
        (
            select pos_store_id
            FROM alg_prd.dwd_alg_dish_recommend_event_show_di
            WHERE ds >=20250726 and label_id='3003'
            GROUP BY pos_store_id
        )b on a.pos_store_id=b.pos_store_id
        where a.ds >=20250726
        GROUP BY a.mbr_id
    )b on a.mbr_id=b.mbr_id
    LEFT ANTI JOIN 
    (
        select mbr_id
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds >=20250726 and label_id='3003'
        GROUP BY mbr_id
    )c on a.mbr_id=c.mbr_id
)

SELECT 
    COUNT(DISTINCT a.mbr_id) AS show_uv
    ,COUNT(DISTINCT b.mbr_id) AS order_uv
    ,COUNT(DISTINCT b.mbr_id)/COUNT(DISTINCT a.mbr_id) AS rate
FROM compare_user a 
LEFT JOIN 
(
    SELECT mbr_id
    from edw_prd.dwd_trd_order_di a
    INNER JOIN 
    (
        select dish_code
        from test_user
        GROUP BY dish_code
    )b on a.dish_code=b.dish_code
    where a.ds >=20250726
    GROUP BY mbr_id
)b ON a.mbr_id=b.mbr_id






WITH test_user as (
    select *
    from (
        SELECT *
            ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,bill_no,dish_code,mbr_id,label_id ORDER BY ts DESC) AS rn
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds >=20250726 and label_id='3003'
    )
    where rn=1
),
compare_user as (
    SELECT a.mbr_id
    FROM 
    (
        select a.mbr_id
        from edw_prd.dwd_trd_order_di a
        INNER JOIN 
        (
            select pos_store_id
            FROM alg_prd.dwd_alg_dish_recommend_event_show_di
            WHERE ds >=20250726 and label_id='3003'
            GROUP BY pos_store_id
        )b on a.pos_store_id=b.pos_store_id
        where a.ds >=20250726
        GROUP BY a.mbr_id
    )a
    LEFT ANTI JOIN 
    (
        select mbr_id
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds >=20250726 and label_id='3003'
        GROUP BY mbr_id
    )c on a.mbr_id=c.mbr_id
)

SELECT 
    COUNT(DISTINCT a.mbr_id) AS show_uv
    ,COUNT(DISTINCT b.mbr_id) AS order_uv
    ,COUNT(DISTINCT b.mbr_id)/COUNT(DISTINCT a.mbr_id) AS rate
FROM compare_user a 
LEFT JOIN 
(
    SELECT mbr_id
    from edw_prd.dwd_trd_order_di a
    INNER JOIN 
    (
        select dish_code
        from test_user
        GROUP BY dish_code
    )b on a.dish_code=b.dish_code
    where a.ds >=20250726
    GROUP BY mbr_id
)b ON a.mbr_id=b.mbr_id





SELECT GET_USER_ID()






WITH base as (
    SELECT 
        t1.*,t4.dish_name
        ,IF(t2.pos_store_id IS NOT NULL,1,0) AS is_click
        ,IF(t3.pos_store_id IS NOT NULL,1,0) AS is_order
        ,IF(t2.pos_store_id IS NOT NULL AND t3.pos_store_id IS NOT NULL,1,0) AS is_click_order
    FROM 
    (
        select *
        from (
            SELECT *
                ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,bill_no,dish_code,mbr_id,label_id ORDER BY ts DESC) AS rn
            FROM alg_prd.dwd_alg_dish_recommend_event_show_di
            WHERE ds = '${bizdate}' 
        )
        where rn=1
    )t1 
    LEFT JOIN 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds = '${bizdate}' and add_result='加' and is_success='成功'
        GROUP BY pos_store_id,bill_no,dish_code,mbr_id

    )t2 ON t1.pos_store_id=t2.pos_store_id and t1.bill_no=t2.bill_no and t1.dish_code=t2.dish_code and t1.mbr_id=t2.mbr_id
    LEFT JOIN 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id
        from edw_prd.dwd_trd_order_di a
        where a.ds = '${bizdate}'
        GROUP BY pos_store_id,bill_no,dish_code,mbr_id
    )t3 ON t1.pos_store_id=t3.pos_store_id and t1.bill_no=t3.bill_no and t1.dish_code=t3.dish_code and t1.mbr_id=t3.mbr_id
    LEFT JOIN 
    (
        SELECT pos_store_id,dish_code,dish_name
        from cmdm.dim_itm_dish a 
        where a.ds=MAX_PT('cmdm.dim_itm_dish') 
        and a.dish_unicode is not null and a.dish_unicode<>'' 
        and dish_name NOT LIKE '%测试%' 
        GROUP BY pos_store_id,dish_code,dish_name
    )t4 ON t1.dish_code=t4.dish_code and t1.pos_store_id=t4.pos_store_id
)
SELECT --label_id,
    count(mbr_id) as show_pv,
    count(if(is_click=1,mbr_id,NULL)) AS click,
    count(if(is_order=1,mbr_id,NULL)) AS order,
    count(if(is_click=1,mbr_id,NULL)) / count(mbr_id) AS ctr,
    count(if(is_order=1,mbr_id,NULL)) / count(mbr_id) AS cvr
from base
--GROUP BY label_id