--@exclude_input=alg_prd.src_scm_pos_order_consume_hh
--odps sql 
--********************************************************************--
--创建时间:2023-06-01 15:20:38
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE ods_scm_pos_order_consume_hf PARTITION (ds=${bizdate})
SELECT (CASE 
            WHEN t1.id IS NULL THEN t2.id
            ELSE t1.id
        END ) AS id
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.shop_id
            ELSE t1.shop_id
        END ) AS shop_id
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.dish_name
            ELSE t1.dish_name
        END ) AS dish_name
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.dish_code
            ELSE t1.dish_code
        END ) AS dish_code
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.dish_type
            ELSE t1.dish_type
        END ) AS dish_type
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.dish_short_code
            ELSE t1.dish_short_code
        END ) AS dish_short_code
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.sale_manner
            ELSE t1.sale_manner
        END ) AS sale_manner
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.dish_price
            ELSE t1.dish_price
        END ) AS dish_price
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.order_id
            ELSE t1.order_id
        END ) AS order_id
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.consume_date
            ELSE t1.consume_date
        END ) AS consume_date
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.consume_num
            ELSE t1.consume_num
        END ) AS consume_num
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.order_uni_code
            ELSE t1.order_uni_code
        END ) AS order_uni_code
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.channel
            ELSE t1.channel
        END ) AS channel
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.deal
            ELSE t1.deal
        END ) AS deal
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.bill_no
            ELSE t1.bill_no
        END ) AS bill_no
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.busi_date
            ELSE t1.busi_date
         END) AS busi_date
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.bill_dish_type
            ELSE t1.bill_dish_type
        END ) AS bill_dish_type
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.pot_type
            ELSE t1.pot_type
        END ) AS pot_type
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.create_time
            ELSE t1.create_time
        END ) AS create_time
        ,(CASE 
            WHEN t1.id IS NULL THEN t2.update_time
            ELSE t1.update_time
        END ) AS update_time
FROM(
    SELECT
        id,
        shop_id,
        dish_name,
        dish_code,
        dish_type,
        dish_short_code,
        sale_manner,
        dish_price,
        order_id,
        consume_date,
        consume_num,
        order_uni_code,
        channel,
        deal,
        bill_no,
        busi_date,
        bill_dish_type,
        pot_type,
        create_time,
        update_time
     FROM src_scm_pos_order_consume_hh
     WHERE   ds = '${bizdate}' 
    )t1
FULL OUTER JOIN(
    SELECT
      id,
      shop_id,
      dish_name,
      dish_code,
      dish_type,
      dish_short_code,
      sale_manner,
      dish_price,
      order_id,
      consume_date,
      consume_num,
      order_uni_code,
      channel,
      deal,
      bill_no,
      busi_date,
      bill_dish_type,
      pot_type,
      create_time,
      update_time
     FROM ods_scm_pos_order_consume_hf
     WHERE   ds = '${yesterday}' 
)t2
ON t1.id = t2.id;