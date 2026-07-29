WITH bill_dy AS 
(
    SELECT  channel
            ,check_code AS pos_id
            ,SUM(sum_quan) coupon_num
            ,SUM(sum_quan * price) hx_money
    FROM    (
                SELECT  check_code
                        ,template_name
                        ,template_id
                        ,discount_price AS origin_price
                        ,TO_CHAR(discount_price - verify_reduce_money) AS price
                        ,'抖音' AS channel
                        ,coupon_name
                        ,COUNT(coupon_code) AS sum_quan
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
                AND     activity_parent_type = '抖音'
                GROUP BY check_code
                         ,template_name
                         ,template_id
                         ,discount_price
                         ,verify_reduce_money
                         ,coupon_name
            ) tmp
    GROUP BY channel
             ,check_code
) --抖音                                --posID    --券模板名    --券模板ID    --原价    --售价    --券类型名称    ---核销量
,bill_zfb AS 
(
    SELECT  channel
            ,table_bill_id AS pos_id
            ,SUM(sum_quan) coupon_num
            ,SUM(MONEY) hx_money
    FROM    (
                SELECT  ds
                        ,table_bill_id
                        ,shop_id
                        ,coupon_code
                        ,name
                        ,SUM(MONEY) money
                        ,COUNT(name) sum_quan
                        ,"支付宝" AS channel
                FROM    udi.ods_pos_pro_coupon_log_df
                WHERE   ds = MAX_PT('udi.ods_pos_pro_coupon_log_df')
                AND     dr = 'N'
                AND     name IN ('6.9折折扣券','9.90元特价券','8.8折折扣券')
                AND     (
                            table_bill_id IS NOT NULL
                            AND     table_bill_id <> ''
                )
                GROUP BY ds
                         ,table_bill_id
                         ,shop_id
                         ,coupon_code
                         ,name
            ) tmp
    GROUP BY channel
             ,table_bill_id
) -- 支付宝          
,bill_mt AS 
(
    SELECT  channel
            ,table_bill_id AS pos_id
            ,SUM(sum_quan) coupon_num
            ,SUM(dealprice) hx_money
    FROM    (
                SELECT  table_bill_id
                        ,COUNT(DISTINCT couponcode) AS sum_quan
                        ,dealtype AS typee
                        ,dealid
                        ,dealprice
                        ,dealvalue
                        ,"美团" AS channel
                FROM    udi.ods_pos_pro_pay_detail_df_mid
                WHERE   ds = MAX_PT('udi.ods_pos_pro_pay_detail_df_mid')
                GROUP BY table_bill_id
                         ,dealtype
                         ,dealid
                         ,dealprice
                         ,dealvalue
            ) tmp
    GROUP BY channel
             ,table_bill_id
) --美团                                --核销券数量    --券名称    --券模版id    --售价    --原价
INSERT OVERWRITE TABLE uds_dev.ads_mbr_tripartite_index_di PARTITION (ds = '${bizdate}')
--将账单对应的会员是否有过历史消费等，打上标签
--支付宝 + 美团 +抖音
-- 日维度
SELECT  UUID() AS data_id -- 数据ID
        ,GETDATE() AS etl_time
        ,range_type
        ,range_value
        ,channel AS channel --渠道名称
        -- 平台流量指标	
        ,NULL AS imp_times --曝光次数（万）
        ,NULL AS CTR --CTR
        ,NULL AS access_times --访问次数（万）
        -- 转化效果指标	
        ,NULL AS fg_rate --访购率
        ,SUM(coupon_all.coupon_num) AS hx_coupon_num --核销券数（万）
        ,NULL AS hx_coupon_rate --核销券比例
        ,SUM(pos.actual_bill_money) AS gmv --"GMV（万元）" 用户支付金额
        ,CAST(SUM(coupon_all.hx_money) AS DOUBLE) AS gtv --"GTV（万元）" 用户核销金额
        ,CAST(SUM(coupon_all.hx_money) / SUM(pos.actual_bill_money) AS DOUBLE) AS hx_rate --核销率 GTV / GMV
        ,CAST(SUM(coupon_all.hx_money) / COUNT(DISTINCT pos.mbr_id) AS DOUBLE) AS hx_money_person_avg --人均核销金额（元）
        -- 经营效果指标	
        ,SUM(busi_table_cou) yl_table_num --"引流桌数（万）"
        ,SUM(pos.receivable_money) AS yl_money --"引流金额（万元）"
        ,NULL AS yl_fantai_rate --引流翻台率
        ,NULL AS yl_table_num_rate --引流桌数贡献率
        ,CAST(SUM(pos.actual_bill_money - coupon_all.hx_money) AS DOUBLE) AS yl_new_money --引流门店新增金额（万元）
        ,NULL AS ROI --ROI
        ,NULL AS yl_cost_table_avg --桌均引流成本（元/桌）
        -- 新老客运营效果指标	
        ,COUNT(DISTINCT IF(is_new_mbr = 'Y',pos.mbr_id,NULL)) AS hx_new_mbr -- "品牌核销新客（万人）"
        ,COUNT(DISTINCT IF(is_new_mbr = 'Y',pos.mbr_id,NULL)) / COUNT(DISTINCT pos.mbr_id) AS hx_new_rate --新客占比
        ,COUNT(DISTINCT IF(is_activating_mbr = 'Y',pos.mbr_id,NULL)) AS ch_person_num_90days --"90天促活人数（万人）"
        ,COUNT(DISTINCT IF(is_activating_mbr = 'Y',pos.actual_bill_money,NULL)) AS ch_money_90days --90天促活金额（万元）
        ,SUM(busi_table_cou) / COUNT(DISTINCT pos.mbr_id) AS hx_freq --核销频次
FROM    (
            -- 日
            SELECT  '天维度' AS range_type
                    ,ds AS range_value
                    ,*
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   SUBSTRING(ds,1,6) = '${cur_month}'
            AND     pay_status = '2'
            UNION ALL -- 月
            SELECT  '月维度' AS range_type
                    ,SUBSTRING(ds,1,6) AS range_value
                    ,*
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   SUBSTRING(ds,1,6) = '${cur_month}'
            AND     pay_status = '2'
            UNION ALL -- 年
            SELECT  '年维度' AS range_type
                    ,SUBSTRING(ds,1,4) AS range_value
                    ,*
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds > 0
            AND     pay_status = '2'
            UNION ALL -- 周
            SELECT  '周维度' AS range_type
                    ,CONCAT(t2.ys,'年第',t2.week_year_day,'周') AS range_value
                    ,t1.*
            FROM    edw_prd.dwd_trd_pos_bill_di t1
            INNER JOIN cmdm.dim_pub_day t2
            ON      t2.ys > 0
            AND     t1.ds = REPLACE(t2.cur_day,'-','')
            WHERE   ds > 0
            AND     pay_status = '2'
        ) pos
INNER JOIN  (
                SELECT  *
                FROM    bill_dy
                UNION ALL
                SELECT  *
                FROM    bill_zfb
                UNION ALL
                SELECT  *
                FROM    bill_mt
            ) coupon_all
ON      pos.pos_id = coupon_all.pos_id
LEFT JOIN   (
                SELECT  DISTINCT ms
                        ,mbr_id
                        ,is_new_mbr --是否拉新(Y是N否)
                        ,is_activating_mbr --上次消费时间在90-180天之剑为促活
                FROM    edw_prd.dws_mbr_store_bill_mi
                WHERE   ms > 0
            ) store_bill_mi
ON      SUBSTRING(pos.ds,1,6) = store_bill_mi.ms
AND     pos.mbr_id = store_bill_mi.mbr_id
GROUP BY pos.range_type
         ,pos.range_value
         ,coupon_all.channel
;

SELECT  CASE    WHEN bill_origin_money >= 50
                    AND bill_origin_money != NVL(goods_money,0) THEN CASE    WHEN bill_origin_money >= 300
                                    AND NVL(busi_table_cou,0) = 0 THEN 1
                                ELSE NVL(busi_table_cou,0)
                        END
                ELSE 0
        END AS assess_table_cou -- 营业桌数(考核折合前)
FROM    t
;

统计桌数: busi_table_cou



营业桌数: assess_table_cou -- 营业桌数(考核折合前)
(将 订单金额小于50 || 免单的,桌数置为0) (将实付金额大于300 && 桌数等于0的,桌数置为1)
    if: bill_origin_money >= 50 && bill_origin_money != NVL(goods_money,0)
        if: bill_origin_money >= 300 && NVL(busi_table_cou,0) = 0 → 1
        else: NVL(busi_table_cou,0) = 0
    else : 0

营业桌数(考核):table_num_assess * 系数(1 或 0.9 或 0.7)

                ,(CASE --是大学生 && 账单折扣率为69或88  ||  不是学生 && 实付/应付 >=0.88   ||   是大学生 && 账单折扣率为null 
                    WHEN t_scope.discount_code in(69,88) OR t_scope.discount_scope in(100,88) THEN t_scope.assess_table_cou
                    -- 不是大学生 &&  0.8<= 实付/应付 <0.88
                    WHEN t_scope.discount_scope in (80) THEN t_scope.assess_table_cou * 0.9
                    -- 不是大学生 &&  0.7<= 实付/应付 <0.8
                    WHEN t_scope.discount_scope in (70) THEN t_scope.assess_table_cou * 0.7
                    ELSE 0 END 
                ) AS table_num_assess -- 营业桌数(考核)

                ,CASE --打标签: 区分员工餐 5折或者9折;  学生优惠:69折或者88折
                    WHEN t_pos.is_empl_dining = '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <=50 
                        THEN 50
                    WHEN t_pos.is_empl_dining = '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <=80 AND t_pos.discount_rate >50 
                        THEN 80
                    WHEN t_pos.is_ustu_discount = '1' AND t_pos.discount_rate <=69 
                        THEN 69
                    WHEN t_pos.is_ustu_discount = '1' AND t_pos.discount_rate <=88 AND t_pos.discount_rate >69
                        THEN 88
                    ELSE -1 END AS discount_code  -- 折扣率(50支付宝5折,80支付宝8折,69大学生69折,88大学生88折,-1其他)
                ,CASE 
                    WHEN (t_pos.is_ustu_discount != '1' AND nvl(t_pos.rate,0)>=1) OR (t_pos.is_ustu_discount = '1' AND t_pos.discount_rate is null)
                        THEN 100
                    WHEN t_pos.is_ustu_discount != '1' AND nvl(t_pos.rate,0)>=0.88  AND nvl(t_pos.rate,0)<1 
                        THEN 88
                    WHEN t_pos.is_ustu_discount != '1' AND nvl(t_pos.rate,0)>=0.8  AND nvl(t_pos.rate,0)<0.88 
                        THEN 80
                    WHEN t_pos.is_ustu_discount != '1' AND nvl(t_pos.rate,0)>=0.7  AND nvl(t_pos.rate,0)<0.8 
                        THEN 70
                    WHEN t_pos.is_ustu_discount != '1' AND nvl(t_pos.rate,0)<0.7 
                        THEN 00
                    ELSE NULL END AS discount_scope -- 折扣范围(实收金额/原始金额，100:无折扣,88:88折-无折扣,8:8折-88折,7:7折--8折,0:7折及一下,null其他)

                    ;

SELECT  *
FROM    uds_dev.mbr_store_overseas_first_bill_temp_202307 t1
INNER JOIN uds.ads_pub_grant_store_df t2
ON      t2.ds = 20231011
AND     t1.store_code = t2.store_code
WHERE   store_name LIKE '%加拿大%'
LIMIT 100
;


SELECT * FROM uds_dev.ads_mbr_overseas_bill_analysis_store_mi WHERE ms=202310 LIMIT 100;





SELECT * FROM uds.ads_trd_assess_daily_report_mi WHERE  ms=202310 AND  store_name  LIKE '%加拿大%' LIMIT 100;

IF(t_store.store_status_code=0,t_store.tabs_num,0) AS tabs_num 


SELECT  store_code --门店
        ,ds
        ,SUM(IF(NVL(tabs_num,0) = 0,65,tabs_num)) AS tabs_num --门店桌子数
FROM    cmdm.dim_pub_store_basic
WHERE   SUBSTR(ds,1,6) = '${month}'
GROUP BY store_code
         ,ds
;



-- 获取门店实际桌数
SELECT  store_code
        ,SUBSTR(adb_time,1,6) AS adb_month
        ,SUM(tabs_num_mainland) AS tabs_num_mainland
FROM    edw_prd.dwt_trd_assess_daily_report_mi
WHERE   ms = '${month}'
GROUP BY store_code
         ,SUBSTR(adb_time,1,6)
;



SELECT  *
FROM    uds.ads_pub_grant_store_df
WHERE   ds = 20231012
AND     country_name = '加拿大'
;

SELECT DISTINCT country_name FROM uds_dev.mbr_store_overseas_first_bill_temp_202307;


-- 澳大利亚四店,营业桌数,对数
SELECT  store_name
        ,SUM(assess_table_cou) 营业桌数
        ,SUM(table_num_assess) 考核桌数
FROM    (
            SELECT  pos_id -- 账单id
                    ,mbr_id
                    ,busi_table_cou assess_table_cou -- 营业桌数
                    ,country_name
                    ,store_code
                    ,store_name
                    ,busi_date
                    ,bill_time
                    ,open_time
                    ,CASE   WHEN actual_bill_money / NULLIF(bill_origin_money,0) >= 0.69 THEN busi_table_cou
                            ELSE 0
                    END AS table_num_assess -- 营业桌数(考核)
            FROM    edw_prd.dwd_trd_pos_bill_di t1
            INNER JOIN  (
                            SELECT  DISTINCT store_code store_code_1
                                    ,country_name
                            FROM    uds.ads_pub_grant_store_df
                            WHERE   ds = MAX_PT('uds.ads_pub_grant_store_df')
                            AND     store_name LIKE '%澳大利亚四店%'
                        ) t2
            ON      t1.store_code = t2.store_code_1
            WHERE   SUBSTR(ds,1,6) = 202309
            AND     store_type = '非大陆'
            AND     pay_status = '2'
            AND     sales_mode != 3
        ) tmp
GROUP BY store_name
;



SELECT  pos_id -- 账单id
                    ,mbr_id
                    ,busi_table_cou assess_table_cou -- 营业桌数
                    ,country_name
                    ,store_code
                    ,store_name
                    ,busi_date
                    ,bill_time
                    ,open_time
                    ,CASE   WHEN actual_bill_money / NULLIF(bill_origin_money,0) >= 0.69 THEN busi_table_cou
                            ELSE 0
                    END AS table_num_assess -- 营业桌数(考核)
            FROM    edw_prd.dwd_trd_pos_bill_di t1
            INNER JOIN  (
                            SELECT  DISTINCT store_code store_code_1
                                    ,country_name
                            FROM    uds.ads_pub_grant_store_df
                            WHERE   ds = MAX_PT('uds.ads_pub_grant_store_df')
                            AND     store_name LIKE '%澳大利亚四店%'
                        ) t2
            ON      t1.store_code = t2.store_code_1
            WHERE   SUBSTR(ds,1,6) = 202309
            AND     store_type = '非大陆'
            AND     pay_status = '2'
            AND     sales_mode != 3
            ;

SELECT  t1.pos_id AS 订单ID
        ,t1.busi_table_cou 大陆统计桌数
        ,t2.busi_table_cou 海外统计桌数
        ,t1.*
        ,t2.*
FROM    (
            SELECT  pos_id -- 账单id
                    ,mbr_id
                    ,busi_table_cou -- 统计桌数
                    ,country_name
                    ,store_code
                    ,store_name
                    ,busi_date
                    ,bill_time
            FROM    edw_prd.dwd_trd_pos_bill_di t1
            INNER JOIN  (
                            SELECT  DISTINCT store_code store_code_1
                                    ,country_name
                            FROM    uds.ads_pub_grant_store_df
                            WHERE   ds = MAX_PT('uds.ads_pub_grant_store_df')
                            AND     store_name LIKE '%澳大利亚四店%'
                        ) t2
            ON      t1.store_code = t2.store_code_1
            WHERE   SUBSTR(ds,1,6) = 202309
            AND     store_type = '非大陆'
            AND     pay_status = '2'
            AND     sales_mode != 3
        ) t1
LEFT JOIN   (
                SELECT  pos_id -- 账单id
                        ,mbr_id
                        ,busi_table_cou -- 统计桌数
                        ,country_name
                        ,store_code
                        ,store_name
                        ,busi_date
                FROM    edw_prd.dwd_trd_overseas_pos_bill_di t1
                INNER JOIN  (
                                SELECT  DISTINCT store_code store_code_1
                                        ,country_name
                                FROM    uds.ads_pub_grant_store_df
                                WHERE   ds = MAX_PT('uds.ads_pub_grant_store_df')
                                AND     store_name LIKE '%澳大利亚四店%'
                            ) t2
                ON      t1.store_code = t2.store_code_1
                WHERE   SUBSTR(ds,1,6) = 202309
                AND     store_type = '非大陆'
                AND     pay_status = '2'
                AND     sales_mode != 3
            ) t2
ON      t1.pos_id = t2.pos_id
WHERE   t1.busi_table_cou != t2.busi_table_cou
;



