--odps sql 
--********************************************************************--
--创建时间:2025-09-10 10:01:45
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
    bucket,COUNT(DISTINCT mbr_id)
FROM 
(
    SELECT mbr_id,ABS(HASH(mbr_id)) % 10 as bucket
    FROM alg_prd.ads_alg_dish_recommend_df
    WHERE ds = '20250908' and mbr_label=3003
)t 
GROUP BY bucket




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
        WHERE ds >= '20250903' and ds <= '20250910' and label_id=3003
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
