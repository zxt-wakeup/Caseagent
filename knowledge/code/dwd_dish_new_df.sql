--odps sql 
--********************************************************************--
--创建时间:2024-03-26 17:04:50
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

WITH -- qty_20 AS ( --获取过去20天最早的售卖日期
--    SELECT a.store_code
--          ,MIN(a.adb_time) AS adb_time
--          ,DATEDIFF(TO_DATE('${bizdate}','yyyymmdd'),TO_DATE(MIN(a.adb_time),'yyyymmdd'),'dd') AS cz
--          ,a.dish_code
--          ,st.pos_store_id AS shop_id
--          ,st.store_name
-- FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
-- JOIN cmdm.dim_pub_store_basic AS st 
--  ON a.store_code = st.store_code
-- AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
-- WHERE a.ds >= '${bizdate_30}'
--  AND real_qty > 0
--  AND model = 'final'
--  AND a.store_code = '100644'
--  GROUP BY a.store_code
--          ,a.dish_code
--          ,st.pos_store_id
--          ,st.store_name
-- )
sale_30 AS 
(
    SELECT  pos_store_id AS shop_id
            ,store_code
            ,MAX(store_name) AS store_name
            ,dish_code
            ,MIN(ds) AS min_ds
            ,COUNT(DISTINCT ds) AS distinct_ds
    FROM    cmdm.dim_itm_dish
    WHERE   ds <= '${bizdate}'
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
    AND     ds >= '${bizdate_30}'
    GROUP BY pos_store_id
             ,store_code
             ,dish_code
)
,tb AS 
(
    SELECT  t1.store_code --1.0上架菜品
            ,t6.area_city_id
            ,t6.pro_id
            ,t6.store_name --,t7.day_of_week
            ,NVL(t3.unique_code,t0.dish_code) AS dish_code
            ,t3.short_code AS dish_unicode
            ,t3.norm_name AS standard_name
            ,t3.menu_name AS dish_name
            ,t4.category_id AS dish_type_children_code
            ,t4.category_name AS dish_type_children_name
            ,TO_CHAR(t0.sx_effect_time,'yyyymmdd') AS sx_effect_time --预计要卖的时间
    FROM    (
                SELECT  a.dish_code
                        ,a.shop_id
                        ,a.sx_effect_time --预计要卖的时间
                FROM    (
                            SELECT  a.dish_code
                                    ,st.pos_store_id AS shop_id
                                    ,a.task_type
                                    ,a.effect_time AS sx_effect_time --预计要卖的时间
                            FROM    (
                                        SELECT  relation_id
                                                ,shop
                                                ,status
                                                ,dish_code
                                                ,dr
                                                ,task_type
                                                ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                                                ,FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT)) AS effect_time
                                        FROM    udi.ods_ipms_wf_task_record_df --定时任务主表relationId 关联新品提报表主键id
                                        LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
                                        WHERE   ds = '${bizdate}'
                                        AND     dr = 'N' --删除标识N有效Y无效
                                        AND     task_type IN ('01','03','04','09','10','20','PT02','SC24') --任务类型：01上新
                                    ) AS a --新品提报表 id=上架任务管理表business_id且 上架任务管理表online_task_type=NEW_DISH_SHELF
                            LEFT JOIN cmdm.dim_pub_store_basic AS st
                            ON      a.shop = st.store_name
                            AND     st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                            WHERE   dish_code IS NOT NULL --AND shop like '%嘉兴五店%'
                        ) AS a --菜品上架表
                LEFT JOIN sale_30
                ON      a.shop_id = sale_30.shop_id
                AND     a.dish_code = sale_30.dish_code
                WHERE   TO_CHAR(a.sx_effect_time,'yyyymmdd') >= '${bizdate_7_30}' --菜品售卖天数为过去37天至未来14天预上新
                AND     TO_CHAR(a.sx_effect_time,'yyyymmdd') <= '${today_14}'
                AND     NVL(sale_30.distinct_ds,0) <= 14 --AND     a.market_foreign = 0    --国内
                AND     a.sx_effect_time IS NOT NULL --找到新品上市中要上架的
                --ORDER BY sx_create_time DESC--
            ) t0
    LEFT JOIN   (
                    SELECT  pos_store_id
                            ,store_code
                    FROM    cmdm.dim_itm_dish --菜品维表
                    WHERE   ds = ${bizdate}
                    GROUP BY pos_store_id
                             ,store_code
                ) t1
    ON      t0.shop_id = t1.pos_store_id
    LEFT JOIN   (
                    SELECT  dish_code
                            ,product_id
                    FROM    udi.src_ipms_wf_dish_report_di --新品表找product_id
                    WHERE   ds = '${bizdate}'
                ) t2
    ON      t2.dish_code = t0.dish_code
    LEFT JOIN   (
                    --找dish_unicode
                    SELECT  unique_code --为dish_code
                            ,short_code --为dish_unicode
                            ,menu_name
                            ,norm_name
                            ,dish_id --关联product_id产品基本信息ID
                    FROM    udi.src_ipms_wf_dish_common_norm_df --产品规格配置表关联表
                    WHERE   ds = '${bizdate}'
                    AND     dr = 0
                ) t3
    ON      t3.unique_code = t0.dish_code
    AND     t3.dish_id = t2.product_id
    LEFT JOIN   (
                    SELECT  a.store_code
                            ,a.dish_code
                            ,a.category_id
                            ,a.category_name
                            ,b.pos_store_id
                    FROM    alg_prd.dwd_dish_basck_classify_df AS a
                    JOIN    cmdm.dim_pub_store_basic AS b
                    ON      b.ds = MAX_PT('cmdm.dim_pub_store_basic')
                    AND     a.store_code = b.store_code
                    WHERE   a.ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df') --AND b.store_name = '成都一店'
                ) t4
    ON      t4.dish_code = t0.dish_code
    AND     t4.pos_store_id = t0.shop_id
    LEFT JOIN   (
                    --找省份和城市编码
                    SELECT  store_code
                            ,store_name
                            ,area_city_id
                            ,pro_id
                            ,store_type
                    FROM    cmdm.dim_pub_store_basic --门店汇聚表
                    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic') --AND store_code = '105856'--
                ) t6
    ON      t6.store_code = t1.store_code -- LEFT JOIN   (
    --                 --找日期
    --                 SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
    --                         ,day_of_week
    --                 FROM    cmdm.dim_date_ya --日期表
    --             ) t7
    -- ON      t7.ds = TO_CHAR(t0.sx_effect_time,'yyyymmdd')
    WHERE   t6.store_type = '大陆'
    AND     t6.area_city_id IS NOT NULL --AND  sx_effect_time = '20230412'--空     
    --------------------------------0727sunwr新增老品上架菜品-------------------------------------------------------------------------------------------                                                                        
    UNION
    SELECT  t6.store_code ---门店编码
            ,t6.area_city_id ---城市编码
            ,t6.pro_id ---省份编码
            ,t6.store_name --,t7.day_of_week ---周几
            ,t0.dish_code
            ,t3.dish_unicode ---菜品短编码
            ,t3.standard_name
            ,t3.dish_name
            ,t3.dish_type_code AS dish_type_children_code
            ,t3.dish_type_name AS dish_type_children_name
            ,t0.sx_effect_time --预计要卖的时间
    FROM    (
                SELECT  a.store_name
                        ,a.dish_code
                        ,REPLACE(SUBSTR(a.create_time,1,10),'-','') AS create_time
                        ,REPLACE(SUBSTR(a.grounding,1,10),'-','') AS sx_effect_time
                FROM    alg_prd.dwd_dish_grounding_df AS a
                LEFT JOIN sale_30
                ON      a.store_name = sale_30.store_name
                AND     a.dish_code = sale_30.dish_code
                WHERE   SUBSTR(a.ds,1,8) >= '${bizdate_7_30}'
                AND     SUBSTR(a.ds,1,8) <= '${today}'
                AND     NVL(sale_30.distinct_ds,0) <= 14
                GROUP BY a.store_name
                         ,a.dish_code
                         ,REPLACE(SUBSTR(a.create_time,1,10),'-','')
                         ,REPLACE(SUBSTR(a.grounding,1,10),'-','')
                UNION
(
                    SELECT  a.store_name
                            ,a.dish_code
                            ,REPLACE(SUBSTR(a.create_time,1,10),'-','') AS create_time
                            ,REPLACE(SUBSTR(a.sx_effect_time,1,10),'-','') AS sx_effect_time
                    FROM    (
                                SELECT  a.dish_code
                                        ,a.shop AS store_name
                                        ,a.task_type
                                        ,a.create_time
                                        ,a.effect_time AS sx_effect_time --预计要卖的时间
                                FROM    (
                                            SELECT  relation_id
                                                    ,shop
                                                    ,status
                                                    ,dish_code
                                                    ,dr
                                                    ,task_type
                                                    ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                                                    ,FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT)) AS effect_time
                                            FROM    udi.ods_ipms_wf_task_record_df --定时任务主表relationId 关联新品提报表主键id
                                            LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
                                            WHERE   ds = '${bizdate}'
                                            AND     dr = 'N' --删除标识N有效Y无效
                                            AND     task_type IN ('01','03','04','09','10','20','PT02','SC24') --任务类型：01上新
                                        ) AS a --新品提报表 id=上架任务管理表business_id且 上架任务管理表online_task_type=NEW_DISH_SHELF
                                LEFT JOIN cmdm.dim_pub_store_basic AS st
                                ON      a.shop = st.store_name
                                AND     st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE   dish_code IS NOT NULL --AND shop like '%嘉兴五店%'
                            ) AS a --菜品上架表
                    LEFT JOIN sale_30
                    ON      a.store_name = sale_30.store_name
                    AND     a.dish_code = sale_30.dish_code
                    WHERE   TO_CHAR(a.sx_effect_time,'yyyymmdd') >= '${bizdate_7_30}' --14天之前上新
                    AND     TO_CHAR(a.sx_effect_time,'yyyymmdd') <= '${today_14}' --14天之后上新
                    AND     NVL(sale_30.distinct_ds,0) <= 14 --AND     a.market_foreign = 0    --国内
                    AND     a.sx_effect_time IS NOT NULL --找到新品上市中要上架的
                    GROUP BY a.store_name
                             ,a.dish_code
                             ,REPLACE(SUBSTR(a.create_time,1,10),'-','')
                             ,REPLACE(SUBSTR(a.sx_effect_time,1,10),'-','')
                )
            ) AS t0
    LEFT JOIN   (
                    SELECT  a.dish_code
                            ,a.dish_unicode
                            ,MAX(dish_name) AS dish_name
                            ,MAX(fl.category_id) AS dish_type_code
                            ,MAX(fl.category_name) AS dish_type_name
                            ,MAX(a.standard_name) AS standard_name
                    FROM    cmdm.dim_itm_dish AS a
                    LEFT JOIN   (
                                    SELECT  store_code
                                            ,dish_code
                                            ,category_id
                                            ,category_name
                                    FROM    alg_prd.dwd_dish_basck_classify_df
                                    WHERE   ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
                                ) AS fl
                    ON      a.store_code = fl.store_code
                    AND     a.dish_code = fl.dish_code
                    WHERE   ds = '${bizdate}' --AND dish_code = '90001328'
                    AND     is_delete = 'N'
                    AND     is_sale = 'Y'
                    GROUP BY a.dish_code
                             ,a.dish_unicode
                ) AS t3
    ON      t0.dish_code = t3.dish_code
    JOIN    (
                --限制大陆门店
                --找省份和城市编码
                SELECT  store_code
                        ,store_name
                        ,area_city_id
                        ,pro_id
                        ,store_type
                FROM    cmdm.dim_pub_store_basic --门店汇聚表
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic') --AND store_code = '105856'--
                AND     country_name = '中国'
            ) t6
    ON      t6.store_name = t0.store_name -- LEFT JOIN   (
    --                 --找日期
    --                 SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
    --                         ,day_of_week
    --                 FROM    cmdm.dim_date_ya --日期表
    --             ) t7
    -- ON      t7.ds = t0.sx_effect_time
)
,j_30 AS 
(
    SELECT  a.store_code
            ,b.dish_code
    FROM    alg_prd.ods_forecast_dish_sale_ratio_basedata_di AS a --菜品维表
    LEFT JOIN   (
                    SELECT  store_code
                            ,dish_code
                            ,dish_unicode
                    FROM    cmdm.dim_itm_dish
                    WHERE   ds >= '${bizdate_14_30}' --往前推14 在推30天，保证正常售卖菜品被剔除掉
                    AND     ds <= '${bizdate_14}' --新品预测14天
                    GROUP BY store_code
                             ,dish_code
                             ,dish_unicode
                ) AS b
    ON      a.store_code = b.store_code
    AND     a.dish_unicode = b.dish_unicode
    WHERE   a.ds >= '${bizdate_14_30}' --往前推14 在推30天，保证正常售卖菜品被剔除掉
    AND     a.ds <= '${bizdate_14}' --新品预测14天
    AND     a.sale_quantity > 0 --AND a.store_code = '114692'
    --AND b.dish_code = '90003962'
    GROUP BY a.store_code
             ,b.dish_code
)
,abc_a AS 
(
    SELECT  store_code
            ,dish_type_children_code
            ,SUM(sale_quantity) / COUNT(1) / 14 AS qty
    FROM    alg_prd.dwd_itm_dish_level_abc_hg_wi
    WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_abc_hg_wi')
    AND     is_abc = 'A' --AND store_code = '124140'
    AND     if_gdf = '1'
    GROUP BY store_code
             ,dish_type_children_code
)
,abc_b AS 
(
    SELECT  store_code
            ,dish_type_children_code
            ,SUM(sale_quantity) / COUNT(1) / 14 AS qty
    FROM    alg_prd.dwd_itm_dish_level_abc_hg_wi
    WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_abc_hg_wi')
    AND     is_abc = 'B' --AND store_code = '124140'
    AND     if_gdf = '1'
    GROUP BY store_code
             ,dish_type_children_code
)
,abc_c AS 
(
    SELECT  store_code
            ,dish_type_children_code
            ,SUM(sale_quantity) / COUNT(1) / 14 AS qty
    FROM    alg_prd.dwd_itm_dish_level_abc_hg_wi
    WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_abc_hg_wi')
    AND     is_abc = 'C' --AND store_code = '124140'
    AND     if_gdf = '1'
    GROUP BY store_code
             ,dish_type_children_code
)
,abc_a_d AS 
(
    SELECT  store_code
            ,dish_type_children_code
            ,SUM(sale_quantity) / COUNT(1) / 14 AS qty_d
    FROM    alg_prd.dwd_itm_dish_level_abc_hg_wi
    WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_abc_hg_wi')
    AND     is_abc = 'A' --AND store_code = '124140'
    AND     if_gdf = '0'
    GROUP BY store_code
             ,dish_type_children_code
)
,abc_b_d AS 
(
    SELECT  store_code
            ,dish_type_children_code
            ,SUM(sale_quantity) / COUNT(1) / 14 AS qty_d
    FROM    alg_prd.dwd_itm_dish_level_abc_hg_wi
    WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_abc_hg_wi')
    AND     is_abc = 'B' --AND store_code = '124140'
    AND     if_gdf = '0'
    GROUP BY store_code
             ,dish_type_children_code
)
,abc_c_d AS 
(
    SELECT  store_code
            ,dish_type_children_code
            ,SUM(sale_quantity) / COUNT(1) / 14 AS qty_d
    FROM    alg_prd.dwd_itm_dish_level_abc_hg_wi
    WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_abc_hg_wi')
    AND     is_abc = 'C' --AND store_code = '124140'
    AND     if_gdf = '0'
    GROUP BY store_code
             ,dish_type_children_code
)
,xp AS 
(
    SELECT  store_code
            ,area_city_id
            ,pro_id
            ,MAX(store_name) AS store_name
            ,MAX(dish_code) AS dish_code
            ,dish_unicode
            ,MAX(dish_type_children_code) AS dish_type_children_code
            ,MAX(dish_type_children_name) AS dish_type_children_name
            ,MAX(dish_name) AS dish_name
            ,MAX(sx_effect_time) AS sx_effect_time
            ,MAX(standard_name) AS standard_name
    FROM    tb
    WHERE   NOT 
EXISTS(
                SELECT  1
                FROM    j_30
                WHERE   tb.store_code = j_30.store_code
                AND     tb.dish_code = j_30.dish_code
            ) 
    GROUP BY store_code
             ,area_city_id
             ,pro_id
             ,dish_unicode
) --INSERT OVERWRITE TABLE alg_prd.dwd_dish_new_df PARTITION (ds = '${bizdate}')
,dishnew AS 
(
    SELECT  xp.store_code
            ,xp.area_city_id
            ,xp.pro_id
            ,xp.store_name
            ,xp.dish_code
            ,xp.dish_unicode
            ,xp.dish_type_children_code
            ,xp.dish_type_children_name
            ,xp.dish_name
            ,xp.sx_effect_time
            ,abc_a.qty AS qty_a
            ,NVL(abc_b.qty,abc_a.qty * 0.8) AS qty_b
            ,abc_c.qty AS qty_c
            ,xp.standard_name
            ,sale_30.distinct_ds AS dish_dd
            ,abc_a_d.qty_d AS qty_a_d
            ,NVL(abc_b_d.qty_d,abc_a_d.qty_d * 0.8) AS qty_b_d
            ,abc_c_d.qty_d AS qty_c_d
    FROM    xp
    LEFT JOIN abc_a
    ON      xp.store_code = abc_a.store_code
    AND     xp.dish_type_children_code = abc_a.dish_type_children_code
    LEFT JOIN abc_b
    ON      xp.store_code = abc_b.store_code
    AND     xp.dish_type_children_code = abc_b.dish_type_children_code
    LEFT JOIN abc_c
    ON      xp.store_code = abc_c.store_code
    AND     xp.dish_type_children_code = abc_c.dish_type_children_code
    LEFT JOIN abc_a_d
    ON      xp.store_code = abc_a_d.store_code
    AND     xp.dish_type_children_code = abc_a_d.dish_type_children_code
    LEFT JOIN abc_b_d
    ON      xp.store_code = abc_b_d.store_code
    AND     xp.dish_type_children_code = abc_b_d.dish_type_children_code
    LEFT JOIN abc_c_d
    ON      xp.store_code = abc_c_d.store_code
    AND     xp.dish_type_children_code = abc_c_d.dish_type_children_code
    LEFT JOIN sale_30
    ON      xp.store_code = sale_30.store_code
    AND     xp.dish_code = sale_30.dish_code
)
INSERT OVERWRITE TABLE alg_prd.dwd_dish_new_df PARTITION (ds = '${bizdate}')
SELECT  t1.*
FROM    dishnew t1
;



---------------
WITH re AS (
    SELECT  a.dish_code
           ,MAX(a.dish_name) dish_name
           ,MAX(a.neighbor_dish_code) neighbor_dish_code
           ,MAX(a.neighbor_dish_name) neighbor_dish_name
           ,MAX(a.cosine_score) cosine_score
           ,WM_CONCAT(distinct ',',d.standard_name) AS standard_name
           ,WM_CONCAT(distinct ',',d.dish_price) AS dish_price
           ,WM_CONCAT(distinct ',',d.sale_quantity) AS sale_quantity --对标品昨日销量
    FROM    argo_2_dev.dwd_dish_neighbor_similarity_df AS a
    LEFT JOIN (
         SELECT  a.dish_code,a.standard_name,round(AVG(a.dish_price),2) AS dish_price,avg(q.sale_quantity) as sale_quantity
                    FROM    cmdm.dim_itm_dish AS a--菜品维表
                    LEFT JOIN alg_prd.ods_forecast_dish_sale_ratio_basedata_di AS q
                        ON a.store_code = q.store_code
                    AND a.dish_unicode = q.dish_unicode
                    AND a.ds = q.ds
                    WHERE   a.ds = MAX_PT('cmdm.dim_itm_dish')
                        AND a.is_sale = 'Y'
                        AND a.is_delete = 'N'
                    GROUP BY a.dish_code,a.standard_name
        ) AS d  
        ON a.neighbor_dish_code = d.dish_code
    WHERE   ds = '20260615'
    and rank = 1
    GROUP BY a.dish_code
)
,ys AS (
        SELECT a.store_code,  --门店编码
        a.area_city_id,  --城市
        a.pro_id,  --省份
        a.store_name,  --门店名称
        MAX(a.dish_type_children_code) dish_type_children_code,--分类编码
        MAX(a.dish_type_children_name) dish_type_children_name,--分类名称
        a.dish_code,  --菜品编码
        MAX(a.dish_name) dish_name,  --菜品名称
        --a.dish_unicode, --菜品短编码
        CONCAT(
            '[',
            NVL(
                WM_CONCAT(
                    DISTINCT ',',
                    CASE
                        WHEN t1.standard_name IS NOT NULL
                        THEN CONCAT('"', REPLACE(t1.standard_name, '"', '\\"'), '"')
                    END
                ),
                ''
            ),
            ']'
        ) AS standard_name,--规格信息
        CONCAT(
            '[',
            NVL(
                WM_CONCAT(
                    DISTINCT ',',
                    CASE
                        WHEN t1.dish_price IS NOT NULL
                        THEN CONCAT('"', REPLACE(t1.dish_price, '"', '\\"'), '"')
                    END
                ),
                ''
            ),
            ']'
        ) AS dish_price,  --新品价格
        MIN(a.sx_effect_time) sx_effect_time,  --上新时间
        MAX(CAST(NVL(a.dish_dd + 1, '未售卖') AS STRING)) AS dish_dd, --菜品已售天数
        SUM(CAST(NVL(CASE 
                WHEN t1.standard_name = '整份' or t1.standard_name = '拼锅' THEN q.sale_quantity*2
                WHEN t1.standard_name = '单锅' THEN q.sale_quantity*4
                ELSE q.sale_quantity
            END, '0') AS STRING)) AS sale_quantity  --昨日销量
    FROM alg_prd_dev.dwd_dish_new_df AS a
    LEFT JOIN alg_prd.ods_forecast_dish_sale_ratio_basedata_di AS q
        ON a.store_code = q.store_code
    AND a.dish_unicode = q.dish_unicode
    AND a.ds = q.ds
    LEFT JOIN (
                        SELECT  store_code,dish_code,dish_unicode,MAX(standard_name) AS standard_name,round(AVG(dish_price),2) AS dish_price
                        FROM    cmdm.dim_itm_dish --菜品维表
                        WHERE   ds = MAX_PT('cmdm.dim_itm_dish')
                        AND is_sale = 'Y'
                        AND is_delete = 'N'
                        GROUP BY store_code,dish_code,dish_unicode
                        ORDER BY store_code,dish_code,dish_unicode
                    ) t1
        ON a.dish_unicode = t1.dish_unicode
        AND a.store_code = t1.store_code
    WHERE a.ds = MAX_PT('alg_prd_dev.dwd_dish_new_df')
    AND (t1.standard_name IS NOT NULL OR a.dish_dd IS NULL) --剔除在已售下架
    --AND a.store_code = '108390'
    AND EXISTS
    (SELECT 1
            FROM cmdm.dim_pub_store_basic AS st
            WHERE st.store_Code = a.store_Code
            AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
            AND st.pos_store_id in (SELECT shop_id
                                        FROM alg_prd.src_scm_white_list_common_configuration_shop_df
                                        WHERE ds =
                                            MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                        AND config_id = 10062
                                        AND dr = 'N'))
    GROUP BY a.store_code,  --门店编码
        a.area_city_id,  --城市
        a.pro_id,  --省份
        a.store_name,  --门店名称
        a.dish_code  --菜品编码
)
INSERT OVERWRITE TABLE alg_prd.ads_dish_new_df PARTITION (ds = '${bizdate}')
SELECT a.store_code,  --门店编码
       a.area_city_id,  --城市
       a.pro_id,  --省份
       a.store_name,  --门店名称
       a.dish_type_children_code,--分类编码
       a.dish_type_children_name,--分类名称
       a.dish_code,  --菜品编码
       a.dish_name,  --菜品名称
       --a.dish_unicode, --菜品短编码
       a.standard_name,  --规格信息
       a.dish_price, --新品价格
       a.sx_effect_time,  --上新时间
       a.dish_dd, --菜品已售天数
       a.sale_quantity,  --昨日销量
       re.neighbor_dish_code, --对标菜品编码
       re.neighbor_dish_name, --对标菜品名称
       re.standard_name AS re_standard_name, --对标菜品规格
       re.dish_price AS re_dish_price, --对标品价格
       re.cosine_score, --对标品相似度
       '' AS yy_dish_code, --运营干预对标品编码
       '' AS yy_dish_name  --运营干预对标品菜品名称
  FROM ys AS a
  LEFT JOIN re
    ON a.dish_code = re.dish_code
    --where a.store_name in ('北京新四十三店','北京六十一店','深圳十九店','深圳十五店','深圳三十六店','深圳三十八店','深圳五店','深圳二十六店','深圳六十二店','北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十八店','北京八十三店','北京十一店','北京新五店','深圳二十八店','深圳九店','深圳六十七店','深圳三十五店','深圳三十一店','深圳四十二店','北京八十二店','北京新十五店','北京八十七店','北京八十九店','北京二十八店','北京四十一店','深圳三店','深圳新十三店','深圳三十七店','深圳十七店','深圳三十三店','深圳七店','深圳四十店','深圳十八店','深圳十四店','北京一百店','北京三十店','北京九十二店','北京十九店','北京一百三十六店','北京一百零五店','北京一百三十三店','北京九十九店','北京一百零八店','北京三十八店','深圳新一店','深圳八店','深圳五十一店','深圳二十一店','深圳二十七店','深圳五十三店','深圳七十一店','深圳十二店','深圳六十九店','深圳三十二店','北京六十三店','北京五十五店','北京三十三店','北京六十五店','北京二十六店','北京新八十六店','深圳二十店','深圳六十六店','深圳二十四店','深圳四店')
;


---------规格

---------------
WITH re AS (
    SELECT  a.dish_code
           ,MAX(a.dish_name) dish_name
           ,MAX(a.neighbor_dish_code) neighbor_dish_code
           ,MAX(a.neighbor_dish_name) neighbor_dish_name
           ,MAX(a.cosine_score) cosine_score
           ,CONCAT(
            '[',
            NVL(
                WM_CONCAT(
                    DISTINCT ',',
                    CONCAT('"', REPLACE(d.standard_name, '"', '\\"'), '"')
                ),
                ''
            ),
            ']'
        ) AS standard_name--规格信息
           ,CONCAT(
            '[',
            NVL(
                WM_CONCAT(
                    DISTINCT ',',
                    CONCAT('"', REPLACE(d.dish_price, '"', '\\"'), '"')
                ),
                ''
            ),
            ']'
        ) AS dish_price --价格
                
                ,to_json(COLLECT_LIST(
                    NAMED_STRUCT(
                    'qs_sale_quantity', qs_sale_quantity
                    ))) sale_quantity --对标品昨日销量

                    
    FROM    argo_2_dev.dwd_dish_neighbor_similarity_df AS a
    LEFT JOIN (
         select dish_code,standard_name,avg(dish_price) as dish_price
                ,COLLECT_LIST(
                    NAMED_STRUCT(
                    'standard_name', standard_name,
                    'ds', ds,
                    'sale_quantity', sale_quantity
                    )) qs_sale_quantity


         from (SELECT  a.dish_code,a.standard_name,round(AVG(a.dish_price),2) AS dish_price,avg(q.sale_quantity) as sale_quantity
               ,q.ds
                    FROM    cmdm.dim_itm_dish AS a--菜品维表
                    LEFT JOIN alg_prd.ods_forecast_dish_sale_ratio_basedata_di AS q
                        ON a.store_code = q.store_code
                    AND a.dish_unicode = q.dish_unicode
                    AND q.ds > '${bizdate_14}'
                    AND q.sale_quantity > 0
                    WHERE   a.ds = MAX_PT('cmdm.dim_itm_dish')
                        AND a.is_sale = 'Y'
                        AND a.is_delete = 'N'
                    GROUP BY a.dish_code,a.standard_name,q.ds
                    )
            group by dish_code,standard_name
        ) AS d  
        ON a.neighbor_dish_code = d.dish_code
    WHERE   ds = '20260615'
    and rank = 1
    GROUP BY a.dish_code
)
,ys AS (
        SELECT a.store_code,  --门店编码
        a.area_city_id,  --城市
        a.pro_id,  --省份
        a.store_name,  --门店名称
        MAX(a.dish_type_children_code) dish_type_children_code,--分类编码
        MAX(a.dish_type_children_name) dish_type_children_name,--分类名称
        a.dish_code,  --菜品编码
        MAX(a.dish_name) dish_name,  --菜品名称
        a.dish_unicode, --菜品短编码
        CONCAT(
            '[',
            NVL(
                WM_CONCAT(
                    DISTINCT ',',
                    CASE
                        WHEN t1.standard_name IS NOT NULL
                        THEN CONCAT('"', REPLACE(t1.standard_name, '"', '\\"'), '"')
                    END
                ),
                ''
            ),
            ']'
        ) AS standard_name,--规格信息
        CONCAT(
            '[',
            NVL(
                WM_CONCAT(
                    DISTINCT ',',
                    CASE
                        WHEN t1.dish_price IS NOT NULL
                        THEN CONCAT('"', REPLACE(t1.dish_price, '"', '\\"'), '"')
                    END
                ),
                ''
            ),
            ']'
        ) AS dish_price,  --新品价格
        MIN(a.sx_effect_time) sx_effect_time,  --上新时间
        MAX(CAST(NVL(a.dish_dd + 1, '未售卖') AS STRING)) AS dish_dd, --菜品已售天数
        to_json(COLLECT_LIST(
                    NAMED_STRUCT(
                    'sale_quantity', q.sale_quantity
                    ))) sale_quantity --新品历史销量
    FROM alg_prd_dev.dwd_dish_new_df AS a
    LEFT JOIN (
                SELECT store_code,dish_unicode
                ,COLLECT_LIST(
                    NAMED_STRUCT(
                    'ds', ds,
                    'qs_sale_quantity', sale_quantity
                    )) sale_quantity --新品历史销量
                FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_di
                WHERE ds > '${bizdate_14}'
                  AND sale_quantity > 0
                GROUP BY store_code,dish_unicode
    ) AS q
        ON a.store_code = q.store_code
    AND a.dish_unicode = q.dish_unicode
    --AND a.ds = q.ds


    LEFT JOIN (
                        SELECT  store_code,dish_code,dish_unicode,MAX(standard_name) AS standard_name,round(AVG(dish_price),2) AS dish_price
                        FROM    cmdm.dim_itm_dish --菜品维表
                        WHERE   ds = MAX_PT('cmdm.dim_itm_dish')
                        AND is_sale = 'Y'
                        AND is_delete = 'N'
                        GROUP BY store_code,dish_code,dish_unicode
                        ORDER BY store_code,dish_code,dish_unicode
                    ) t1
        ON a.dish_unicode = t1.dish_unicode
        AND a.store_code = t1.store_code
    WHERE a.ds = MAX_PT('alg_prd_dev.dwd_dish_new_df')
    AND (t1.standard_name IS NOT NULL OR a.dish_dd IS NULL) --剔除在已售下架
    --AND a.store_code = '108390'
    AND EXISTS
    (SELECT 1
            FROM cmdm.dim_pub_store_basic AS st
            WHERE st.store_Code = a.store_Code
            AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
            AND st.pos_store_id in (SELECT shop_id
                                        FROM alg_prd.src_scm_white_list_common_configuration_shop_df
                                        WHERE ds =
                                            MAX_PT('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                        AND config_id = 10062
                                        AND dr = 'N'))
    GROUP BY a.store_code,  --门店编码
        a.area_city_id,  --城市
        a.pro_id,  --省份
        a.store_name,  --门店名称
        a.dish_code,  --菜品编码
        a.dish_unicode
)
INSERT OVERWRITE TABLE uat.ads_dish_unicode_new_df PARTITION (ds = '${bizdate}')
SELECT a.store_code,  --门店编码
       a.area_city_id,  --城市
       a.pro_id,  --省份
       a.store_name,  --门店名称
       a.dish_type_children_code,--分类编码
       a.dish_type_children_name,--分类名称
       a.dish_code,  --菜品编码
       a.dish_unicode,  --菜品短编码
       a.dish_name,  --菜品名称
       a.standard_name,  --规格信息
       a.dish_price, --新品价格
       a.sx_effect_time,  --上新时间
       a.dish_dd, --菜品已售天数
       a.sale_quantity,  --昨日销量
       re.neighbor_dish_code, --对标菜品编码
       re.neighbor_dish_name, --对标菜品名称
       re.standard_name AS re_standard_name, --对标菜品规格
       re.dish_price AS re_dish_price, --对标品价格
       re.sale_quantity AS re_sale_quantity, --对标品历史销量
       re.cosine_score, --对标品相似度
       d.qty_b, --B类品平均值
       d.qty_b_d --低峰B类品平均值
  FROM ys AS a
  LEFT JOIN re
    ON a.dish_code = re.dish_code
  LEFT JOIN alg_prd.dwd_dish_new_df AS d
    ON a.store_code = d.store_code
   AND a.dish_unicode = d.dish_unicode
   AND d.ds = MAX_PT('alg_prd.dwd_dish_new_df')
;

CREATE TABLE IF NOT EXISTS uat.ads_dish_unicode_new_df(
	store_code STRING COMMENT '门店编码',
	 area_city_id STRING COMMENT '城市',
	 pro_id STRING COMMENT '省份',
	 store_name STRING COMMENT '门店名称',
	 dish_type_children_code STRING COMMENT '分类编码',
	 dish_type_children_name STRING COMMENT '分类名称',
	 dish_code STRING COMMENT '菜品编码',
	 dish_unicode STRING COMMENT '菜品短编码',
	 dish_name STRING COMMENT '菜品名称',
	 standard_name STRING COMMENT '规格信息',
	 dish_price STRING COMMENT '新品价格',
	 sx_effect_time STRING COMMENT '上新时间',
	 dish_dd STRING COMMENT '菜品售卖天数',
	 sale_quantity STRING COMMENT '昨日销量',
	 neighbor_dish_code STRING COMMENT '对标菜品编码',
	 neighbor_dish_name STRING COMMENT '对标菜品名称',
	 re_standard_name STRING COMMENT '对标菜品规格',
	 re_dish_price STRING COMMENT '对标品价格',
     re_sale_quantity STRING COMMENT '对标品历史销量',
	 cosine_score STRING COMMENT '对标品相似度',
	 qty_b STRING COMMENT '运营干预对标品编码',
	 qty_b_d STRING COMMENT '运营干预对标品菜品名称'
) 
PARTITIONED BY (ds STRING) 
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='新品规格对标品信息');

