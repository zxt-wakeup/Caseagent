--odps sql 
--********************************************************************--
--创建时间:2023-04-12 17:27:06
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--最后留存的一版
SELECT 
store_code   
,dish_unicode
,dish_type_children_code
,NVL(forecast_date,forecast_date_2) AS  forecast_date
,NVL(average_sales,average_sales_city) AS  forecast_ratio
,'' AS  calc_log
,CONCAT('type_model_','${bizdate}','.pkl') AS  version
FROM 
(
SELECT 
         a.store_code
        ,a.area_city_id
        ,a.pro_id
        ,a.day_of_week
        ,a.dish_unicode
        ,a.dish_type_children_code
        ,a.jb_sale_quantity
        ,a.forecast_date
        ,a.average_sales
        ,a.median_sales
        ,b.forecast_date AS forecast_date_2
        ,b.average_sales_city  
        ,b.median_sales_city
FROM 
(
SELECT  t10.store_code
        ,t10.area_city_id
        ,t10.pro_id
        ,t10.day_of_week
        ,t10.dish_unicode
        ,t10.dish_type_children_code
        ,t10.jb_sale_quantity
        --,t11.dish_unicode--
        ,t12.forecast_date
        --,t12.forecast_ratio--
        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
        ,MEDIAN(t12.forecast_ratio) AS median_sales
FROM    (
            SELECT  t1.store_code
                    ,t6.area_city_id
                    ,t6.pro_id
                    ,day_of_week
                    ,short_code AS dish_unicode
                    ,t5.dish_type_code AS dish_type_children_code
                    ,t5.dish_type_name AS dish_type_children_name
                    ,sx_effect_time --预计要卖的时间
                    --,mdm_dish_id --
                    ,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
            FROM    (
                        SELECT  dish_code
                                ,shop_id
                                ,sx_effect_time --预计要卖的时间
                        FROM    alg_prd.dws_new_dish_shelve_df --新品上架表
                        WHERE   ds = '${bizdate}'
                        AND     TO_CHAR(sx_effect_time,'yyyymmdd') = '${bizdate}' --昨天生效的，最新生效的
                        AND     market_foreign = 0 --国内
                        AND     sx_effect_time IS NOT NULL --找到新品上市中要上架的
                        ORDER BY sx_create_time DESC
                    ) t0 
            --关联菜品维表用shop_id=pos_store_id转换得到store_code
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
                                    ,dish_id --关联product_id产品基本信息ID
                            FROM    udi.src_ipms_wf_dish_common_norm_df --产品规格配置表关联表
                            WHERE   ds = '${bizdate}'
                            AND     dr = 0
                        ) t3
            ON      t3.unique_code = t0.dish_code
            AND     t3.dish_id = t2.product_id
            LEFT JOIN   (
                            --为了找type
                            SELECT  dish_type_relate_id
                                    ,shop_id
                                    ,dish_code
                            FROM    udi.ods_ipms_pro_dish_df --菜品表
                            WHERE   ds = '${bizdate}'
                        ) t4
            ON      t4.dish_code = t0.dish_code
            AND     t4.shop_id = t0.shop_id
            LEFT JOIN   (
                            --找type
                            SELECT  relate_id
                                    ,CASE   WHEN dish_type_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
                                            WHEN dish_type_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
                                            WHEN dish_type_name = '饮料' THEN '1301'
                                            ELSE dish_type_code
                                    END AS dish_type_code
                                    ,            case 
                                    when dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
                                    when dish_type_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                                    when dish_type_name = '饮料' then '饮料' 
                                    else dish_type_name 
                                    end as dish_type_name
                            FROM    udi.ods_pcm_pro_dish_type_df --菜品类别表
                            WHERE   ds = '${bizdate}'
                        ) t5
            ON      t5.relate_id = t4.dish_type_relate_id
            LEFT JOIN   (
                            SELECT  store_code
                                    ,store_name
                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
                                    ,store_type
                            FROM    cmdm.dim_pub_store_basic --门店汇聚表
                            WHERE   ds = '${bizdate}'
                            --AND store_code = '105856'--
                        ) t6
            ON      t6.store_code = t1.store_code
            LEFT JOIN   (
                            SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                                    ,day_of_week
                            FROM    cmdm.dim_date_ya --日期表
                        ) t7
            ON      t7.ds = TO_CHAR(t0.sx_effect_time,'yyyymmdd') 
            --菜品维度表，局部新品，找到今日上新其他店卖的菜品，但找不到相关数据
            LEFT JOIN   (
                            SELECT  mdm_dish_id
                                    ,store_code
                                    ,dish_unicode
                            FROM    cmdm.dim_itm_dish
                            WHERE   ds = '${bizdate}' --菜品维表
                            --AND ds >= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd')
                            AND     is_delete = 'N'
                            AND     is_sale = 'Y'
                        ) t8
            ON      t8.dish_unicode = t3.unique_code  --接口
            LEFT JOIN   (
                            SELECT  dish_connect_stan_id
                                    ,CAST(SUM(pay_quantity) AS BIGINT) sale_quantity
                                    ,ds
                            FROM    (
                                        SELECT  dish_connect_stan_id
                                                ,pay_quantity
                                                ,ds
                                        FROM    edw_prd.dws_trd_dish_sale_shop_di --商品销量
                                        WHERE   ds = '${bizdate}'
                                    ) 
                            GROUP BY dish_connect_stan_id
                                     ,ds
                        ) t9
            ON      t9.dish_connect_stan_id = t8.mdm_dish_id
            GROUP BY t1.store_code
                     ,t6.area_city_id
                     ,t6.pro_id
                     ,day_of_week
                     ,short_code --AS dish_unicode
                     ,t5.dish_type_code --AS dish_type_children_code
                     ,t5.dish_type_name
                     ,sx_effect_time --预计要卖的时间
            HAVING  (dish_type_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
            OR dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
        ) t10 
--拿相同品类下边的销量，ABC品数据，用模型跑出的预测数据作为源数据，关联菜品维度表确认下当天为Y/N
LEFT JOIN   (
                SELECT 
                a.store_code
                        ,a.dish_type_children_code
                        ,a.dish_unicode
                        ,a.dish_name
                        ,a.is_abc
                FROM 
                (
                SELECT  store_code
                        ,dish_type_children_code
                        ,dish_unicode
                        ,dish_name
                        ,is_abc
                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
                --AND     store_code = '105856' AND dish_type_children_code = '0301'--
                ) a 
                LEFT JOIN 
                (
                SELECT
                        store_code
                        ,dish_unicode
                        ,is_sale
                        ,is_delete
                FROM    cmdm.dim_itm_dish --菜品维表
                WHERE   ds = ${bizdate}
                --AND  store_code = '105856' AND dish_type_children_code = '20016'--
                ) b
                ON b.store_code = a.store_code
                AND b.dish_unicode = a.dish_unicode
                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
                AND is_sale = 'Y' AND is_delete = 'N'
                --AND   a.store_code = '105856' AND a.dish_type_children_code = '0301'  
            ) t11
ON      t11.store_code = t10.store_code
AND     t11.dish_type_children_code = t10.dish_type_children_code 
--关联预测数据比例，找相同品类的均值（中位数，B类第一种）
LEFT JOIN   (
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   ds = '${bizdate}'
                AND     source = 'lgbm'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t12
ON      t12.store_code = t10.store_code
AND     t12.dish_unicode = t11.dish_unicode
GROUP BY t10.store_code
         ,t10.area_city_id
         ,t10.pro_id
         ,t10.day_of_week
         ,t10.dish_unicode
         ,t10.dish_type_children_code
         ,t10.jb_sale_quantity 
         --,t11.dish_unicode
         ,t12.forecast_date 
         --,t12.forecast_qty
) a
LEFT JOIN 
(
-----------------------------------------------------------------------------找到该城市分类下的销量
SELECT  t13.store_code
        ,t13.area_city_id
        ,t13.pro_id
        ,t13.day_of_week
        ,t13.dish_unicode
        ,t13.dish_type_children_code
        --,t13.jb_sale_quantity
        --,t13.forecast_date
       --,t13.average_sales
        --,t13.median_sales
        --,t17.store_code--
        --,t17.dish_unicode--
        ,t18.forecast_date--
        --,t18.forecast_ratio--
        ,SUM(t18.forecast_ratio) / COUNT(t17.dish_unicode) AS average_sales_city  
        ,MEDIAN(t18.forecast_ratio) AS median_sales_city
FROM 
(
SELECT  t10.store_code
        ,t10.area_city_id
        ,t10.pro_id
        ,t10.day_of_week
        ,t10.dish_unicode
        ,t10.dish_type_children_code
        ,t10.jb_sale_quantity
        --,t11.dish_unicode--
        ,t12.forecast_date
        --,t12.forecast_ratio--
        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
        ,MEDIAN(t12.forecast_ratio) AS median_sales
FROM    (
            SELECT  t1.store_code
                    ,t6.area_city_id
                    ,t6.pro_id
                    ,day_of_week
                    ,short_code AS dish_unicode
                    ,t5.dish_type_code AS dish_type_children_code
                    ,t5.dish_type_name AS dish_type_children_name
                    ,sx_effect_time --预计要卖的时间
                    --,mdm_dish_id --
                    ,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
            FROM    (
                        SELECT  dish_code
                                ,shop_id
                                ,sx_effect_time --预计要卖的时间
                        FROM    alg_prd.dws_new_dish_shelve_df --新品上架表
                        WHERE   ds = '${bizdate}'
                        AND     TO_CHAR(sx_effect_time,'yyyymmdd') = '${bizdate}' --昨天生效的，最新生效的
                        AND     market_foreign = 0 --国内
                        AND     sx_effect_time IS NOT NULL --找到新品上市中要上架的
                        ORDER BY sx_create_time DESC
                    ) t0 
            --关联菜品维表用shop_id=pos_store_id转换得到store_code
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
                                    ,dish_id --关联product_id产品基本信息ID
                            FROM    udi.src_ipms_wf_dish_common_norm_df --产品规格配置表关联表
                            WHERE   ds = '${bizdate}'
                            AND     dr = 0
                        ) t3
            ON      t3.unique_code = t0.dish_code
            AND     t3.dish_id = t2.product_id
            LEFT JOIN   (
                            --为了找type
                            SELECT  dish_type_relate_id
                                    ,shop_id
                                    ,dish_code
                            FROM    udi.ods_ipms_pro_dish_df --菜品表
                            WHERE   ds = '${bizdate}'
                        ) t4
            ON      t4.dish_code = t0.dish_code
            AND     t4.shop_id = t0.shop_id
            LEFT JOIN   (
                            --找type
                            SELECT  relate_id
                                    ,CASE   WHEN dish_type_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
                                            WHEN dish_type_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
                                            WHEN dish_type_name = '饮料' THEN '1301'
                                            ELSE dish_type_code
                                    END AS dish_type_code
                                    ,            case 
                                    when dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
                                    when dish_type_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                                    when dish_type_name = '饮料' then '饮料' 
                                    else dish_type_name 
                                    end as dish_type_name
                            FROM    udi.ods_pcm_pro_dish_type_df --菜品类别表
                            WHERE   ds = '${bizdate}'
                        ) t5
            ON      t5.relate_id = t4.dish_type_relate_id
            LEFT JOIN   (
                            SELECT  store_code
                                    ,store_name
                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
                                    ,store_type
                            FROM    cmdm.dim_pub_store_basic --门店汇聚表
                            WHERE   ds = '${bizdate}'
                            --AND store_code = '105856'--
                        ) t6
            ON      t6.store_code = t1.store_code
            LEFT JOIN   (
                            SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                                    ,day_of_week
                            FROM    cmdm.dim_date_ya --日期表
                        ) t7
            ON      t7.ds = TO_CHAR(t0.sx_effect_time,'yyyymmdd') 
            --菜品维度表，局部新品，找到今日上新其他店卖的菜品，但找不到相关数据，需要校对逻辑
            LEFT JOIN   (
                            SELECT  mdm_dish_id
                                    ,store_code
                                    ,dish_unicode
                            FROM    cmdm.dim_itm_dish
                            WHERE   ds = '${bizdate}' --菜品维表
                            --AND ds >= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd')
                            AND     is_delete = 'N'
                            AND     is_sale = 'Y'
                        ) t8
            ON      t8.dish_unicode = t3.unique_code
            LEFT JOIN   (
                            SELECT  dish_connect_stan_id
                                    ,CAST(SUM(pay_quantity) AS BIGINT) sale_quantity
                                    ,ds
                            FROM    (
                                        SELECT  dish_connect_stan_id
                                                ,pay_quantity
                                                ,ds
                                        FROM    edw_prd.dws_trd_dish_sale_shop_di --商品销量
                                        WHERE   ds = '${bizdate}'
                                    ) 
                            GROUP BY dish_connect_stan_id
                                     ,ds
                        ) t9
            ON      t9.dish_connect_stan_id = t8.mdm_dish_id
            GROUP BY t1.store_code
                     ,t6.area_city_id
                     ,t6.pro_id
                     ,day_of_week
                     ,short_code --AS dish_unicode
                     ,t5.dish_type_code --AS dish_type_children_code
                     ,t5.dish_type_name
                     ,sx_effect_time --预计要卖的时间
            HAVING  (dish_type_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
            OR dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
        ) t10 
--拿相同品类下边的销量，ABC品数据，用模型跑出的预测数据作为源数据，关联菜品维度表确认下当天为Y/N
LEFT JOIN   (
                SELECT 
                a.store_code
                        ,a.dish_type_children_code
                        ,a.dish_unicode
                        ,a.dish_name
                        ,a.is_abc
                FROM 
                (
                SELECT  store_code
                        ,dish_type_children_code
                        ,dish_unicode
                        ,dish_name
                        ,is_abc
                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
                --AND     store_code = '105856' AND dish_type_children_code = '0301'--
                ) a 
                LEFT JOIN 
                (
                SELECT
                        store_code
                        ,dish_unicode
                        ,is_sale
                        ,is_delete
                FROM    cmdm.dim_itm_dish --菜品维表
                WHERE   ds = ${bizdate}
                --AND  store_code = '105856' AND dish_type_children_code = '20016'--
                ) b
                ON b.store_code = a.store_code
                AND b.dish_unicode = a.dish_unicode
                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
                AND is_sale = 'Y' AND is_delete = 'N'
                --AND   a.store_code = '105856' AND a.dish_type_children_code = '0301'  
            ) t11
ON      t11.store_code = t10.store_code
AND     t11.dish_type_children_code = t10.dish_type_children_code 
--关联预测数据比例，找相同品类的均值（中位数，B类第一种）
LEFT JOIN   (
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   ds = '${bizdate}'
                AND     source = 'lgbm'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t12
ON      t12.store_code = t10.store_code
AND     t12.dish_unicode = t11.dish_unicode
GROUP BY t10.store_code
         ,t10.area_city_id
         ,t10.pro_id
         ,t10.day_of_week
         ,t10.dish_unicode
         ,t10.dish_type_children_code
         ,t10.jb_sale_quantity 
         --,t11.dish_unicode
         ,t12.forecast_date 
         --,t12.forecast_qty
) t13
LEFT JOIN 
(
--如果该店下边没有，则找到该城市下的B类预测值
SELECT 
t14.store_code
,t14.dish_type_children_code
,t14.dish_unicode
,t14.dish_name
,t14.is_abc
,t15.area_city_id
FROM 
(
SELECT  store_code
        ,store_name
        ,dish_type_children_code
        ,dish_unicode
        ,dish_name
        ,is_abc
        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
--AND store_code = '100526'--
) t14
LEFT JOIN 
(
SELECT  store_code
        ,store_name
        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
        ,area_city_name
        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
        ,store_type
FROM    cmdm.dim_pub_store_basic --门店汇聚表
WHERE   ds = '${bizdate}'
--AND store_code = '105856'--
) t15
ON t14.store_code = t15.store_code
LEFT JOIN 
(
SELECT
        store_code
        ,dish_unicode
        ,is_sale
        ,is_delete
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds = ${bizdate}
--AND  store_code = '105856' AND dish_type_children_code = '20016'--
) t16
ON t16.store_code = t14.store_code
AND t16.dish_unicode = t14.dish_unicode
WHERE is_sale = 'Y' AND is_delete = 'N'
AND  area_city_id IS NOT NULL 
AND is_abc = 'B'
AND t15.store_type = '大陆'
) t17
ON t17.area_city_id = t13.area_city_id
AND t17.dish_type_children_code = t13.dish_type_children_code
LEFT JOIN  
(
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   ds = '${bizdate}'
                AND     source = 'lgbm'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t18
ON      t18.store_code = t17.store_code
AND     t18.dish_unicode = t17.dish_unicode
--AND     t18.forecast_date = t13.forecast_date--有问题
GROUP BY t13.store_code
        ,t13.area_city_id
        ,t13.pro_id
        ,t13.day_of_week
        ,t13.dish_unicode
        ,t13.dish_type_children_code
        ,t18.forecast_date
) b
ON 
b.store_code = a.store_code
AND 
b.dish_unicode = a.dish_unicode
WHERE a.forecast_date is NULL 
OR a.forecast_date = b.forecast_date

) c   
WHERE c.store_code != '105856'

UNION

SELECT 
store_code
,dish_unicode
,dish_type_children_code
,NVL(forecast_date,forecast_date_2) AS  forecast_date
,NVL(average_sales,average_sales_city) AS  forecast_ratio
,'' AS  calc_log
,CONCAT('type_model_','${bizdate}','.pkl') AS  version
FROM 
(
SELECT 
         a.store_code
        ,a.area_city_id
        ,a.pro_id
        ,a.day_of_week
        ,a.dish_unicode
        ,a.dish_type_children_code
        --,a.jb_sale_quantity
        ,a.forecast_date
        ,a.average_sales
        ,a.median_sales
        ,b.forecast_date AS forecast_date_2
        ,b.average_sales_city  
        ,b.median_sales_city
FROM 
(
SELECT  t10.store_code
        ,t10.area_city_id
        ,t10.pro_id
        ,t10.day_of_week
        ,t10.dish_unicode
        ,t10.dish_type_children_code
        --,t10.jb_sale_quantity
        --,t11.dish_unicode--
        ,t12.forecast_date
        --,t12.forecast_ratio--
        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
        ,MEDIAN(t12.forecast_ratio) AS median_sales
FROM    (
-----------------------------------------------------------------------------------------------------------修改入口
SELECT 
t0.store_code
,t1.area_city_id
,t1.pro_id
,t2.day_of_week
,t0.dish_unicode
,t0.dish_type_children_code
,t0.dish_type_children_name
,t0.sx_effect_time
FROM 
(

SELECT  DECODE(t00.store_code,'None',t01.store_code) AS store_code
        ,t00.dish_unicode
        ,t00.dish_type_children_code
        ,t00.dish_type_children_name
        ,t00.sx_effect_time 
FROM 
(
SELECT  store_code
        ,store_name
        ,area_city_id
        ,pro_id
        ,day_of_week
        ,dish_unicode
        ,CASE   WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
                                            WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
                                            WHEN dish_type_children_name = '饮料' THEN '1301'
                                            ELSE dish_type_children_code
                                    END AS dish_type_children_code
        ,CASE 
                                    when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
                                    when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                                    when dish_type_children_name = '饮料' then '饮料' 
                                    else dish_type_children_name 
                                    end as dish_type_children_name
        ,sx_effect_time --预计要卖的时间
        --,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
FROM 
alg_prd.ods_new_dish_add_df --补录表
WHERE   ds = '${bizdate}'
AND store_name != 'None' 
--AND     sx_effect_time = '${bizdate}' --昨天生效的，最新生效的 
) t00
LEFT JOIN 
(
SELECT  store_code,store_name --,dish_unicode
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds = ${bizdate} 
AND is_sale = 'Y' AND is_delete = 'N'   
GROUP BY store_code,store_name
) t01
ON t01.store_name = t00.store_name

) t0
LEFT JOIN   (
                SELECT  store_code
                        ,store_name
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
                        ,store_type
                FROM    cmdm.dim_pub_store_basic --门店汇聚表
                WHERE   ds = '${bizdate}'
                --AND store_code = '108820'--
            ) t1
ON      t1.store_code = t0.store_code
LEFT JOIN   (
                SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                        ,day_of_week
                FROM    cmdm.dim_date_ya --日期表
            ) t2
ON      t2.ds = t0.sx_effect_time
--------------------------------------------------------------------------------------------------------------------------------------------------------------修改出口
        ) t10 
--拿相同品类下边的销量，ABC品数据，用模型跑出的预测数据作为源数据，关联菜品维度表确认下当天为Y/N
LEFT JOIN   (
                SELECT 
                a.store_code
                        ,a.dish_type_children_code
                        ,a.dish_unicode
                        ,a.dish_name
                        ,a.is_abc
                FROM 
                (
                SELECT  store_code
                        ,dish_type_children_code
                        ,dish_unicode
                        ,dish_name
                        ,is_abc
                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
                --AND     store_code = '106288' AND dish_type_children_code = '1301'--
                ) a 
                LEFT JOIN 
                (
                SELECT
                        store_code
                        ,dish_unicode
                        ,is_sale
                        ,is_delete
                FROM    cmdm.dim_itm_dish --菜品维表
                WHERE   ds = ${bizdate}
                --AND  store_code = '105856' AND dish_type_children_code = '20016'--
                ) b
                ON b.store_code = a.store_code
                AND b.dish_unicode = a.dish_unicode
                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
                AND is_sale = 'Y' AND is_delete = 'N'
                --AND   a.store_code = '105856' AND a.dish_type_children_code = '0301'  
            ) t11
ON      t11.store_code = t10.store_code
AND     t11.dish_type_children_code = t10.dish_type_children_code 
--关联预测数据比例，找相同品类的均值（中位数，B类第一种）
LEFT JOIN   (
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   ds = '${bizdate}'
                AND     source = 'lgbm'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t12
ON      t12.store_code = t10.store_code
AND     t12.dish_unicode = t11.dish_unicode
GROUP BY t10.store_code
         ,t10.area_city_id
         ,t10.pro_id
         ,t10.day_of_week
         ,t10.dish_unicode
         ,t10.dish_type_children_code
         --,t10.jb_sale_quantity 
         --,t11.dish_unicode
         ,t12.forecast_date 
         --,t12.forecast_qty
) a
LEFT JOIN 
(
-----------------------------------------------------------------------------找到该城市分类下的销量
SELECT  t13.store_code
        ,t13.area_city_id
        ,t13.pro_id
        ,t13.day_of_week
        ,t13.dish_unicode
        ,t13.dish_type_children_code
        ,t18.forecast_date
        ,SUM(t18.forecast_ratio) / COUNT(t17.dish_unicode) AS average_sales_city  
        ,MEDIAN(t18.forecast_ratio) AS median_sales_city
FROM 
(
SELECT  t10.store_code
        ,t10.area_city_id
        ,t10.pro_id
        ,t10.day_of_week
        ,t10.dish_unicode
        ,t10.dish_type_children_code
        --,t10.jb_sale_quantity
        --,t11.dish_unicode--
        ,t12.forecast_date
        --,t12.forecast_ratio--
        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
        ,MEDIAN(t12.forecast_ratio) AS median_sales
FROM    (
-----------------------------------------------------------------------------------------------------------修改入口
SELECT 
t0.store_code
,t1.area_city_id
,t1.pro_id
,t2.day_of_week
,t0.dish_unicode
,t0.dish_type_children_code
,t0.dish_type_children_name
,t0.sx_effect_time
FROM 
(

SELECT  DECODE(t00.store_code,'None',t01.store_code) AS store_code
        ,t00.dish_unicode
        ,t00.dish_type_children_code
        ,t00.dish_type_children_name
        ,t00.sx_effect_time 
FROM 
(
SELECT  store_code
        ,store_name
        ,area_city_id
        ,pro_id
        ,day_of_week
        ,dish_unicode
        ,CASE   WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
                                            WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
                                            WHEN dish_type_children_name = '饮料' THEN '1301'
                                            ELSE dish_type_children_code
                                    END AS dish_type_children_code
        ,CASE 
                                    when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
                                    when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                                    when dish_type_children_name = '饮料' then '饮料' 
                                    else dish_type_children_name 
                                    end as dish_type_children_name
        ,sx_effect_time --预计要卖的时间
        --,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
FROM 
alg_prd.ods_new_dish_add_df --补录表
WHERE   ds = '${bizdate}'
AND store_name != 'None' 
--AND     sx_effect_time = '${bizdate}' --昨天生效的，最新生效的 
) t00
LEFT JOIN 
(
SELECT  store_code,store_name --,dish_unicode
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds = ${bizdate} 
AND is_sale = 'Y' AND is_delete = 'N'   
GROUP BY store_code,store_name
) t01
ON t01.store_name = t00.store_name

) t0
LEFT JOIN   (
                SELECT  store_code
                        ,store_name
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
                        ,store_type
                FROM    cmdm.dim_pub_store_basic --门店汇聚表
                WHERE   ds = '${bizdate}'
                --AND store_code = '108820'--
            ) t1
ON      t1.store_code = t0.store_code
LEFT JOIN   (
                SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                        ,day_of_week
                FROM    cmdm.dim_date_ya --日期表
            ) t2
ON      t2.ds = t0.sx_effect_time
---------------------------------------------------------------------------------------------------------------------------------------------------------------修改出口
        ) t10 
--拿相同品类下边的销量，ABC品数据，用模型跑出的预测数据作为源数据，关联菜品维度表确认下当天为Y/N
LEFT JOIN   (
                SELECT 
                a.store_code
                        ,a.dish_type_children_code
                        ,a.dish_unicode
                        ,a.dish_name
                        ,a.is_abc
                FROM 
                (
                SELECT  store_code
                        ,dish_type_children_code
                        ,dish_unicode
                        ,dish_name
                        ,is_abc
                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
                --AND     store_code = '105856' AND dish_type_children_code = '0301'--
                ) a 
                LEFT JOIN 
                (
                SELECT
                        store_code
                        ,dish_unicode
                        ,is_sale
                        ,is_delete
                FROM    cmdm.dim_itm_dish --菜品维表
                WHERE   ds = ${bizdate}
                --AND  store_code = '105856' AND dish_type_children_code = '20016'--
                ) b
                ON b.store_code = a.store_code
                AND b.dish_unicode = a.dish_unicode
                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
                AND is_sale = 'Y' AND is_delete = 'N'
                --AND   a.store_code = '105856' AND a.dish_type_children_code = '0301'  
            ) t11
ON      t11.store_code = t10.store_code
AND     t11.dish_type_children_code = t10.dish_type_children_code 
--关联预测数据比例，找相同品类的均值（中位数，B类第一种）
LEFT JOIN   (
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   ds = '${bizdate}'
                AND     source = 'lgbm'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t12
ON      t12.store_code = t10.store_code
AND     t12.dish_unicode = t11.dish_unicode
GROUP BY t10.store_code
         ,t10.area_city_id
         ,t10.pro_id
         ,t10.day_of_week
         ,t10.dish_unicode
         ,t10.dish_type_children_code
         --,t10.jb_sale_quantity 
         --,t11.dish_unicode
         ,t12.forecast_date 
         --,t12.forecast_qty
) t13
LEFT JOIN 
(
--如果该店下边没有，则找到该城市下的B类预测值
SELECT 
t14.store_code
,t14.dish_type_children_code
,t14.dish_unicode
,t14.dish_name
,t14.is_abc
,t15.area_city_id
FROM 
(
SELECT  store_code
        ,store_name
        ,dish_type_children_code
        ,dish_unicode
        ,dish_name
        ,is_abc
        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
--AND store_code = '100526'--
) t14
LEFT JOIN 
(
SELECT  store_code
        ,store_name
        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
        ,area_city_name
        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
        ,store_type
FROM    cmdm.dim_pub_store_basic --门店汇聚表
WHERE   ds = '${bizdate}'
--AND store_code = '105856'--
) t15
ON t14.store_code = t15.store_code
LEFT JOIN 
(
SELECT
        store_code
        ,dish_unicode
        ,is_sale
        ,is_delete
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds = ${bizdate}
--AND  store_code = '105856' AND dish_type_children_code = '20016'--
) t16
ON t16.store_code = t14.store_code
AND t16.dish_unicode = t14.dish_unicode
WHERE is_sale = 'Y' AND is_delete = 'N'
AND  area_city_id IS NOT NULL 
AND is_abc = 'B'
AND t15.store_type = '大陆'
--AND area_city_id = '360900' AND dish_type_children_code = '1301' --
) t17
ON t17.area_city_id = t13.area_city_id
AND t17.dish_type_children_code = t13.dish_type_children_code
LEFT JOIN  
(
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   ds = '${bizdate}'
                AND     source = 'lgbm'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t18
ON      t18.store_code = t17.store_code
AND     t18.dish_unicode = t17.dish_unicode
GROUP BY t13.store_code
        ,t13.area_city_id
        ,t13.pro_id
        ,t13.day_of_week
        ,t13.dish_unicode
        ,t13.dish_type_children_code
        ,t18.forecast_date
) b
ON 
b.store_code = a.store_code
AND 
b.dish_unicode = a.dish_unicode
WHERE a.forecast_date is NULL 
OR a.forecast_date = b.forecast_date
) c   
WHERE c.store_code != '105856';







































SELECT 
store_code   
,dish_unicode
,dish_type_children_code
,NVL(forecast_date,forecast_date_2) AS  forecast_date
,NVL(average_sales,average_sales_city) AS  forecast_ratio
,'' AS  calc_log
,CONCAT('type_model_','${bizdate}','.pkl') AS  version
FROM 
(
SELECT 
         a.store_code
        ,a.area_city_id
        ,a.pro_id
        ,a.day_of_week
        ,a.dish_unicode
        ,a.dish_type_children_code
        ,a.jb_sale_quantity
        ,a.forecast_date
        ,a.average_sales
        ,a.median_sales
        ,b.forecast_date AS forecast_date_2
        ,b.average_sales_city  
        ,b.median_sales_city
FROM 
(
SELECT  t10.store_code
        ,t10.area_city_id
        ,t10.pro_id
        ,t10.day_of_week
        ,t10.dish_unicode
        ,t10.dish_type_children_code
        ,t10.jb_sale_quantity
        --,t11.dish_unicode--
        ,t12.forecast_date
        --,t12.forecast_ratio--
        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
        ,MEDIAN(t12.forecast_ratio) AS median_sales
FROM    (
            SELECT  t1.store_code
                    ,t6.area_city_id
                    ,t6.pro_id
                    ,day_of_week
                    ,short_code AS dish_unicode
                    ,t5.dish_type_code AS dish_type_children_code
                    ,t5.dish_type_name AS dish_type_children_name
                    ,sx_effect_time --预计要卖的时间
                    --,mdm_dish_id --
                    ,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
            FROM    (
                        SELECT  dish_code
                                ,shop_id
                                ,sx_effect_time --预计要卖的时间
                        FROM    alg_prd.dws_new_dish_shelve_df --新品上架表
                        WHERE   ds = '${bizdate}'
                        --AND     TO_CHAR(sx_effect_time,'yyyymmdd') = '${bizdate}' --昨天生效的，最新生效的
                        AND     market_foreign = 0 --国内
                        AND     sx_effect_time IS NOT NULL --找到新品上市中要上架的
                        ORDER BY sx_create_time DESC
                    ) t0 
            --关联菜品维表用shop_id=pos_store_id转换得到store_code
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
                                    ,dish_id --关联product_id产品基本信息ID
                            FROM    udi.src_ipms_wf_dish_common_norm_df --产品规格配置表关联表
                            WHERE   ds = '${bizdate}'
                            AND     dr = 0
                        ) t3
            ON      t3.unique_code = t0.dish_code
            AND     t3.dish_id = t2.product_id
            LEFT JOIN   (
                            --为了找type
                            SELECT  dish_type_relate_id
                                    ,shop_id
                                    ,dish_code
                            FROM    udi.ods_ipms_pro_dish_df --菜品表
                            WHERE   ds = '${bizdate}'
                        ) t4
            ON      t4.dish_code = t0.dish_code
            AND     t4.shop_id = t0.shop_id
            LEFT JOIN   (
                            --找type
                            SELECT  relate_id
                                    ,CASE   WHEN dish_type_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
                                            WHEN dish_type_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
                                            WHEN dish_type_name = '饮料' THEN '1301'
                                            ELSE dish_type_code
                                    END AS dish_type_code
                                    ,            case 
                                    when dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
                                    when dish_type_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                                    when dish_type_name = '饮料' then '饮料' 
                                    else dish_type_name 
                                    end as dish_type_name
                            FROM    udi.ods_pcm_pro_dish_type_df --菜品类别表
                            WHERE   ds = '${bizdate}'
                        ) t5
            ON      t5.relate_id = t4.dish_type_relate_id
            LEFT JOIN   (
                            SELECT  store_code
                                    ,store_name
                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
                                    ,store_type
                            FROM    cmdm.dim_pub_store_basic --门店汇聚表
                            WHERE   ds = '${bizdate}'
                            --AND store_code = '105856'--
                        ) t6
            ON      t6.store_code = t1.store_code
            LEFT JOIN   (
                            SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                                    ,day_of_week
                            FROM    cmdm.dim_date_ya --日期表
                        ) t7
            ON      t7.ds = TO_CHAR(t0.sx_effect_time,'yyyymmdd') 
            --菜品维度表，局部新品，找到今日上新其他店卖的菜品，但找不到相关数据
            LEFT JOIN   (
                            SELECT  mdm_dish_id
                                    ,store_code
                                    ,dish_unicode
                            FROM    cmdm.dim_itm_dish
                            WHERE   ds = '${bizdate}' --菜品维表
                            --AND ds >= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd')
                            AND     is_delete = 'N'
                            AND     is_sale = 'Y'
                        ) t8
            ON      t8.dish_unicode = t3.unique_code  --接口
            LEFT JOIN   (
                            SELECT  dish_connect_stan_id
                                    ,CAST(SUM(pay_quantity) AS BIGINT) sale_quantity
                                    ,ds
                            FROM    (
                                        SELECT  dish_connect_stan_id
                                                ,pay_quantity
                                                ,ds
                                        FROM    edw_prd.dws_trd_dish_sale_shop_di --商品销量
                                        WHERE   ds = '${bizdate}'
                                    ) 
                            GROUP BY dish_connect_stan_id
                                     ,ds
                        ) t9
            ON      t9.dish_connect_stan_id = t8.mdm_dish_id
            GROUP BY t1.store_code
                     ,t6.area_city_id
                     ,t6.pro_id
                     ,day_of_week
                     ,short_code --AS dish_unicode
                     ,t5.dish_type_code --AS dish_type_children_code
                     ,t5.dish_type_name
                     ,sx_effect_time --预计要卖的时间
            HAVING  (dish_type_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
            OR dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
        ) t10 
--拿相同品类下边的销量，ABC品数据，用模型跑出的预测数据作为源数据，关联菜品维度表确认下当天为Y/N
LEFT JOIN   (
                SELECT 
                a.store_code
                        ,a.dish_type_children_code
                        ,a.dish_unicode
                        ,a.dish_name
                        ,a.is_abc
                FROM 
                (
                SELECT  store_code
                        ,dish_type_children_code
                        ,dish_unicode
                        ,dish_name
                        ,is_abc
                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
                --AND     store_code = '105856' AND dish_type_children_code = '0301'--
                ) a 
                LEFT JOIN 
                (
                SELECT
                        store_code
                        ,dish_unicode
                        ,is_sale
                        ,is_delete
                FROM    cmdm.dim_itm_dish --菜品维表
                WHERE   ds = ${bizdate}
                --AND  store_code = '105856' AND dish_type_children_code = '20016'--
                ) b
                ON b.store_code = a.store_code
                AND b.dish_unicode = a.dish_unicode
                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
                AND is_sale = 'Y' AND is_delete = 'N'
                --AND   a.store_code = '105856' AND a.dish_type_children_code = '0301'  
            ) t11
ON      t11.store_code = t10.store_code
AND     t11.dish_type_children_code = t10.dish_type_children_code 
--关联预测数据比例，找相同品类的均值（中位数，B类第一种）
LEFT JOIN   (
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                        ,ds
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   source = 'lgbm'
                --AND     ds = '${bizdate}'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t12
ON      t12.store_code = t10.store_code
AND     t12.dish_unicode = t11.dish_unicode
AND     t12.ds = t10.sx_effect_time
GROUP BY t10.store_code
         ,t10.area_city_id
         ,t10.pro_id
         ,t10.day_of_week
         ,t10.dish_unicode
         ,t10.dish_type_children_code
         ,t10.jb_sale_quantity 
         --,t11.dish_unicode
         ,t12.forecast_date 
         --,t12.forecast_qty
) a
LEFT JOIN 
(
-----------------------------------------------------------------------------找到该城市分类下的销量
SELECT  t13.store_code
        ,t13.area_city_id
        ,t13.pro_id
        ,t13.day_of_week
        ,t13.dish_unicode
        ,t13.dish_type_children_code
        --,t13.jb_sale_quantity
        --,t13.forecast_date
       --,t13.average_sales
        --,t13.median_sales
        --,t17.store_code--
        --,t17.dish_unicode--
        ,t18.forecast_date--
        --,t18.forecast_ratio--
        ,SUM(t18.forecast_ratio) / COUNT(t17.dish_unicode) AS average_sales_city  
        ,MEDIAN(t18.forecast_ratio) AS median_sales_city
FROM 
(
SELECT  t10.store_code
        ,t10.area_city_id
        ,t10.pro_id
        ,t10.day_of_week
        ,t10.dish_unicode
        ,t10.dish_type_children_code
        ,t10.jb_sale_quantity
        --,t11.dish_unicode--
        ,t10.sx_effect_time
        ,t12.forecast_date
        --,t12.forecast_ratio--
        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
        ,MEDIAN(t12.forecast_ratio) AS median_sales
FROM    (
            SELECT  t1.store_code
                    ,t6.area_city_id
                    ,t6.pro_id
                    ,day_of_week
                    ,short_code AS dish_unicode
                    ,t5.dish_type_code AS dish_type_children_code
                    ,t5.dish_type_name AS dish_type_children_name
                    ,sx_effect_time --预计要卖的时间
                    --,mdm_dish_id --
                    ,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
            FROM    (
                        SELECT  dish_code
                                ,shop_id
                                ,sx_effect_time --预计要卖的时间
                        FROM    alg_prd.dws_new_dish_shelve_df --新品上架表
                        WHERE   ds = '${bizdate}'
                        --AND     TO_CHAR(sx_effect_time,'yyyymmdd') = '${bizdate}' --昨天生效的，最新生效的
                        AND     market_foreign = 0 --国内
                        AND     sx_effect_time IS NOT NULL --找到新品上市中要上架的
                        ORDER BY sx_create_time DESC
                    ) t0 
            --关联菜品维表用shop_id=pos_store_id转换得到store_code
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
                                    ,dish_id --关联product_id产品基本信息ID
                            FROM    udi.src_ipms_wf_dish_common_norm_df --产品规格配置表关联表
                            WHERE   ds = '${bizdate}'
                            AND     dr = 0
                        ) t3
            ON      t3.unique_code = t0.dish_code
            AND     t3.dish_id = t2.product_id
            LEFT JOIN   (
                            --为了找type
                            SELECT  dish_type_relate_id
                                    ,shop_id
                                    ,dish_code
                            FROM    udi.ods_ipms_pro_dish_df --菜品表
                            WHERE   ds = '${bizdate}'
                        ) t4
            ON      t4.dish_code = t0.dish_code
            AND     t4.shop_id = t0.shop_id
            LEFT JOIN   (
                            --找type
                            SELECT  relate_id
                                    ,CASE   WHEN dish_type_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
                                            WHEN dish_type_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
                                            WHEN dish_type_name = '饮料' THEN '1301'
                                            ELSE dish_type_code
                                    END AS dish_type_code
                                    ,            case 
                                    when dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
                                    when dish_type_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                                    when dish_type_name = '饮料' then '饮料' 
                                    else dish_type_name 
                                    end as dish_type_name
                            FROM    udi.ods_pcm_pro_dish_type_df --菜品类别表
                            WHERE   ds = '${bizdate}'
                        ) t5
            ON      t5.relate_id = t4.dish_type_relate_id
            LEFT JOIN   (
                            SELECT  store_code
                                    ,store_name
                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
                                    ,store_type
                            FROM    cmdm.dim_pub_store_basic --门店汇聚表
                            WHERE   ds = '${bizdate}'
                            --AND store_code = '105856'--
                        ) t6
            ON      t6.store_code = t1.store_code
            LEFT JOIN   (
                            SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                                    ,day_of_week
                            FROM    cmdm.dim_date_ya --日期表
                        ) t7
            ON      t7.ds = TO_CHAR(t0.sx_effect_time,'yyyymmdd') 
            --菜品维度表，局部新品，找到今日上新其他店卖的菜品，但找不到相关数据，需要校对逻辑
            LEFT JOIN   (
                            SELECT  mdm_dish_id
                                    ,store_code
                                    ,dish_unicode
                            FROM    cmdm.dim_itm_dish
                            WHERE   ds = '${bizdate}' --菜品维表
                            --AND ds >= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd')
                            AND     is_delete = 'N'
                            AND     is_sale = 'Y'
                        ) t8
            ON      t8.dish_unicode = t3.unique_code
            LEFT JOIN   (
                            SELECT  dish_connect_stan_id
                                    ,CAST(SUM(pay_quantity) AS BIGINT) sale_quantity
                                    ,ds
                            FROM    (
                                        SELECT  dish_connect_stan_id
                                                ,pay_quantity
                                                ,ds
                                        FROM    edw_prd.dws_trd_dish_sale_shop_di --商品销量
                                        WHERE   ds = '${bizdate}'
                                    ) 
                            GROUP BY dish_connect_stan_id
                                     ,ds
                        ) t9
            ON      t9.dish_connect_stan_id = t8.mdm_dish_id
            GROUP BY t1.store_code
                     ,t6.area_city_id
                     ,t6.pro_id
                     ,day_of_week
                     ,short_code --AS dish_unicode
                     ,t5.dish_type_code --AS dish_type_children_code
                     ,t5.dish_type_name
                     ,sx_effect_time --预计要卖的时间
            HAVING  (dish_type_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
            OR dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
        ) t10 
--拿相同品类下边的销量，ABC品数据，用模型跑出的预测数据作为源数据，关联菜品维度表确认下当天为Y/N
LEFT JOIN   (
                SELECT 
                a.store_code
                        ,a.dish_type_children_code
                        ,a.dish_unicode
                        ,a.dish_name
                        ,a.is_abc
                FROM 
                (
                SELECT  store_code
                        ,dish_type_children_code
                        ,dish_unicode
                        ,dish_name
                        ,is_abc
                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
                --AND     store_code = '105856' AND dish_type_children_code = '0301'--
                ) a 
                LEFT JOIN 
                (
                SELECT
                        store_code
                        ,dish_unicode
                        ,is_sale
                        ,is_delete
                FROM    cmdm.dim_itm_dish --菜品维表
                WHERE   ds = ${bizdate}
                --AND  store_code = '105856' AND dish_type_children_code = '20016'--
                ) b
                ON b.store_code = a.store_code
                AND b.dish_unicode = a.dish_unicode
                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
                AND is_sale = 'Y' AND is_delete = 'N'
                --AND   a.store_code = '105856' AND a.dish_type_children_code = '0301'  
            ) t11
ON      t11.store_code = t10.store_code
AND     t11.dish_type_children_code = t10.dish_type_children_code 
--关联预测数据比例，找相同品类的均值（中位数，B类第一种）
LEFT JOIN   (
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                        ,ds
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   source = 'lgbm'
                --AND     ds = '${bizdate}'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t12
ON      t12.store_code = t10.store_code
AND     t12.dish_unicode = t11.dish_unicode
AND     t12.ds = t10.sx_effect_time
GROUP BY t10.store_code
         ,t10.area_city_id
         ,t10.pro_id
         ,t10.day_of_week
         ,t10.dish_unicode
         ,t10.dish_type_children_code
         ,t10.jb_sale_quantity 
         --,t11.dish_unicode
         ,t10.sx_effect_time
         ,t12.forecast_date 
         --,t12.forecast_qty
) t13
LEFT JOIN 
(
--如果该店下边没有，则找到该城市下的B类预测值
SELECT 
t14.store_code
,t14.dish_type_children_code
,t14.dish_unicode
,t14.dish_name
,t14.is_abc
,t15.area_city_id
FROM 
(
SELECT  store_code
        ,store_name
        ,dish_type_children_code
        ,dish_unicode
        ,dish_name
        ,is_abc
        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
--AND store_code = '100526'--
) t14
LEFT JOIN 
(
SELECT  store_code
        ,store_name
        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
        ,area_city_name
        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
        ,store_type
FROM    cmdm.dim_pub_store_basic --门店汇聚表
WHERE   ds = '${bizdate}'
--AND store_code = '105856'--
) t15
ON t14.store_code = t15.store_code
LEFT JOIN 
(
SELECT
        store_code
        ,dish_unicode
        ,is_sale
        ,is_delete
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds = ${bizdate}
--AND  store_code = '105856' AND dish_type_children_code = '20016'--
) t16
ON t16.store_code = t14.store_code
AND t16.dish_unicode = t14.dish_unicode
WHERE is_sale = 'Y' AND is_delete = 'N'
AND  area_city_id IS NOT NULL 
AND is_abc = 'B'
AND t15.store_type = '大陆'
) t17
ON t17.area_city_id = t13.area_city_id
AND t17.dish_type_children_code = t13.dish_type_children_code
LEFT JOIN  
(
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                        ,ds
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   source = 'lgbm'
                --AND     ds = '${bizdate}'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t18
ON      t18.store_code = t17.store_code
AND     t18.dish_unicode = t17.dish_unicode
AND     t18.ds = t13.sx_effect_time--有问题
GROUP BY t13.store_code
        ,t13.area_city_id
        ,t13.pro_id
        ,t13.day_of_week
        ,t13.dish_unicode
        ,t13.dish_type_children_code
        ,t18.forecast_date
) b
ON 
b.store_code = a.store_code
AND 
b.dish_unicode = a.dish_unicode
WHERE a.forecast_date is NULL 
OR a.forecast_date = b.forecast_date

) c   
WHERE c.store_code != '105856'
AND C.forecast_date IS NOT NULL ;




















































































------------------------------------------------union方案
SELECT 
store_code
,dish_unicode
,dish_type_children_code
,NVL(forecast_date,forecast_date_2) AS  forecast_date
,NVL(average_sales,average_sales_city) AS  forecast_ratio
,'' AS  calc_log
,CONCAT('type_model_','${bizdate}','.pkl') AS  version
FROM 
(
SELECT 
         a.store_code
        ,a.area_city_id
        ,a.pro_id
        ,a.day_of_week
        ,a.dish_unicode
        ,a.dish_type_children_code
        --,a.jb_sale_quantity
        ,a.forecast_date
        ,a.average_sales
        ,a.median_sales
        ,b.forecast_date AS forecast_date_2
        ,b.average_sales_city  
        ,b.median_sales_city
FROM 
(
SELECT  t10.store_code
        ,t10.area_city_id
        ,t10.pro_id
        ,t10.day_of_week
        ,t10.dish_unicode
        ,t10.dish_type_children_code
        --,t10.jb_sale_quantity
        --,t11.dish_unicode--
        ,t12.forecast_date
        --,t12.forecast_ratio--
        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
        ,MEDIAN(t12.forecast_ratio) AS median_sales
FROM    (
-----------------------------------------------------------------------------------------------------------修改入口
SELECT 
t0.store_code
,t1.area_city_id
,t1.pro_id
,t2.day_of_week
,t0.dish_unicode
,t0.dish_type_children_code
,t0.dish_type_children_name
,t0.sx_effect_time
FROM 
(

SELECT  DECODE(t00.store_code,'None',t01.store_code) AS store_code
        ,t00.dish_unicode
        ,t00.dish_type_children_code
        ,t00.dish_type_children_name
        ,t00.sx_effect_time 
FROM 
(
SELECT  store_code
        ,store_name
        ,area_city_id
        ,pro_id
        ,day_of_week
        ,dish_unicode
        ,CASE   WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
                                            WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
                                            WHEN dish_type_children_name = '饮料' THEN '1301'
                                            ELSE dish_type_children_code
                                    END AS dish_type_children_code
        ,CASE 
                                    when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
                                    when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                                    when dish_type_children_name = '饮料' then '饮料' 
                                    else dish_type_children_name 
                                    end as dish_type_children_name
        ,sx_effect_time --预计要卖的时间
        --,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
FROM 
alg_prd.ods_new_dish_add_df --补录表
WHERE   ds = '${bizdate}'
AND store_name != 'None' 
--AND     sx_effect_time = '${bizdate}' --昨天生效的，最新生效的 
) t00
LEFT JOIN 
(
SELECT  store_code,store_name --,dish_unicode
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds = ${bizdate} 
AND is_sale = 'Y' AND is_delete = 'N'   
GROUP BY store_code,store_name
) t01
ON t01.store_name = t00.store_name

) t0
LEFT JOIN   (
                SELECT  store_code
                        ,store_name
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
                        ,store_type
                FROM    cmdm.dim_pub_store_basic --门店汇聚表
                WHERE   ds = '${bizdate}'
                --AND store_code = '108820'--
            ) t1
ON      t1.store_code = t0.store_code
LEFT JOIN   (
                SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                        ,day_of_week
                FROM    cmdm.dim_date_ya --日期表
            ) t2
ON      t2.ds = t0.sx_effect_time
--------------------------------------------------------------------------------------------------------------------------------------------------------------修改出口
        ) t10 
--拿相同品类下边的销量，ABC品数据
LEFT JOIN   (
                SELECT 
                        a.store_code
                        ,a.dish_type_children_code
                        ,a.dish_unicode
                        ,a.dish_name
                        ,a.is_abc
                FROM 
                (
                SELECT  store_code
                        ,dish_type_children_code
                        ,dish_unicode
                        ,dish_name
                        ,is_abc
                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
                --AND     store_code = '117746' AND dish_type_children_code = '1301'--
                ) a 
                LEFT JOIN 
                (
                SELECT
                        store_code 
                        ,dish_unicode 
                        ,is_sale 
                        ,is_delete
                FROM    cmdm.dim_itm_dish --菜品维表
                WHERE   ds = ${bizdate}
                --AND  store_code = '117746' AND dish_type_children_code = '1301' AND dish_unicode='70007' --
                ) b
                ON b.store_code = a.store_code
                AND b.dish_unicode = a.dish_unicode
                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
                AND is_sale = 'Y' AND is_delete = 'N'
                --AND   a.store_code = '117746' AND a.dish_type_children_code = '1301' AND dish_unicode = '70040'--  
            ) t11
ON      t11.store_code = t10.store_code
AND     t11.dish_type_children_code = t10.dish_type_children_code 
--关联预测数据比例，找相同品类的均值（中位数，B类第一种）
LEFT JOIN   (
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                        ,ds
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   source = 'lgbm'
                --AND     ds = '${bizdate}'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t12
ON      t12.store_code = t10.store_code
AND     t12.dish_unicode = t11.dish_unicode
AND     t12.ds = t10.sx_effect_time --修改
GROUP BY t10.store_code
         ,t10.area_city_id
         ,t10.pro_id
         ,t10.day_of_week
         ,t10.dish_unicode
         ,t10.dish_type_children_code
         --,t10.jb_sale_quantity 
         --,t11.dish_unicode
         ,t12.forecast_date 
         --,t12.forecast_qty
) a
LEFT JOIN 
(
-----------------------------------------------------------------------------找到该城市分类下的销量
SELECT  t13.store_code
        ,t13.area_city_id
        ,t13.pro_id
        ,t13.day_of_week
        ,t13.dish_unicode
        ,t13.dish_type_children_code
        ,t18.forecast_date
        ,SUM(t18.forecast_ratio) / COUNT(t17.dish_unicode) AS average_sales_city  
        ,MEDIAN(t18.forecast_ratio) AS median_sales_city
FROM 
(
SELECT  t10.store_code
        ,t10.area_city_id
        ,t10.pro_id
        ,t10.day_of_week
        ,t10.dish_unicode
        ,t10.dish_type_children_code
        --,t10.jb_sale_quantity
        --,t11.dish_unicode--
        ,t10.sx_effect_time
        ,t12.forecast_date
        --,t12.forecast_ratio--
        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
        ,MEDIAN(t12.forecast_ratio) AS median_sales
FROM    (
-----------------------------------------------------------------------------------------------------------修改入口
SELECT 
t0.store_code
,t1.area_city_id
,t1.pro_id
,t2.day_of_week
,t0.dish_unicode
,t0.dish_type_children_code
,t0.dish_type_children_name
,t0.sx_effect_time
FROM 
(
SELECT  DECODE(t00.store_code,'None',t01.store_code) AS store_code
        ,t00.dish_unicode
        ,t00.dish_type_children_code
        ,t00.dish_type_children_name
        ,t00.sx_effect_time 
FROM 
(
SELECT  store_code
        ,store_name
        ,area_city_id
        ,pro_id
        ,day_of_week
        ,dish_unicode
        ,CASE   WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
                                            WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
                                            WHEN dish_type_children_name = '饮料' THEN '1301'
                                            ELSE dish_type_children_code
                                    END AS dish_type_children_code
        ,CASE 
                                    when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
                                    when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                                    when dish_type_children_name = '饮料' then '饮料' 
                                    else dish_type_children_name 
                                    end as dish_type_children_name
        ,sx_effect_time --预计要卖的时间
        --,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
FROM 
alg_prd.ods_new_dish_add_df --补录表
WHERE   ds = '${bizdate}'
AND store_name != 'None' 
--AND     sx_effect_time = '${bizdate}' --昨天生效的，最新生效的 
) t00
LEFT JOIN 
(
SELECT  store_code,store_name --,dish_unicode
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds = ${bizdate} 
AND is_sale = 'Y' AND is_delete = 'N'   
GROUP BY store_code,store_name
) t01
ON t01.store_name = t00.store_name
) t0
LEFT JOIN   (
                SELECT  store_code
                        ,store_name
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
                        ,store_type
                FROM    cmdm.dim_pub_store_basic --门店汇聚表
                WHERE   ds = '${bizdate}'
                --AND store_code = '108820'--
            ) t1
ON      t1.store_code = t0.store_code
LEFT JOIN   (
                SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                        ,day_of_week
                FROM    cmdm.dim_date_ya --日期表
            ) t2
ON      t2.ds = t0.sx_effect_time
---------------------------------------------------------------------------------------------------------------------------------------------------------------修改出口
        ) t10 
--拿相同品类下边的销量，ABC品数据，用模型跑出的预测数据作为源数据，关联菜品维度表确认下当天为Y/N
LEFT JOIN   (
                SELECT 
                a.store_code
                        ,a.dish_type_children_code
                        ,a.dish_unicode
                        ,a.dish_name
                        ,a.is_abc
                FROM 
                (
                SELECT  store_code
                        ,dish_type_children_code
                        ,dish_unicode
                        ,dish_name
                        ,is_abc
                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
                --AND     store_code = '105856' AND dish_type_children_code = '0301'--
                ) a 
                LEFT JOIN 
                (
                SELECT
                        store_code
                        ,dish_unicode
                        ,is_sale
                        ,is_delete
                FROM    cmdm.dim_itm_dish --菜品维表
                WHERE   ds = ${bizdate}
                --AND  store_code = '105856' AND dish_type_children_code = '20016'--
                ) b
                ON b.store_code = a.store_code
                AND b.dish_unicode = a.dish_unicode
                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
                AND is_sale = 'Y' AND is_delete = 'N'
                --AND   a.store_code = '105856' AND a.dish_type_children_code = '0301'  
            ) t11
ON      t11.store_code = t10.store_code
AND     t11.dish_type_children_code = t10.dish_type_children_code 
--关联预测数据比例，找相同品类的均值（中位数，B类第一种）
LEFT JOIN   (
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                        ,ds
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   source = 'lgbm'
                --AND     ds = '${bizdate}'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t12
ON      t12.store_code = t10.store_code
AND     t12.dish_unicode = t11.dish_unicode
AND     t12.ds = t10.sx_effect_time --修改
GROUP BY t10.store_code
         ,t10.area_city_id
         ,t10.pro_id
         ,t10.day_of_week
         ,t10.dish_unicode
         ,t10.dish_type_children_code
         --,t10.jb_sale_quantity 
         --,t11.dish_unicode
         ,t12.forecast_date 
         ,t10.sx_effect_time
         --,t12.forecast_qty
) t13
LEFT JOIN 
(
--如果该店下边没有，则找到该城市下的B类预测值
SELECT 
t14.store_code
,t14.dish_type_children_code
,t14.dish_unicode
,t14.dish_name
,t14.is_abc
,t15.area_city_id
FROM 
(
SELECT  store_code
        ,store_name
        ,dish_type_children_code
        ,dish_unicode
        ,dish_name
        ,is_abc
        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
--AND store_code = '100526'--
) t14
LEFT JOIN 
(
SELECT  store_code
        ,store_name
        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
        ,area_city_name
        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
        ,store_type
FROM    cmdm.dim_pub_store_basic --门店汇聚表
WHERE   ds = '${bizdate}'
--AND store_code = '105856'--
) t15
ON t14.store_code = t15.store_code
LEFT JOIN 
(
SELECT
        store_code
        ,dish_unicode
        ,is_sale
        ,is_delete
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds = ${bizdate}
--AND  store_code = '105856' AND dish_type_children_code = '20016'--
) t16
ON t16.store_code = t14.store_code
AND t16.dish_unicode = t14.dish_unicode
WHERE is_sale = 'Y' AND is_delete = 'N'
AND  area_city_id IS NOT NULL 
AND is_abc = 'B'
AND t15.store_type = '大陆'
--AND area_city_id = '360900' AND dish_type_children_code = '1301' --
) t17
ON t17.area_city_id = t13.area_city_id
AND t17.dish_type_children_code = t13.dish_type_children_code
LEFT JOIN  
(
                SELECT  store_code
                        ,dish_unicode
                        ,forecast_date
                        ,ABS(forecast_ratio) AS forecast_ratio
                        ,source
                        ,ds
                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
                WHERE   source = 'lgbm'
                --AND     ds = '${bizdate}'
                --AND     store_code = '106727' AND dish_unicode = '71159'
            ) t18
ON      t18.store_code = t17.store_code
AND     t18.dish_unicode = t17.dish_unicode
AND     t18.ds = t13.sx_effect_time --修改
GROUP BY t13.store_code
        ,t13.area_city_id
        ,t13.pro_id
        ,t13.day_of_week
        ,t13.dish_unicode
        ,t13.dish_type_children_code
        ,t18.forecast_date
) b
ON 
b.store_code = a.store_code
AND 
b.dish_unicode = a.dish_unicode
WHERE a.forecast_date is NULL 
OR a.forecast_date = b.forecast_date
) c   
WHERE c.store_code != '105856'
AND c.forecast_date IS NOT NULL 
;










































---------------------第一版
--SELECT 
--store_code   
--,dish_unicode
--,dish_type_children_code
--,NVL(forecast_date,forecast_date_2) AS  forecast_date
--,NVL(average_sales,average_sales_city) AS  forecast_ratio
--,'' AS  calc_log
--,CONCAT('type_model_','${bizdate}','.pkl') AS  version
--FROM 
--(
--SELECT 
--         a.store_code
--        ,a.area_city_id
--        ,a.pro_id
--        ,a.day_of_week
--        ,a.dish_unicode
--        ,a.dish_type_children_code
--        ,a.jb_sale_quantity
--        ,a.forecast_date
--        ,a.average_sales
--        ,a.median_sales
--        ,b.forecast_date AS forecast_date_2
--        ,b.average_sales_city  
--        ,b.median_sales_city
--FROM 
--(
--SELECT  t10.store_code
--        ,t10.area_city_id
--        ,t10.pro_id
--        ,t10.day_of_week
--        ,t10.dish_unicode
--        ,t10.dish_type_children_code
--        ,t10.jb_sale_quantity
--        --,t11.dish_unicode--
--        ,t12.forecast_date
--        --,t12.forecast_ratio--
--        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
--        ,MEDIAN(t12.forecast_ratio) AS median_sales
--FROM    (
--            SELECT  t1.store_code
--                    ,t6.area_city_id
--                    ,t6.pro_id
--                    ,day_of_week
--                    ,short_code AS dish_unicode
--                    ,t5.dish_type_code AS dish_type_children_code
--                    ,t5.dish_type_name AS dish_type_children_name
--                    ,sx_effect_time --预计要卖的时间
--                    --,mdm_dish_id --
--                    ,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
--            FROM    (
--                        SELECT  dish_code
--                                ,shop_id
--                                ,sx_effect_time --预计要卖的时间
--                        FROM    alg_prd.dws_new_dish_shelve_df --新品上架表
--                        WHERE   ds = '${bizdate}'
--                        AND     TO_CHAR(sx_effect_time,'yyyymmdd') = '${bizdate}' --昨天生效的，最新生效的
--                        AND     market_foreign = 0 --国内
--                        AND     sx_effect_time IS NOT NULL --找到新品上市中要上架的
--                        ORDER BY sx_create_time DESC
--                    ) t0 
--            --关联菜品维表用shop_id=pos_store_id转换得到store_code
--            LEFT JOIN   (
--                            SELECT  pos_store_id
--                                    ,store_code
--                            FROM    cmdm.dim_itm_dish --菜品维表
--                            WHERE   ds = ${bizdate}
--                            GROUP BY pos_store_id
--                                     ,store_code
--                        ) t1
--            ON      t0.shop_id = t1.pos_store_id
--            LEFT JOIN   (
--                            SELECT  dish_code
--                                    ,product_id
--                            FROM    udi.src_ipms_wf_dish_report_di --新品表找product_id
--                            WHERE   ds = '${bizdate}'
--                        ) t2
--            ON      t2.dish_code = t0.dish_code
--            LEFT JOIN   (
--                            --找dish_unicode
--                            SELECT  unique_code --为dish_code
--                                    ,short_code --为dish_unicode
--                                    ,dish_id --关联product_id产品基本信息ID
--                            FROM    udi.src_ipms_wf_dish_common_norm_df --产品规格配置表关联表
--                            WHERE   ds = '${bizdate}'
--                            AND     dr = 0
--                        ) t3
--            ON      t3.unique_code = t0.dish_code
--            AND     t3.dish_id = t2.product_id
--            LEFT JOIN   (
--                            --为了找type
--                            SELECT  dish_type_relate_id
--                                    ,shop_id
--                                    ,dish_code
--                            FROM    udi.ods_ipms_pro_dish_df --菜品表
--                            WHERE   ds = '${bizdate}'
--                        ) t4
--            ON      t4.dish_code = t0.dish_code
--            AND     t4.shop_id = t0.shop_id
--            LEFT JOIN   (
--                            --找type
--                            SELECT  relate_id
--                                    ,CASE   WHEN dish_type_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
--                                            WHEN dish_type_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
--                                            WHEN dish_type_name = '饮料' THEN '1301'
--                                            ELSE dish_type_code
--                                    END AS dish_type_code
--                                    ,            case 
--                                    when dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
--                                    when dish_type_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
--                                    when dish_type_name = '饮料' then '饮料' 
--                                    else dish_type_name 
--                                    end as dish_type_name
--                            FROM    udi.ods_pcm_pro_dish_type_df --菜品类别表
--                            WHERE   ds = '${bizdate}'
--                        ) t5
--            ON      t5.relate_id = t4.dish_type_relate_id
--            LEFT JOIN   (
--                            SELECT  store_code
--                                    ,store_name
--                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
--                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
--                                    ,store_type
--                            FROM    cmdm.dim_pub_store_basic --门店汇聚表
--                            WHERE   ds = '${bizdate}'
--                            --AND store_code = '105856'--
--                        ) t6
--            ON      t6.store_code = t1.store_code
--            LEFT JOIN   (
--                            SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
--                                    ,day_of_week
--                            FROM    cmdm.dim_date_ya --日期表
--                        ) t7
--            ON      t7.ds = TO_CHAR(t0.sx_effect_time,'yyyymmdd') 
--            --菜品维度表，局部新品，找到今日上新其他店卖的菜品，但找不到相关数据
--            LEFT JOIN   (
--                            SELECT  mdm_dish_id
--                                    ,store_code
--                                    ,dish_unicode
--                            FROM    cmdm.dim_itm_dish
--                            WHERE   ds = '${bizdate}' --菜品维表
--                            --AND ds >= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd')
--                            AND     is_delete = 'N'
--                            AND     is_sale = 'Y'
--                        ) t8
--            ON      t8.dish_unicode = t3.unique_code  --接口
--            LEFT JOIN   (
--                            SELECT  dish_connect_stan_id
--                                    ,CAST(SUM(pay_quantity) AS BIGINT) sale_quantity
--                                    ,ds
--                            FROM    (
--                                        SELECT  dish_connect_stan_id
--                                                ,pay_quantity
--                                                ,ds
--                                        FROM    edw_prd.dws_trd_dish_sale_shop_di --商品销量
--                                        WHERE   ds = '${bizdate}'
--                                    ) 
--                            GROUP BY dish_connect_stan_id
--                                     ,ds
--                        ) t9
--            ON      t9.dish_connect_stan_id = t8.mdm_dish_id
--            GROUP BY t1.store_code
--                     ,t6.area_city_id
--                     ,t6.pro_id
--                     ,day_of_week
--                     ,short_code --AS dish_unicode
--                     ,t5.dish_type_code --AS dish_type_children_code
--                     ,t5.dish_type_name
--                     ,sx_effect_time --预计要卖的时间
--            HAVING  (dish_type_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
--            OR dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
--        ) t10 
----拿相同品类下边的销量，ABC品数据，用模型跑出的预测数据作为源数据，关联菜品维度表确认下当天为Y/N
--LEFT JOIN   (
--                SELECT 
--                a.store_code
--                        ,a.dish_type_children_code
--                        ,a.dish_unicode
--                        ,a.dish_name
--                        ,a.is_abc
--                FROM 
--                (
--                SELECT  store_code
--                        ,dish_type_children_code
--                        ,dish_unicode
--                        ,dish_name
--                        ,is_abc
--                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
--                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
--                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
--                --AND     store_code = '105856' AND dish_type_children_code = '0301'--
--                ) a 
--                LEFT JOIN 
--                (
--                SELECT
--                        store_code
--                        ,dish_unicode
--                        ,is_sale
--                        ,is_delete
--                FROM    cmdm.dim_itm_dish --菜品维表
--                WHERE   ds = ${bizdate}
--                --AND  store_code = '105856' AND dish_type_children_code = '20016'--
--                ) b
--                ON b.store_code = a.store_code
--                AND b.dish_unicode = a.dish_unicode
--                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
--                AND is_sale = 'Y' AND is_delete = 'N'
--                --AND   a.store_code = '105856' AND a.dish_type_children_code = '0301'  
--            ) t11
--ON      t11.store_code = t10.store_code
--AND     t11.dish_type_children_code = t10.dish_type_children_code 
----关联预测数据比例，找相同品类的均值（中位数，B类第一种）
--LEFT JOIN   (
--                SELECT  store_code
--                        ,dish_unicode
--                        ,forecast_date
--                        ,ABS(forecast_ratio) AS forecast_ratio
--                        ,source
--                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
--                WHERE   ds = '${bizdate}'
--                AND     source = 'lgbm'
--                --AND     store_code = '106727' AND dish_unicode = '71159'
--            ) t12
--ON      t12.store_code = t10.store_code
--AND     t12.dish_unicode = t11.dish_unicode
--GROUP BY t10.store_code
--         ,t10.area_city_id
--         ,t10.pro_id
--         ,t10.day_of_week
--         ,t10.dish_unicode
--         ,t10.dish_type_children_code
--         ,t10.jb_sale_quantity 
--         --,t11.dish_unicode
--         ,t12.forecast_date 
--         --,t12.forecast_qty
--) a
--LEFT JOIN 
--(
-------------------------------------------------------------------------------找到该城市分类下的销量
--SELECT  t13.store_code
--        ,t13.area_city_id
--        ,t13.pro_id
--        ,t13.day_of_week
--        ,t13.dish_unicode
--        ,t13.dish_type_children_code
--        --,t13.jb_sale_quantity
--        --,t13.forecast_date
--       --,t13.average_sales
--        --,t13.median_sales
--        --,t17.store_code--
--        --,t17.dish_unicode--
--        ,t18.forecast_date--
--        --,t18.forecast_ratio--
--        ,SUM(t18.forecast_ratio) / COUNT(t17.dish_unicode) AS average_sales_city  
--        ,MEDIAN(t18.forecast_ratio) AS median_sales_city
--FROM 
--(
--SELECT  t10.store_code
--        ,t10.area_city_id
--        ,t10.pro_id
--        ,t10.day_of_week
--        ,t10.dish_unicode
--        ,t10.dish_type_children_code
--        ,t10.jb_sale_quantity
--        --,t11.dish_unicode--
--        ,t12.forecast_date
--        --,t12.forecast_ratio--
--        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
--        ,MEDIAN(t12.forecast_ratio) AS median_sales
--FROM    (
--            SELECT  t1.store_code
--                    ,t6.area_city_id
--                    ,t6.pro_id
--                    ,day_of_week
--                    ,short_code AS dish_unicode
--                    ,t5.dish_type_code AS dish_type_children_code
--                    ,t5.dish_type_name AS dish_type_children_name
--                    ,sx_effect_time --预计要卖的时间
--                    --,mdm_dish_id --
--                    ,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
--            FROM    (
--                        SELECT  dish_code
--                                ,shop_id
--                                ,sx_effect_time --预计要卖的时间
--                        FROM    alg_prd.dws_new_dish_shelve_df --新品上架表
--                        WHERE   ds = '${bizdate}'
--                        AND     TO_CHAR(sx_effect_time,'yyyymmdd') = '${bizdate}' --昨天生效的，最新生效的
--                        AND     market_foreign = 0 --国内
--                        AND     sx_effect_time IS NOT NULL --找到新品上市中要上架的
--                        ORDER BY sx_create_time DESC
--                    ) t0 
--            --关联菜品维表用shop_id=pos_store_id转换得到store_code
--            LEFT JOIN   (
--                            SELECT  pos_store_id
--                                    ,store_code
--                            FROM    cmdm.dim_itm_dish --菜品维表
--                            WHERE   ds = ${bizdate}
--                            GROUP BY pos_store_id
--                                     ,store_code
--                        ) t1
--            ON      t0.shop_id = t1.pos_store_id
--            LEFT JOIN   (
--                            SELECT  dish_code
--                                    ,product_id
--                            FROM    udi.src_ipms_wf_dish_report_di --新品表找product_id
--                            WHERE   ds = '${bizdate}'
--                        ) t2
--            ON      t2.dish_code = t0.dish_code
--            LEFT JOIN   (
--                            --找dish_unicode
--                            SELECT  unique_code --为dish_code
--                                    ,short_code --为dish_unicode
--                                    ,dish_id --关联product_id产品基本信息ID
--                            FROM    udi.src_ipms_wf_dish_common_norm_df --产品规格配置表关联表
--                            WHERE   ds = '${bizdate}'
--                            AND     dr = 0
--                        ) t3
--            ON      t3.unique_code = t0.dish_code
--            AND     t3.dish_id = t2.product_id
--            LEFT JOIN   (
--                            --为了找type
--                            SELECT  dish_type_relate_id
--                                    ,shop_id
--                                    ,dish_code
--                            FROM    udi.ods_ipms_pro_dish_df --菜品表
--                            WHERE   ds = '${bizdate}'
--                        ) t4
--            ON      t4.dish_code = t0.dish_code
--            AND     t4.shop_id = t0.shop_id
--            LEFT JOIN   (
--                            --找type
--                            SELECT  relate_id
--                                    ,CASE   WHEN dish_type_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
--                                            WHEN dish_type_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
--                                            WHEN dish_type_name = '饮料' THEN '1301'
--                                            ELSE dish_type_code
--                                    END AS dish_type_code
--                                    ,            case 
--                                    when dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
--                                    when dish_type_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
--                                    when dish_type_name = '饮料' then '饮料' 
--                                    else dish_type_name 
--                                    end as dish_type_name
--                            FROM    udi.ods_pcm_pro_dish_type_df --菜品类别表
--                            WHERE   ds = '${bizdate}'
--                        ) t5
--            ON      t5.relate_id = t4.dish_type_relate_id
--            LEFT JOIN   (
--                            SELECT  store_code
--                                    ,store_name
--                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
--                                    ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
--                                    ,store_type
--                            FROM    cmdm.dim_pub_store_basic --门店汇聚表
--                            WHERE   ds = '${bizdate}'
--                            --AND store_code = '105856'--
--                        ) t6
--            ON      t6.store_code = t1.store_code
--            LEFT JOIN   (
--                            SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
--                                    ,day_of_week
--                            FROM    cmdm.dim_date_ya --日期表
--                        ) t7
--            ON      t7.ds = TO_CHAR(t0.sx_effect_time,'yyyymmdd') 
--            --菜品维度表，局部新品，找到今日上新其他店卖的菜品，但找不到相关数据，需要校对逻辑
--            LEFT JOIN   (
--                            SELECT  mdm_dish_id
--                                    ,store_code
--                                    ,dish_unicode
--                            FROM    cmdm.dim_itm_dish
--                            WHERE   ds = '${bizdate}' --菜品维表
--                            --AND ds >= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd')
--                            AND     is_delete = 'N'
--                            AND     is_sale = 'Y'
--                        ) t8
--            ON      t8.dish_unicode = t3.unique_code
--            LEFT JOIN   (
--                            SELECT  dish_connect_stan_id
--                                    ,CAST(SUM(pay_quantity) AS BIGINT) sale_quantity
--                                    ,ds
--                            FROM    (
--                                        SELECT  dish_connect_stan_id
--                                                ,pay_quantity
--                                                ,ds
--                                        FROM    edw_prd.dws_trd_dish_sale_shop_di --商品销量
--                                        WHERE   ds = '${bizdate}'
--                                    ) 
--                            GROUP BY dish_connect_stan_id
--                                     ,ds
--                        ) t9
--            ON      t9.dish_connect_stan_id = t8.mdm_dish_id
--            GROUP BY t1.store_code
--                     ,t6.area_city_id
--                     ,t6.pro_id
--                     ,day_of_week
--                     ,short_code --AS dish_unicode
--                     ,t5.dish_type_code --AS dish_type_children_code
--                     ,t5.dish_type_name
--                     ,sx_effect_time --预计要卖的时间
--            HAVING  (dish_type_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
--            OR dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
--        ) t10 
----拿相同品类下边的销量，ABC品数据，用模型跑出的预测数据作为源数据，关联菜品维度表确认下当天为Y/N
--LEFT JOIN   (
--                SELECT 
--                a.store_code
--                        ,a.dish_type_children_code
--                        ,a.dish_unicode
--                        ,a.dish_name
--                        ,a.is_abc
--                FROM 
--                (
--                SELECT  store_code
--                        ,dish_type_children_code
--                        ,dish_unicode
--                        ,dish_name
--                        ,is_abc
--                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
--                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
--                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
--                --AND     store_code = '105856' AND dish_type_children_code = '0301'--
--                ) a 
--                LEFT JOIN 
--                (
--                SELECT
--                        store_code
--                        ,dish_unicode
--                        ,is_sale
--                        ,is_delete
--                FROM    cmdm.dim_itm_dish --菜品维表
--                WHERE   ds = ${bizdate}
--                --AND  store_code = '105856' AND dish_type_children_code = '20016'--
--                ) b
--                ON b.store_code = a.store_code
--                AND b.dish_unicode = a.dish_unicode
--                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
--                AND is_sale = 'Y' AND is_delete = 'N'
--                --AND   a.store_code = '105856' AND a.dish_type_children_code = '0301'  
--            ) t11
--ON      t11.store_code = t10.store_code
--AND     t11.dish_type_children_code = t10.dish_type_children_code 
----关联预测数据比例，找相同品类的均值（中位数，B类第一种）
--LEFT JOIN   (
--                SELECT  store_code
--                        ,dish_unicode
--                        ,forecast_date
--                        ,ABS(forecast_ratio) AS forecast_ratio
--                        ,source
--                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
--                WHERE   ds = '${bizdate}'
--                AND     source = 'lgbm'
--                --AND     store_code = '106727' AND dish_unicode = '71159'
--            ) t12
--ON      t12.store_code = t10.store_code
--AND     t12.dish_unicode = t11.dish_unicode
--GROUP BY t10.store_code
--         ,t10.area_city_id
--         ,t10.pro_id
--         ,t10.day_of_week
--         ,t10.dish_unicode
--         ,t10.dish_type_children_code
--         ,t10.jb_sale_quantity 
--         --,t11.dish_unicode
--         ,t12.forecast_date 
--         --,t12.forecast_qty
--) t13
--LEFT JOIN 
--(
----如果该店下边没有，则找到该城市下的B类预测值
--SELECT 
--t14.store_code
--,t14.dish_type_children_code
--,t14.dish_unicode
--,t14.dish_name
--,t14.is_abc
--,t15.area_city_id
--FROM 
--(
--SELECT  store_code
--        ,store_name
--        ,dish_type_children_code
--        ,dish_unicode
--        ,dish_name
--        ,is_abc
--        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
--FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
--WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
----AND store_code = '100526'--
--) t14
--LEFT JOIN 
--(
--SELECT  store_code
--        ,store_name
--        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
--        ,area_city_name
--        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
--        ,store_type
--FROM    cmdm.dim_pub_store_basic --门店汇聚表
--WHERE   ds = '${bizdate}'
----AND store_code = '105856'--
--) t15
--ON t14.store_code = t15.store_code
--LEFT JOIN 
--(
--SELECT
--        store_code
--        ,dish_unicode
--        ,is_sale
--        ,is_delete
--FROM    cmdm.dim_itm_dish --菜品维表
--WHERE   ds = ${bizdate}
----AND  store_code = '105856' AND dish_type_children_code = '20016'--
--) t16
--ON t16.store_code = t14.store_code
--AND t16.dish_unicode = t14.dish_unicode
--WHERE is_sale = 'Y' AND is_delete = 'N'
--AND  area_city_id IS NOT NULL 
--AND is_abc = 'B'
--AND t15.store_type = '大陆'
--) t17
--ON t17.area_city_id = t13.area_city_id
--AND t17.dish_type_children_code = t13.dish_type_children_code
--LEFT JOIN  
--(
--                SELECT  store_code
--                        ,dish_unicode
--                        ,forecast_date
--                        ,ABS(forecast_ratio) AS forecast_ratio
--                        ,source
--                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
--                WHERE   ds = '${bizdate}'
--                AND     source = 'lgbm'
--                --AND     store_code = '106727' AND dish_unicode = '71159'
--            ) t18
--ON      t18.store_code = t17.store_code
--AND     t18.dish_unicode = t17.dish_unicode
----AND     t18.forecast_date = t13.forecast_date--有问题
--GROUP BY t13.store_code
--        ,t13.area_city_id
--        ,t13.pro_id
--        ,t13.day_of_week
--        ,t13.dish_unicode
--        ,t13.dish_type_children_code
--        ,t18.forecast_date
--) b
--ON 
--b.store_code = a.store_code
--AND 
--b.dish_unicode = a.dish_unicode
--WHERE a.forecast_date is NULL 
--OR a.forecast_date = b.forecast_date
--
--) c   
--WHERE c.store_code != '105856'
--------------------------------------------------union方案原版
--SELECT 
--store_code
--,dish_unicode
--,dish_type_children_code
--,NVL(forecast_date,forecast_date_2) AS  forecast_date
--,NVL(average_sales,average_sales_city) AS  forecast_ratio
--,'' AS  calc_log
--,CONCAT('type_model_','${bizdate}','.pkl') AS  version
--FROM 
--(
--SELECT 
--         a.store_code
--        ,a.area_city_id
--        ,a.pro_id
--        ,a.day_of_week
--        ,a.dish_unicode
--        ,a.dish_type_children_code
--        --,a.jb_sale_quantity
--        ,a.forecast_date
--        ,a.average_sales
--        ,a.median_sales
--        ,b.forecast_date AS forecast_date_2
--        ,b.average_sales_city  
--        ,b.median_sales_city
--FROM 
--(
--SELECT  t10.store_code
--        ,t10.area_city_id
--        ,t10.pro_id
--        ,t10.day_of_week
--        ,t10.dish_unicode
--        ,t10.dish_type_children_code
--        --,t10.jb_sale_quantity
--        --,t11.dish_unicode--
--        ,t12.forecast_date
--        --,t12.forecast_ratio--
--        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
--        ,MEDIAN(t12.forecast_ratio) AS median_sales
--FROM    (
-------------------------------------------------------------------------------------------------------------修改入口
--SELECT 
--t0.store_code
--,t1.area_city_id
--,t1.pro_id
--,t2.day_of_week
--,t0.dish_unicode
--,t0.dish_type_children_code
--,t0.dish_type_children_name
--,t0.sx_effect_time
--FROM 
--(
--
--SELECT  DECODE(t00.store_code,'None',t01.store_code) AS store_code
--        ,t00.dish_unicode
--        ,t00.dish_type_children_code
--        ,t00.dish_type_children_name
--        ,t00.sx_effect_time 
--FROM 
--(
--SELECT  store_code
--        ,store_name
--        ,area_city_id
--        ,pro_id
--        ,day_of_week
--        ,dish_unicode
--        ,CASE   WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
--                                            WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
--                                            WHEN dish_type_children_name = '饮料' THEN '1301'
--                                            ELSE dish_type_children_code
--                                    END AS dish_type_children_code
--        ,CASE 
--                                    when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
--                                    when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
--                                    when dish_type_children_name = '饮料' then '饮料' 
--                                    else dish_type_children_name 
--                                    end as dish_type_children_name
--        ,sx_effect_time --预计要卖的时间
--        --,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
--FROM 
--alg_prd.ods_new_dish_add_df --补录表
--WHERE   ds = '${bizdate}'
--AND store_name != 'None' 
----AND     sx_effect_time = '${bizdate}' --昨天生效的，最新生效的 
--) t00
--LEFT JOIN 
--(
--SELECT  store_code,store_name --,dish_unicode
--FROM    cmdm.dim_itm_dish --菜品维表
--WHERE   ds = ${bizdate} 
--AND is_sale = 'Y' AND is_delete = 'N'   
--GROUP BY store_code,store_name
--) t01
--ON t01.store_name = t00.store_name
--
--) t0
--LEFT JOIN   (
--                SELECT  store_code
--                        ,store_name
--                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
--                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
--                        ,store_type
--                FROM    cmdm.dim_pub_store_basic --门店汇聚表
--                WHERE   ds = '${bizdate}'
--                --AND store_code = '108820'--
--            ) t1
--ON      t1.store_code = t0.store_code
--LEFT JOIN   (
--                SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
--                        ,day_of_week
--                FROM    cmdm.dim_date_ya --日期表
--            ) t2
--ON      t2.ds = t0.sx_effect_time
----------------------------------------------------------------------------------------------------------------------------------------------------------------修改出口
--        ) t10 
----拿相同品类下边的销量，ABC品数据，用模型跑出的预测数据作为源数据，关联菜品维度表确认下当天为Y/N
--LEFT JOIN   (
--                SELECT 
--                a.store_code
--                        ,a.dish_type_children_code
--                        ,a.dish_unicode
--                        ,a.dish_name
--                        ,a.is_abc
--                FROM 
--                (
--                SELECT  store_code
--                        ,dish_type_children_code
--                        ,dish_unicode
--                        ,dish_name
--                        ,is_abc
--                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
--                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
--                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
--                --AND     store_code = '106288' AND dish_type_children_code = '1301'--
--                ) a 
--                LEFT JOIN 
--                (
--                SELECT
--                        store_code
--                        ,dish_unicode
--                        ,is_sale
--                        ,is_delete
--                FROM    cmdm.dim_itm_dish --菜品维表
--                WHERE   ds = ${bizdate}
--                --AND  store_code = '105856' AND dish_type_children_code = '20016'--
--                ) b
--                ON b.store_code = a.store_code
--                AND b.dish_unicode = a.dish_unicode
--                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
--                AND is_sale = 'Y' AND is_delete = 'N'
--                --AND   a.store_code = '105856' AND a.dish_type_children_code = '0301'  
--            ) t11
--ON      t11.store_code = t10.store_code
--AND     t11.dish_type_children_code = t10.dish_type_children_code 
----关联预测数据比例，找相同品类的均值（中位数，B类第一种）
--LEFT JOIN   (
--                SELECT  store_code
--                        ,dish_unicode
--                        ,forecast_date
--                        ,ABS(forecast_ratio) AS forecast_ratio
--                        ,source
--                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
--                WHERE   ds = '${bizdate}'
--                AND     source = 'lgbm'
--                --AND     store_code = '106727' AND dish_unicode = '71159'
--            ) t12
--ON      t12.store_code = t10.store_code
--AND     t12.dish_unicode = t11.dish_unicode
--GROUP BY t10.store_code
--         ,t10.area_city_id
--         ,t10.pro_id
--         ,t10.day_of_week
--         ,t10.dish_unicode
--         ,t10.dish_type_children_code
--         --,t10.jb_sale_quantity 
--         --,t11.dish_unicode
--         ,t12.forecast_date 
--         --,t12.forecast_qty
--) a
--LEFT JOIN 
--(
-------------------------------------------------------------------------------找到该城市分类下的销量
--SELECT  t13.store_code
--        ,t13.area_city_id
--        ,t13.pro_id
--        ,t13.day_of_week
--        ,t13.dish_unicode
--        ,t13.dish_type_children_code
--        ,t18.forecast_date
--        ,SUM(t18.forecast_ratio) / COUNT(t17.dish_unicode) AS average_sales_city  
--        ,MEDIAN(t18.forecast_ratio) AS median_sales_city
--FROM 
--(
--SELECT  t10.store_code
--        ,t10.area_city_id
--        ,t10.pro_id
--        ,t10.day_of_week
--        ,t10.dish_unicode
--        ,t10.dish_type_children_code
--        --,t10.jb_sale_quantity
--        --,t11.dish_unicode--
--        ,t12.forecast_date
--        --,t12.forecast_ratio--
--        ,SUM(t12.forecast_ratio) / COUNT(t11.dish_unicode) AS average_sales
--        ,MEDIAN(t12.forecast_ratio) AS median_sales
--FROM    (
-------------------------------------------------------------------------------------------------------------修改入口
--SELECT 
--t0.store_code
--,t1.area_city_id
--,t1.pro_id
--,t2.day_of_week
--,t0.dish_unicode
--,t0.dish_type_children_code
--,t0.dish_type_children_name
--,t0.sx_effect_time
--FROM 
--(
--
--SELECT  DECODE(t00.store_code,'None',t01.store_code) AS store_code
--        ,t00.dish_unicode
--        ,t00.dish_type_children_code
--        ,t00.dish_type_children_name
--        ,t00.sx_effect_time 
--FROM 
--(
--SELECT  store_code
--        ,store_name
--        ,area_city_id
--        ,pro_id
--        ,day_of_week
--        ,dish_unicode
--        ,CASE   WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '4567'
--                                            WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '19999'
--                                            WHEN dish_type_children_name = '饮料' THEN '1301'
--                                            ELSE dish_type_children_code
--                                    END AS dish_type_children_code
--        ,CASE 
--                                    when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
--                                    when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
--                                    when dish_type_children_name = '饮料' then '饮料' 
--                                    else dish_type_children_name 
--                                    end as dish_type_children_name
--        ,sx_effect_time --预计要卖的时间
--        --,SUM(t9.sale_quantity) / COUNT(t9.dish_connect_stan_id) AS jb_sale_quantity
--FROM 
--alg_prd.ods_new_dish_add_df --补录表
--WHERE   ds = '${bizdate}'
--AND store_name != 'None' 
----AND     sx_effect_time = '${bizdate}' --昨天生效的，最新生效的 
--) t00
--LEFT JOIN 
--(
--SELECT  store_code,store_name --,dish_unicode
--FROM    cmdm.dim_itm_dish --菜品维表
--WHERE   ds = ${bizdate} 
--AND is_sale = 'Y' AND is_delete = 'N'   
--GROUP BY store_code,store_name
--) t01
--ON t01.store_name = t00.store_name
--
--) t0
--LEFT JOIN   (
--                SELECT  store_code
--                        ,store_name
--                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
--                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
--                        ,store_type
--                FROM    cmdm.dim_pub_store_basic --门店汇聚表
--                WHERE   ds = '${bizdate}'
--                --AND store_code = '108820'--
--            ) t1
--ON      t1.store_code = t0.store_code
--LEFT JOIN   (
--                SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
--                        ,day_of_week
--                FROM    cmdm.dim_date_ya --日期表
--            ) t2
--ON      t2.ds = t0.sx_effect_time
-----------------------------------------------------------------------------------------------------------------------------------------------------------------修改出口
--        ) t10 
----拿相同品类下边的销量，ABC品数据，用模型跑出的预测数据作为源数据，关联菜品维度表确认下当天为Y/N
--LEFT JOIN   (
--                SELECT 
--                a.store_code
--                        ,a.dish_type_children_code
--                        ,a.dish_unicode
--                        ,a.dish_name
--                        ,a.is_abc
--                FROM 
--                (
--                SELECT  store_code
--                        ,dish_type_children_code
--                        ,dish_unicode
--                        ,dish_name
--                        ,is_abc
--                        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
--                FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
--                WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
--                --AND     store_code = '105856' AND dish_type_children_code = '0301'--
--                ) a 
--                LEFT JOIN 
--                (
--                SELECT
--                        store_code
--                        ,dish_unicode
--                        ,is_sale
--                        ,is_delete
--                FROM    cmdm.dim_itm_dish --菜品维表
--                WHERE   ds = ${bizdate}
--                --AND  store_code = '105856' AND dish_type_children_code = '20016'--
--                ) b
--                ON b.store_code = a.store_code
--                AND b.dish_unicode = a.dish_unicode
--                WHERE is_abc = 'B' --(is_abc = 'B' OR new_is_abc = 'C1') 
--                AND is_sale = 'Y' AND is_delete = 'N'
--                --AND   a.store_code = '105856' AND a.dish_type_children_code = '0301'  
--            ) t11
--ON      t11.store_code = t10.store_code
--AND     t11.dish_type_children_code = t10.dish_type_children_code 
----关联预测数据比例，找相同品类的均值（中位数，B类第一种）
--LEFT JOIN   (
--                SELECT  store_code
--                        ,dish_unicode
--                        ,forecast_date
--                        ,ABS(forecast_ratio) AS forecast_ratio
--                        ,source
--                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
--                WHERE   ds = '${bizdate}'
--                AND     source = 'lgbm'
--                --AND     store_code = '106727' AND dish_unicode = '71159'
--            ) t12
--ON      t12.store_code = t10.store_code
--AND     t12.dish_unicode = t11.dish_unicode
--GROUP BY t10.store_code
--         ,t10.area_city_id
--         ,t10.pro_id
--         ,t10.day_of_week
--         ,t10.dish_unicode
--         ,t10.dish_type_children_code
--         --,t10.jb_sale_quantity 
--         --,t11.dish_unicode
--         ,t12.forecast_date 
--         --,t12.forecast_qty
--) t13
--LEFT JOIN 
--(
----如果该店下边没有，则找到该城市下的B类预测值
--SELECT 
--t14.store_code
--,t14.dish_type_children_code
--,t14.dish_unicode
--,t14.dish_name
--,t14.is_abc
--,t15.area_city_id
--FROM 
--(
--SELECT  store_code
--        ,store_name
--        ,dish_type_children_code
--        ,dish_unicode
--        ,dish_name
--        ,is_abc
--        --,CONCAT(is_abc,ROW_NUMBER()OVER (PARTITION BY store_code,dish_type_children_code,is_abc ORDER BY sale_quantity)) AS new_is_abc
--FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
--WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
----AND store_code = '100526'--
--) t14
--LEFT JOIN 
--(
--SELECT  store_code
--        ,store_name
--        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
--        ,area_city_name
--        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
--        ,store_type
--FROM    cmdm.dim_pub_store_basic --门店汇聚表
--WHERE   ds = '${bizdate}'
----AND store_code = '105856'--
--) t15
--ON t14.store_code = t15.store_code
--LEFT JOIN 
--(
--SELECT
--        store_code
--        ,dish_unicode
--        ,is_sale
--        ,is_delete
--FROM    cmdm.dim_itm_dish --菜品维表
--WHERE   ds = ${bizdate}
----AND  store_code = '105856' AND dish_type_children_code = '20016'--
--) t16
--ON t16.store_code = t14.store_code
--AND t16.dish_unicode = t14.dish_unicode
--WHERE is_sale = 'Y' AND is_delete = 'N'
--AND  area_city_id IS NOT NULL 
--AND is_abc = 'B'
--AND t15.store_type = '大陆'
----AND area_city_id = '360900' AND dish_type_children_code = '1301' --
--) t17
--ON t17.area_city_id = t13.area_city_id
--AND t17.dish_type_children_code = t13.dish_type_children_code
--LEFT JOIN  
--(
--                SELECT  store_code
--                        ,dish_unicode
--                        ,forecast_date
--                        ,ABS(forecast_ratio) AS forecast_ratio
--                        ,source
--                FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di  --菜品销量占比预测结果(算法)
--                WHERE   ds = '${bizdate}'
--                AND     source = 'lgbm'
--                --AND     store_code = '106727' AND dish_unicode = '71159'
--            ) t18
--ON      t18.store_code = t17.store_code
--AND     t18.dish_unicode = t17.dish_unicode
--GROUP BY t13.store_code
--        ,t13.area_city_id
--        ,t13.pro_id
--        ,t13.day_of_week
--        ,t13.dish_unicode
--        ,t13.dish_type_children_code
--        ,t18.forecast_date
--) b
--ON 
--b.store_code = a.store_code
--AND 
--b.dish_unicode = a.dish_unicode
--WHERE a.forecast_date is NULL 
--OR a.forecast_date = b.forecast_date
--) c   
--WHERE c.store_code != '105856';

