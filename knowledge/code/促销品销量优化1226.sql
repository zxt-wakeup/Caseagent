--odps sql 
--********************************************************************--
--创建时间:2024-12-26 13:54:52
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH tb1 AS (
    SELECT store_code,dish_unicode,forecast_qty,real_qty
    ,ABS(a.real_qty-a.forecast_qty)/real_qty AS diff_1
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
    WHERE ds = '${bizdate_2}'
    AND model = 'final'
),tb2 AS (
    SELECT store_code,dish_unicode,forecast_qty,real_qty
    ,ABS(a.real_qty-a.forecast_qty)/real_qty AS diff_2
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
    WHERE ds = '${bizdate_1}'
    AND model = 'final'
),tb3 AS (
    SELECT store_code,dish_unicode,forecast_qty,real_qty
    ,ABS(a.real_qty-a.forecast_qty)/real_qty AS diff_3
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
    WHERE ds = '${bizdate}'
    AND model = 'final'
)
,ht_dish AS (
    SELECT a.store_code
          ,a.dish_code
          ,a.category_id
          ,a.category_name 
    FROM alg_prd.dwd_dish_basck_classify_df AS a 
    WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
)
,abc AS (
    SELECT  store_code
           ,dish_type_children_code
           ,dish_unicode
           ,dish_name
           ,is_abc
    FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
    WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi'))


SELECT --b.category_name AS "菜品后台分类"
    COUNT(1)
    ,COUNT(DISTINCT a.dish_unicode)
    ,COUNT(DISTINCT a.store_code)
    ,  SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(a.real_qty) AS 正向偏差率
      ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(a.real_qty) AS 逆向偏差率
      ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(a.real_qty) AS 综合偏差率
      --,SUM(IF(a.forecast_qty>a.real_qty*1.05,a.forecast_qty-a.real_qty*1.05,0))/SUM(a.real_qty*1.05) AS 正向偏差率
      --,SUM(IF(a.forecast_qty<a.real_qty*1.05,a.real_qty*1.05-a.forecast_qty,0))/SUM(a.real_qty*1.05) AS 逆向偏差率
      --,SUM(ABS(a.real_qty*1.05-a.forecast_qty))/SUM(a.real_qty*1.05) AS 综合偏差率
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
    JOIN ht_dish AS b   --菜品后台分类
    ON a.dish_code = b.dish_code
    AND a.store_code = b.store_code
    JOIN tb1
    ON a.dish_unicode = tb1.dish_unicode
    AND a.store_code = tb1.store_code
    JOIN tb2
    ON a.dish_unicode = tb2.dish_unicode
    AND a.store_code = tb2.store_code
    JOIN tb3
    ON a.dish_unicode = tb3.dish_unicode
    AND a.store_code = tb3.store_code
    JOIN cmdm.dim_itm_dish AS dish
      ON a.dish_unicode = dish.dish_unicode
     AND dish.ds = MAX_PT('cmdm.dim_itm_dish')
     AND a.store_code = dish.store_code
     AND dish.is_sale = 'Y'
     AND dish.is_delete = 'N'
    JOIN abc
    ON a.dish_unicode = abc.dish_unicode
    AND a.store_code = abc.store_code
    WHERE a.ds = '${bizdate}'
    AND a.model = 'final' 
    AND b.category_name NOT IN ('其他','其他酒类','C端','文创周边','电商外卖','套餐','组合','自选饮料','自选小料')
   --GROUP BY b.category_name
    --AND (
    --   (tb1.forecast_qty > tb1.real_qty
    --   AND tb2.forecast_qty > tb2.real_qty
    --   AND tb3.forecast_qty > tb3.real_qty
    --   )
    --   OR         
    --    (tb1.forecast_qty < tb1.real_qty
    --    AND tb2.forecast_qty < tb2.real_qty
    --    AND tb3.forecast_qty < tb3.real_qty
    --    )
    --)
    --AND tb1.diff_1 > 0.1
    --AND tb2.diff_2 > 0.1
    --AND tb3.diff_3 > 0.1
;



SELECT a.store_code    AS "门店编码"
      ,dish.store_name AS "门店名称"
      ,a.dish_code AS "菜品编码"
      ,a.dish_unicode AS "菜品短编码"
      ,dish.dish_name AS "菜品名称"
      ,abc.is_abc AS "ABC品"
      ,a.forecast_qty AS "最新预测值"
      ,a.real_qty AS "最新实际销量"
      ,b.category_name AS "菜品后台分类"
      ,tb1.diff_1 AS "过去三天偏差率"
      ,tb2.diff_2 AS "过去两天偏差率"
      ,tb3.diff_3 AS "当天偏差率"
      ,IF((tb1.forecast_qty > tb1.real_qty
        AND tb2.forecast_qty > tb2.real_qty
        AND tb3.forecast_qty > tb3.real_qty
        ),'正向','负向') AS is_positive
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
    JOIN ht_dish AS b   --菜品后台分类
    ON a.dish_code = b.dish_code
    AND a.store_code = b.store_code
    JOIN tb1
    ON a.dish_unicode = tb1.dish_unicode
    AND a.store_code = tb1.store_code
    JOIN tb2
    ON a.dish_unicode = tb2.dish_unicode
    AND a.store_code = tb2.store_code
    JOIN tb3
    ON a.dish_unicode = tb3.dish_unicode
    AND a.store_code = tb3.store_code
    JOIN cmdm.dim_itm_dish AS dish
      ON a.dish_unicode = dish.dish_unicode
     AND dish.ds = MAX_PT('cmdm.dim_itm_dish')
     AND a.store_code = dish.store_code
     AND dish.is_sale = 'Y'
     AND dish.is_delete = 'N'
    JOIN abc
    ON a.dish_unicode = abc.dish_unicode
    AND a.store_code = abc.store_code
    WHERE a.ds = '${bizdate}'
    AND a.model = 'final' 
    AND (
      -- (tb1.forecast_qty > tb1.real_qty
      -- AND tb2.forecast_qty > tb2.real_qty
      -- AND tb3.forecast_qty > tb3.real_qty
      -- )
      -- OR         
        (tb1.forecast_qty < tb1.real_qty
        AND tb2.forecast_qty < tb2.real_qty
        AND tb3.forecast_qty < tb3.real_qty
        )
    )
    AND tb1.diff_1 > 0.1
    AND tb2.diff_2 > 0.1
    AND tb3.diff_3 > 0.1
ORDER BY tb1.diff_1 + tb2.diff_2 + tb3.diff_3 DESC LIMIT 100
;


SELECT b.category_name
      ,abc.is_abc
      ,IF((tb1.forecast_qty > tb1.real_qty
        AND tb2.forecast_qty > tb2.real_qty
        AND tb3.forecast_qty > tb3.real_qty
        ),'正向','负向') AS is_positive
      ,COUNT(1) AS "店品"
      ,COUNT(distinct a.store_code) AS "涉及门店"
      ,COUNT(distinct a.dish_code) AS "涉及菜品"
      ,COUNT(distinct a.dish_unicode) AS "涉及菜品规格"
    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
    JOIN ht_dish AS b   --菜品后台分类
    ON a.dish_code = b.dish_code
    AND a.store_code = b.store_code
    JOIN tb1
    ON a.dish_unicode = tb1.dish_unicode
    AND a.store_code = tb1.store_code
    JOIN tb2
    ON a.dish_unicode = tb2.dish_unicode
    AND a.store_code = tb2.store_code
    JOIN tb3
    ON a.dish_unicode = tb3.dish_unicode
    AND a.store_code = tb3.store_code
    JOIN abc
    ON a.dish_unicode = abc.dish_unicode
    AND a.store_code = abc.store_code
    WHERE a.ds = '${bizdate}'
    AND a.model = 'final' 
    AND (
        (tb1.forecast_qty > tb1.real_qty
        AND tb2.forecast_qty > tb2.real_qty
        AND tb3.forecast_qty > tb3.real_qty
        )
        OR         
        (tb1.forecast_qty < tb1.real_qty
        AND tb2.forecast_qty < tb2.real_qty
        AND tb3.forecast_qty < tb3.real_qty
        )
    )
    AND tb1.diff_1 > 0.1
    AND tb2.diff_2 > 0.1
    AND tb3.diff_3 > 0.1
GROUP BY b.category_name
      ,IF((tb1.forecast_qty > tb1.real_qty
        AND tb2.forecast_qty > tb2.real_qty
        AND tb3.forecast_qty > tb3.real_qty
        ),'正向','负向')
      ,abc.is_abc
;



