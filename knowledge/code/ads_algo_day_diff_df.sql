--odps sql 
--********************************************************************--
--创建时间:2025-08-05 10:37:04
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with open_store as (
    select pos_store_id,
        material_code
    from alg_prd.ads_openstore_material_df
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
 FROM alg_prd.dws_chain_algo_next_frequency_forecast_df
 WHERE ds = '{bizdate}' 
)
,dif AS (
    SELECT shop_id,CAST (MAX(day_diff) AS STRING ) AS day_diff 
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df
    WHERE ds = '${bizdate}'
    GROUP BY shop_id
)
,dif_d AS (
    SELECT pos_store_id AS shop_id
          ,MIN(DATEDIFF(
              TO_DATE(GET_JSON_OBJECT(order_date, '$[1]'), 'yyyymmdd'),
              TO_DATE(GET_JSON_OBJECT(order_date, '$[0]'), 'yyyymmdd'),
              'dd'
          )) AS day_diff
    FROM alg_prd.ads_scm_order_freq_conf_df
    WHERE SUBSTR(hs,1,8) = '${today}'
    AND hs LIKE '%10'
    GROUP BY pos_store_id
)
,fr_dif AS (
    SELECT shop_id,CAST (MAX(day_diff) AS STRING ) AS day_diff 
    FROM alg_prd.dws_chain_algo_next_frequency_forecast_df
    WHERE ds = '${bizdate}'
    GROUP BY shop_id
)
INSERT OVERWRITE TABLE alg_prd.ads_algo_day_diff_df PARTITION (ds = '${bizdate}')
select pos_store_id,
    a.material_code,
   NVL(NVL(NVL(b.day_diff, dif.day_diff),dif_d.day_diff),NVL(fr_dif.day_diff,1)) AS day_diff
    from open_store a 
    left join diff b
    on a.pos_store_id = b.shop_id
    and a.material_code = b.material_code
    left join dif
    on a.pos_store_id = dif.shop_id
    left join dif_d
    on a.pos_store_id = dif_d.shop_id
    AND dif_d.day_diff IN ('2','3')
    LEFT JOIN fr_dif
    ON a.pos_store_id = fr_dif.shop_id

GROUP BY a.pos_store_id,a.material_code,NVL(NVL(NVL(b.day_diff, dif.day_diff),dif_d.day_diff),NVL(fr_dif.day_diff,1))

;