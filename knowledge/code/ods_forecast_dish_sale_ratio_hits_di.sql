--odps sql 
--********************************************************************--
--创建时间:2023-08-29 13:57:57
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（菜品点击率预测样本数据）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


---增加比例 近3日比例 近7日比例 贝叶斯平滑
WITH dish_un AS (
    SELECT 
            store_code,dish_code,dish_unicode
        FROM 
            cmdm.dim_itm_dish 
        WHERE
            ds = MAX_PT ('cmdm.dim_itm_dish')
        AND is_sale = 'Y'
        AND is_delete = 'N'
        GROUP BY 
            store_code,dish_code,dish_unicode
)
,dish_type AS (    --后台菜品分类
    SELECT a.store_code
          ,a.dish_code
          ,a.category_id
          ,a.category_name
          ,b.dish_unicode
    FROM alg_prd.dwd_dish_basck_classify_df AS a
    JOIN dish_un AS b
      ON a.store_code = b.store_code
     AND a.dish_code = b.dish_code
    WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
)
,tb AS (SELECT a.store_code,
                   area_city_id,
                   pro_id,
                   day_of_week,
                   a.dish_unicode  AS dish,   --菜品唯一编码
                   category_id,             --后台菜品分类
                   dish_type_children_code, --菜品小类
                   sale_quantity AS qty,    --菜品销量
                   b.tab_qty,               --桌数销量
                   NVL(sale_quantity / b.tab_qty,0)*1000 AS ratio,
                   a.ds
              FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di AS a    
            LEFT JOIN dish_type AS bt
                   ON a.store_code = bt.store_code
                  AND a.dish_unicode = bt.dish_unicode
            LEFT JOIN (SELECT store_code
                    ,SUM(CAST(real_qty AS BIGINT)) AS tab_qty
                    ,ds
                    FROM alg_prd.ods_forecast_sale_table_basedata_fix_di 
                    WHERE ds = '${bizdate}'
                    AND cycle='1'
                    GROUP BY store_code,ds) AS b
                ON a.store_code = b.store_code
                AND a.ds = b.ds
             WHERE a.ds = '${bizdate}'
                --AND a.store_code = '100644'
                AND area_city_id not in ('820000','710000','810000')
             )
,tb3 AS (SELECT a.store_code,
                dish_unicode AS dish,   --菜品唯一编码
                SUM(sale_quantity) AS qty_3,    --菜品销量
                SUM(b.tab_qty) AS tab_qty,      --桌数销量
                NVL(SUM(sale_quantity) / SUM(b.tab_qty),0)*1000 AS ratio_3
              FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di AS a              
            LEFT JOIN (SELECT store_code
                    ,SUM(CAST(real_qty AS BIGINT)) AS tab_qty
                    ,ds
                    FROM alg_prd.ods_forecast_sale_table_basedata_fix_di 
                    WHERE ds >= '${last_3_days}'
                    AND ds <= '${bizdate}'
                    AND cycle='1'
                    GROUP BY store_code,ds                    
                    ) AS b
                ON a.store_code = b.store_code
                AND a.ds = b.ds
             WHERE a.ds >= '${last_3_days}'
                AND a.ds <= '${bizdate}'
                AND area_city_id not in ('820000','710000','810000')
            GROUP BY a.store_code,dish_unicode
             )
,tb7 AS (SELECT a.store_code,
                dish_unicode AS dish,   --菜品唯一编码
                SUM(sale_quantity) AS qty_7,    --菜品销量
                SUM(b.tab_qty) AS tab_qty,      --桌数销量
                NVL(SUM(sale_quantity) / SUM(b.tab_qty),0)*1000 AS ratio_7
              FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di AS a              
            LEFT JOIN (SELECT store_code
                    ,SUM(CAST(real_qty AS BIGINT)) AS tab_qty
                    ,ds
                    FROM alg_prd.ods_forecast_sale_table_basedata_fix_di 
                    WHERE ds >= '${last_7_days}'
                    AND ds <= '${bizdate}'
                    AND cycle='1'
                    GROUP BY store_code,ds) AS b
                ON a.store_code = b.store_code
                AND a.ds = b.ds
             WHERE a.ds >= '${last_7_days}'
                AND a.ds <= '${bizdate}'
                --AND a.store_code = '100644'
                AND area_city_id not in ('820000','710000','810000')
            GROUP BY a.store_code,dish_unicode
             )
,tb_7 AS (SELECT a.store_code,
                dish_unicode AS dish,   --菜品唯一编码
                SUM(sale_quantity) AS qty_7,    --菜品销量
                SUM(b.tab_qty) AS tab_qty,      --桌数销量
                NVL(SUM(sale_quantity) / SUM(b.tab_qty),0)*1000 AS ratio_7out
              FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di AS a              
            LEFT JOIN (SELECT store_code
                    ,SUM(CAST(real_qty AS BIGINT)) AS tab_qty
                    ,ds
                    FROM alg_prd.ods_forecast_sale_table_basedata_fix_di 
                    WHERE ds = '${last_7_days}'
                    AND cycle='1'
                    GROUP BY store_code,ds) AS b
                ON a.store_code = b.store_code
                AND a.ds = b.ds
             WHERE a.ds = '${last_7_days}'
                --AND a.store_code = '100644'
                AND area_city_id not in ('820000','710000','810000')
            GROUP BY a.store_code,dish_unicode
             )
,dc_mx AS (SELECT a.store_code
                  ,conn.store_name
                  ,dish_unicode
                  ,qty AS store_dp
                  ,SUM(qty) OVER(PARTITION BY a.store_code) AS store_fl
                  ,SUM(qty) OVER(PARTITION BY NVL(b.area,pro_id),dish_unicode) AS dc_dp
                  ,SUM(qty) OVER(PARTITION BY NVL(b.area,pro_id)) AS dc_fl
                  ,NVL(b.area,pro_id) AS area
              FROM (SELECT store_code
                          ,dish_unicode
                          ,pro_id
                          ,SUM(sale_quantity) AS qty
                      FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di 
                  WHERE ds >= '${last_7_days}'
                      AND ds <= '${bizdate}'
                      AND area_city_id not in ('820000','710000','810000')
                      --AND dish_type_children_code = '4567'
                      --AND store_code = '100644'
                      GROUP BY store_code
                              ,dish_unicode
                              ,pro_id
                  ) AS a 
              LEFT JOIN(
                      SELECT store_code,pos_store_id AS shop_id,store_name
                      FROM cmdm.dim_pub_store_basic_lite 
                      WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
                  ) AS conn
              ON a.store_code = conn.store_code
              LEFT JOIN (SELECT shop_id,area
                          FROM udi.ods_chain_scm_white_shop_list_receive_df
                          WHERE ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
                  ) AS b
              ON conn.shop_id = b.shop_id
              --WHERE a.store_code ='100644'
              )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_ratio_hits_di PARTITION (ds)
SELECT tb.store_code,
       tb.area_city_id,
       tb.pro_id,
       tb.day_of_week,
       tb.dish,   --菜品唯一编码
       tb.dish_type_children_code, --菜品小类
       tb.qty,    --菜品销量
       tb.tab_qty, --桌数
       tb.ratio,     --点击率(千分率)
       tb3.ratio_3,
       tb7.ratio_7,
       tb_7.ratio_7out,
       ROUND(NVL(((1 * (dc_dp / dc_fl) ) + (store_dp / store_fl)) / 2,0)*1000,6) AS dq_store,
       GETDATE() AS etl_time,
       NVL(tb.category_id,999), --后台菜品分类
       tb.ds
  FROM tb
  LEFT JOIN tb3
         ON tb.store_code = tb3.store_code
        AND tb.dish = tb3.dish
  LEFT JOIN tb7
         ON tb.store_code = tb7.store_code
        AND tb.dish = tb7.dish
  LEFT JOIN tb_7
         ON tb.store_code = tb_7.store_code
        AND tb.dish = tb_7.dish
  LEFT JOIN dc_mx
         ON tb.store_code = dc_mx.store_code
        AND tb.dish = dc_mx.dish_unicode
--WHERE tb.store_code = '100644'
;
