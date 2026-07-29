--odps sql 
--********************************************************************--
--create time:2025-10-15 15:47:01
--********************************************************************--
WITH gd AS (
    SELECT 
        a.dish_connect_stan_id,                           	--菜品主键
        a.saleQuantity-a.retreatQuantity-a.freeQuantity-a.giftQuantity AS pay_quantity,   --实收数量
        replace(a.busi_date,'-','') AS ds,
        practice
        ,dish_id
        ,pos_store_id
    from (
        SELECT dish_connect_stan_id
            , SUM(quantity) 											AS saleQuantity
            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
            , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
            , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
            , busi_date
            ,ds
            ,REPLACE(REPLACE(practice,'放同一边',''),'放对角','') AS practice
            ,dish_id
            ,pos_store_id
            , COALESCE(actual_price,dish_price) 						AS dish_price
            , dish_full_name
        FROM edw_prd.dwd_trd_order_di 
        where ds >= '20251104' 
            AND ds <= '20251204' 
            and is_combo_detail = 'N' --不取套餐明细数据
            AND dish_type IN ('1', '3', '4') 
        GROUP BY dish_connect_stan_id,ds,busi_date,dish_id,pos_store_id,COALESCE(actual_price,dish_price),dish_full_name,REPLACE(REPLACE(practice,'放同一边',''),'放对角','')
    ) a
),
gd_jb AS (
    SELECT 
        a.dish_unicode
        ,a.dish_type_children_code
        ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity 
        ,SUM(SUM(NVL(b.sale_quantity,0))) OVER (PARTITION BY a.pos_store_id,a.dish_unicode) AS qty_hj
        ,b.practice
        ,b.dish_id
        ,a.pos_store_id
        ,a.ds
    FROM (
        SELECT
            pos_store_id,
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
        WHERE ds >= '20251104'
            AND ds <= '20251204' 
            AND is_delete = 'N' 
            AND is_sale = 'Y'
            AND (dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') or dish_unicode = '1002416')
    ) a 
    LEFT JOIN (
        SELECT
            dish_connect_stan_id,practice,dish_id,pos_store_id,
            CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity,
            ds
        FROM (
            SELECT dish_connect_stan_id,pay_quantity,ds,practice,dish_id,pos_store_id
            FROM gd
            WHERE ds >= '20251104' 
                AND ds <= '20251204' 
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
            pos_store_id,
            if(nation_code='CHN','大陆','非大陆') as store_type,
            nation_code，
            city_name,
            ds
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        WHERE ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    ) c
    ON a.pos_store_id = c.pos_store_id
    WHERE (c.nation_code = 'CHN' OR city_name IN ('中国澳门','中国台湾','中国香港'))            
    GROUP BY 
        a.dish_unicode
        ,a.dish_type_children_code
        ,b.practice
        ,b.dish_id
        ,a.ds
        ,a.pos_store_id
         ,c.nation_code
        ,city_name
),
gd_zl_old AS ( 
    SELECT dish_unicode
        ,dish_type_children_code
        ,sale_quantity
        ,qty_hj
        ,practice
        ,dish_id
        ,pos_store_id
        ,practice_all
        ,ds
        ,row_number() OVER (
            PARTITION BY ds,pos_store_id,dish_unicode,
                NVL(IF(gd_jb.practice = '','00|',gd_jb.practice),'00|'),
                IF((practice_all LIKE '%标%' AND practice_all LIKE '%准%') OR practice_all LIKE '%无渣%',1,practice_all) 
            ORDER BY ds,pos_store_id,dish_unicode,NVL(IF(gd_jb.practice = '','00|',gd_jb.practice),'00|'),practice_all ASC
        ) AS bz_rn
    FROM gd_jb
    LATERAL VIEW explode(split(NVL(IF(gd_jb.practice = '','00|',gd_jb.practice),'00|'), '\\|')) gd_jb_exploded AS practice_all
),
gd_zl AS (
    SELECT dish_unicode
        ,dish_type_children_code
        ,sale_quantity
        ,qty_hj
        ,practice
        ,dish_id
        ,pos_store_id
        ,practice_all
        ,ds
    FROM gd_zl_old
    WHERE bz_rn = 1
),
pgj AS (
    SELECT t_dish.pos_store_id
        ,t_dish.dish_unicode
        ,SUM(t_dish.sale_quantity) AS qty_hj
    FROM gd_zl AS t_dish
    WHERE pos_store_id IN (
        SELECT pos_store_id
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            AND (store_name IN ('北京十三店','北京十四店','北京十九店','北京二十一店','北京二十四店','北京三十店','北京三十九店'
                            ,'北京四十七店','北京四十八店','北京六十九店','北京七十三店','北京七十七店','北京七十八店'
                            ,'北京八十一店','北京八十六店','北京八十八店','北京九十店','北京九十一店','北京九十四店'
                            ,'北京九十八店','北京一百零五店','上海五十六店','上海六十三店','上海六十七店','上海八十三店'
                            ,'上海八十九店','上海九十一店','无锡二店','杭州二十八店','广州四十六店','广州六十七店'
                            ,'深圳四十店','深圳四十六店','深圳六十六店','汕头四店','南京二十六店','天津六店','重庆一店'
                            ,'重庆二店','重庆三店','重庆四店','重庆六店','重庆九店','重庆十店','重庆十一店','重庆十九店'
                            ,'重庆二十一店','重庆二十二店','重庆二十三店','重庆二十四店','重庆二十五店','重庆二十六店'
                            ,'重庆三十二店','成都二十八店','扬州十店','常州五店','西安七店','西安九店','西安十八店'
                            ,'西安四十四店','西安五十二店','太原四店','黄冈一店')
                or
                store_old_name IN ('北京十三店','北京十四店','北京十九店','北京二十一店','北京二十四店','北京三十店','北京三十九店'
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
    )
    GROUP BY t_dish.pos_store_id,t_dish.dish_unicode
)

select *
from pgj
where pos_store_id='6359BB9F51B146DA000163E32A492004'
and dish_unicode='1002416'
;