--odps sql 
--********************************************************************--
--创建时间:2025-08-26 14:11:06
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
    SELECT 
        mbr_id
    FROM 
    alg_prd.dwd_alg_dish_recommend_event_show_di
    WHERE ds >= '20250818' and ds <= '20250824' AND source='首次展示' and label_name='人工推荐' and dish_rank=1 and mbr_id !=''
    GROUP BY mbr_id
),
show as (
    SELECT 
        a.mbr_id,dish_code,label_name,bill_no,pos_store_id
    FROM 
    alg_prd.dwd_alg_dish_recommend_event_show_di a 
    INNER JOIN base b
    ON a.mbr_id=b.mbr_id
    WHERE ds >= '20250818' and ds <= '20250824' 
    GROUP BY a.mbr_id,dish_code,label_name,bill_no,pos_store_id
)
,click as (
    SELECT 
        mbr_id,dish_code,label_name,bill_no,pos_store_id
    FROM 
    alg_prd.dwd_alg_dish_recommend_event_click_di
    WHERE ds >= '20250818' and ds <= '20250824' and add_result='加' and is_success='成功'
    GROUP BY mbr_id,dish_code,label_name,bill_no,pos_store_id
)
,show_click as (
    select 
        a.mbr_id,
        a.dish_code,
        a.label_name,
        a.bill_no,
        a.pos_store_id,
        if(b.mbr_id is not null,b.mbr_id,null) as is_click,
        if(c.mbr_id is not null,c.mbr_id,null) as is_order
    from 
    show a 
    left join click b 
    on a.mbr_id=b.mbr_id  and a.dish_code=b.dish_code and a.label_name=b.label_name and a.bill_no=b.bill_no and a.pos_store_id=b.pos_store_id
    LEFT JOIN 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id
        from edw_prd.dwd_trd_order_di 
        where ds >= '20250818' and ds <= '20250824' 
        GROUP BY pos_store_id,bill_no,dish_code,mbr_id
    )c ON a.pos_store_id=c.pos_store_id and a.bill_no=c.bill_no and a.dish_code=c.dish_code and a.mbr_id=c.mbr_id
)

select 
    count(distinct mbr_id) show_uv,
    count(distinct is_click) click_uv,
    count(distinct is_order) order_uv,
    count(distinct is_click) / count(distinct mbr_id) click_rate,
    count(distinct is_order) / count(distinct mbr_id) order_rate
from show_click
;





















