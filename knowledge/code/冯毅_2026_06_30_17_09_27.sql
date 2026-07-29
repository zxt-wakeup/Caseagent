--odps sql 
--********************************************************************--
--创建时间:2026-06-30 17:09:31
--创建者:冯毅-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 1. 看 29 号 11 点融合表：4052468 有 fc_list，4732552 没有
SELECT ds, store_code, pos_store_id, material_code,
       LENGTH(fc_list) AS fc_len,
       SUBSTR(fc_list, 1, 500) AS fc_head
FROM argo_2.ads_forecast_data_fusion_std_fix_df
WHERE ds = '2026062911'
  AND store_code = '113966'
  AND material_code IN ('4732552', '4052468')
ORDER BY material_code;

SELECT 'ADS' AS layer, ds, city_name, store_code, store_name, shop_id,
           material_code, material_name,
           status, data_status, replace_material_status, is_distribute,
           recommendnum, recommendnum_1, real_order_num,
           forecast_today, forecast_tomorrow, forecast_after_tomorrow,
           order_type, is_open_gyl, is_sale, is_order_day,
           source_code, predict_order, material_replace_code
    FROM argo_2.ads_algo_material_recommend_check_df
    WHERE ds = '2026062911'
      AND store_code = '113966'
      AND material_code IN ('4732552', '4052468')


-- 6 个有预测菜品在三天里的优先级归属
SELECT
    e.ds,
    e.dish_unicode,
    e.material_code,
    MAX(g.material_name) AS material_name,
    COUNT(1) AS cnt
FROM argo_2.dwd_material_relate_priority_df e
LEFT JOIN argo_2.dwd_jxc_material_grading_wi_df g
  ON g.ds = '20260629'
 AND g.material_code = e.material_code
WHERE e.ds IN ('20260628', '20260629', '20260630')
  AND e.rn = 1
  AND e.pos_store_id = '4546C60584112203000163E06628F008'
  AND e.dish_unicode IN ('1009474', '1012507', '74102', '80001', '80002', '80058')
  AND e.material_code IN ('4732552', '4052468')
GROUP BY e.ds, e.dish_unicode, e.material_code
ORDER BY e.dish_unicode, e.ds;