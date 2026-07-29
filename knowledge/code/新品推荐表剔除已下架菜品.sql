--odps sql 
--********************************************************************--
--创建时间:2025-03-03 15:33:13
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

set odps.sql.type.system.odps2 = true;

WITH 
qty_20 AS ( --获取过去20天最早的售卖日期
    SELECT a.store_code
          ,MIN(a.adb_time) AS adb_time
          ,DATEDIFF(TO_DATE('${bizdate}','yyyymmdd'),TO_DATE(MIN(a.adb_time),'yyyymmdd'),'dd') AS cz
          ,a.dish_code
          ,st.pos_store_id AS shop_id
          ,st.store_name
FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
JOIN cmdm.dim_pub_store_basic AS st 
  ON a.store_code = st.store_code
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
WHERE a.ds >= '${bizdate_50}'
  AND real_qty > 0
  AND model = 'final'
  GROUP BY a.store_code
          ,a.dish_code
          ,st.pos_store_id
          ,st.store_name
)
,tb AS (
SELECT  t1.store_code --1.0上架菜品
        ,t6.area_city_id
        ,t6.pro_id
        ,t6.store_name
        ,t7.day_of_week
        ,t3.unique_code AS dish_code
        ,t3.short_code AS dish_unicode
        ,t3.norm_name AS standard_name
        ,t3.menu_name AS dish_name
        ,t4.category_id AS dish_type_children_code
        ,t4.category_name AS dish_type_children_name
        ,TO_CHAR(t0.sx_effect_time,'yyyymmdd') AS sx_effect_time    --预计要卖的时间
FROM    (
            SELECT  a.dish_code
                    ,a.shop_id
                    ,a.sx_effect_time    --预计要卖的时间
            FROM    (SELECT a.dish_code
                            ,st.pos_store_id AS shop_id
                            ,a.task_type
                            ,a.effect_time AS sx_effect_time   --预计要卖的时间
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
                                    ) AS a--新品提报表 id=上架任务管理表business_id且 上架任务管理表online_task_type=NEW_DISH_SHELF
                                    LEFT JOIN cmdm.dim_pub_store_basic AS st  
                                        ON a.shop = st.store_name
                                        AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                    WHERE dish_code IS NOT NULL
                                    --AND shop like '%嘉兴五店%'
                                    ) AS a    --菜品上架表
            LEFT JOIN qty_20
                   ON a.shop_id = qty_20.shop_id
                  AND a.dish_code = qty_20.dish_code
            WHERE   TO_CHAR(a.sx_effect_time,'yyyymmdd') >= '${bizdate_7_30}'    --14天之前上新
            AND     TO_CHAR(a.sx_effect_time,'yyyymmdd') <= '${today_14}'    --14天之后上新
            AND NVL(qty_20.cz,0) <= 14
            --AND     a.market_foreign = 0    --国内
            AND     a.sx_effect_time IS NOT NULL    --找到新品上市中要上架的
        --ORDER BY sx_create_time DESC--
        ) t0
LEFT JOIN (
              SELECT  pos_store_id
                      ,store_code
              FROM    cmdm.dim_itm_dish    --菜品维表
              WHERE   ds = ${bizdate}
              GROUP BY pos_store_id
                       ,store_code
          ) t1
ON      t0.shop_id = t1.pos_store_id LEFT
JOIN    (
            SELECT  dish_code
                    ,product_id
            FROM    udi.src_ipms_wf_dish_report_di    --新品表找product_id
            WHERE   ds = '${bizdate}'
        ) t2
ON      t2.dish_code = t0.dish_code
LEFT JOIN (
              --找dish_unicode
              SELECT  unique_code    --为dish_code
                      ,short_code    --为dish_unicode
                      ,menu_name
                      ,norm_name
                      ,dish_id    --关联product_id产品基本信息ID
              FROM    udi.src_ipms_wf_dish_common_norm_df    --产品规格配置表关联表
              WHERE   ds = '${bizdate}'
              AND     dr = 0
          ) t3
ON      t3.unique_code = t0.dish_code
AND     t3.dish_id = t2.product_id 
LEFT JOIN    (SELECT a.store_code
                ,a.dish_code
                ,a.category_id
                ,a.category_name
                ,b.pos_store_id
            FROM alg_prd.dwd_dish_basck_classify_df AS a
            JOIN cmdm.dim_pub_store_basic AS b
            ON b.ds = MAX_PT('cmdm.dim_pub_store_basic')
            AND a.store_code = b.store_code
            WHERE a.ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
            --AND b.store_name = '成都一店'
          ) t4
  ON      t4.dish_code = t0.dish_code
  AND     t4.pos_store_id = t0.shop_id
LEFT JOIN    (
            --找省份和城市编码
            SELECT  store_code
                    ,store_name
                    ,area_city_id
                    ,pro_id
                    ,store_type
            FROM    cmdm.dim_pub_store_basic    --门店汇聚表
            WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
        --AND store_code = '105856'--
        ) t6
ON      t6.store_code = t1.store_code
LEFT JOIN (
              --找日期
              SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                      ,day_of_week
              FROM    cmdm.dim_date_ya    --日期表
          ) t7
ON      t7.ds = TO_CHAR(t0.sx_effect_time,'yyyymmdd')
WHERE   --(
        --        dish_type_name IN ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
        --    OR  dish_type_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料')
        --)
--AND     
t6.store_type = '大陆'
AND     t6.area_city_id IS NOT NULL
--AND  sx_effect_time = '20230412'--空     
             
--------------------------------0727sunwr新增老品上架菜品-------------------------------------------------------------------------------------------                                                                        
UNION

SELECT t6.store_code    ---门店编码
    ,t6.area_city_id  ---城市编码
    ,t6.pro_id        ---省份编码
    ,t6.store_name
    ,t7.day_of_week   ---周几
    ,t0.dish_code
    ,t3.dish_unicode  ---菜品短编码
    ,t3.standard_name
    ,t3.dish_name
    ,t3.dish_type_code AS dish_type_children_code
    ,t3.dish_type_name AS dish_type_children_name
    ,t0.sx_effect_time    --预计要卖的时间
FROM (
        SELECT 
        a.store_name,
        a.dish_code, 
        REPLACE(SUBSTR(a.create_time,1,10),'-','') AS create_time,
        REPLACE(SUBSTR(a.grounding,1,10),'-','') AS sx_effect_time
        FROM alg_prd.dwd_dish_grounding_df AS a
            LEFT JOIN qty_20
                   ON a.store_name = qty_20.store_name
                  AND a.dish_code = qty_20.dish_code
        WHERE SUBSTR(a.ds,1,8) >= '${bizdate_7_30}'
          AND SUBSTR(a.ds,1,8) <= '${today}'
          AND NVL(qty_20.cz,0) <= 14
          --AND a.store_name like '%嘉兴五店%'
        GROUP BY a.store_name,
                a.dish_code, 
                REPLACE(SUBSTR(a.create_time,1,10),'-',''),
                REPLACE(SUBSTR(a.grounding,1,10),'-','')
        UNION
        (
            SELECT  a.store_name,
                    a.dish_code, 
                    REPLACE(SUBSTR(a.create_time,1,10),'-','') AS create_time,
                    REPLACE(SUBSTR(a.sx_effect_time,1,10),'-','') AS sx_effect_time
            FROM    (SELECT a.dish_code
                            ,a.shop AS store_name
                            ,a.task_type
                            ,a.create_time
                            ,a.effect_time AS sx_effect_time   --预计要卖的时间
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
                                    ) AS a--新品提报表 id=上架任务管理表business_id且 上架任务管理表online_task_type=NEW_DISH_SHELF
                                    LEFT JOIN cmdm.dim_pub_store_basic AS st  
                                        ON a.shop = st.store_name
                                        AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                    WHERE dish_code IS NOT NULL
                                    --AND shop like '%嘉兴五店%'
                                    ) AS a    --菜品上架表
            LEFT JOIN qty_20
                   ON a.store_name = qty_20.store_name
                  AND a.dish_code = qty_20.dish_code
            WHERE   TO_CHAR(a.sx_effect_time,'yyyymmdd') >= '${bizdate_7_30}'    --14天之前上新
            AND     TO_CHAR(a.sx_effect_time,'yyyymmdd') <= '${today_14}'    --14天之后上新
            AND NVL(qty_20.cz,0) <= 14
            --AND     a.market_foreign = 0    --国内
            AND     a.sx_effect_time IS NOT NULL    --找到新品上市中要上架的
        GROUP BY a.store_name,
                 a.dish_code, 
                 REPLACE(SUBSTR(a.create_time,1,10),'-',''),
                 REPLACE(SUBSTR(a.sx_effect_time,1,10),'-','')
        )
) AS t0
LEFT JOIN (
            SELECT a.dish_code,a.dish_unicode,MAX(dish_name) AS dish_name
            ,MAX(fl.category_id) as dish_type_code
            ,MAX(fl.category_name) as dish_type_name
            ,MAX(a.standard_name) as standard_name
                FROM cmdm.dim_itm_dish AS a
    LEFT JOIN (SELECT store_code,dish_code,category_id,category_name
                FROM alg_prd.dwd_dish_basck_classify_df
                WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
            ) AS fl
        ON a.store_code = fl.store_code
        AND a.dish_code = fl.dish_code
                            WHERE ds = '${bizdate}'
                                    --AND dish_code = '90001328'
                                    AND is_delete = 'N' 
                                    AND is_sale = 'Y'
                            GROUP BY a.dish_code,a.dish_unicode
                        )   AS t3
ON t0.dish_code = t3.dish_code
JOIN    (   --限制大陆门店
            --找省份和城市编码
            SELECT  store_code
                    ,store_name
                    ,area_city_id
                    ,pro_id
                    ,store_type
            FROM    cmdm.dim_pub_store_basic    --门店汇聚表
            WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
        --AND store_code = '105856'--
            AND country_name = '中国'
        ) t6
ON      t6.store_name = t0.store_name
LEFT JOIN (
            --找日期
            SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                    ,day_of_week
            FROM    cmdm.dim_date_ya    --日期表
        ) t7
ON      t7.ds = t0.sx_effect_time
)
,j_30 AS (SELECT a.store_code
                ,b.dish_code
          FROM  alg_prd.ods_forecast_dish_sale_ratio_basedata_di AS a  --菜品维表
          LEFT JOIN (SELECT store_code
                           ,dish_code
                           ,dish_unicode
                    FROM cmdm.dim_itm_dish
                    WHERE ds >= '${bizdate_14_30}' --往前推14 在推30天，保证正常售卖菜品被剔除掉
                      AND ds <= '${bizdate_14}'  --新品预测14天
                      GROUP BY store_code
                              ,dish_code
                              ,dish_unicode) AS b
            ON a.store_code = b.store_code
           AND a.dish_unicode = b.dish_unicode
          WHERE a.ds >= '${bizdate_14_30}' --往前推14 在推30天，保证正常售卖菜品被剔除掉
            AND a.ds <= '${bizdate_14}'  --新品预测14天
		  AND a.sale_quantity > 0
          AND a.store_code = '114692'
          AND b.dish_code = '90003962'
          GROUP BY a.store_code
                  ,b.dish_code)
,abc_a AS (
    SELECT store_code
      ,dish_type_children_code
      ,SUM(sale_quantity)/COUNT(1)/7 AS qty
FROM alg_prd.dwd_itm_dish_level_ABC_wi
WHERE ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
  AND is_abc = 'A'
  --AND store_code = '124140'
GROUP BY store_code
      ,dish_type_children_code
)
,abc_b AS (
    SELECT store_code
      ,dish_type_children_code
      ,SUM(sale_quantity)/COUNT(1)/7 AS qty
FROM alg_prd.dwd_itm_dish_level_ABC_wi
WHERE ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
  AND is_abc = 'B'
  --AND store_code = '124140'
GROUP BY store_code
      ,dish_type_children_code
)
,abc_c AS (
    SELECT store_code
      ,dish_type_children_code
      ,SUM(sale_quantity)/COUNT(1)/7 AS qty
FROM alg_prd.dwd_itm_dish_level_ABC_wi
WHERE ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
  AND is_abc = 'C'
  --AND store_code = '124140'
GROUP BY store_code
      ,dish_type_children_code
)
,xp AS (
        SELECT store_code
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
    FROM tb
    WHERE NOT EXISTS(
                    SELECT 1
                    FROM j_30
                    WHERE tb.store_code = j_30.store_code
                    AND tb.dish_code = j_30.dish_code
                    )
    GROUP BY store_code
        ,area_city_id
        ,pro_id
        ,dish_unicode)
,
dishnew as (SELECT xp.store_code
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
      ,abc_b.qty AS qty_b
      ,abc_c.qty AS qty_c
      ,xp.standard_name
      ,qty_20.cz AS dish_dd
FROM xp
    JOIN abc_a
    ON xp.store_code = abc_a.store_code
    AND xp.dish_type_children_code = abc_a.dish_type_children_code
    JOIN abc_b
    ON xp.store_code = abc_b.store_code
    AND xp.dish_type_children_code = abc_b.dish_type_children_code
    JOIN abc_c
    ON xp.store_code = abc_c.store_code
    AND xp.dish_type_children_code = abc_c.dish_type_children_code
    LEFT JOIN qty_20
    ON xp.store_code = qty_20.store_code
    AND xp.dish_code = qty_20.dish_code
)
INSERT OVERWRITE TABLE alg_prd_dev.dwd_dish_new_df PARTITION (ds = '${bizdate}')
SELECT 
    t1.*
FROM 
    dishnew t1
WHERE 
    (
        -- 筛选出在 alg_prd.dwd_dish_new_df 但不在 cmdm.dim_itm_dish 的数据
 NOT EXISTS (
            SELECT 1
            FROM cmdm.dim_itm_dish t2
            WHERE 
                t2.ds = MAX_PT('cmdm.dim_itm_dish')
                AND t2.store_code = t1.store_code
                AND t2.dish_unicode = t1.dish_unicode
        )
    )
    -- 或者同时存在且 cmdm.dim_itm_dish 中 is_sale = 'Y' 且 is_delete = 'N' 的数据
    OR (
        EXISTS (
            SELECT 1
            FROM cmdm.dim_itm_dish t2
            WHERE 
                t2.ds = MAX_PT('cmdm.dim_itm_dish')
                AND t1.store_code = t2.store_code
                AND t1.dish_unicode = t2.dish_unicode
                AND t2.is_sale = 'Y'
                AND t2.is_delete = 'N'
        )
    );
