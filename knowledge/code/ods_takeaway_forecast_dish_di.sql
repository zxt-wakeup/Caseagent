--odps sql 
--********************************************************************--
--创建时间:2023-12-04 10:11:06
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（外卖历史样本处理）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
 
INSERT OVERWRITE TABLE alg_prd.ods_takeaway_forecast_dish_di PARTITION (ds = '${bizdate}')
SELECT st.store_code
      ,st.store_name
      ,decode(city_name,'澳门','820000','台湾','710000','香港','810000',area_city_id) as area_city_id
      ,decode(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id) as pro_id
      ,d.day_of_week
      ,a.dish_code
      ,a.dish_short_code AS dish_unicode
      ,l.dish_type
      ,l.dish_category_code
      ,dish_name
      ,sale_quantity
      ,l.tax_rate
FROM (SELECT a.shop_id
      ,a.ds
      ,a.dish_code
      ,a.dish_short_code
      ,a.dish_name
      ,NVL(b.sale_quantity,0) AS sale_quantity
        FROM (
            SELECT shop_id
                    ,'${bizdate}' AS ds
                    ,dish_code
                    ,dish_short_code
                    ,MAX(dish_name) AS dish_name
                FROM alg_prd.src_takeaway_scm_pos_order_consume_di
                WHERE ds <= '${bizdate}'
                AND ds >= '${bizdate_14}'
                AND EXISTS(
                        SELECT 1
                            FROM udi.src_yx_dws_biz_item_status_f_di AS a
                            JOIN cmdm.dim_pub_store_basic AS b
                            --ON a.shop_code = b.sap_store_id
                            ON a.sap_shop_code = b.sap_store_id
                            AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
                            WHERE a.ds = '${bizdate}'
                            --AND a.state_date = a.ds
                            AND a.shelf_status <> '下架'
                            AND shop_id = b.pos_store_id
                            AND dish_short_code = item_ipms_sku_code
                            
                )
                GROUP BY shop_id
                        ,dish_code
                        ,dish_short_code
        ) AS a
        LEFT JOIN
            (SELECT shop_id
                    ,ds
                    ,dish_code
                    ,dish_short_code
                    ,MAX(dish_name) AS dish_name
                    ,SUM(consume_num) AS sale_quantity
            FROM alg_prd.src_takeaway_scm_pos_order_consume_di
            WHERE ds = '${bizdate}'
            GROUP BY shop_id
                    ,dish_code
                    ,dish_short_code
                    ,ds
            ) AS b
            ON a.shop_id = b.shop_id
        AND a.dish_short_code = b.dish_short_code
      ) AS a 
LEFT JOIN cmdm.dim_pub_store_basic AS st
       ON a.shop_id = st.pos_store_id
      AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
LEFT JOIN (
    SELECT
        to_char(date_time,"yyyymmdd") as ds,
        day_of_week
    from cmdm.dim_date_ya
    ) d 
ON a.ds = d.ds
LEFT JOIN (SELECT a.dish_code
                 ,a.dish_type
                 ,a.dish_category_code
                 ,MAX(b.tax_rate) AS tax_rate
            FROM alg_prd.src_ipms_third_party_dish_df AS a
            LEFT JOIN alg_prd.src_ipms_dish_tax_rate_df AS b 
             ON a.tax_type_code = b.tax_type_code
             AND b.ds = MAX_PT('alg_prd.src_ipms_dish_tax_rate_df')
            WHERE a.ds = '${bizdate}'
            AND a.dr = 'N'
            GROUP BY a.dish_code
                    ,a.dish_type
                    ,a.dish_category_code
        ) AS l 
      ON a.dish_code = l.dish_code 
;
