--odps sql 
--********************************************************************--
--创建时间:2023-06-08 09:31:33
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT ds,store_code,dish_unicode,qty_hj
      ,SUM(IF(practice_all = '加麻',qty_dx,0)) AS jn
      ,SUM(IF(practice_all = '加辣',qty_dx,0)) AS jn
FROM alg_prd.ads_pot_dish_month_ratio_di
WHERE ds >= 20230606
  AND store_code IN ('103473','111735','114672')
  AND dish_unicode IN ('13064','86562','86563','13061','10004','10090','13104','86564','13105')
GROUP BY ds,store_code,dish_unicode,qty_hj
;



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
        SELECT store_code
              ,dish_unicode
              ,SUM(sale_quantity)
          FROM gd_jb
          WHERE practice LIKE '%加麻%' AND practice LIKE '%加辣%'
  AND store_code IN ('103473','111735','114672')
  AND dish_unicode IN ('13064','86562','86563','13061','10004','10090','13104','86564','13105')
  GROUP BY store_code,dish_unicode
;




select   a.data_time,
         a.id,
         a.shop_id,
         a.shop_name,
         a.shop_code,
         a.material_code,
         a.material_name,
         a.material_unit,
         a.material_unit_code,
         a.change_amount,
         a.old_amount,
         a.new_amount,
         a.change_type,
         a.change_type_name,
         a.change_time,
         a.extend_item_id,
         a.platform,
         a.create_time,
         a.update_time,
         a.etl_time,
         a.adb_time,
         a.refund_lock_inventory,
         a.seal_order_lock_inventory,
         a.surplus_available_stock,
         b.category_name
from uds.ads_itm_material_change_record_di AS a
LEFT JOIN alg_prd.ads_jxc_material_grading_df AS b
       ON a.material_code = b.material_code
      AND b.ds = 20230607
where a.ds=20230607
;


SELECT COUNT(1),COUNT(DISTINCT material_code)
FROM alg_prd.ads_jxc_material_grading_df
WHERE ds = 20230607
;