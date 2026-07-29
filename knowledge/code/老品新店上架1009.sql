--odps sql 
--********************************************************************--
--创建时间:2023-10-09 16:32:11
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT t6.store_code    ---门店编码
                                        ,t6.area_city_id  ---城市编码
                                        ,t6.pro_id        ---省份编码
                                        ,t7.day_of_week   ---周几
                                        ,t3.dish_unicode  ---菜品短编码
                                        ,t3.dish_type_code AS dish_type_children_code
                                        ,t3.dish_type_name AS dish_type_children_name
                                        ,TO_CHAR(t0.sx_effect_time,'yyyymmdd') AS sx_effect_time    --预计要卖的时间
                                    FROM (  SELECT dish_code
                                                ,shop
                                                ,MAX(FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT))) AS sx_effect_time
                                        FROM udi.ods_ipms_wf_task_record_df
                                        LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
                                        WHERE ds = '${bizdate}'
                                        --AND dish_code = '90001328'
                                        AND task_type = '10' --任务类型：10 门店上架
                                        GROUP BY dish_code
                                                ,shop
                                        ) AS t0
                                    LEFT JOIN (
                                                SELECT dish_code,dish_unicode,MAX(dish_name)
                                                        ,MAX(case 
                                                            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567' 
                                                            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
                                                            when dish_type_children_name = '饮料' then '1301' 
                                                            else dish_type_children_code 
                                                        end) as dish_type_code
                                                        ,MAX(case 
                                                            when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
                                                            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                                                            when dish_type_children_name = '饮料' then '饮料' 
                                                            else dish_type_children_name 
                                                        end) as dish_type_name
                                                    FROM cmdm.dim_itm_dish
                                                WHERE ds = '${bizdate}'
                                                        --AND dish_code = '90001328'
                                                        AND is_delete = 'N' 
                                                        AND is_sale = 'Y'
                                                GROUP BY dish_code,dish_unicode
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