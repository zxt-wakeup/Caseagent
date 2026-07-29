--@exclude_input=cmdm.dim_date_ya
--@exclude_input=alg_prd.dwd_dish_basck_classify_df
--@exclude_input=cmdm.dim_itm_dish
--odps sql 
--********************************************************************--
--创建时间:2023-12-18 15:55:17
--创建者:孙文润 
--所属主题：(菜品预测)
--功能说明：（新老品上架结合模型）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;




WITH 
tb AS (
    --1.0上新数据模型
SELECT  t1.store_code
        ,t6.area_city_id
        ,t6.pro_id
        ,t7.day_of_week
        ,t3.short_code AS dish_unicode
        ,t5.dish_type_code AS dish_type_children_code
        ,t5.dish_type_name AS dish_type_children_name
        ,TO_CHAR(t0.sx_effect_time,'yyyymmdd') AS sx_effect_time    --预计要卖的时间
        ,'1' AS is_type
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
WHERE t6.store_type = '大陆'
AND     t6.area_city_id IS NOT NULL
-----------------老品新店-----------------
UNION
SELECT t6.store_code    ---门店编码
    ,t6.area_city_id  ---城市编码
    ,t6.pro_id        ---省份编码
    ,t7.day_of_week   ---周几
    ,t3.dish_unicode  ---菜品短编码
    ,t3.dish_type_code AS dish_type_children_code
    ,t3.dish_type_name AS dish_type_children_name
    ,TO_CHAR(t0.sx_effect_time,'yyyymmdd') AS sx_effect_time    --预计要卖的时间
    ,'2' AS is_type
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
)
INSERT OVERWRITE TABLE alg_prd.dws_forecast_new_old_di PARTITION(ds = '${bizdate}')
SELECT tb.store_code    ---门店编码
      ,tb.area_city_id  ---城市编码
      ,tb.pro_id        ---省份编码
      ,tb.day_of_week   ---周几
      ,tb.dish_unicode  ---菜品短编码
      ,tb.dish_type_children_code
      ,tb.dish_type_children_name
      ,tb.sx_effect_time    --预计要卖的时间
      ,tb.is_type       --类型 1 新品 2 老品
FROM tb
--WHERE store_code = '119718'
;
