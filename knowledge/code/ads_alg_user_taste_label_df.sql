--@exclude_output=alg_prd.ads_alg_mbr_label_rec_df
--@exclude_input=alg_prd.ads_alg_user_taste_label_all_df
--odps sql 
--********************************************************************--
--创建时间:2025-08-11 18:42:55
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_alg_user_taste_label_df PARTITION (ds, mbr_label)
SELECT 
    mbr_id,
    model_name,
    model_score,
    ds,
    case    when mbr_label='3001' then '3018'
            when mbr_label='3002' then '3019'
            when mbr_label='3003' then '3015'
            when mbr_label='3004' then '3020'
            when mbr_label='3005' then '3021'
            when mbr_label='3006' then '3022'
            when mbr_label='3007' then '3023'
            when mbr_label='3008' then '3024'
            when mbr_label='3009' then '3016'
            when mbr_label='3010' then '3025'
            when mbr_label='3011' then '3026'
            when mbr_label='3012' then '3017'
            when mbr_label='3013' then '3027'
            when mbr_label='3014' then '3028' END AS mbr_label
FROM (
    SELECT 
        mbr_id,
        model_name,
        model_score,
        ds,
        mbr_label,
        ROW_NUMBER() OVER (PARTITION BY mbr_label ORDER BY model_score) AS rn
    FROM 
    alg_prd.ads_alg_user_taste_label_all_df
    where ds='${bizdate}'
)t  WHERE rn<=5000000;


INSERT OVERWRITE TABLE volce_cdp.ads_alg_user_taste_label_df PARTITION (ds='${bizdate}')
SELECT 
    mbr_id,
    model_name,
    model_score,
    mbr_label,
    case    when mbr_label='3015' then '潜在-辣口味爱好者'
            when mbr_label='3016' then '潜在-牛羊肉爱好者'
            when mbr_label='3017' then '潜在-豆制品爱好者'
            when mbr_label='3018' then '潜在-丸滑爱好者'
            when mbr_label='3019' then '潜在-卤味爱好者'
            when mbr_label='3020' then '潜在-小食爱好者'
            when mbr_label='3021' then '潜在-川渝爱好者'
            when mbr_label='3022' then '潜在-手作茶饮爱好者'
            when mbr_label='3023' then '潜在-无酒不欢'
            when mbr_label='3024' then '潜在-海鲜爱好者'
            when mbr_label='3025' then '潜在-素食爱好者'
            when mbr_label='3026' then '潜在-菌菇爱好者'
            when mbr_label='3027' then '潜在-鲜切爱好者'
            when mbr_label='3028' then '潜在-鸭货爱好者' END AS mbr_label_name
FROM alg_prd.ads_alg_user_taste_label_df
WHERE ds='${bizdate}';


INSERT OVERWRITE TABLE alg_prd.ads_alg_mbr_label_rec_df PARTITION(ds,dish_label)
SELECT 
    mbr_id,
    model_name,
    '${bizdate}' as ds,
    mbr_label
FROM alg_prd.ads_alg_user_taste_label_df
WHERE ds='${bizdate}';