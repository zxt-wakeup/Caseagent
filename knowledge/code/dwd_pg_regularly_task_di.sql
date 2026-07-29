--@exclude_input=udi.manual_feishu_jm_store_mapping
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-08-18 10:05:40
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（套餐预测特征表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH store_map AS
(
    SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping
),

tb AS
(
    SELECT
        dish_code,
        shop,
        ds,
        MAX(FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT))) AS effect_time,
        MAX(product_name) AS product_name
    FROM udi.ods_ipms_wf_task_record_df
         LATERAL VIEW EXPLODE(SPLIT(shop_name, ',')) tmp AS shop
    WHERE ds = '${bizdate}'
      AND task_type IN ('20', 'SC24')
      AND nation_code IN ('CN', 'CHN')
      AND dr = 'N'
      AND product_name NOT LIKE '%测试%'
    GROUP BY dish_code, shop, ds
),

tb2 AS
(
    SELECT
        dish_code,
        shop,
        ds,
        MAX(product_name) AS product_name,
        MAX(effect_time) AS effect_time
    FROM tb
    GROUP BY dish_code, shop, ds
),

st_std AS
(
    SELECT
        COALESCE(sm.store_new_code, st.store_code) AS store_code,
        COALESCE(sm.store_new_name, st.store_name) AS store_name,
        DECODE(st.city_name, '澳门', '820000', '台湾', '710000', '香港', '810000', st.area_city_id) AS area_city_id,
        DECODE(st.city_name, '澳门', '820000', '台湾', '710000', '香港', '810000', st.pro_id) AS pro_id
    FROM cmdm.dim_pub_store_basic st
    LEFT JOIN store_map sm
        ON st.store_code = sm.store_old_code
    WHERE st.ds = MAX_PT('cmdm.dim_pub_store_basic')
),

tb2_std AS
(
    SELECT
        t.dish_code,
        t.ds,
        t.product_name,
        t.effect_time,
        COALESCE(sm_old.store_new_name, sm_new.store_new_name, t.shop) AS store_name
    FROM tb2 t
    LEFT JOIN store_map sm_old
        ON t.shop = sm_old.store_old_name
    LEFT JOIN store_map sm_new
        ON t.shop = sm_new.store_new_name
),

tb2_final AS
(
    SELECT
        t.dish_code,
        t.ds,
        t.product_name,
        t.effect_time,
        st.store_code,
        st.store_name
    FROM tb2_std t
    LEFT JOIN st_std st
        ON t.store_name = st.store_name
),

mx_std AS
(
    SELECT
        COALESCE(sm.store_new_code, mx.store_code) AS store_code,
        COALESCE(sm.store_new_name, mx.store_name) AS store_name,
        mx.package_dish_code,
        mx.package_dish_name,
        mx.dish_unicode,
        mx.dish_code,
        mx.dish_name,
        mx.combo_for_psnnum,
        mx.ds
    FROM alg_prd.dwd_pg_details_dish_df mx
    LEFT JOIN store_map sm
        ON mx.store_code = sm.store_old_code
    WHERE mx.ds = '${bizdate}'
),

re_std AS
(
    SELECT
        COALESCE(sm.store_new_code, re.store_code) AS store_code,
        re.dish_unicode,
        re.act_dish_code,
        re.real_qty,
        re.ds
    FROM alg_prd.ods_forecast_dish_package_new_di re
    LEFT JOIN store_map sm
        ON re.store_code = sm.store_old_code
    WHERE re.ds = '${bizdate}'
),

ya AS
(
    SELECT
        to_char(date_time, 'yyyymmdd') AS ds,
        day_of_week,
        is_weekend
    FROM cmdm.dim_date_ya
)

INSERT OVERWRITE TABLE alg_prd.dwd_pg_regularly_task_di PARTITION (ds='${bizdate}')
SELECT
    DISTINCT 
    tb2_final.store_code,
    tb2_final.store_name,
    mx_std.package_dish_code,         -- 套餐编码
    mx_std.package_dish_name,         -- 套餐名称
    mx_std.dish_code,              -- 菜品编码
    mx_std.dish_unicode,              -- 菜品短编码
    mx_std.dish_name,                 -- 菜品名称
    st_std.area_city_id,              -- 城市id
    st_std.pro_id,                    -- 省份id
    ya.day_of_week,                   -- 一周第几天
    ya.is_weekend,                    -- 是否周末日
    mx_std.combo_for_psnnum,          -- 套餐适用人数
    NVL(re_std.real_qty, 0) AS real_qty   -- 实际销量
FROM tb2_final
LEFT JOIN mx_std
    ON tb2_final.store_code = mx_std.store_code
   AND tb2_final.dish_code = mx_std.package_dish_code
LEFT JOIN st_std
    ON tb2_final.store_code = st_std.store_code
LEFT JOIN re_std
    ON tb2_final.store_code = re_std.store_code
   AND mx_std.dish_unicode = re_std.dish_unicode
   AND mx_std.package_dish_code = re_std.act_dish_code
LEFT JOIN ya
    ON tb2_final.ds = ya.ds
WHERE mx_std.package_dish_code IS NOT NULL
and mx_std.dish_unicode is not NULL
;
-- set odps.sql.type.system.odps2 = true;
-- WITH tb AS 
--     (SELECT dish_code
--         ,shop,ds
--         ,MAX(FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT))) AS effect_time, MAX(product_name) AS product_name
--     FROM udi.ods_ipms_wf_task_record_df 
--         LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
--     WHERE ds = '${bizdate}'
--         AND task_type IN ('20','SC24')
--         AND nation_code IN ('CN','CHN')
--         AND dr = 'N'
--         AND product_name NOT LIKE '%测试%'
--         --AND shop_name LIKE '%北京新四店%'
--         --AND REPLACE(SUBSTR(FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT)),1,10),'-','') >= '${bizdate_1}'
--     GROUP BY dish_code,shop,ds)
-- ,tb2 AS 
--     (SELECT dish_code
--            ,shop
--            ,ds
--            ,MAX(product_name) AS product_name
--            ,MAX(effect_time) AS effect_time
--      FROM tb
--      GROUP BY dish_code
--              ,shop
--              ,ds
--     )
-- INSERT OVERWRITE TABLE alg_prd.dwd_pg_regularly_task_di PARTITION (ds='${bizdate}')
-- SELECT st.store_code
--       ,tb.shop AS store_name
--       ,mx.package_dish_code --套餐编码
--       ,mx.package_dish_name --套餐名称
--       ,tb.dish_code         --菜品编码
--       ,mx.dish_unicode      --菜品短编码
--       ,mx.dish_name         --菜品名称
--       ,st.area_city_id --城市id
--       ,st.pro_id       --省份id
--       ,day_of_week     --一周第几天
--       ,is_weekend      --是否周末日
--       ,mx.combo_for_psnnum --套餐适用人数
--       ,NVL(re.real_qty,0) AS real_qty     --实际销量
-- FROM tb2 AS tb
-- LEFT JOIN alg_prd.dwd_pg_details_dish_df AS mx
--        ON tb.dish_code = mx.package_dish_code
--       AND tb.shop = mx.store_name
--       AND mx.ds = '${bizdate}'
-- LEFT JOIN (
--     SELECT 
--         store_code,
--         store_name,
--         decode(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) as area_city_id,
--         decode(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) as pro_id
--     FROM cmdm.dim_pub_store_basic 
--     WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')) AS st
--        ON tb.shop = st.store_name
-- LEFT JOIN alg_prd.ods_forecast_dish_package_new_di AS re
--        ON mx.store_code = re.store_code
--       AND mx.dish_unicode = re.dish_unicode
--       AND mx.package_dish_code = re.act_dish_code
--       AND re.ds = '${bizdate}'
-- LEFT JOIN (select
--                     to_char(date_time,"yyyymmdd") as ds,
--                     day_of_week,
--                     is_weekend
--                 from cmdm.dim_date_ya) AS ya
--       ON tb.ds = ya.ds
-- WHERE package_dish_code IS NOT NULL
--   --AND tb.shop = '北京新四店'
-- ;
