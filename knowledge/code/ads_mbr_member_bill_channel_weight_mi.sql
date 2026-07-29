--odps sql 
--********************************************************************--
--创建时间:2023-09-05 20:14:11
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE
;

INSERT OVERWRITE TABLE ads_mbr_member_bill_channel_weight_mi PARTITION (ms)
SELECT  UUID() AS data_id -- 数据ID
        ,busi_date AS adb_time
        ,GETDATE() AS etl_time
        ,store_code
        ,store_name
        ,CASE   WHEN activity_parent_type = '门店' THEN '门店发券'
                WHEN activity_parent_type = '其他' THEN '线下营销'
                WHEN activity_parent_type IS NULL THEN '线下流量'
                ELSE activity_parent_type
        END activity_parent_type
        ,activity_type
        ,activity_name
        ,SUM(busi_table_cou_weight) AS busi_table_cou_weight
        ,SUM(table_num_assess_before_weight) AS table_num_assess_before_weight
        ,SUM(table_num_assess_weight) AS table_num_assess_weight
        ,'${month}' AS ms
FROM    (
            SELECT  busi_date
                    ,store_code
                    ,store_name
                    ,activity_parent_type
                    ,activity_type
                    ,activity_name
                    ,pos_id
                    ,(
                                busi_table_cou * weight
                    ) AS busi_table_cou_weight --统计桌数_权重
                    ,(
                                table_num_assess_before * weight
                    ) table_num_assess_before_weight --考核桌数_折算前_权重
                    ,(
                                table_num_assess * weight
                    ) table_num_assess_weight --考核桌数_权重
            FROM    (
                        SELECT  busi_date
                                ,store_code
                                ,store_name
                                ,activity_parent_type
                                ,activity_type
                                ,activity_name
                                ,pos_id
                                ,busi_table_cou --统计桌数(核销桌数)
                                ,table_num_assess_before --营业桌数(考核桌数_折算前)
                                ,table_num_assess --考核桌数(营业桌数*比例)
                                ,CASE   WHEN total_reduce_money = 0 THEN 1
                                        WHEN total_reduce_money != 0 THEN (
                                                    reduce_money / total_reduce_money
                                        )
                                END AS weight
                        FROM    edw_prd.dwd_mbr_bill_assess_detail_mi
                        WHERE   ms = '${month}'
                        UNION ALL 
                        -- 支付宝
                        SELECT  busi_date
                                ,store_code
                                ,store_name
                                ,'大学生' activity_parent_type
                                ,CASE   WHEN is_ustu_discount = '1'
                                            AND discount_rate <= 69 THEN '69折'
                                        WHEN is_ustu_discount = '1'
                                            AND discount_rate <= 88
                                            AND discount_rate > 69 THEN '88折'
                                        ELSE NULL
                                END activity_type
                                ,CASE   WHEN is_ustu_discount = '1'
                                            AND discount_rate <= 69 THEN '69折'
                                        WHEN is_ustu_discount = '1'
                                            AND discount_rate <= 88
                                            AND discount_rate > 69 THEN '88折'
                                        ELSE NULL
                                END  activity_name
                                ,pos_id
                                ,busi_table_cou
                                ,main.assess_table_cou table_num_assess_before
                                ,table_num_assess
                                ,1 AS weight
                        FROM    (
                                    SELECT  *
                                            ,(
                                                        CASE   WHEN t_scope.discount_code IN (69,88)
                                                                    OR t_scope.discount_scope IN (100,88) THEN t_scope.assess_table_cou
                                                                WHEN t_scope.discount_scope IN (80) THEN t_scope.assess_table_cou * 0.9
                                                                WHEN t_scope.discount_scope IN (70) THEN t_scope.assess_table_cou * 0.7
                                                                ELSE 0
                                                        END
                                            ) AS table_num_assess
                                    FROM    (
                                                SELECT  CASE    WHEN t_pos.is_empl_dining = '1'
                                                                    AND t_pos.is_ustu_discount != '1'
                                                                    AND t_pos.discount_rate <= 50 THEN 50
                                                                WHEN t_pos.is_empl_dining = '1'
                                                                    AND t_pos.is_ustu_discount != '1'
                                                                    AND t_pos.discount_rate <= 80
                                                                    AND t_pos.discount_rate > 50 THEN 80
                                                                WHEN t_pos.is_ustu_discount = '1'
                                                                    AND t_pos.discount_rate <= 69 THEN 69
                                                                WHEN t_pos.is_ustu_discount = '1'
                                                                    AND t_pos.discount_rate <= 88
                                                                    AND t_pos.discount_rate > 69 THEN 88
                                                                ELSE -1
                                                        END AS discount_code
                                                        ,CASE   WHEN (
                                                                            t_pos.is_ustu_discount != '1'
                                                                                AND NVL(t_pos.rate,0) >= 1
                                                                )
                                                                    OR (
                                                                            t_pos.is_ustu_discount = '1'
                                                                                AND t_pos.discount_rate IS NULL
                                                                ) THEN 100
                                                        END AS discount_scope
                                                        ,*
                                                FROM    (
                                                            SELECT  *
                                                                    ,(
                                                                                CASE   WHEN bill_origin_money >= 50
                                                                                            AND bill_origin_money != NVL(goods_money,0) THEN CASE   WHEN bill_origin_money >= 300
                                                                                                    AND NVL(busi_table_cou,0) = 0 THEN 1
                                                                                                ELSE NVL(busi_table_cou,0)
                                                                                        END
                                                                                        ELSE 0
                                                                                END
                                                                    ) AS assess_table_cou
                                                                    ,actual_bill_money / NULLIF(bill_origin_money,0) AS rate
                                                            FROM    edw_prd.dwd_trd_pos_bill_di
                                                            WHERE   SUBSTR(ds,1,6) = '${month}'
                                                            AND     store_type = '大陆'
                                                            AND     pay_status = '2'
                                                        ) t_pos
                                            ) t_scope
                                ) main
                        WHERE   is_ustu_discount = '1'

                    ) t
        ) t
GROUP BY busi_date
         ,store_code
         ,store_name
         ,CASE   WHEN activity_parent_type = '门店' THEN '门店发券'
                 WHEN activity_parent_type = '其他' THEN '线下营销'
                 WHEN activity_parent_type IS NULL THEN '线下流量'
                 ELSE activity_parent_type
         END
         ,activity_type
         ,activity_name
;

