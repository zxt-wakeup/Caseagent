--odps sql 
--********************************************************************--
--创建时间:2024-01-16 15:00:41
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（菜品点击率均值）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



INSERT OVERWRITE TABLE alg_prd.dwd_itm_dish_level_avg_wi PARTITION (ds = '${bizdate}')
SELECT a.store_code
      ,a.category_id
      ,a.category_name
      ,SUM(a.ratio)/COUNT(1) AS ratio
FROM (
    SELECT a.store_code     --'门店ID',
        ,fl.category_id
        ,MAX(fl.category_name) AS category_name
        ,b.dish_code
        ,MAX(dish_name) AS dish_name
        ,a.dish_unicode   --'菜品唯一编码',
        ,SUM(a.sale_quantity)/SUM(a.real_qty) AS ratio  --'菜品点击率',
    FROM alg_prd.ods_forecast_dish_sale_statistics_fix_di AS a
    LEFT JOIN (SELECT store_code
                    ,dish_code
                    ,MAX(dish_name) AS dish_name
                    ,dish_unicode
                FROM cmdm.dim_itm_dish AS a
                WHERE ds = MAX_PT('cmdm.dim_itm_dish')    --菜品维表
                AND a.is_delete = 'N' 
                AND is_sale = 'Y'
                GROUP BY store_code
                    ,dish_code
                    ,dish_unicode
            ) AS b
          ON a.store_code = b.store_Code
         AND a.dish_unicode = b.dish_unicode
    LEFT JOIN (SELECT store_code,dish_code,category_id,category_name
                FROM alg_prd.dwd_dish_basck_classify_df
                WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
            ) AS fl
           ON b.store_code = fl.store_code
          AND b.dish_code = fl.dish_code
    WHERE a.ds <= '${bizdate}'    -- 过去一周的汇总
    AND a.ds > TO_CHAR (DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd'),'yyyymmdd')
    --AND a.store_code = '100644'
    AND a.sale_quantity > 0
    AND b.dish_code <> '01010106' --剔除清水锅
    GROUP BY a.store_code 
            ,fl.category_id
            ,b.dish_code
            ,a.dish_unicode
) AS a
GROUP BY a.store_code
      ,a.category_id
      ,a.category_name
;