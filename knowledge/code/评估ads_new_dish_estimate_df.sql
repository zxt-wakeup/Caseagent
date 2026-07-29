--odps sql 
--********************************************************************--
--创建时间:2023-04-13 09:58:14
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--查询新品
SELECT 
*
FROM 
alg_prd.dwd_forecast_dish_sale_ratio_model_di 
WHERE 
ds <= '${bizdate}'
AND 
source='lgbm_new_dish'
WHERE 
store_code = 





WITH X AS (
--6.0合并-新品预测
SELECT 
a.store_code   
,a.dish_unicode
--,a.dish_type_children_code
,a.fq_ds
,a.report_submit_time
,a.sx_effect_time
,NVL(a.forecast_date,b.forecast_date) AS  forecast_date
,NVL(a.average_sales,b.average_sales) AS  forecast_ratio
--,'' AS  calc_log
--,CONCAT('type_model_','${bizdate}','.pkl') AS  version
FROM 
(
--4.0拿该店下的同类B品的预测值
SELECT 
t8.store_code
,t8.area_city_id
,t8.pro_id
,t8.day_of_week
,t8.dish_unicode
,t8.dish_type_children_code
,t8.fq_ds
,t8.report_submit_time 
,t8.sx_effect_time
,t10.forecast_date 
,SUM(t10.forecast_ratio) / COUNT(t9.dish_unicode) AS average_sales
,MEDIAN(t10.forecast_ratio) AS median_sales
FROM 
(
--1.0上新数据模型---加字段
SELECT 
t1.store_code
,t6.area_city_id
,t6.pro_id
,t7.day_of_week
,t3.short_code AS dish_unicode
,t5.dish_type_code AS dish_type_children_code
,t5.dish_type_name AS dish_type_children_name
,t0.fq_ds
,t0.report_submit_time 
,TO_CHAR(t0.sx_effect_time,'yyyymmdd') AS sx_effect_time --预计要卖的时间
FROM 
(
SELECT  dish_code
        ,shop_id
        ,sx_effect_time --预计要卖的时间
        ,ds AS fq_ds 
        ,TO_CHAR(report_submit_time ,'yyyymmdd') AS report_submit_time
FROM    alg_prd.dws_new_dish_shelve_df --新品上架表
WHERE   ds = '${bizdate}' 
AND     TO_CHAR(sx_effect_time,'yyyymmdd') <= '${bizdate}' --昨天生效的，以及之前最新生效的
AND     market_foreign = 0 --国内
AND     sx_effect_time IS NOT NULL --找到新品上市中要上架的
ORDER BY sx_create_time DESC--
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
        ,dish_id --关联product_id产品基本信息ID
FROM    udi.src_ipms_wf_dish_common_norm_df --产品规格配置表关联表
WHERE   ds = '${bizdate}'
AND     dr = 0
            ) t3
ON      t3.unique_code = t0.dish_code
AND     t3.dish_id = t2.product_id
LEFT JOIN   (
--为了找typeid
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
--找省份和城市编码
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
--找日期
SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
        ,day_of_week
FROM    cmdm.dim_date_ya --日期表
            ) t7
ON      t7.ds = TO_CHAR(t0.sx_effect_time,'yyyymmdd') 
WHERE 
(dish_type_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
OR 
dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
AND t6.store_type = '大陆'
AND t6.area_city_id IS NOT NULL 


UNION 


--1.1补录数据模型
SELECT  t0.store_code
        ,t1.area_city_id
        ,t1.pro_id
        ,t2.day_of_week
        ,t0.dish_unicode
        ,t0.dish_type_children_code
        ,t0.dish_type_children_name
        ,t0.fq_ds
        ,t0.report_submit_time 
        ,t0.sx_effect_time
FROM    (
            SELECT  DECODE(t00.store_code,'None',t01.store_code) AS store_code
                    ,t00.dish_unicode
                    ,t00.dish_type_children_code
                    ,t00.dish_type_children_name
                    ,t00.fq_ds
                    ,t00.report_submit_time 
                    ,t00.sx_effect_time
            FROM    (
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
                                ,CASE   WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '酒水'
                                        WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '锅底类'
                                        WHEN dish_type_children_name = '饮料' THEN '饮料'
                                        ELSE dish_type_children_name
                                END AS dish_type_children_name
                                ,ds AS fq_ds
                                ,'' AS report_submit_time
                                ,sx_effect_time --预计要卖的时间
                        FROM    alg_prd.ods_new_dish_add_df --补录表
                        WHERE   ds = '${bizdate}'
                        AND     sx_effect_time <= '${bizdate}' --昨天生效的，以及之前最新生效的
                        AND     store_name != 'None'
                    ) t00
            LEFT JOIN   (
                            SELECT  store_code
                                    ,store_name --,dish_unicode
                            FROM    cmdm.dim_itm_dish --菜品维表
                            WHERE   ds = ${bizdate}
                            AND     is_sale = 'Y'
                            AND     is_delete = 'N'
                            GROUP BY store_code
                                     ,store_name
                        ) t01
            ON      t01.store_name = t00.store_name
        ) t0
LEFT JOIN   (
                SELECT  store_code
                        ,store_name
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
                        ,store_type
                FROM    cmdm.dim_pub_store_basic --门店汇聚表
                WHERE   ds = '${bizdate}'
            ) t1
ON      t1.store_code = t0.store_code
LEFT JOIN   (
                SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                        ,day_of_week
                FROM    cmdm.dim_date_ya --日期表
            ) t2
ON      t2.ds = t0.sx_effect_time

) t8
LEFT JOIN
--拿该店下的同类B品销量
(
--2.0店维度下B品的dish_unicode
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
FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
AND     is_abc = 'B'
) a 
JOIN 
(
SELECT
        store_code
        ,dish_unicode
        ,is_sale
        ,is_delete
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds = ${bizdate}
AND is_sale = 'Y' AND is_delete = 'N'
AND store_code IS NOT NULL 
AND dish_unicode IS NOT NULL 
GROUP BY store_code,dish_unicode,is_sale,is_delete
) b
ON b.store_code = a.store_code
AND b.dish_unicode = a.dish_unicode
) t9
ON      t9.store_code = t8.store_code
AND     t9.dish_type_children_code = t8.dish_type_children_code 
--3.0关联预测数据,找分类下每个预测日期的平均数和中位数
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
) t10
ON      t10.store_code = t9.store_code
AND     t10.dish_unicode = t9.dish_unicode
AND     t10.ds = t8.sx_effect_time
GROUP BY 
t8.store_code
,t8.area_city_id
,t8.pro_id
,t8.day_of_week
,t8.dish_unicode
,t8.dish_type_children_code
,t8.fq_ds
,t8.report_submit_time 
,t8.sx_effect_time
,t10.forecast_date 
) a
LEFT JOIN 
(
--5.0拿该城市下的同类B品预测值
SELECT 
t8.store_code
,t8.area_city_id
,t8.pro_id
,t8.day_of_week
,t8.dish_unicode
,t8.dish_type_children_code
,t8.fq_ds
,t8.report_submit_time 
,t8.sx_effect_time
,t10.forecast_date 
,SUM(t10.forecast_ratio) / COUNT(t9.dish_unicode) AS average_sales
,MEDIAN(t10.forecast_ratio) AS median_sales
FROM 
(
--1.0上新数据模型---加字段
SELECT 
t1.store_code
,t6.area_city_id
,t6.pro_id
,t7.day_of_week
,t3.short_code AS dish_unicode
,t5.dish_type_code AS dish_type_children_code
,t5.dish_type_name AS dish_type_children_name
,t0.fq_ds
,t0.report_submit_time 
,TO_CHAR(t0.sx_effect_time,'yyyymmdd') AS sx_effect_time --预计要卖的时间
FROM 
(
SELECT  dish_code
        ,shop_id
        ,sx_effect_time --预计要卖的时间
        ,ds AS fq_ds 
        ,TO_CHAR(report_submit_time ,'yyyymmdd') AS report_submit_time
FROM    alg_prd.dws_new_dish_shelve_df --新品上架表
WHERE   ds = '${bizdate}' 
AND     TO_CHAR(sx_effect_time,'yyyymmdd') <= '${bizdate}' --昨天生效的，以及之前最新生效的
AND     market_foreign = 0 --国内
AND     sx_effect_time IS NOT NULL --找到新品上市中要上架的
ORDER BY sx_create_time DESC--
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
        ,dish_id --关联product_id产品基本信息ID
FROM    udi.src_ipms_wf_dish_common_norm_df --产品规格配置表关联表
WHERE   ds = '${bizdate}'
AND     dr = 0
            ) t3
ON      t3.unique_code = t0.dish_code
AND     t3.dish_id = t2.product_id
LEFT JOIN   (
--为了找typeid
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
--找省份和城市编码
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
--找日期
SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
        ,day_of_week
FROM    cmdm.dim_date_ya --日期表
            ) t7
ON      t7.ds = TO_CHAR(t0.sx_effect_time,'yyyymmdd') 
WHERE 
(dish_type_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
OR 
dish_type_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))
AND t6.store_type = '大陆'
AND t6.area_city_id IS NOT NULL 


UNION 


--1.1补录数据模型
SELECT  t0.store_code
        ,t1.area_city_id
        ,t1.pro_id
        ,t2.day_of_week
        ,t0.dish_unicode
        ,t0.dish_type_children_code
        ,t0.dish_type_children_name
        ,t0.fq_ds
        ,t0.report_submit_time 
        ,t0.sx_effect_time
FROM    (
            SELECT  DECODE(t00.store_code,'None',t01.store_code) AS store_code
                    ,t00.dish_unicode
                    ,t00.dish_type_children_code
                    ,t00.dish_type_children_name
                    ,t00.fq_ds
                    ,t00.report_submit_time 
                    ,t00.sx_effect_time
            FROM    (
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
                                ,CASE   WHEN dish_type_children_name IN ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') THEN '酒水'
                                        WHEN dish_type_children_name IN ('拼锅类','单锅类','小锅类','四宫格类') THEN '锅底类'
                                        WHEN dish_type_children_name = '饮料' THEN '饮料'
                                        ELSE dish_type_children_name
                                END AS dish_type_children_name
                                ,ds AS fq_ds
                                ,'' AS report_submit_time
                                ,sx_effect_time --预计要卖的时间
                        FROM    alg_prd.ods_new_dish_add_df --补录表
                        WHERE   ds = '${bizdate}'
                        AND     sx_effect_time <= '${bizdate}' --昨天生效的，以及之前最新生效的
                        AND     store_name != 'None'
                    ) t00
            LEFT JOIN   (
                            SELECT  store_code
                                    ,store_name --,dish_unicode
                            FROM    cmdm.dim_itm_dish --菜品维表
                            WHERE   ds = ${bizdate}
                            AND     is_sale = 'Y'
                            AND     is_delete = 'N'
                            GROUP BY store_code
                                     ,store_name
                        ) t01
            ON      t01.store_name = t00.store_name
        ) t0
LEFT JOIN   (
                SELECT  store_code
                        ,store_name
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
                        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
                        ,store_type
                FROM    cmdm.dim_pub_store_basic --门店汇聚表
                WHERE   ds = '${bizdate}'
            ) t1
ON      t1.store_code = t0.store_code
LEFT JOIN   (
                SELECT  TO_CHAR(date_time,"yyyymmdd") AS ds
                        ,day_of_week
                FROM    cmdm.dim_date_ya --日期表
            ) t2
ON      t2.ds = t0.sx_effect_time

) t8
LEFT JOIN 
(
--2.2省份维度下B品的dish_unicode
SELECT 
a.store_code
,a.dish_type_children_code
,a.dish_unicode
,a.dish_name
,a.is_abc
,t6.area_city_id
FROM 
(
SELECT  store_code
        ,dish_type_children_code
        ,dish_unicode
        ,dish_name
        ,is_abc
FROM    alg_prd.dwd_itm_dish_level_ABC_wi --ABC品类数据
WHERE   ws = MAX_PT('alg_prd.dwd_itm_dish_level_ABC_wi')
AND     is_abc = 'B'
) a 
JOIN 
(
SELECT
        store_code
        ,dish_unicode
        ,is_sale
        ,is_delete
FROM    cmdm.dim_itm_dish --菜品维表
WHERE   ds = ${bizdate}
AND is_sale = 'Y' AND is_delete = 'N'
AND store_code IS NOT NULL 
AND dish_unicode IS NOT NULL 
GROUP BY store_code,dish_unicode,is_sale,is_delete
) b
ON b.store_code = a.store_code
AND b.dish_unicode = a.dish_unicode
LEFT JOIN   (
--找省份和城市编码
SELECT  store_code
        ,store_name
        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) AS area_city_id
        ,DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) AS pro_id
        ,store_type
FROM    cmdm.dim_pub_store_basic --门店汇聚表
WHERE   ds = '${bizdate}'
--AND store_code = '105856'--
            ) t6
ON b.store_code = t6.store_code
WHERE area_city_id IS NOT NULL 
) t9
ON t9.area_city_id = t8.area_city_id
AND t9.dish_type_children_code = t8.dish_type_children_code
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
) t10
ON      t10.store_code = t9.store_code
AND     t10.dish_unicode = t9.dish_unicode
AND     t10.ds = t8.sx_effect_time --修改
GROUP BY 
t8.store_code
,t8.area_city_id
,t8.pro_id
,t8.day_of_week
,t8.dish_unicode
,t8.dish_type_children_code
,t8.fq_ds
,t8.report_submit_time 
,t8.sx_effect_time
,t10.forecast_date 
) b  
ON
b.store_code = a.store_code
AND 
b.dish_unicode = a.dish_unicode
AND 
b.forecast_date = a.forecast_date 
AND 
b.fq_ds = a.fq_ds
AND 
b.report_submit_time = a.report_submit_time
AND 
b.sx_effect_time = a.sx_effect_time
) -------------------------------------------------------------------------------------------------------------------------------------------------------X
,X2 AS  (
SELECT 
X.store_code   
,X.dish_unicode
,X.fq_ds
,X.report_submit_time
,X.sx_effect_time
,X.forecast_date
,X.forecast_ratio
,t0.forecast_ratio AS final_forecast_ratio
,t1.forecast_qty AS forecast_qty
,t2.forecast_qty AS pocket_forecast_qty
FROM X
LEFT JOIN 
(
SELECT 
*
FROM 
alg_prd.dwd_forecast_dish_sale_ratio_model_di --final表找最终出的数
WHERE 
ds='${bizdate}'
AND 
source='final'
) t0
ON 
t0.store_code = X.store_code
AND 
t0.dish_unicode = X.dish_unicode
AND 
t0.forecast_date = X.forecast_date 
--WHERE sx_effect_time = '20230411' --
LEFT JOIN 
(
SELECT 
store_code
,dish_unicode
,forecast_date
,forecast_qty
FROM 
alg_prd.dws_forecast_dish_sale_result_di --销量表
WHERE 
ds = '${bizdate}'
) t1
ON t1.store_code = t0.store_code 
AND t1.dish_unicode = t0.dish_unicode
AND t1.forecast_date = t0.forecast_date
LEFT JOIN 
(
SELECT 
store_code
,dish_unicode
,forecast_date
,forecast_qty
FROM 
alg_prd.dwd_forecast_dish_sale_model_di --兜底
WHERE 
ds = '${bizdate}'
AND 
source = 'pocket'
--AND store_code = '101813' AND dish_unicode = '1001753' AND forecast_date = '20230413'
) t2
ON 
t2.store_code = t0.store_code
AND 
t2.dish_unicode = t0.dish_unicode
AND 
t2.forecast_date = t0.forecast_date 
) -------------------------------------------------------------------------------------------------------------------------------------------------------X
SELECT * FROM X2 
WHERE sx_effect_time = '20230412' --OR  sx_effect_time ='20230405' --测验出数后续放开



































































--------------final查询重复数据
--SELECT 
--store_code
--,dish_unicode
--,dish_type_children_code
--,forecast_date
--,forecast_ratio
--,calc_log
--,version
--FROM 
--(
--SELECT 
--t0.store_code
--,t0.dish_unicode
--,t0.dish_type_children_code
--,t0.forecast_date
--,t0.forecast_ratio
--,t0.calc_log
--,t0.version
--,t0.source AS source1
--,t1.priority
--,t1.source AS source2
--,ROW_NUMBER() OVER(PARTITION BY t0.store_code,t0.dish_unicode,t0.forecast_date ORDER BY t1.priority) AS rn  
--FROM 
--(
--
--SELECT 
--*
--FROM 
--(
--SELECT  
--store_code
--,dish_unicode
--,dish_type_children_code
--,forecast_date
--,forecast_ratio
--,calc_log
--,version
--,source
--FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di
--WHERE   ds = '${bizdate}'
--AND     source IN ('lgbm_new_dish' , 'lgbm')
----AND     source = 'lgbm_new_dish' 
--) A
--WHERE EXISTS 
--(SELECT 1 FROM 
--(SELECT  
--store_code
--,dish_unicode
--,dish_type_children_code
--,forecast_date
--,forecast_ratio
--,calc_log
--,version
--,source
--FROM    alg_prd.dwd_forecast_dish_sale_ratio_model_di
--WHERE   ds = '${bizdate}'
--AND     source IN ('lgbm_new_dish') 
--) B WHERE A.store_code = B.store_code AND A.dish_unicode = B.dish_unicode AND A.forecast_date = B.forecast_date
--)
--
--) t0
--LEFT JOIN (
--              SELECT  priority
--                      ,source
--              FROM    alg_prd.ods_forecast_model_priority --算法优先级表
--              WHERE   TYPE = 'forecast_dish_ratio'
--          ) t1
--ON 
--t1.source = t0.source
--) t2
--WHERE rn = 1 ;




