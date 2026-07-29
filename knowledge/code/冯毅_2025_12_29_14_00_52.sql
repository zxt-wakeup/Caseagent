--odps sql 
--********************************************************************--
--创建时间:2025-12-29 14:00:56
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
    mbr_label,model_name
    ,COUNT(DISTINCT mbr_id) fm_uv
    ,COUNT(DISTINCT IF(is_mbr_label=1,mbr_id,NULL)) fz_uv
    ,COUNT(DISTINCT IF(is_mbr_label=1,mbr_id,NULL))/COUNT(DISTINCT mbr_id) rate
FROM alg_prd.dws_alg_mbrlabel_recommend_evaluation_di
WHERE ds >='20251118' and ds<='20251124' AND mbr_label IN ('3002','3009')
GROUP BY mbr_label,model_name;




SELECT 
    COUNT(DISTINCT mbr_id) fm_uv
FROM alg_prd.dws_alg_mbrlabel_recommend_evaluation_di
WHERE ds >='20251218' and ds<='20251228' and model_name ='rule_rate_80'



SELECT 
    COUNT(DISTINCT mbr_id) fm_uv
FROM alg_prd.dws_alg_mbrlabel_recommend_evaluation_di a 
-- LEFT ANTI JOIN (
--     SELECT 
--     mbr_id
--     FROM alg_prd.dws_alg_mbrlabel_recommend_evaluation_di
--     WHERE ds >='20251218' and ds<='20251228' and model_name ='rule_rate_80'
--     GROUP BY mbr_id
-- )b ON a.mbr_id=b.mbr_id
WHERE ds >='20251218' and ds<='20251228' and model_name ='lookalikev1'




SELECT label_id,count(1)
FROM 
alg_prd.dwd_alg_dish_recommend_event_show_di
WHERE ds >= '20251101'
GROUP BY label_id

SELECT 
    COUNT(DISTINCT a.mbr_id),
    COUNT(DISTINCT b.mbr_id)
FROM (
    select *
    FROM alg_prd.ads_alg_mbr_label_rec_df
    where ds ='20251218' and dish_label=3019
)a 
LEFT JOIN (
    SELECT 
        a.mbr_id,a.ds
    from
        edw_prd.dwd_trd_order_di a
    INNER JOIN (
        SELECT pos_store_id
        FROM alg_prd.dwd_alg_dish_recommend_event_show_di
        WHERE ds ='20251218' 
        GROUP BY pos_store_id
    )d ON a.pos_store_id=d.pos_store_id
    where ds ='20251218' 
    GROUP BY a.mbr_id,a.ds
)b ON a.mbr_id=b.mbr_id AND a.ds=b.ds



SELECT 
    mbr_label,model_name
    ,COUNT(DISTINCT mbr_id) fm_uv
    ,COUNT(DISTINCT IF(is_mbr_label=1,mbr_id,NULL)) fz_uv
    ,COUNT(DISTINCT IF(is_mbr_label=1,mbr_id,NULL))/COUNT(DISTINCT mbr_id) rate
FROM alg_prd.dws_alg_mbrlabel_recommend_evaluation_di
WHERE ds >='20251204' and ds<='20251214'
GROUP BY mbr_label,model_name;


SELECT 
   mbr_label,model_name,count(1)
FROM alg_prd.dws_alg_mbrlabel_recommend_evaluation_di
WHERE ds =20251130
GROUP BY mbr_label,model_name

SELECT 
   *
   FROM
alg_prd.ads_alg_mbr_label_rec_pre_df
WHERE ds >='20251023' and ds<='20251223' and dish_label=3028 and model_name='rule_rate_80'


SELECT 
   *
   FROM
alg_prd.ads_alg_mbr_label_rec_df
WHERE ds >='20251023' and ds<='20251223' and dish_label=3028 and model_name='rule_rate_80'


SELECT 
    label_id,label_name,
    count(distinct mbr_id) AS 曝光人数,
    count(distinct if(is_order=1,mbr_id,NULL)) AS 曝光后最终下单_人数
FROM 
(
select *
from
alg_prd.dws_alg_dish_recommend_evaluation_di
WHERE ds>=20251026 and ds<=20251101
)t 
GROUP BY label_id,label_name


SELECT 
    label_id,label_name,bucket,
    count(distinct mbr_id) AS 曝光人数,
    count(distinct if(is_order=1,mbr_id,NULL)) AS 曝光后最终下单_人数,
    count(distinct if(is_order=1,mbr_id,NULL)) / count(distinct mbr_id) AS 曝光后最终下单
FROM 
(
select *,ABS(HASH(mbr_id)) % 2  as bucket
from
alg_prd.dws_alg_dish_recommend_evaluation_di
WHERE ds>=20250917 and ds<=20250923 and label_id=3003
)t 
GROUP BY label_id,label_name,bucket



INSERT OVERWRITE TABLE alg_prd.ads_alg_mbr_label_rec_df PARTITION(ds,dish_label)
SELECT 
    mbr_id,
    model_name,
    ds,
    mbr_label
FROM alg_prd.ads_alg_user_taste_label_df
WHERE ds>=20251023 and ds<=20251201;