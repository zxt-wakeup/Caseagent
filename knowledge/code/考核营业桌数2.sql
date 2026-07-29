--odps sql 
--********************************************************************--
--创建时间:2019-06-05 22:21:50
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE;
--1.营业桌数

SELECT  SUM(busi_table_cou) AS busi_table_cou
--,COUNT(DISTINCT mbr_id) AS login_mbr
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds >= '20230401'
AND     ds <= '20230531'
AND     pay_status = '2'
AND     store_type = '大陆'
and     (
                TO_CHAR(open_time,'HH:mi') > '21:59'
            OR  TO_CHAR(open_time,'HH:mi') <= '07:00'
        )
;


--2.考核营业桌数
SELECT  SUM(
            CASE    WHEN t_scope.discount_code IN (69,88) OR t_scope.discount_scope IN (100,88) THEN t_scope.busi_table_cou
                    WHEN t_scope.discount_scope IN (80) THEN t_scope.busi_table_cou * 0.9
                    WHEN t_scope.discount_scope IN (70) THEN t_scope.busi_table_cou * 0.7 
                    ELSE 0 
            END
        ) AS table_num_assess    -- 营业桌数(考核)
FROM    (
            SELECT  t_pos.busi_date    -- 营业日期
                    ,t_pos.store_code    -- 门店编码
                    ,t_pos.store_name    -- 门店名称
                    ,t_pos.pos_id    -- pos账单id
                    ,t_pos.discount_rate    -- 账单折扣率
                    ,t_pos.is_empl_dining    -- 是否员工餐
                    ,t_pos.is_ustu_discount    -- 是否大学支付宝
                    ,t_pos.sale_pattern    -- 销售模式(in堂吃,out外卖,send 外送)
                    ,CASE    WHEN t_pos.is_empl_dining = '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <= 50 THEN 50
                             WHEN t_pos.is_empl_dining = '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <= 80 AND t_pos.discount_rate > 50 THEN 80
                             WHEN t_pos.is_ustu_discount = '1' AND t_pos.discount_rate <= 69 THEN 69
                             WHEN t_pos.is_ustu_discount = '1' AND t_pos.discount_rate <= 88 AND t_pos.discount_rate > 69 THEN 88
                             WHEN t_pos.is_empl_dining != '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <= 90 AND t_pos.discount_rate > 0 THEN 90 
                             ELSE -1 
                     END AS discount_code    -- 折扣率(50员工餐5折,80员工餐8折,69大学生69折,88大学生88折,90其他9折,-1其他)
                    ,CASE    when ( t_pos.is_ustu_discount != '1' AND NVL(t_pos.rate,0) >= 1 ) OR ( t_pos.is_ustu_discount = '1' AND t_pos.discount_rate IS NULL ) THEN 100
                             WHEN t_pos.is_ustu_discount != '1' AND NVL(t_pos.rate,0) >= 0.88 AND NVL(t_pos.rate,0) < 1 THEN 88
                             WHEN t_pos.is_ustu_discount != '1' AND NVL(t_pos.rate,0) >= 0.8 AND NVL(t_pos.rate,0) < 0.88 THEN 80
                             WHEN t_pos.is_ustu_discount != '1' AND NVL(t_pos.rate,0) >= 0.7 AND NVL(t_pos.rate,0) < 0.8 THEN 70
                             WHEN t_pos.is_ustu_discount != '1' AND NVL(t_pos.rate,0) < 0.7 THEN 00 
                             ELSE NULL 
                     END AS discount_scope    -- 折扣范围(实收金额/原始金额，100:无折扣,88:88折-无折扣,8:8折-88折,7:7折--8折,0:7折及一下,null其他)
                    ,CASE    WHEN TO_CHAR(t_pos.bill_time,'HH') >= '08' AND TO_CHAR(t_pos.bill_time,'HH') <= '15' THEN NVL(t_pos.busi_table_cou,0) 
                             ELSE 0 
                     END AS table_num_am    -- 营业桌数(考核折合前)-上午	
                    ,CASE    WHEN TO_CHAR(t_pos.bill_time,'HH') < '08' OR TO_CHAR(t_pos.bill_time,'HH') > '15' THEN NVL(t_pos.busi_table_cou,0) 
                             ELSE 0 
                     END AS table_num_pm    -- 营业桌数(考核折合前)-下午
                    ,bill_time
                    ,t_pos.ds
                    ,busi_table_cou
                    ,open_time
            FROM    (
                        SELECT  TO_CHAR(busi_date,'yyyymmdd') AS busi_date    -- 营业日期
                                ,store_code    -- 门店编码
                                ,store_name    -- 门店名称
                                ,pos_id    -- pos账单id
                                ,discount_rate    -- 账单折扣率
                                ,is_empl_dining    -- 是否员工餐
                                ,is_ustu_discount    -- 是否大学支付宝
                                ,DECODE(
                                    CAST(sales_mode AS INT)
                                    ,1
                                    ,'in'
                                    ,2
                                    ,'out'
                                    ,3
                                    ,'send'
                                ) AS sale_pattern    -- 销售模式(in堂吃,out外卖,send 外送)
                                ,bill_time    -- 结账时间
                                ,CASE    WHEN is_take_out_table = '1' THEN 0 ELSE CASE
                                         WHEN bill_origin_money >= 50 AND bill_origin_money != NVL(goods_money,0) THEN CASE
                                         WHEN bill_origin_money >= 300 AND NVL(busi_table_cou,0) = 0 THEN 1 
                                         ELSE NVL(busi_table_cou,0) 
                                 END ELSE 0 END END AS busi_table_cou    -- 营业桌数(考核折合前)
                                ,busi_table_cou AS busi_table_cou_org    -- 营业桌数
                                ,NVL(person_cou,0) AS person_cou    -- 就餐人数
                                ,NVL(service_money,0) AS service_money_ti    -- 服务费(含税)
                                ,IF(is_area_room = 1,NVL(actual_bill_money,0),0) AS account_room_ti    -- 包间收入(含税)
                                ,NVL(goods_money,0) AS goods_money_ti    -- 销售商品收入(含税)
                                ,NVL(actual_bill_money,0) - NVL(goods_money,0) AS account_dish_ti    -- 菜品收入(含税)(实际收入-商品收入)
                                ,NVL(bill_origin_money,0) - NVL(goods_money,0) AS origin_dish_ti    -- 原始菜品收入（原始金额-商品收入）
                                ,NVL(bill_origin_money,0) AS bill_origin_money_ti    -- 账单原始金额(含税)
                                ,NVL(account_money,0) AS account_money_ti    -- 账单应付款(含税)
                                ,NVL(actual_bill_money,0) AS account_actual_ti    -- 营业收入(含税)(账单应付款-赠卡金额-积分抵现金额-现金券金额)
                                ,actual_bill_money / NULLIF(bill_origin_money,0) AS rate    -- 账单实际折扣率(实收金额/原始金额)
                                ,ds
                                ,table_money AS table_money_ti    -- 桌台费用
                                ,taxation_money AS taxation_money    -- 税金
                                ,is_take_out_table
                                ,open_time
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds >= '20230401'
                        AND     ds <= '20230531'
                        AND     pay_status = '2'
                        AND     store_type = '大陆'
                    ) t_pos
        ) t_scope
WHERE   ds >= '20230401'
AND     ds <= '20230531'
and     (
                TO_CHAR(open_time,'HH:mi') > '21:59'
            OR  TO_CHAR(open_time,'HH:mi') <= '07:00'
        )


--3.登陆会员数
SELECT 
years_tag,cnt 
FROM 
(
SELECT  
b.years_tag
,COUNT(DISTINCT a.mbr_id) OVER (PARTITION BY b.years_tag) AS cnt 
--COUNT(DISTINCT a.mbr_id)
--,COUNT(DISTINCT a.mbr_id ) AS sex_login
--,COUNT(DISTINCT b.mbr_id ) AS sex_login
FROM    (
            SELECT  mbr_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds >= '20230401'
            AND     ds <= '20230531'
            AND     pay_status = '2'
            AND     store_type = '大陆'
            and     (
                            TO_CHAR(open_time,'HH:mi') > '21:59'
                        OR  TO_CHAR(open_time,'HH:mi') <= '07:00'
                    )
            AND     mbr_id IS NOT NULL
        ) a
JOIN    (
            SELECT  mbr_id
                    ,DATEDIFF(GETDATE(),birthday_solar,'yyyy') AS years
                    ,CASE    WHEN DATEDIFF(GETDATE(),birthday_solar,'yyyy') < 18 THEN 1
                             WHEN DATEDIFF(GETDATE(),birthday_solar,'yyyy') >= 18 AND DATEDIFF(GETDATE(),birthday_solar,'yyyy') <= 23  THEN 2
                             WHEN DATEDIFF(GETDATE(),birthday_solar,'yyyy') >= 24 AND DATEDIFF(GETDATE(),birthday_solar,'yyyy') <= 30  THEN 3  
                             WHEN DATEDIFF(GETDATE(),birthday_solar,'yyyy') >= 31 AND DATEDIFF(GETDATE(),birthday_solar,'yyyy') <= 40  THEN 4
                             WHEN DATEDIFF(GETDATE(),birthday_solar,'yyyy') >= 41 AND DATEDIFF(GETDATE(),birthday_solar,'yyyy') <= 49  THEN 5
                             WHEN DATEDIFF(GETDATE(),birthday_solar,'yyyy') >= 50 THEN 6
                             ELSE 0
                     END AS years_tag
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
        ) b
ON      a.mbr_id = b.mbr_id
--WHERE b.years_tag = '1'
)
GROUP BY years_tag,cnt 
;



--3.消费频次
SELECT  COUNT(1)
FROM    (
            SELECT  a.mbr_id
                    ,COUNT(a.mbr_id) AS mbr_cnt
            FROM    (
                        SELECT  *
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds >= '20230401'
                        AND     ds <= '20230531'
                        AND     pay_status = '2'
                        AND     store_type = '大陆'
                        and     (
                                        TO_CHAR(open_time,'HH:mi') > '21:59'
                                    OR  TO_CHAR(open_time,'HH:mi') <= '07:00'
                                )
                        AND     mbr_id IS NOT NULL
                    ) a
            JOIN    (
                        SELECT  *
                        FROM    cmdm.dim_mbr_basic
                        WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
                    --AND     mbr_status_code = '0'
                    --AND     mbr_sex_code IS NULL  --'1' --'2') --0女 1男 null未填写性别
                    ) b
            ON      a.mbr_id = b.mbr_id
            GROUP BY a.mbr_id
            HAVING  COUNT(a.mbr_id) = 1    --1 2 3 4 5 6
        ) 
;


--2.营业桌数V2
SELECT  SUM(
            (
                CASE    WHEN is_take_out_table = '1' THEN 0 ELSE (CASE
                        WHEN bill_origin_money >= 50 AND bill_origin_money != nvl(goods_money,0) THEN (CASE
                        WHEN bill_origin_money >= 300 AND nvl(busi_table_cou,0) = 0 THEN 1 
                        ELSE nvl(busi_table_cou,0) 
                END) ELSE 0 END) END
            )
        ) AS busi_table_cou    -- 营业桌数(考核折合前)
        ,SUM(busi_table_cou)    -- 原始营业桌数
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds = '20230508'
AND     pay_status = '2'
AND     store_name = '北京四十五店'
AND     time_region = '22:00-(次)07:59'
;








