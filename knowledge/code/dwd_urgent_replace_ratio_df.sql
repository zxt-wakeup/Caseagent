--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2023-10-12 14:52:04
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（动促菜品点击率模型）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


----取出店 菜维度 近3周点击率
--1.取出
WITH tb AS 
(
    SELECT  store_code
            ,store_name
            ,task_id
            ,dish_unicode
            ,task_start_time
            ,task_end_time
    FROM    edw_prd.dwd_trd_order_task_di
    WHERE   ds >= '${bizdate_21}'
    AND     ds <= '${bizdate}' --AND store_name LIKE '%北京%'
    --AND dish_unicode = '1001932'
    GROUP BY store_code
             ,store_name
             ,task_id
             ,dish_unicode
             ,task_start_time
             ,task_end_time
)
,tb1 AS 
(
    --动促菜品
    SELECT  tb.store_code
            ,tb.store_name
            ,tb.task_id
            ,tb.dish_unicode
            ,tb.task_start_time
            ,tb.task_end_time
            ,SUM(tb1.qty) AS dish_qty
            ,AVG(tb1.dish_price) AS dish_price
    FROM    tb
    JOIN    (
                SELECT  a.store_code
                        ,b.dish_unicode
                        ,a.open_time_ex --下单时间
                        ,AVG(dish_price) AS dish_price
                        ,SUM(IF(dish_abnormal_status = 'retreat',0,quantity)) AS qty
                FROM    edw_prd.dwd_trd_order_di AS a
                JOIN    (
                            SELECT  store_code
                                    ,dish_code
                                    ,mdm_dish_id
                                    ,dish_unicode
                                    ,ds
                            FROM    cmdm.dim_itm_dish
                            WHERE   ds >= '${bizdate_21}'
                            AND     ds <= '${bizdate}' --AND is_delete = 'N' 
                            --AND is_sale = 'Y'
                        ) b
                ON      b.ds = a.ds
                AND     b.mdm_dish_id = a.dish_connect_stan_id
                WHERE   a.ds >= '${bizdate_21}'
                AND     a.ds <= '${bizdate}'
                AND     is_combo_detail = 'N'
                GROUP BY a.store_code
                         ,b.dish_unicode
                         ,open_time_ex
            ) AS tb1
    ON      tb.store_code = tb1.store_code
    AND     tb.dish_unicode = tb1.dish_unicode
    AND     tb1.open_time_ex >= tb.task_start_time
    AND     tb1.open_time_ex <= tb.task_end_time
    GROUP BY tb.store_code
             ,tb.store_name
             ,tb.task_id
             ,tb.dish_unicode
             ,tb.task_start_time
             ,tb.task_end_time
)
,tb_qty AS 
(
    SELECT  tb.store_code
            ,tb.store_name
            ,tb.task_id
            ,tb.dish_unicode
            ,tb.task_start_time
            ,tb.task_end_time
            ,SUM(ty.qty) AS table_qty
    FROM    tb
    JOIN    (
                SELECT  store_code
                        ,open_time --开台时间
                        ,SUM(busi_table_cou) AS qty
                        ,ds
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds >= '${bizdate_21}'
                AND     ds <= '${bizdate}'
                AND     pay_status = 2 --AND store_name = '北京六十店'
                GROUP BY store_code
                         ,open_time
                         ,ds
            ) AS ty
    ON      tb.store_code = ty.store_code
    AND     ty.open_time >= tb.task_start_time
    AND     ty.open_time <= tb.task_end_time --WHERE tb.store_name = '北京六十店'
    GROUP BY tb.store_code
             ,tb.store_name
             ,tb.task_id
             ,tb.dish_unicode
             ,tb.task_start_time
             ,tb.task_end_time
)
,dc AS 
(
    SELECT  tb.store_code
            ,tb.store_name
            ,tb.task_id
            ,tb.dish_unicode
            ,tb.task_start_time
            ,tb.task_end_time
            ,tb1.dish_qty
            ,tb1.dish_price
            ,ty.table_qty
    FROM    tb
    JOIN    tb1
    ON      tb.store_code = tb1.store_code
    AND     tb.dish_unicode = tb1.dish_unicode
    AND     tb1.task_start_time = tb.task_start_time
    AND     tb1.task_end_time = tb.task_end_time
    JOIN    tb_qty AS ty
    ON      tb.store_code = ty.store_code
    AND     ty.dish_unicode = tb.dish_unicode
    AND     ty.task_start_time = tb.task_start_time
    AND     ty.task_end_time = tb.task_end_time --WHERE tb.store_name LIKE '%北京%'
    --  AND tb.dish_unicode = '1001932'
) --合计
,hj_tb AS 
(
    SELECT  store_code
            ,SUM(real_qty) AS real_qty
    FROM    alg_prd.ods_forecast_sale_table_basedata_di AS a
    WHERE   ds >= '${bizdate_21}'
    AND     ds <= '${bizdate}'
    GROUP BY store_code
)
,hj_dish AS 
(
    SELECT  store_code
            ,dish_unicode
            ,SUM(sale_quantity) AS sale_quantity
    FROM    alg_prd.ods_forecast_dish_sale_pocket_basedata_di AS a
    WHERE   ds >= '${bizdate_21}'
    AND     ds <= '${bizdate}'
    GROUP BY store_code
             ,dish_unicode
) ---合计城市
,fdc AS 
(
    SELECT  ct.area_city_id
            ,ct.area_city_name
            ,d.dish_unicode
            ,SUM(d.sale_quantity) AS dish_qty
            ,SUM(t.real_qty) AS table_qty
    FROM    hj_tb AS t
    JOIN    hj_dish AS d
    ON      t.store_code = d.store_code
    JOIN    (
                SELECT  store_code
                        ,area_city_id
                        ,MAX(area_city_name) AS area_city_name
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
                AND     store_type = '大陆'
                AND     store_status_code = '0'
                GROUP BY store_code
                         ,area_city_id
            ) AS ct
    ON      t.store_code = ct.store_code
    WHERE   
EXISTS(
                SELECT  1
                FROM    dc
                WHERE   d.store_code = dc.store_code
                AND     d.dish_unicode = dc.dish_unicode
            ) 
    GROUP BY ct.area_city_id
             ,ct.area_city_name
             ,d.dish_unicode
) --动促店品
,dc_ct AS 
(
    SELECT  ct.area_city_id
            ,ct.area_city_name
            ,dc.dish_unicode
            ,AVG(dc.dish_price) AS dish_price
            ,SUM(dc.dish_qty) AS dish_qty
            ,SUM(dc.table_qty) AS table_qty
            ,SUM(dc.dish_qty) / SUM(dc.table_qty) AS ratio
    FROM    dc
    JOIN    (
                SELECT  store_code
                        ,area_city_id
                        ,MAX(area_city_name) AS area_city_name
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
                AND     store_type = '大陆'
                AND     store_status_code = '0'
                GROUP BY store_code
                         ,area_city_id
            ) AS ct
    ON      dc.store_code = ct.store_code
    GROUP BY ct.area_city_id
             ,ct.area_city_name
             ,dc.dish_unicode
) --非动促城市维度
,fdc_ct AS 
(
    SELECT  fdc.area_city_id
            ,fdc.area_city_name
            ,fdc.dish_unicode
            ,fdc.dish_qty - dc_ct.dish_qty AS dish_qty
            ,fdc.table_qty - dc_ct.table_qty AS table_qty
            ,(
                        fdc.dish_qty - dc_ct.dish_qty
            ) / (
                        fdc.table_qty - dc_ct.table_qty
            ) AS ratio
    FROM    fdc
    JOIN    dc_ct
    ON      fdc.area_city_id = dc_ct.area_city_id
    AND     fdc.dish_unicode = dc_ct.dish_unicode
)
INSERT OVERWRITE TABLE alg_prd.dwd_urgent_replace_ratio_df PARTITION (ds = '${bizdate}')
SELECT dc_ct.area_city_id
      ,dc_ct.area_city_name
      ,dc_ct.dish_unicode
      ,du.dish_type_children_name
      ,dc_ct.dish_price
      ,du.dish_name
      ,dc_ct.dish_qty   AS dc_dish_qty
      ,dc_ct.table_qty  AS dc_table_qty
      ,dc_ct.ratio      AS dc_ratio
      ,fdc_ct.dish_qty  AS fdc_dish_qty
      ,fdc_ct.table_qty AS fdc_table_qty
      ,fdc_ct.ratio     AS fdc_ratio
      ,dc_ct.ratio/fdc_ct.ratio     AS ev_ratio
FROM    dc_ct
LEFT JOIN fdc_ct
ON      dc_ct.area_city_id = fdc_ct.area_city_id
AND     dc_ct.dish_unicode = fdc_ct.dish_unicode
LEFT JOIN (SELECT  dish_unicode
                  ,MAX(dish_name) AS dish_name
                  ,MAX(dish_type_children_name) AS dish_type_children_name
          FROM    cmdm.dim_itm_dish
          WHERE   ds = MAX_PT('cmdm.dim_itm_dish')
          GROUP BY dish_unicode) AS du
      ON dc_ct.dish_unicode = du.dish_unicode
WHERE   fdc_ct.dish_qty > 100
AND     dc_ct.dish_qty > 100
AND     fdc_ct.table_qty > 0
AND     fdc_ct.ratio > 0
;
