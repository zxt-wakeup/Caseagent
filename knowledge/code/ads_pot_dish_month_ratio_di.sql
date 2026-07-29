--@exclude_output=alg_prd_dev.ads_pot_dish_month_ratio_di
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-05-22 10:22:48
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（锅底口味销量）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH gd AS (
    SELECT 
        a.dish_connect_stan_id,                           	--菜品主键
        a.saleQuantity-a.retreatQuantity-a.freeQuantity-a.giftQuantity 					AS pay_quantity,   --实收数量
        replace(a.busi_date,'-','') 	AS ds,
        practice
        ,dish_id
        ,pos_store_id
    from
    (
        SELECT dish_connect_stan_id
            , SUM(quantity) 											AS saleQuantity
            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
            , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
            , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
            , busi_date
            ,ds
            ,store_code
            ,REPLACE(REPLACE(practice,'放同一边',''),'放对角','') AS practice
            ,dish_id
            ,pos_store_id
            , COALESCE(actual_price,dish_price) 						AS dish_price
            , dish_full_name
        FROM edw_prd.dwd_trd_order_di 
        where ds >= '${bizdate_30}' 
                      AND ds <= '${bizdate}' 
            and is_combo_detail = 'N' --不取套餐明细数据
            AND dish_type IN ('1', '3', '4') 
            --AND pos_id IN(SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2')
        GROUP BY dish_connect_stan_id,ds,store_code,busi_date,dish_id,pos_store_id,COALESCE(actual_price,dish_price),dish_full_name,REPLACE(REPLACE(practice,'放同一边',''),'放对角','')
    ) a
)
,gd_jb AS (
    SELECT a.store_code
                ,c.area_city_id
                ,c.pro_id
                ,d.day_of_week
                ,a.dish_unicode
                ,a.dish_type_children_code
                ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity 
                ,SUM(SUM(NVL(b.sale_quantity,0))) OVER (PARTITION BY a.store_code,a.dish_unicode) AS qty_hj
                ,b.practice
                ,b.dish_id
                ,b.pos_store_id
                ,a.ds
                ,row_number() OVER (PARTITION BY a.store_code,a.dish_unicode ) AS rn
            FROM (
                    SELECT
                        store_code,
                        dish_code,
                        standard_code,
                        standard_name,
                        mdm_dish_id,
                        dish_unicode,
                        case  
                            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
                            else dish_type_children_code 
                        end as dish_type_children_code,
                        case  
                            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                            else dish_type_children_name 
                        end as dish_type_children_name,
                        ds
                    FROM cmdm.dim_itm_dish
                    WHERE ds >= '${bizdate_30}'
                      AND ds <= '${bizdate}' 
                    --AND is_delete = 'N' 
                    --AND is_sale = 'Y'
                    AND dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类')
                ) a 
            LEFT JOIN 
                (SELECT
                    dish_connect_stan_id,practice,dish_id,pos_store_id,
                    CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity,
                    ds
                FROM (SELECT dish_connect_stan_id,pay_quantity,ds,practice,dish_id,pos_store_id
                        FROM gd
                    WHERE ds >= '${bizdate_30}' 
                      AND ds <= '${bizdate}' 
                    )
                GROUP BY 
                    dish_connect_stan_id
                    ,ds   
                    ,practice
                    ,dish_id
                    ,pos_store_id
                ) b
            ON a.ds = b.ds 
            AND a.mdm_dish_id = b.dish_connect_stan_id
            LEFT JOIN (
                SELECT 
                    store_code,
                    decode(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) as area_city_id,
                    decode(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) as pro_id,
                    store_type,
                    city_name,
                    ds
                FROM cmdm.dim_pub_store_basic 
                WHERE ds >= '${bizdate_30}' 
                      AND ds <= '${bizdate}' 
                ) c
            ON a.store_code = c.store_code
            AND a.ds = c.ds
            LEFT JOIN (
                select
                    to_char(date_time,"yyyymmdd") as ds,
                    day_of_week
                from cmdm.dim_date_ya
                ) d 
            ON a.ds = d.ds
            WHERE (c.store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))            
        --AND a.dish_unicode IN ('71278')
        --AND a.store_code = '116710'
            GROUP BY 
                a.store_code
                ,c.area_city_id
                ,c.pro_id
                ,d.day_of_week
                ,a.dish_unicode
                ,a.dish_type_children_code
                ,b.practice
                ,b.dish_id
                ,a.ds
                ,b.pos_store_id
                )
,gd_zl_old AS (
    SELECT store_code
              ,dish_unicode
              ,dish_type_children_code
              ,sale_quantity
              ,qty_hj
              ,practice
              ,dish_id
              ,pos_store_id
              ,practice_all
              ,rn
              ,ds
              --,IF(practice_all LIKE '%标%' AND practice_all LIKE '%准%',1,0)
              ,row_number() OVER (PARTITION BY ds,store_code,dish_unicode,NVL(IF(gd_jb.practice = '','00|',gd_jb.practice),'00|'),IF((practice_all LIKE '%标%' AND practice_all LIKE '%准%') OR practice_all LIKE '%无渣%',1,practice_all) ORDER BY ds,store_code,dish_unicode,NVL(IF(gd_jb.practice = '','00|',gd_jb.practice),'00|'),practice_all ASC)
                AS bz_rn
          FROM gd_jb
          LATERAL VIEW explode(split(NVL(IF(gd_jb.practice = '','00|',gd_jb.practice),'00|'), '\\|')) gd_jb_exploded AS practice_all
          )                
,gd_zl AS (
        SELECT store_code
              ,dish_unicode
              ,dish_type_children_code
              ,sale_quantity
              ,qty_hj
              ,practice
              ,dish_id
              ,pos_store_id
              ,practice_all
              ,rn
              ,ds
        FROM gd_zl_old
        WHERE bz_rn = 1
    )
----适配配锅机门店
,pgj AS (
    SELECT t_dish.store_code
                ,t_dish.dish_unicode
                ,SUM(t_dish.sale_quantity) AS qty_hj
            FROM gd_zl AS t_dish
            --WHERE store_code IN ('100668','101737')
            WHERE store_code IN (
                SELECT store_code
                FROM cmdm.dim_pub_store_basic
                WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                  AND store_name IN ('北京十三店','北京十四店','北京十九店','北京二十一店','北京二十四店','北京三十店','北京三十九店'
                                    ,'北京四十七店','北京四十八店','北京六十九店','北京七十三店','北京七十七店','北京七十八店'
                                    ,'北京八十一店','北京八十六店','北京八十八店','北京九十店','北京九十一店','北京九十四店'
                                    ,'北京九十八店','北京一百零五店','上海五十六店','上海六十三店','上海六十七店','上海八十三店'
                                    ,'上海八十九店','上海九十一店','无锡二店','杭州二十八店','广州四十六店','广州六十七店'
                                    ,'深圳四十店','深圳四十六店','深圳六十六店','汕头四店','南京二十六店','天津六店','重庆一店'
                                    ,'重庆二店','重庆三店','重庆四店','重庆六店','重庆九店','重庆十店','重庆十一店','重庆十九店'
                                    ,'重庆二十一店','重庆二十二店','重庆二十三店','重庆二十四店','重庆二十五店','重庆二十六店'
                                    ,'重庆三十二店','成都二十八店','扬州十店','常州五店','西安七店','西安九店','西安十八店'
                                    ,'西安四十四店','西安五十二店','太原四店','黄冈一店')
            )
            GROUP BY t_dish.store_code
                ,t_dish.dish_unicode)
,gdfl AS (
    SELECT t_dish.store_code
                ,t_dish.dish_unicode
                ,t_dish.dish_type_children_code
                ,t_dish.sale_quantity
                ,t_dish.qty_hj
                ,t_dish.practice
                ,t_dish.dish_id
                ,t_dish.pos_store_id
                ,t_dish.practice_all
                ,t_dish.rn
                ,t_dish.ds
                ,t_taste.id                             --口味ID
                ,t_taste.taste_type_id                  --口味类型ID
                ,t_taste.taste_name                     --口味名称 
                --,t_taste.dr             AS tase_dr      --口味是否删除
            FROM gd_zl AS t_dish
            JOIN udi.ods_pcm_pro_dish_df t_pcm --菜品关联ID
            ON t_dish.dish_id=t_pcm.id
            AND t_pcm.ds = '${bizdate}'
            LEFT JOIN udi.src_ipms_pro_dish_taste_relate_df t_tasterel --菜品口味信息
            ON   t_pcm.relate_id =t_tasterel.dish_relate_id
                AND t_tasterel.ds='${bizdate}'
                AND t_dish.pos_store_id =t_tasterel.shop_id

            LEFT JOIN udi.src_ipms_pro_dish_taste_relate_df t_tasterel2 --菜品口味信息
            ON   t_pcm.relate_id =t_tasterel2.dish_relate_id
                AND t_tasterel2.ds='${bizdate}'
                AND  t_tasterel2.shop_id IS NULL
                AND t_tasterel.taste_name_relate_id IS NULL
            LEFT JOIN udi.src_ipms_pro_taste_name_df  t_taste --口味名称
            ON NVL(t_tasterel.taste_name_relate_id,t_tasterel2.taste_name_relate_id) = t_taste.relate_id
                AND t_taste.ds='${bizdate}'
                AND t_dish.practice_all = t_taste.taste_name
            WHERE (t_taste.id IS NOT NULL OR practice_all = '00')
              --AND t_dish.dish_unicode = '13105'
            GROUP BY t_dish.store_code
                ,t_dish.dish_unicode
                ,t_dish.dish_type_children_code
                ,t_dish.sale_quantity
                ,t_dish.qty_hj
                ,t_dish.practice
                ,t_dish.dish_id
                ,t_dish.pos_store_id
                ,t_dish.practice_all
                ,t_dish.rn
                ,t_dish.ds
                ,t_taste.id                             --口味ID
                ,t_taste.taste_type_id                  --口味类型ID
                ,t_taste.taste_name
                )
INSERT OVERWRITE TABLE alg_prd.ads_pot_dish_month_ratio_di PARTITION (ds = '${bizdate}')
SELECT a.store_code
      ,a.dish_unicode
      ,a.dish_type_children_code
      ,CASE WHEN pgj.store_code IS NOT NULL THEN MAX(pgj.qty_hj) ELSE a.qty_hj END AS qty_hj
      ,a.practice_all
      ,SUM(a.sale_quantity) AS qty_dx
      ,ROUND(SUM(a.sale_quantity)/
        CASE WHEN pgj.store_code IS NOT NULL THEN MAX(pgj.qty_hj) ELSE a.qty_hj END
        ,6) AS dl_ro
      ,a.id
      ,a.taste_type_id
FROM gdfl AS a
LEFT JOIN pgj
       ON a.store_code = pgj.store_code
      AND a.dish_unicode = pgj.dish_unicode
  --WHERE a.dish_unicode IN ('1004992','1004993','1004994')
  --AND a.store_code = '108200'
GROUP BY a.store_code
        ,pgj.store_code
        ,a.dish_unicode
        ,a.dish_type_children_code
        ,a.qty_hj
        ,a.practice_all
        ,a.id
        ,a.taste_type_id
;

------------------菜品虎皮凤爪
WITH gd AS (
    SELECT 
        a.dish_connect_stan_id,                           	--菜品主键
        a.saleQuantity-a.retreatQuantity-a.freeQuantity-a.giftQuantity 					AS pay_quantity,   --实收数量
        replace(a.busi_date,'-','') 	AS ds,
        practice
        ,dish_id
        ,pos_store_id
    from
    (
        SELECT dish_connect_stan_id
            , SUM(quantity) 											AS saleQuantity
            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
            , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
            , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
            , busi_date
            ,ds
            ,store_code
            ,REPLACE(REPLACE(practice,'放同一边',''),'放对角','') AS practice
            ,dish_id
            ,pos_store_id
            , COALESCE(actual_price,dish_price) 						AS dish_price
            , dish_full_name
        FROM edw_prd.dwd_trd_order_di 
        where ds >= '${bizdate_10}' 
                      AND ds <= '${bizdate}' 
            and is_combo_detail = 'N' --不取套餐明细数据
            AND dish_type IN ('1', '3', '4') 
            AND practice IS NOT NULL  --剔除无口味备注
            --AND pos_id IN(SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2')
        GROUP BY dish_connect_stan_id,ds,store_code,busi_date,dish_id,pos_store_id,COALESCE(actual_price,dish_price),dish_full_name,REPLACE(REPLACE(practice,'放同一边',''),'放对角','')
    ) a
)
,gd_jb AS (SELECT a.store_code
                ,c.area_city_id
                ,c.pro_id
                ,d.day_of_week
                ,a.dish_unicode
                ,a.dish_type_children_code
                ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity 
                ,SUM(SUM(NVL(b.sale_quantity,0))) OVER (PARTITION BY a.store_code,a.dish_unicode) AS qty_hj
                ,b.practice
                ,b.dish_id
                ,b.pos_store_id
                ,a.ds
                ,row_number() OVER (PARTITION BY a.store_code,a.dish_unicode ) AS rn
            FROM (
                    SELECT
                        store_code,
                        dish_code,
                        standard_code,
                        standard_name,
                        mdm_dish_id,
                        dish_unicode,
                        case  
                            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
                            else dish_type_children_code 
                        end as dish_type_children_code,
                        case  
                            when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
                            else dish_type_children_name 
                        end as dish_type_children_name,
                        ds
                    FROM cmdm.dim_itm_dish
                    WHERE ds >= '${bizdate_10}'
                      AND ds <= '${bizdate}' 
                    --AND is_delete = 'N' 
                    --AND is_sale = 'Y'
                    --AND dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类')
                    --AND store_name IN ('成都三十四店')
                    AND dish_unicode = '1002416'
                ) a 
            LEFT JOIN 
                (SELECT
                    dish_connect_stan_id,practice,dish_id,pos_store_id,
                    CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity,
                    ds
                FROM (SELECT dish_connect_stan_id,pay_quantity,ds,practice,dish_id,pos_store_id
                        FROM gd
                    WHERE ds >= '${bizdate_10}' 
                      AND ds <= '${bizdate}' 
                    )
                GROUP BY 
                    dish_connect_stan_id
                    ,ds   
                    ,practice
                    ,dish_id
                    ,pos_store_id
                ) b
            ON a.ds = b.ds 
            AND a.mdm_dish_id = b.dish_connect_stan_id
            LEFT JOIN (
                SELECT 
                    store_code,
                    decode(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) as area_city_id,
                    decode(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) as pro_id,
                    store_type,
                    city_name,
                    ds
                FROM cmdm.dim_pub_store_basic 
                WHERE ds >= '${bizdate_10}' 
                      AND ds <= '${bizdate}' 
                ) c
            ON a.store_code = c.store_code
            AND a.ds = c.ds
            LEFT JOIN (
                select
                    to_char(date_time,"yyyymmdd") as ds,
                    day_of_week
                from cmdm.dim_date_ya
                ) d 
            ON a.ds = d.ds
            WHERE (c.store_type = '大陆' OR city_name IN ('澳门','台湾','香港'))
            --AND a.store_code = '100644'
            GROUP BY 
                a.store_code
                ,c.area_city_id
                ,c.pro_id
                ,d.day_of_week
                ,a.dish_unicode
                ,a.dish_type_children_code
                ,b.practice
                ,b.dish_id
                ,a.ds
                ,b.pos_store_id
                )
,gd_zl AS (
        SELECT store_code
              ,dish_unicode
              ,dish_type_children_code
              ,sale_quantity
              ,qty_hj
              ,practice
              ,dish_id
              ,pos_store_id
              ,practice_all
              ,rn
              ,ds
          FROM gd_jb
          LATERAL VIEW explode(split(NVL(IF(gd_jb.practice = '','00|',gd_jb.practice),'00|'), '\\|')) gd_jb_exploded AS practice_all
    )
----适配配锅机门店
,pgj AS (
    SELECT t_dish.store_code
                ,t_dish.dish_unicode
                ,SUM(t_dish.sale_quantity) AS qty_hj
            FROM gd_zl AS t_dish
            --WHERE store_code IN ('100668','101737')
            WHERE store_code IN (
                SELECT store_code
                FROM cmdm.dim_pub_store_basic
                WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                  AND store_name IN ('北京十三店','北京十四店','北京十九店','北京二十一店','北京二十四店','北京三十店','北京三十九店'
                                    ,'北京四十七店','北京四十八店','北京六十九店','北京七十三店','北京七十七店','北京七十八店'
                                    ,'北京八十一店','北京八十六店','北京八十八店','北京九十店','北京九十一店','北京九十四店'
                                    ,'北京九十八店','北京一百零五店','上海五十六店','上海六十三店','上海六十七店','上海八十三店'
                                    ,'上海八十九店','上海九十一店','无锡二店','杭州二十八店','广州四十六店','广州六十七店'
                                    ,'深圳四十店','深圳四十六店','深圳六十六店','汕头四店','南京二十六店','天津六店','重庆一店'
                                    ,'重庆二店','重庆三店','重庆四店','重庆六店','重庆九店','重庆十店','重庆十一店','重庆十九店'
                                    ,'重庆二十一店','重庆二十二店','重庆二十三店','重庆二十四店','重庆二十五店','重庆二十六店'
                                    ,'重庆三十二店','成都二十八店','扬州十店','常州五店','西安七店','西安九店','西安十八店'
                                    ,'西安四十四店','西安五十二店','太原四店','黄冈一店')
            )
            GROUP BY t_dish.store_code
                ,t_dish.dish_unicode)
,gdfl AS (
    SELECT t_dish.store_code
                ,t_dish.dish_unicode
                ,t_dish.dish_type_children_code
                ,t_dish.sale_quantity
                ,t_dish.qty_hj
                ,t_dish.practice
                ,t_dish.dish_id
                ,t_dish.pos_store_id
                ,t_dish.practice_all
                ,t_dish.rn
                ,t_dish.ds
                ,t_taste.id                             --口味ID
                ,t_taste.taste_type_id                  --口味类型ID
                ,t_taste.taste_name                     --口味名称 
                --,t_taste.dr             AS tase_dr      --口味是否删除
            FROM gd_zl AS t_dish
            JOIN udi.ods_pcm_pro_dish_df t_pcm --菜品关联ID
            ON t_dish.dish_id=t_pcm.id
            AND t_pcm.ds = '${bizdate}'
            LEFT JOIN udi.src_ipms_pro_dish_taste_relate_df t_tasterel --菜品口味信息
            ON   t_pcm.relate_id =t_tasterel.dish_relate_id
                AND t_tasterel.ds='${bizdate}'
                AND t_dish.pos_store_id =t_tasterel.shop_id

            LEFT JOIN udi.src_ipms_pro_dish_taste_relate_df t_tasterel2 --菜品口味信息
            ON   t_pcm.relate_id =t_tasterel2.dish_relate_id
                AND t_tasterel2.ds='${bizdate}'
                AND  t_tasterel2.shop_id IS NULL
                AND t_tasterel.taste_name_relate_id IS NULL
            LEFT JOIN udi.src_ipms_pro_taste_name_df  t_taste --口味名称
            ON NVL(t_tasterel.taste_name_relate_id,t_tasterel2.taste_name_relate_id) = t_taste.relate_id
                AND t_taste.ds='${bizdate}'
                AND t_dish.practice_all = t_taste.taste_name
            WHERE (t_taste.id IS NOT NULL OR practice_all = '00')
              --AND t_dish.dish_unicode = '13105'
            GROUP BY t_dish.store_code
                ,t_dish.dish_unicode
                ,t_dish.dish_type_children_code
                ,t_dish.sale_quantity
                ,t_dish.qty_hj
                ,t_dish.practice
                ,t_dish.dish_id
                ,t_dish.pos_store_id
                ,t_dish.practice_all
                ,t_dish.rn
                ,t_dish.ds
                ,t_taste.id                             --口味ID
                ,t_taste.taste_type_id                  --口味类型ID
                ,t_taste.taste_name
                )
INSERT INTO TABLE alg_prd.ads_pot_dish_month_ratio_di PARTITION (ds = '${bizdate}')
SELECT a.store_code
      ,a.dish_unicode
      ,a.dish_type_children_code
      ,CASE WHEN pgj.store_code IS NOT NULL THEN MAX(pgj.qty_hj) ELSE a.qty_hj END AS qty_hj
      ,a.practice_all
      ,SUM(a.sale_quantity) AS qty_dx
      ,ROUND(SUM(a.sale_quantity)/
        CASE WHEN pgj.store_code IS NOT NULL THEN MAX(pgj.qty_hj) ELSE a.qty_hj END
        ,6) AS dl_ro
      ,a.id
      ,a.taste_type_id
FROM gdfl AS a
LEFT JOIN pgj
       ON a.store_code = pgj.store_code
      AND a.dish_unicode = pgj.dish_unicode
--WHERE a.store_code = '107515'
GROUP BY a.store_code
        ,pgj.store_code
        ,a.dish_unicode
        ,a.dish_type_children_code
        ,a.qty_hj
        ,a.practice_all
        ,a.id
        ,a.taste_type_id
;




--备份
INSERT OVERWRITE TABLE alg_prd_dev.ads_pot_dish_month_ratio_di PARTITION (ds = '${bizdate}')
SELECT
  store_code,
  dish_unicode,
  dish_type_children_code,
  qty_hj,
  practice_all,
  qty_dx,
  dl_ro,
  id,
  taste_type_id
 FROM alg_prd.ads_pot_dish_month_ratio_di
 WHERE ds = '${bizdate}'
;

--归一化处理

WITH bz AS (
    SELECT
  store_code,
  dish_unicode,
  dish_type_children_code,
  qty_hj,
  '00' AS practice_all,
  CAST(SUM(qty_dx) AS STRING) AS qty_dx,
  CAST(SUM(dl_ro) AS STRING) AS dl_ro,
  NULL AS id,
  NULL AS taste_type_id
 FROM alg_prd.ads_pot_dish_month_ratio_di
 WHERE ds = '${bizdate}'
   AND (practice_all = '00' OR (practice_all LIKE '%标%' AND practice_all LIKE '%准%'))
GROUP BY store_code,
  dish_unicode,
  dish_type_children_code,
  qty_hj
UNION 
SELECT
  store_code,
  dish_unicode,
  dish_type_children_code,
  qty_hj,
  practice_all,
  qty_dx,
  dl_ro,
  id,
  taste_type_id
 FROM alg_prd.ads_pot_dish_month_ratio_di
 WHERE ds = '${bizdate}'
   AND practice_all <> '00' AND (practice_all NOT LIKE '%标%' OR practice_all NOT LIKE '%准%')
)
,tb AS (SELECT store_code,dish_unicode,1/SUM(dl_ro) AS bl,SUM(dl_ro)*(1/SUM(dl_ro))
            FROM bz
            GROUP BY store_code,dish_unicode)
INSERT OVERWRITE TABLE alg_prd.ads_pot_dish_month_ratio_di PARTITION (ds = '${bizdate}')
SELECT
  a.store_code,
  a.dish_unicode,
  a.dish_type_children_code,
  a.qty_hj,
  a.practice_all,
  a.qty_dx,
  (a.dl_ro)*NVL(bl,1) AS dl_ro,
  a.id,
  a.taste_type_id
 FROM bz AS a
 LEFT JOIN tb 
        ON a.store_code = tb.store_code
       AND a.dish_unicode = tb.dish_unicode 
;

