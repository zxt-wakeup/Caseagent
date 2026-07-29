--odps sql 
--********************************************************************--
--创建时间:2025-06-05 15:32:48
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH base AS (
    SELECT *
        ,ROW_NUMBER() OVER (PARTITION BY t1.adb_time,t1.store_code,t1.material_code,t1.dish_code ORDER BY ds desc) AS rn 
    from  alg_prd_dev.ads_alg_jxc_sellout_sealstock_attribution_di t1
    WHERE ds>=20250613
), abc as (
    SELECT store_code,material_code
    FROM alg_prd.dwd_algo_material_grading_wi a 
    LEFT JOIN cmdm.dim_pub_store_basic AS st 
    on a.shop_id=st.pos_store_id
    WHERE ws=MAX_PT('alg_prd.dwd_algo_material_grading_wi') AND st.ds= MAX_PT('cmdm.dim_pub_store_basic')
        AND is_abc in ('S','A')
    GROUP BY store_code,material_code
    )
,sellout as (
    SELECT t1.*,t2.store_code abc
    FROM base t1 
    LEFT JOIN abc t2 ON t1.store_code=t2.store_code AND t1.material_code=t2.material_code
    -- WHERE rn=1
)

-- SELECT material_code,material_name,reason_level_2,adb_time,ds,
-- create_time,cancle_time,
--     qty_adb_time,sell_num_avg_today_hc_adb_time,abc,
--     ABS((t1.qty_adb_time-t1.sell_num_avg_today_hc_adb_time)/t1.sell_num_avg_today_hc_adb_time),
--     if(HOUR(create_time)<20 and (HOUR(cancle_time)<HOUR(create_time)),1,0),HOUR(cancle_time),HOUR(create_time)
-- FROM sellout t1
-- WHERE reason_level_2 is NULL 
-- and ABS((t1.qty_adb_time-t1.sell_num_avg_today_hc_adb_time)/t1.sell_num_avg_today_hc_adb_time)<0.1
-- and  HOUR(create_time)<20 and abc is null and DAY(cancle_time)>DAY(create_time)
-- SELECT *
-- FROM sellout t1
-- WHERE dish_code='90001344' and store_name='东莞八店' and adb_time='20250613'

SELECT material_code,material_name,date_str,final_date_order_date,reason_level_2,adb_time,ds,
    real_inventory_hc_adb_time,sell_num_avg_today_hc_adb_time
FROM sellout t1
WHERE dish_code='90001344' and store_name='东莞八店' and adb_time='20250613'

SELECT reason_level_2,COUNT(1) FROM sellout
GROUP BY reason_level_2



SELECT a.store_code,a.material_code,COLLECT_SET(dish_code) dish_list,SIZE(COLLECT_SET(dish_code)) AS dish_cnt
FROM  alg_prd.ads_alg_dish_bom a
WHERE a.ds = MAX_PT('alg_prd.ads_alg_dish_bom') and material_code in ('3004752','3004774''3007502') and dish_code!='90002360'
 and store_code='116084'
GROUP BY a.material_code,a.store_code
HAVING dish_cnt=0