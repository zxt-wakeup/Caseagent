--odps sql 
--********************************************************************--
--创建时间:2024-08-23 12:20:31
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH table1 AS 
    (SELECT 
        store_code,shopname,material_code,material_name,GET_JSON_OBJECT(calc_log,'$.route_categories') AS route_categories,ds
        ,IF(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt') = '1','日配','非日配') AS shop_type
    FROM 
        alg_prd.ads_material_recommend_num_di
    WHERE ds >= '20240811' AND ds <= '20240817' AND SUBSTR(version,9,2) = 13 
    AND status IN (0,3)
    )
--门店实际数据，替换物料集维度
,table2 AS  
    (SELECT 
        store_code,material_code,ds,order_data,inventory,reduce_sale_out,order_date_recommend,order_date_real_order,order_date_recommend_byyy
    FROM alg_prd.ads_seal_stock_all_index_di
    WHERE ds >= '20240811'
    AND (inventory > 0 or (inventory + (order_date_recommend - order_date_real_order)) > 0)
    ) 
INSERT OVERWRITE TABLE uat.liujie_002 
SELECT 
    a.shopname,a.store_code,a.material_code,a.material_name,a.route_categories,c.ds AS busi_date
    ,b.parent_category_name,c.inventory,c.reduce_sale_out,c.order_date_recommend
    ,c.order_date_recommend_byyy,c.order_date_real_order,shop_type
    ,IF(c.inventory > c.reduce_sale_out,'门店未售罄','门店售罄') AS 门店是否售罄
    ,IF(c.inventory+(c.order_date_recommend - c.order_date_real_order) > c.reduce_sale_out,'算法未售罄','算法售罄') AS 算法是否售罄
    ,ROUND(c.inventory / c.reduce_sale_out) 门店周转
    ,ROUND(c.inventory+(c.order_date_recommend - c.order_date_real_order) / c.reduce_sale_out) 算法周转
    
FROM 
    table1 a 
INNER JOIN 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    ) b  
ON  a.material_code = b.material_code 
INNER JOIN 
    table2 c  
ON  a.store_code = c.store_code AND a.material_code = c.material_code AND a.ds = c.order_data
;

DROP TABLE uat.liujie_002;
CREATE TABLE IF NOT EXISTS uat.liujie_002(
	shopname STRING,
    store_code STRING,
	 material_code STRING,
	 material_name STRING,
	 route_categories STRING,
	 busi_date STRING,
	 parent_category_name STRING,
	 inventory STRING,
	 reduce_sale_out STRING,
	 order_date_recommend STRING,
	 order_date_recommend_byyy STRING,
     order_date_real_order STRING,
     shop_type STRING,
	 门店是否售罄 STRING,
     算法是否售罄 STRING,
     门店周转 STRING,
     算法周转 STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true') 
LIFECYCLE 10;

SELECT COUNT(1) FROM uat.liujie_002 ;

SELECT 
    a.route_categories,turn_day_flag,COUNT(1) AS count_num
    ,COUNT(1) / MAX(route_categories_num) AS proportion
FROM 
    (SELECT  *
            ,CASE   WHEN order_date_recommend = order_date_real_order THEN '采纳'
                    WHEN 门店是否售罄 = '门店未售罄'
                        AND 算法是否售罄 = '算法未售罄'
                        AND order_date_recommend < order_date_real_order THEN '算法周转好'
                    WHEN 门店是否售罄 = '门店售罄' AND 算法是否售罄 = '算法未售罄' THEN '算法周转好'
                    WHEN 门店是否售罄 = '门店售罄'
                        AND 算法是否售罄 = '算法售罄'
                        AND order_date_recommend > order_date_real_order THEN '算法周转好'
                    ELSE '算法周转差'
            END turn_day_flag
    FROM    uat.liujie_002
    ) a 
LEFT JOIN 
    (SELECT route_categories,COUNT(1) AS route_categories_num  FROM uat.liujie_002 GROUP BY route_categories) b
ON  a.route_categories = b.route_categories
GROUP BY 
    a.route_categories,turn_day_flag
;








--门店桌数高低峰级别划分
SELECT  store_code
        ,ds AS busi_date
        ,SUM(real_qty) AS real_qty
        ,SUM(forecast_qty) AS forecast_qty
FROM    alg_prd.ads_forecast_table_evaluation_di
WHERE   ds >= '20240811'
AND     model = 'final'
GROUP BY store_code
         ,ds
;
DROP TABLE uat.liuj_2024082601_01;
CREATE TABLE uat.liuj_2024082601_01 LIFECYCLE 10 AS 
SELECT 
    a.shopname,a.material_code,a.material_name,a.parent_category_name,a.route_categories,a.busi_date
    ,a.inventory,a.reduce_sale_out,a.order_date_recommend,a.order_date_recommend_byyy,a.order_date_real_order
    ,a.shop_type,a.门店是否售罄,a.算法是否售罄,a.门店周转,a.算法周转,a.turn_day_flag
    ,b.route_categories_num
    ,real_qty,ROUND(ABS(real_qty - c.forecast_qty) / real_qty,2) AS foc_rot
    ,d.change_amount AS material_sale
    ,e.forecast_qty AS material_sale_forecast
    ,ROUND(ABS(change_amount - e.forecast_qty) / change_amount,2) AS ma_foc_rot
    ,IF(holiday_flag > 0,'非工作日','工作日') AS is_weekend
    ,g.psd
    ,ROW_NUMBER() OVER(PARTITION BY a.route_categories,a.busi_date ORDER BY real_qty DESC) AS rn_tab
    ,ROW_NUMBER() OVER(PARTITION BY a.route_categories,a.busi_date ORDER BY ABS(real_qty - c.forecast_qty) / real_qty ) AS rn_tab_diff
    ,ROW_NUMBER() OVER(PARTITION BY a.route_categories,a.busi_date ORDER BY d.change_amount DESC) AS rn_ma
    ,ROW_NUMBER() OVER(PARTITION BY a.route_categories,a.busi_date ORDER BY ABS(change_amount - e.forecast_qty) / change_amount) AS rn_ma_diff
    ,ROW_NUMBER() OVER(PARTITION BY a.route_categories,a.busi_date ORDER BY psd ) AS rn_psd
    -- COUNT(1)
FROM 
    (SELECT  *
            ,CASE   WHEN order_date_recommend = order_date_real_order THEN '采纳'
                    WHEN 门店是否售罄 = '门店未售罄'
                        AND 算法是否售罄 = '算法未售罄'
                        AND order_date_recommend < order_date_real_order THEN '算法周转好'
                    WHEN 门店是否售罄 = '门店售罄' AND 算法是否售罄 = '算法未售罄' THEN '算法周转好'
                    WHEN 门店是否售罄 = '门店售罄'
                        AND 算法是否售罄 = '算法售罄'
                        AND order_date_recommend > order_date_real_order THEN '算法周转好'
                    ELSE '算法周转差'
            END turn_day_flag
    FROM    uat.liujie_002
    ) a 
LEFT JOIN 
    (SELECT route_categories,COUNT(1) AS route_categories_num  FROM uat.liujie_002 GROUP BY route_categories) b
ON  a.route_categories = b.route_categories
LEFT JOIN 
    (SELECT  store_code
            ,ds AS busi_date
            ,SUM(real_qty) AS real_qty
            ,SUM(forecast_qty) AS forecast_qty
    FROM    alg_prd.ads_forecast_table_evaluation_di
    WHERE   ds >= '20240811'
    AND     model = 'final'
    GROUP BY store_code
            ,ds
    ) c  
ON  a.store_code = c.store_code AND a.busi_date = c.busi_date
LEFT JOIN 
    (SELECT  shop_name,material_code
            ,busi_date
            ,ABS(change_amount) AS change_amount
            ,change_type
    FROM    alg_prd.dws_chain_scm_material_change_record_df
    WHERE   ds = '20240825'
    AND change_type = 'REDUCE_SALE'
    AND busi_date >= '20240811'
    ) d  
ON  a.shopname = d.shop_name AND a.material_code = d.material_code AND a.busi_date = d.busi_date
LEFT JOIN 
    (SELECT  store_code,material_code
            ,biz_date AS busi_date
            ,forecast_qty
    FROM    alg_prd.ads_forecast_dish_sale_data_di
    WHERE   ds >= '20240811'
    AND ds + 3 = biz_date
    ) e
ON  a.store_code = e.store_code AND a.busi_date = e.busi_date AND a.material_code = e.material_code
LEFT JOIN 
    (SELECT  IF(day_of_week_name IN ('星期五','星期六','星期日') AND is_working_day = 0,1,0) + int(is_holiday) AS holiday_flag
    ,date_time AS sale_date
    FROM    cmdm.dim_date_ya
    ) f 
ON  a.busi_date = TO_CHAR(sale_date,'yyyymmdd')
LEFT JOIN 
    (select store_code,material_code,sale_standard / sale_avg AS psd,biz_date
    from
    alg_prd.dwd_forecast_dish_psd_di
    WHERE ds >= '20240811'
    AND ds + 3 = biz_date
    ) g
ON  a.store_code = g.store_code AND a.busi_date = g.biz_date AND a.material_code = g.material_code

;

WITH table1 AS 
(
SELECT 
    a.shopname,a.material_code,a.material_name,a.route_categories,a.parent_category_name,a.route_categories_num,a.busi_date
    ,a.turn_day_flag,a.shop_type,a.is_weekend,算法是否售罄,material_sale_forecast,material_sale
    ,CASE WHEN a.rn_tab/b.rn_tab_max <=0.3 THEN '好'
        WHEN a.rn_tab/b.rn_tab_max >=0.7 THEN '差'
        else '中' END tab_flg
    ,CASE WHEN a.rn_tab_diff/b.rn_tab_diff_max <=0.3 THEN '好'
        WHEN a.rn_tab_diff/b.rn_tab_diff_max >=0.7 THEN '差'
        else '中' END tab_diff_flg
    ,CASE WHEN a.rn_ma/b.rn_ma_max <=0.3 THEN '好'
        WHEN a.rn_ma/b.rn_ma_max >=0.7 THEN '差'
        else '中' END ma_flg
    ,CASE WHEN a.rn_ma_diff/b.rn_ma_diff_max <=0.3 THEN '好'
        WHEN a.rn_ma_diff/b.rn_ma_diff_max >=0.7 THEN '差'
        else '中' END ma_diff_flg
    ,CASE WHEN a.rn_psd/b.rn_psd_max <=0.3 THEN '好'
        WHEN a.rn_psd/b.rn_psd_max >=0.7 THEN '差'
        else '中' END psd_flag
FROM uat.liuj_2024082601_01 a
LEFT JOIN 
    (SELECT route_categories,busi_date,MAX(rn_tab) AS rn_tab_max ,MAX(rn_tab_diff) AS rn_tab_diff_max,MAX(rn_ma) AS rn_ma_max
    ,MAX(rn_ma_diff) AS rn_ma_diff_max,MAX(rn_psd) AS rn_psd_max
    FROM uat.liuj_2024082601_01 GROUP BY route_categories,busi_date) b 
ON  a.route_categories = b.route_categories AND a.busi_date = b.busi_date
)

SELECT 
    route_categories,turn_day_flag,算法是否售罄
    ,COUNT(1) AS 店品日数量
    ,SUM(IF(ma_diff_flg = '好' AND material_sale > material_sale_forecast,1,0）) AS 负向低偏差物料
    ,SUM(IF(ma_diff_flg = '好' AND material_sale <= material_sale_forecast,1,0）) AS 正向低偏差物料
    ,SUM(IF(ma_diff_flg = '中' AND material_sale > material_sale_forecast,1,0）) AS 负向中偏差物料
    ,SUM(IF(ma_diff_flg = '中' AND material_sale <= material_sale_forecast,1,0）) AS 正向中偏差物料
    ,SUM(IF(ma_diff_flg = '差' AND material_sale > material_sale_forecast,1,0）) AS 负向高偏差物料
    ,SUM(IF(ma_diff_flg = '差' AND material_sale <= material_sale_forecast,1,0）) AS 正向高偏差物料
    ,SUM(IF(psd_flag = '好',1,0）) AS 波动小
    ,SUM(IF(psd_flag = '中',1,0）) AS 波动中
    ,SUM(IF(psd_flag = '差',1,0）) AS 波动大
    ,SUM(IF(shop_type = '日配',1,0）) AS 日配数量
    ,SUM(IF(shop_type = '非日配',1,0）) AS 非日配数量
    ,SUM(IF(is_weekend = '工作日',1,0）) AS 开低峰数量
    ,SUM(IF(is_weekend = '非工作日',1,0）) AS 开高峰数量
    ,SUM(IF(tab_flg = '好',1,0）) AS 高销门店
    ,SUM(IF(tab_flg = '中',1,0）) AS 中销门店
    ,SUM(IF(tab_flg = '差',1,0）) AS 低销门店
    ,SUM(IF(tab_diff_flg = '好',1,0）) AS 低偏差门店
    ,SUM(IF(tab_diff_flg = '中',1,0）) AS 中偏差门店
    ,SUM(IF(tab_diff_flg = '差',1,0）) AS 高偏差门店
    ,SUM(IF(ma_flg = '好',1,0）) AS 高销物料
    ,SUM(IF(ma_flg = '中',1,0）) AS 中销物料
    ,SUM(IF(ma_flg = '差',1,0）) AS 低销物料

FROM 
    table1 
GROUP BY 
    route_categories,turn_day_flag,算法是否售罄
;

--看各指标分布情况
-- SELECT 
--     ceil(material_sale/1)*1,COUNT(1)

-- FROM uat.liuj_2024082601_01
-- WHERE  material_sale <= 5
-- GROUP BY 
--     ceil(material_sale/1)*1
-- ;

-- SELECT * FROm uat.liujie_002;