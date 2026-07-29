--odps sql 
--********************************************************************--
--创建时间:2023-12-11 17:33:23
--创建者:孙文润 
--所属主题：(菜品预测)
--功能说明：（外卖菜品预测数据）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

---预测插入
INSERT OVERWRITE TABLE alg_prd.ads_takeaway_forecast_model_di PARTITION (ds)
SELECT a.store_code
      ,st.store_name
      ,st.province_name
      ,st.city_name
      ,a.dish_code
      ,DECODE(CAST(l.dish_type AS STRING),'1','菜品','2','锅底','4','套餐') AS dish_type
      ,a.dish_unicode
      ,b.dish_name
      ,0 AS rel_qty
      ,a.qty AS for_qty
      ,a.adb_time
      ,a.adb_time
  FROM alg_prd.dwd_takeaway_forecast_model_di AS a
  LEFT JOIN (SELECT store_code,dish_unicode,dish_name,dish_category_code,dish_code
               FROM alg_prd.ods_takeaway_forecast_dish_di
              WHERE ds = '${bizdate}'
        ) AS b
         ON a.store_code = b.store_code
        AND a.dish_unicode = b.dish_unicode
        AND a.dish_code = b.dish_code
  LEFT JOIN cmdm.dim_pub_store_basic AS st
         ON a.store_code = st.store_code
        AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
  LEFT JOIN (SELECT dish_code
                ,MAX(dish_type) AS dish_type
                ,dish_category_code
            FROM alg_prd.src_ipms_third_party_dish_df
            WHERE ds = '${bizdate}'
            AND dr = 'N'
            GROUP BY dish_code
                    --,dish_type
                    ,dish_category_code
        ) AS l 
      ON b.dish_code = l.dish_code
     AND b.dish_category_code = l.dish_category_code
  WHERE a.ds = '${bizdate}'
;

----增加实际值
INSERT OVERWRITE TABLE alg_prd.ads_takeaway_forecast_model_di PARTITION (ds = '${bizdate}')
SELECT a.store_code
      ,a.store_name
      ,a.province_name
      ,a.city_name
      ,a.dish_code
      ,a.dish_type
      ,a.dish_unicode
      ,a.dish_name
      ,b.sale_quantity AS rel_qty
      ,a.for_qty
      ,a.adb_time
  FROM alg_prd.ads_takeaway_forecast_model_di AS a
  LEFT JOIN alg_prd.ods_takeaway_forecast_dish_di AS b
         ON a.store_code = b.store_code
        AND a.dish_unicode = b.dish_unicode
        AND a.ds = b.ds
 WHERE a.ds = '${bizdate}'
;

