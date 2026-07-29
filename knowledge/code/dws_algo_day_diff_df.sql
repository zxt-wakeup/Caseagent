--odps sql 
--********************************************************************--
--create time:2025-10-22 17:41:22
--********************************************************************--

with open_store as (
    select pos_store_id,
    parent_category_id,
        material_code
    from argo_2.dwd_jxc_store_material_base_df
    where SUBSTR(ds,1,8) = '${today}'
    and ds like '%10'
)
,diff as (
    SELECT
  shop_id,
  store_code,
  material_code,
  start_date,
  end_start,
  day_diff,
  onthewaynum,
  parent_category_id,
  parent_category_name,
  ds
 FROM argo_2.dws_chain_algo_next_frequency_forecast_df
 WHERE ds = '${bizdate}' 
)
,diff_type AS ( --非日配分类备货天数
    SELECT
  shop_id,
  parent_category_id,
  MAX(day_diff) AS day_diff
 FROM argo_2.dws_chain_algo_next_frequency_forecast_df
 WHERE ds = '${bizdate}' 
 GROUP BY shop_id,parent_category_id,parent_category_name
)
,dif_d AS (
    SELECT pos_store_id AS shop_id
    ,material_code
          ,MIN(DATEDIFF(
              TO_DATE(GET_JSON_OBJECT(order_date, '$[1]'), 'yyyymmdd'),
              TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),
              'dd'
          )) AS day_diff
    FROM argo_2.dwd_jxc_scm_store_material_order_freq_hf
    WHERE SUBSTR(ds,1,8) = '${today}'
    AND ds LIKE '%10'
    GROUP BY pos_store_id
    ,material_code
)
INSERT OVERWRITE TABLE argo_2.dws_algo_day_diff_df PARTITION (ds = '${todayhh}')
select pos_store_id,
    a.material_code,
   --IF(NVL(b.day_diff,NVL(dif_d.day_diff,1))>=21,21,nvl(b.day_diff,NVL(dif_d.day_diff,1))) AS day_diff,
   --i:取非日配策略输出备货日期，若非日配策略输出备货日期为空，取门店配置备货日期，门店配置备货日期为2,3天，输出2，3天，否则为1
    --i:取非日配策略输出备货日期
  --若非日配策略输出备货日期为空，取门店配置备货日期，
  --门店配置备货日期为2,3天，输出2，3天，否则为1
--按门店分类汇聚，除去备货天数为1天的，其他的按照众数修改
    CASE WHEN NVL(b.day_diff,0) > 0 THEN b.day_diff  --取非日配策略输出备货日期
         WHEN dif_d.day_diff = 1 THEN 1 --门店配置为1天的 展示为1天
         WHEN dif_d.day_diff <> diff_type.day_diff THEN diff_type.day_diff --门店配置备货天数与非日配门店分类备货天数不同时展示位分类备货天数
         WHEN dif_d.day_diff IN (2,3) THEN dif_d.day_diff --门店配置为2，3天的 展示为2，3天
        ELSE 1 --兜底为1天
    END AS day_diff
    from open_store a 
    left join diff b
    on a.pos_store_id = b.shop_id
    and a.material_code = b.material_code
    LEFT JOIN dif_d
    ON a.pos_store_id = dif_d.shop_id
    AND a.material_code = dif_d.material_code
    LEFT JOIN diff_type  --分类
    ON a.pos_store_id = diff_type.shop_id
    AND a.parent_category_id = diff_type.parent_category_id
GROUP BY a.pos_store_id,a.material_code
,CASE WHEN NVL(b.day_diff,0) > 0 THEN b.day_diff  --取非日配策略输出备货日期
         WHEN dif_d.day_diff = 1 THEN 1 --门店配置为1天的 展示为1天
         WHEN dif_d.day_diff <> diff_type.day_diff THEN diff_type.day_diff --门店配置备货天数与非日配门店分类备货天数不同时展示位分类备货天数
         WHEN dif_d.day_diff IN (2,3) THEN dif_d.day_diff --门店配置为2，3天的 展示为2，3天
        ELSE 1 --兜底为1天
    END
;