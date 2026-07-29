--odps sql 
--********************************************************************--
--创建时间:2023-05-18 11:02:54
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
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
            ,practice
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
        GROUP BY dish_connect_stan_id,ds,store_code,busi_date,dish_id,pos_store_id,COALESCE(actual_price,dish_price),dish_full_name,practice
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
            AND a.store_code = '100644'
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
          LATERAL VIEW explode(split(NVL(gd_jb.practice,'00|'), '\\|')) gd_jb_exploded AS practice_all
    )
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
            LEFT JOIN udi.ods_pos_pro_dish_taste_relate_df t_tasterel --菜品口味信息
            ON   t_pcm.relate_id =t_tasterel.dish_relate_id
                AND t_tasterel.ds='${bizdate}'
                AND t_dish.pos_store_id =t_tasterel.shop_id

            LEFT JOIN udi.ods_pos_pro_dish_taste_relate_df t_tasterel2 --菜品口味信息
            ON   t_pcm.relate_id =t_tasterel2.dish_relate_id
                AND t_tasterel2.ds='${bizdate}'
                AND  t_tasterel2.shop_id IS NULL
                AND t_tasterel.taste_name_relate_id IS NULL
            LEFT JOIN udi.ods_pos_pro_taste_name_df  t_taste --口味名称
            ON NVL(t_tasterel.taste_name_relate_id,t_tasterel2.taste_name_relate_id) = t_taste.relate_id
                AND t_taste.ds='${bizdate}'
                AND t_dish.practice_all = t_taste.taste_name
            WHERE t_dish.dish_unicode = '13105'
              AND (t_taste.id IS NOT NULL OR practice_all = '00')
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
SELECT store_code
      ,dish_unicode
      ,dish_type_children_code
      ,qty_hj
      ,practice_all
      ,SUM(sale_quantity) AS qty_dx
      ,ROUND(SUM(sale_quantity)/qty_hj,6) AS dl_ro
      ,id
      ,taste_type_id
FROM gdfl
GROUP BY store_code
        ,dish_unicode
        ,dish_type_children_code
        ,qty_hj
        ,practice_all
        ,id
        ,taste_type_id
;

----对结果  pro_bom_material.deduct_id 口味类型 1,更换物料扣减,2.新增物料扣减 



SELECT *
FROM alg_prd.ads_forecast_dish_sale_data_di
WHERE ds = 20230522
  AND store_code = '100644'
;