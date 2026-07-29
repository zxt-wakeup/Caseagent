--@exclude_input=alg_prd.dwd_dish_basck_classify_df
--@exclude_output=alg_prd.dwd_forecast_dish_sale_ratio_model_di
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-03-27 10:30:58
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE;

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_ratio_model_di PARTITION(ds='${bizdate}',source='lgbm_new_dish')
SELECT  store_code
        ,dish_unicode
        ,dish_type_children_code
        ,forecast_date
        ,forecast_ratio
        ,'' AS calc_log
        ,CONCAT('type_model_','${bizdate}','.pkl') AS VERSION
FROM    (
            --6.0合并-新品预测
            SELECT  a.store_code
                    ,a.dish_unicode
                    ,a.dish_type_children_code
                    ,NVL(a.forecast_date,b.forecast_date) AS forecast_date
                    ,NVL(a.average_sales,b.average_sales) AS forecast_ratio
                    ,'' AS calc_log
                    ,CONCAT('type_model_','${bizdate}','.pkl') AS VERSION
            FROM    (
                        --4.0拿该店下的同类B品的预测值
                        SELECT  t8.store_code
                                ,t8.area_city_id
                                ,t8.pro_id
                                ,t8.day_of_week
                                ,t8.dish_unicode
                                ,t8.dish_type_children_code
                                ,t8.sx_effect_time
                                ,t10.forecast_date
                                ,SUM(t10.forecast_ratio) / COUNT(t9.dish_unicode) AS average_sales
                                ,MEDIAN(t10.forecast_ratio) AS median_sales
                        FROM    (
                                    --1.0上新数据模型
                                    SELECT  t1.store_code
                                            ,t6.area_city_id
                                            ,t6.pro_id
                                            ,t7.day_of_week
                                            ,t3.short_code AS dish_unicode
                                            ,t4.category_id AS dish_type_children_code
                                            ,t4.category_name AS dish_type_children_name
                                            ,TO_CHAR(t0.sx_effect_time,'yyyymmdd') AS sx_effect_time    --预计要卖的时间
                                    FROM    (
                                                SELECT  dish_code
                                                        ,shop_id
                                                        ,sx_effect_time    --预计要卖的时间
                                                FROM    alg_prd.dws_new_dish_shelve_df    --新品上架表
                                                WHERE   ds = '${bizdate}'
                                                --AND     TO_CHAR(sx_effect_time,'yyyymmdd') <= '${today}'    --昨天生效的，以及之前最新生效的
                                                AND     market_foreign = 0    --国内
                                                AND     sx_effect_time IS NOT NULL    --找到新品上市中要上架的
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
                                                        ,DECODE(
                                                            city_name
                                                            ,'澳门'
                                                            ,'820000'
                                                            ,'台湾'
                                                            ,'710000'
                                                            ,'香港'
                                                            ,'810000'
                                                            ,area_city_id
                                                        ) AS area_city_id
                                                        ,DECODE(
                                                            city_name
                                                            ,'澳门'
                                                            ,'820000'
                                                            ,'台湾'
                                                            ,'710000'
                                                            ,'香港'
                                                            ,'810000'
                                                            ,pro_id
                                                        ) AS pro_id
                                                        ,store_type
                                                FROM    cmdm.dim_pub_store_basic    --门店汇聚表
                                                WHERE   ds = '${bizdate}'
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
                                    UNION
                                    --1.1补录数据模型
                                    SELECT  t0.store_code
                                            ,t1.area_city_id
                                            ,t1.pro_id
                                            ,t2.day_of_week
                                            ,t0.dish_unicode
                                            ,t0.dish_type_children_code
                                            ,t0.dish_type_children_name
                                            ,t0.sx_effect_time
                                    FROM    (
                                                SELECT  DECODE(t00.store_code,'None',t01.store_code) AS store_code
                                                        ,t00.dish_unicode
                                                        ,t00.dish_type_children_code
                                                        ,t00.dish_type_children_name
                                                        ,t00.sx_effect_time
                                                FROM    (
                                                            SELECT  store_code
                                                                    ,store_name
                                                                    ,area_city_id
                                                                    ,pro_id
                                                                    ,day_of_week
                                                                    ,dish_unicode
                                                                    ,CASE    WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
                                                                             WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
                                                                             WHEN dish_type_children_name = '饮料' THEN '1301' 
                                                                             ELSE dish_type_children_code 
                                                                     END AS dish_type_children_code
                                                                    ,CASE    WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '酒水'
                                                                             WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '锅底类'
                                                                             WHEN dish_type_children_name = '饮料' THEN '饮料' 
                                                                             ELSE dish_type_children_name 
                                                                     END AS dish_type_children_name
                                                                    ,sx_effect_time    --预计要卖的时间
                                                            FROM    alg_prd.ods_new_dish_add_df    --补录表
                                                            WHERE   ds = '${bizdate}'
                                                            AND     sx_effect_time <= '${bizdate}'    --昨天生效的，以及之前最新生效的
                                                            AND     store_name != 'None'
                                                        ) t00
                                                LEFT JOIN (
                                                              SELECT  store_code
                                                                      ,store_name    --,dish_unicode
                                                              FROM    cmdm.dim_itm_dish    --菜品维表
                                                              WHERE   ds = ${bizdate}
                                                              AND     is_sale = 'Y'
                                                              AND     is_delete = 'N'
                                                              GROUP BY store_code
                                                                       ,store_name
                                                          ) t01
                                                ON      t01.store_name = t00.store_name
                                            ) t0
                                    LEFT JOIN (
                                                  SELECT  store_code
                                                          ,store_name
                                                          ,DECODE(
                                                              city_name
                                                              ,'澳门'
                                                              ,'820000'
                                                              ,'台湾'
                                                              ,'710000'
                                                              ,'香港'
                                                              ,'810000'
                                                              ,area_city_id
                                                          ) AS area_city_id
                                                          ,DECODE(
                                                              city_name
                                                              ,'澳门'
                                                              ,'820000'
                                                              ,'台湾'
                                                              ,'710000'
                                                              ,'香港'
                                                              ,'810000'
                                                              ,pro_id
                                                          ) AS pro_id
                                                          ,store_type
                                                  FROM    cmdm.dim_pub_store_basic    --门店汇聚表
                                                  WHERE   ds = '${bizdate}'
                                              ) t1
                                    ON      t1.store_code = t0.store_code LEFT
                                    JOIN    (
                                                SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                                                        ,day_of_week
                                                FROM    cmdm.dim_date_ya    --日期表
                                            ) t2
                                    ON      t2.ds = t0.sx_effect_time
                                --AND  sx_effect_time = '20230412'--                                
-----------------------------------------0727sunwr新增老品上架菜品-------------------------------------------------------------------------------------------                                                                        
                                    UNION
                                    SELECT t6.store_code    ---门店编码
                                        ,t6.area_city_id  ---城市编码
                                        ,t6.pro_id        ---省份编码
                                        ,t7.day_of_week   ---周几
                                        ,t3.dish_unicode  ---菜品短编码
                                        ,t3.dish_type_code AS dish_type_children_code
                                        ,t3.dish_type_name AS dish_type_children_name
                                        ,TO_CHAR(t0.sx_effect_time,'yyyymmdd') AS sx_effect_time    --预计要卖的时间
                                    FROM (  SELECT shop,d.dish_code,MAX(sx_effect_time) AS sx_effect_time
                                            FROM (
                                                SELECT a.id,shop,MAX(FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT))) AS sx_effect_time
                                                FROM udi.ods_ipms_wf_task_record_df AS a 
                                                LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
                                                WHERE a.ds = '${bizdate}'
                                                --AND dish_code = '90001328'
                                                AND task_type IN ('04','10') --任务类型：04 产品推广 10 门店上架
                                                GROUP BY a.id,shop
                                            ) AS a
                                            LEFT JOIN udi.ods_ipms_wf_task_record_detail_df AS b
                                                ON a.id = b.task_record_id
                                                AND b.ds = '${bizdate}'
                                            LEFT JOIN udi.ods_ipms_wf_task_record_detail_dish_df AS c  
                                                ON b.id = c.task_record_dtail_id
                                                AND c.ds = '${bizdate}'
                                            LEFT JOIN udi.ods_ipms_pro_dish_df AS d  
                                                ON c.relate_id = d.relate_id
                                                AND d.ds = '${bizdate}'
                                                AND d.shop_id IS NULL
                                            GROUP BY shop,d.dish_code
                                        ) AS t0
                                    LEFT JOIN (
                                                SELECT a.dish_code,a.dish_unicode,MAX(dish_name)
                                                ,MAX(fl.category_id) as dish_type_code
                                                ,MAX(fl.category_name) as dish_type_name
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
                                                        ,DECODE(
                                                            city_name
                                                            ,'澳门'
                                                            ,'820000'
                                                            ,'台湾'
                                                            ,'710000'
                                                            ,'香港'
                                                            ,'810000'
                                                            ,area_city_id
                                                        ) AS area_city_id
                                                        ,DECODE(
                                                            city_name
                                                            ,'澳门'
                                                            ,'820000'
                                                            ,'台湾'
                                                            ,'710000'
                                                            ,'香港'
                                                            ,'810000'
                                                            ,pro_id
                                                        ) AS pro_id
                                                        ,store_type
                                                FROM    cmdm.dim_pub_store_basic    --门店汇聚表
                                                WHERE   ds = '${bizdate}'
                                            --AND store_code = '105856'--
                                                AND country_name = '中国'
                                            ) t6
                                    ON      t6.store_name = t0.shop
                                    LEFT JOIN (
                                                --找日期
                                                SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                                                        ,day_of_week
                                                FROM    cmdm.dim_date_ya    --日期表
                                            ) t7
                                    ON      t7.ds = TO_CHAR(t0.sx_effect_time,'yyyymmdd')

-----------------------------------------0727sunwr新增老品上架菜品-------------------------------------------------------------------------------------------
                                ) t8
                        --拿该店下的同类B品销量
                        LEFT JOIN (
                                      --2.0店维度下B品的dish_unicode
                                      SELECT  a.store_code
                                              ,a.dish_type_children_code
                                              ,a.dish_unicode
                                              ,a.dish_name
                                              ,a.is_abc
                                      FROM    (
                                                  SELECT  store_code
                                                          ,dish_type_children_code
                                                          ,dish_unicode
                                                          ,dish_name
                                                          ,is_abc
                                                  FROM    alg_prd.dwd_itm_dish_level_ABC_wi    --ABC品类数据
                                                  WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
                                                  AND     is_abc = 'B'
                                              ) a
                                      JOIN    (
                                                  SELECT  store_code
                                                          ,dish_unicode
                                                          ,is_sale
                                                          ,is_delete
                                                  FROM    cmdm.dim_itm_dish    --菜品维表
                                                  WHERE   ds = ${bizdate}
                                                  AND     is_sale = 'Y'
                                                  AND     is_delete = 'N'
                                                  AND     store_code IS NOT NULL
                                                  AND     dish_unicode IS NOT NULL
                                                  GROUP BY store_code
                                                           ,dish_unicode
                                                           ,is_sale
                                                           ,is_delete
                                              ) b
                                      ON      b.store_code = a.store_code
                                      AND     b.dish_unicode = a.dish_unicode
                                  ) t9
                        ON      t9.store_code = t8.store_code
                        --3.0关联预测数据,找分类下每个预测日期的平均数和中位数
                        AND     t9.dish_type_children_code = t8.dish_type_children_code  LEFT
                        JOIN    (
                                    SELECT  store_code
                                            ,dish_unicode
                                            ,forecast_date
                                            ,ABS(forecast_ratio) AS forecast_ratio
                                            ,source
                                            ,ds
                                    FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di    --菜品销量占比预测结果(算法)
                                    WHERE   source = 'lgbm'
                                ) t10
                        ON      t10.store_code = t9.store_code
                        AND     t10.dish_unicode = t9.dish_unicode
                        --AND     t10.ds = t8.sx_effect_time
                        AND     t10.forecast_date >= t8.sx_effect_time
                        AND     t10.forecast_date <= REPLACE(SUBSTR(dateadd(to_date(t8.sx_effect_time,'yyyymmdd'),7,'dd'),1,10),'-','')
                        GROUP BY t8.store_code
                                 ,t8.area_city_id
                                 ,t8.pro_id
                                 ,t8.day_of_week
                                 ,t8.dish_unicode
                                 ,t8.dish_type_children_code
                                 ,t8.sx_effect_time
                                 ,t10.forecast_date
                    ) a
            LEFT JOIN (
                          --5.0拿该城市下的同类B品预测值
                          SELECT  t8.store_code
                                  ,t8.area_city_id
                                  ,t8.pro_id
                                  ,t8.day_of_week
                                  ,t8.dish_unicode
                                  ,t8.dish_type_children_code
                                  ,t8.sx_effect_time
                                  ,t10.forecast_date
                                  ,SUM(t10.forecast_ratio) / COUNT(t9.dish_unicode) AS average_sales
                                  ,MEDIAN(t10.forecast_ratio) AS median_sales
                          FROM    (
                                      --1.0上新数据模型
                                      SELECT  t1.store_code
                                              ,t6.area_city_id
                                              ,t6.pro_id
                                              ,t7.day_of_week
                                              ,t3.short_code AS dish_unicode
                                              ,t5.dish_type_code AS dish_type_children_code
                                              ,t5.dish_type_name AS dish_type_children_name
                                              ,TO_CHAR(t0.sx_effect_time,'yyyymmdd') AS sx_effect_time    --预计要卖的时间
                                      FROM    (
                                                  SELECT  dish_code
                                                          ,shop_id
                                                          ,sx_effect_time    --预计要卖的时间
                                                  FROM    alg_prd.dws_new_dish_shelve_df    --新品上架表
                                                  WHERE   ds = '${bizdate}'
                                                  --AND     TO_CHAR(sx_effect_time,'yyyymmdd') <= '${bizdate}'    --昨天生效的，以及之前最新生效的
                                                  AND     market_foreign = 0    --国内
                                                  AND     sx_effect_time IS NOT NULL    --找到新品上市中要上架的
                                                  ORDER BY sx_create_time DESC    --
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
                                                            ,dish_id    --关联product_id产品基本信息ID
                                                    FROM    udi.src_ipms_wf_dish_common_norm_df    --产品规格配置表关联表
                                                    WHERE   ds = '${bizdate}'
                                                    AND     dr = 0
                                                ) t3
                                      ON      t3.unique_code = t0.dish_code
                                      AND     t3.dish_id = t2.product_id LEFT
                                      JOIN    (
                                                  --为了找typeid
                                                  SELECT  dish_type_relate_id
                                                          ,shop_id
                                                          ,dish_code
                                                  FROM    udi.ods_ipms_pro_dish_df    --菜品表
                                                  WHERE   ds = '${bizdate}'
                                              ) t4
                                      ON      t4.dish_code = t0.dish_code
                                      AND     t4.shop_id = t0.shop_id
                                      LEFT JOIN (
                                                    --找type
                                                    SELECT  relate_id
                                                            ,CASE    WHEN dish_type_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
                                                                     WHEN dish_type_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
                                                                     WHEN dish_type_name = '饮料' THEN '1301' 
                                                                     ELSE dish_type_code 
                                                             END AS dish_type_code
                                                            ,case    WHEN dish_type_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '酒水'
                                                                     WHEN dish_type_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '锅底类'
                                                                     WHEN dish_type_name = '饮料' THEN '饮料' 
                                                                     ELSE dish_type_name 
                                                             END AS dish_type_name
                                                    FROM    udi.ods_pcm_pro_dish_type_df    --菜品类别表
                                                    WHERE   ds = '${bizdate}'
                                                ) t5
                                      ON      t5.relate_id = t4.dish_type_relate_id LEFT
                                      JOIN    (
                                                  --找省份和城市编码
                                                  SELECT  store_code
                                                          ,store_name
                                                          ,DECODE(
                                                              city_name
                                                              ,'澳门'
                                                              ,'820000'
                                                              ,'台湾'
                                                              ,'710000'
                                                              ,'香港'
                                                              ,'810000'
                                                              ,area_city_id
                                                          ) AS area_city_id
                                                          ,DECODE(
                                                              city_name
                                                              ,'澳门'
                                                              ,'820000'
                                                              ,'台湾'
                                                              ,'710000'
                                                              ,'香港'
                                                              ,'810000'
                                                              ,pro_id
                                                          ) AS pro_id
                                                          ,store_type
                                                  FROM    cmdm.dim_pub_store_basic    --门店汇聚表
                                                  WHERE   ds = '${bizdate}'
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
                                      UNION
                                      --1.1补录数据模型
                                      SELECT  t0.store_code
                                              ,t1.area_city_id
                                              ,t1.pro_id
                                              ,t2.day_of_week
                                              ,t0.dish_unicode
                                              ,t0.dish_type_children_code
                                              ,t0.dish_type_children_name
                                              ,t0.sx_effect_time
                                      FROM    (
                                                  SELECT  DECODE(t00.store_code,'None',t01.store_code) AS store_code
                                                          ,t00.dish_unicode
                                                          ,t00.dish_type_children_code
                                                          ,t00.dish_type_children_name
                                                          ,t00.sx_effect_time
                                                  FROM    (
                                                              SELECT  store_code
                                                                      ,store_name
                                                                      ,area_city_id
                                                                      ,pro_id
                                                                      ,day_of_week
                                                                      ,dish_unicode
                                                                      ,CASE    WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
                                                                               WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
                                                                               WHEN dish_type_children_name = '饮料' THEN '1301' 
                                                                               ELSE dish_type_children_code 
                                                                       END AS dish_type_children_code
                                                                      ,CASE    WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '酒水'
                                                                               WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '锅底类'
                                                                               WHEN dish_type_children_name = '饮料' THEN '饮料' 
                                                                               ELSE dish_type_children_name 
                                                                       END AS dish_type_children_name
                                                                      ,sx_effect_time    --预计要卖的时间
                                                              FROM    alg_prd.ods_new_dish_add_df    --补录表
                                                              WHERE   ds = '${bizdate}'
                                                              AND     sx_effect_time <= '${bizdate}'    --昨天生效的，以及之前最新生效的
                                                              AND     store_name != 'None'
                                                          ) t00
                                                  LEFT JOIN (
                                                                SELECT  store_code
                                                                        ,store_name    --,dish_unicode
                                                                FROM    cmdm.dim_itm_dish    --菜品维表
                                                                WHERE   ds = ${bizdate}
                                                                AND     is_sale = 'Y'
                                                                AND     is_delete = 'N'
                                                                GROUP BY store_code
                                                                         ,store_name
                                                            ) t01
                                                  ON      t01.store_name = t00.store_name
                                              ) t0
                                      LEFT JOIN (
                                                    SELECT  store_code
                                                            ,store_name
                                                            ,DECODE(
                                                                city_name
                                                                ,'澳门'
                                                                ,'820000'
                                                                ,'台湾'
                                                                ,'710000'
                                                                ,'香港'
                                                                ,'810000'
                                                                ,area_city_id
                                                            ) AS area_city_id
                                                            ,DECODE(
                                                                city_name
                                                                ,'澳门'
                                                                ,'820000'
                                                                ,'台湾'
                                                                ,'710000'
                                                                ,'香港'
                                                                ,'810000'
                                                                ,pro_id
                                                            ) AS pro_id
                                                            ,store_type
                                                    FROM    cmdm.dim_pub_store_basic    --门店汇聚表
                                                    WHERE   ds = '${bizdate}'
                                                ) t1
                                      ON      t1.store_code = t0.store_code LEFT
                                      JOIN    (
                                                  SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                                                          ,day_of_week
                                                  FROM    cmdm.dim_date_ya    --日期表
                                              ) t2
                                      ON      t2.ds = t0.sx_effect_time
                                  ) t8
                          LEFT JOIN (
                                        --2.2省份维度下B品的dish_unicode
                                        SELECT  a.store_code
                                                ,a.dish_type_children_code
                                                ,a.dish_unicode
                                                ,a.dish_name
                                                ,a.is_abc
                                                ,t6.area_city_id
                                        FROM    (
                                                    SELECT  store_code
                                                            ,dish_type_children_code
                                                            ,dish_unicode
                                                            ,dish_name
                                                            ,is_abc
                                                    FROM    alg_prd.dwd_itm_dish_level_ABC_wi    --ABC品类数据
                                                    WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
                                                    AND     is_abc = 'B'
                                                ) a
                                        JOIN    (
                                                    SELECT  store_code
                                                            ,dish_unicode
                                                            ,is_sale
                                                            ,is_delete
                                                    FROM    cmdm.dim_itm_dish    --菜品维表
                                                    WHERE   ds = ${bizdate}
                                                    AND     is_sale = 'Y'
                                                    AND     is_delete = 'N'
                                                    AND     store_code IS NOT NULL
                                                    AND     dish_unicode IS NOT NULL
                                                    GROUP BY store_code
                                                             ,dish_unicode
                                                             ,is_sale
                                                             ,is_delete
                                                ) b
                                        ON      b.store_code = a.store_code
                                        AND     b.dish_unicode = a.dish_unicode
                                        LEFT JOIN (
                                                      --找省份和城市编码
                                                      SELECT  store_code
                                                              ,store_name
                                                              ,DECODE(
                                                                  city_name
                                                                  ,'澳门'
                                                                  ,'820000'
                                                                  ,'台湾'
                                                                  ,'710000'
                                                                  ,'香港'
                                                                  ,'810000'
                                                                  ,area_city_id
                                                              ) AS area_city_id
                                                              ,DECODE(
                                                                  city_name
                                                                  ,'澳门'
                                                                  ,'820000'
                                                                  ,'台湾'
                                                                  ,'710000'
                                                                  ,'香港'
                                                                  ,'810000'
                                                                  ,pro_id
                                                              ) AS pro_id
                                                              ,store_type
                                                      FROM    cmdm.dim_pub_store_basic    --门店汇聚表
                                                      WHERE   ds = '${bizdate}'
                                                  --AND store_code = '105856'--
                                                  ) t6
                                        ON      b.store_code = t6.store_code
                                        WHERE   area_city_id IS NOT NULL
                                    ) t9
                          ON      t9.area_city_id = t8.area_city_id
                          AND     t9.dish_type_children_code = t8.dish_type_children_code LEFT
                          JOIN    (
                                      SELECT  store_code
                                              ,dish_unicode
                                              ,forecast_date
                                              ,ABS(forecast_ratio) AS forecast_ratio
                                              ,source
                                              ,ds
                                      FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di    --菜品销量占比预测结果(算法)
                                      WHERE   source = 'lgbm'
                                  ) t10
                          ON      t10.store_code = t9.store_code
                          AND     t10.dish_unicode = t9.dish_unicode
                          AND     t10.ds = t8.sx_effect_time    --修改
                          GROUP BY t8.store_code
                                   ,t8.area_city_id
                                   ,t8.pro_id
                                   ,t8.day_of_week
                                   ,t8.dish_unicode
                                   ,t8.dish_type_children_code
                                   ,t8.sx_effect_time
                                   ,t10.forecast_date
                      ) b
            ON      b.store_code = a.store_code
            AND     b.dish_unicode = a.dish_unicode
            AND     b.forecast_date = a.forecast_date
        ) c
WHERE   c.forecast_date > '${bizdate}'
;
