--odps sql 
--********************************************************************--
--创建时间:2023-08-15 13:54:17
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT  pos.ds
        ,store_name
        ,pc.pc
        ,COUNT(DISTINCT pos.mbr_id) AS 会员消费人数
        ,COUNT(DISTINCT pos.pos_id) AS 会员消费账单数
        ,SUM(receivable_money) AS 应收
        ,SUM(actual_bill_money) AS 实收
        ,SUM(
            CASE    WHEN dish_name LIKE "%安格斯相间肥牛%" THEN quantity 
                    ELSE 0 
            END
        ) AS 安格斯肥牛菜品销售数量
        ,SUM(
            CASE    WHEN dish_name LIKE "%安格斯相间肥牛%" THEN dish_price*quantity 
                    ELSE 0 
            END
        ) AS 安格斯肥牛售卖原始金额
        ,SUM(
            CASE    when (dish_name LIKE "%安格斯相间肥牛%" AND NVL(dish_abnormal_status,0) NOT IN ('retreat','freeCharge','gift')) THEN actual_price*quantity 
                    ELSE 0 
            END
        ) AS 安格斯肥牛售卖实际金额
        ,SUM(
            CASE    WHEN dish_name LIKE "%澳洲羊肩肉%" THEN quantity 
                    ELSE 0 
            END
        ) AS 澳大利亚羊肉肩菜品销售数量
        ,SUM(
            CASE    WHEN dish_name LIKE "%澳洲羊肩肉%" THEN dish_price*quantity 
                    ELSE 0 
            END
        ) AS 澳大利亚羊肉肩售卖原始金额
        ,SUM(
            CASE    when (dish_name LIKE "%澳洲羊肩肉%" AND NVL(dish_abnormal_status,0) NOT IN ('retreat','freeCharge','gift')) THEN actual_price*quantity 
                    ELSE 0 
            END
        ) AS 澳大利亚羊肉肩售卖实际金额
FROM    (
            SELECT  ds
                    ,dish_name
                    ,pos_id
                    ,quantity
                    ,dish_price
                    ,actual_price
                    ,dish_abnormal_status
            FROM    edw_prd.dwd_trd_order_di
            WHERE   ds BETWEEN '20230601'
            AND     '20230831'
            AND     dish_type = '1'
            --AND NVL(dish_abnormal_status,0)  NOT IN ('retreat','freeCharge','gift')
            and     (dish_name LIKE "%安格斯相间肥牛%" OR dish_name LIKE "%澳洲羊肩肉%" )
        ) dish
RIGHT JOIN (
               SELECT  pos_id    -- 账单id
                       ,mbr_id    -- 会员id
                       ,ds
                       ,store_name
                       ,actual_bill_money    --实付
                       ,receivable_money
               FROM    edw_prd.dwd_trd_pos_bill_di
               WHERE   ds BETWEEN '20230601'
               AND     '20230831'
               AND     pay_status = '2'
               AND     store_name LIKE "%美国%"
               AND     mbr_id IS NOT NULL    --IN (select mbr_id FROM alg_prd_dev.mgpc)
           ) pos
ON      pos.pos_id = dish.pos_id
AND     pos.ds = dish.ds
JOIN    (
            SELECT  mbr_id
                    --,store_name
                    ,pc
            FROM    alg_prd_dev.mgpc
        ) pc
ON pos.mbr_id =  pc.mbr_id
GROUP BY pos.ds
,store_name
,pc.pc






