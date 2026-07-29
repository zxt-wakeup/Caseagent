--odps sql 
--********************************************************************--
--创建时间:2023-10-12 15:59:36
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（菜品动促历史数据）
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
            ,dish_unicode
            ,order_dish_id
    FROM    edw_prd.dwd_trd_order_task_di AS a
    WHERE   ds >= '${bizdate_21}'
    AND     ds <= '${bizdate}'
  --AND store_code = '112674'
    GROUP BY store_code
            ,store_name
            ,dish_unicode
            ,order_dish_id
),
dc_qty AS ( SELECT  a.store_code
                    ,b.dish_unicode
                    ,order_dish_id
                    ,a.ds
                    ,SUM(IF(dish_abnormal_status = 'retreat',0,quantity)) AS qty
            FROM    edw_prd.dwd_trd_order_di AS a
            JOIN    (
                        SELECT  store_code
                                ,dish_code
                                ,mdm_dish_id
                                ,dish_unicode
                                ,ds
                        FROM    cmdm.dim_itm_dish
                        WHERE   ds = '${bizdate}' --AND is_delete = 'N' 
                        --AND is_sale = 'Y'
                    ) b
            ON      b.ds = a.ds
            AND     b.mdm_dish_id = a.dish_connect_stan_id
            WHERE   a.ds = '${bizdate}'
            AND     is_combo_detail = 'N'
            GROUP BY a.store_code
                     ,b.dish_unicode
                     ,order_dish_id
                     ,a.ds)
INSERT OVERWRITE TABLE alg_prd.dwd_urgent_history_df PARTITION (ds = '${bizdate}')
    SELECT tb.store_code
          ,tb.store_name
          ,tb.dish_unicode
          ,SUM(qty) AS qty
    FROM tb
    JOIN dc_qty AS b
      ON tb.store_code = b.store_code
     AND tb.dish_unicode = b.dish_unicode
     AND tb.order_dish_id = b.order_dish_id
    GROUP BY tb.store_code
            ,tb.store_name
            ,tb.dish_unicode
;
