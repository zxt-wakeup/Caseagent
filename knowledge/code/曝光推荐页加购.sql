--odps sql 
--********************************************************************--
--创建时间:2025-11-06 14:54:14
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



with base_1 as (
    SELECT pos_store_id,mbr_id,label_id,bill_no,dish_code
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds >='20251121' and ds<='20251127' and label_id!='' 
        GROUP BY pos_store_id,mbr_id,label_id,bill_no,dish_code
),
base_2 as (
    SELECT pos_store_id,mbr_id,label_id,bill_no,dish_code
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >='20251121' and ds<='20251127'  and pos_store_id!='' and label_id!=''
        GROUP BY pos_store_id,mbr_id,label_id,bill_no,dish_code
)

SELECT 
    a.label_id
    ,COUNT(distinct a.mbr_id) AS fm_uv
    ,COUNT(distinct b.mbr_id) AS fz_uv
    ,COUNT(distinct b.mbr_id)/COUNT(distinct a.mbr_id) AS rate
FROM base_1 a 
LEFT join base_2 b ON a.mbr_id=b.mbr_id and a.pos_store_id=b.pos_store_id and a.label_id=b.label_id and a.bill_no=b.bill_no 
    AND a.dish_code=b.dish_code
GROUP BY a.label_id
;



with base_1 as (
    SELECT pos_store_id,mbr_id,label_id,bill_no,dish_code
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds >='20251102' and ds<='20251106' and label_id!=''
        GROUP BY pos_store_id,mbr_id,label_id,bill_no,dish_code
),
base_2 as (
    SELECT pos_store_id,mbr_id,label_id,bill_no,dish_code
        FROM alg_prd.dwd_alg_dish_recommend_event_click_di
        WHERE ds >='20251102' and ds<='20251106'  and pos_store_id!='' and label_id!=''
        GROUP BY pos_store_id,mbr_id,label_id,bill_no,dish_code
)

SELECT 
    a.label_id
    ,COUNT(distinct a.mbr_id) AS fm_uv
    ,COUNT(distinct b.mbr_id) AS fz_uv
    ,COUNT(distinct b.mbr_id)/COUNT(distinct a.mbr_id) AS rate
FROM base_1 a 
LEFT join base_2 b ON a.mbr_id=b.mbr_id and a.pos_store_id=b.pos_store_id and a.label_id=b.label_id and a.bill_no=b.bill_no
   and a.dish_code=b.dish_code
GROUP BY a.label_id

;



















