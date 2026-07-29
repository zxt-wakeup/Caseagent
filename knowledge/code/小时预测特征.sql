--odps sql 
--********************************************************************--
--创建时间:2026-04-27 19:28:54
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
---
SET odps.sql.type.system.odps2 = true
;
DROP table if exists uat.dish_forecast_hour_0428;
create table if not EXISTS uat.dish_forecast_hour_0428 as
WITH dish_dim AS 
(
    SELECT  mdm_dish_id
            ,dish_code
            ,dish_unicode
            ,store_code
            ,dish_type_parent_code
            ,dish_type_children_code
            ,AVG(dish_price) AS dish_price
            ,MAX(dish_type) AS dish_type
    FROM    cmdm.dim_itm_dish
    WHERE   ds = MAX_PT('cmdm.dim_itm_dish')
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
    GROUP BY mdm_dish_id
             ,dish_code
             ,dish_unicode
             ,store_code
             ,dish_type_parent_code
             ,dish_type_children_code
)
,base_data AS 
(
    SELECT  a.pos_store_id
            ,a.store_code
            ,REPLACE(a.busi_date,'-','') AS busi_date
            ,c.dish_code
            ,c.dish_unicode
            ,CAST(SUBSTR(a.order_dish_time_ex,12,2) AS INT) AS hh
            ,NVL(a.quantity,1) AS sale_cnt
    FROM    edw_prd.dwd_trd_order_di AS a
    LEFT JOIN dish_dim c
    ON      a.dish_connect_stan_id = c.mdm_dish_id
    WHERE   a.ds >= ${bizdate_60}
    AND     a.ds <= ${bizdate}
    AND     (
                a.is_combo_detail IS NULL
                OR      a.is_combo_detail = 'N'
    )
    AND     a.dish_type IN ('1','3','4')
    AND     a.order_dish_time_ex IS NOT NULL
    AND     c.dish_unicode IS NOT NULL
)
,hour_agg AS 
(
    SELECT  pos_store_id
            ,store_code
            ,busi_date
            ,dish_code
            ,dish_unicode
            ,hh
            ,SUM(sale_cnt) AS hour_sale_cnt
    FROM    base_data
    GROUP BY pos_store_id
             ,store_code
             ,busi_date
             ,dish_code
             ,dish_unicode
             ,hh
)
,hour_dim AS 
(
    SELECT  0 AS hh
            ,1 AS tag
    UNION ALL
    SELECT  1
            ,1
    UNION ALL
    SELECT  2
            ,1
    UNION ALL
    SELECT  3
            ,1
    UNION ALL
    SELECT  4
            ,1
    UNION ALL
    SELECT  5
            ,1
    UNION ALL
    SELECT  6
            ,1
    UNION ALL
    SELECT  7
            ,1
    UNION ALL
    SELECT  8
            ,1
    UNION ALL
    SELECT  9
            ,1
    UNION ALL
    SELECT  10
            ,1
    UNION ALL
    SELECT  11
            ,1
    UNION ALL
    SELECT  12
            ,1
    UNION ALL
    SELECT  13
            ,1
    UNION ALL
    SELECT  14
            ,1
    UNION ALL
    SELECT  15
            ,1
    UNION ALL
    SELECT  16
            ,1
    UNION ALL
    SELECT  17
            ,1
    UNION ALL
    SELECT  18
            ,1
    UNION ALL
    SELECT  19
            ,1
    UNION ALL
    SELECT  20
            ,1
    UNION ALL
    SELECT  21
            ,1
    UNION ALL
    SELECT  22
            ,1
    UNION ALL
    SELECT  23
            ,1
)
,base_key AS 
(
    SELECT  DISTINCT pos_store_id
            ,store_code
            ,busi_date
            ,dish_code
            ,dish_unicode
            ,1 AS tag
    FROM    hour_agg
)
,full_hour_label AS 
(
    SELECT  k.store_code
            ,k.busi_date AS target_date
            ,k.dish_code
            ,k.dish_unicode
            ,h.hh
            ,NVL(a.hour_sale_cnt,0) AS hour_sale_cnt
    FROM    base_key k
    JOIN    hour_dim h
    ON      k.tag = h.tag
    LEFT JOIN hour_agg a
    ON      k.pos_store_id = a.pos_store_id
    AND     k.store_code = a.store_code
    AND     k.busi_date = a.busi_date
    AND     k.dish_unicode = a.dish_unicode
    AND     h.hh = a.hh
)
,label_data AS 
(
    SELECT  *
            ,SUM(hour_sale_cnt) OVER (PARTITION BY store_code,target_date,dish_unicode ) AS day_sale_cnt
            ,CASE   WHEN SUM(hour_sale_cnt) OVER (PARTITION BY store_code,target_date,dish_unicode ) > 0 THEN hour_sale_cnt * 1.0 / SUM(hour_sale_cnt) OVER (PARTITION BY store_code,target_date,dish_unicode )
                    ELSE 0
            END AS hour_sale_ratio
    FROM    full_hour_label
)
,dish_imf AS 
(
    SELECT  max(dish_code) as dish_code
            ,dish_unicode
            ,max(dish_type_parent_code) as dish_type_parent_code
            ,max(dish_type_children_code) as dish_type_children_code
    FROM    cmdm.dim_itm_dish
    WHERE   ds = MAX_PT('cmdm.dim_itm_dish')
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
    GROUP BY dish_unicode
)
,training_window AS 
(
    SELECT  *
    FROM    label_data
)
SELECT    store_code,
        target_date,
        dish_code,
        dish_unicode,
        hh,
        hour_sale_ratio
        ,b.dish_type_parent_code
        ,b.dish_type_children_code
FROM    training_window a
LEFT JOIN dish_imf b
ON      a.dish_unicode = b.dish_unicode
;


---
drop table if exists uat.dish_forecast_hour_0428_c_0902;
create table uat.dish_forecast_hour_0428_c_0902 as 
SELECT   store_code,
        target_date,
        dish_code,
        dish_unicode,
        hh,
        hour_sale_ratio
        ,dish_type_parent_code
        ,dish_type_children_code
 from uat.dish_forecast_hour_0428  where dish_type_children_code='0902';




---
SELECT  store_code,dish_unicode,hh,target_date, COUNT(1) 
from uat.dish_forecast_hour_0428
GROUP BY store_code,dish_unicode,hh,target_date
having COUNT(1)>1;




---
SELECT * from uat.dish_forecast_hour_0428
where store_code= 100644
and dish_unicode = 1004202  and hh=12 and target_date=20260413;
---