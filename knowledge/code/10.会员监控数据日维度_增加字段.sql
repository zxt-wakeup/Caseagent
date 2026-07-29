--odps sql
--********************************************************************--
--创建时间:2023-07-21 10:36:28
--创建者:临时账户-13
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

INSERT OVERWRITE TABLE uds.ads_mbr_member_control_detail_di PARTITION (ds)
SELECT  UUID() AS data_id -- 数据id
        ,TO_DATE(t_limit.ds,'yyyymmdd') AS data_time -- 数据时间
        ,t_limit.ds AS adb_time -- 业务时间
        ,mbr_level_name -- 会员等级
        ,(
                    CASE   WHEN TO_CHAR(mbr_bill.first_bill_time,'yyyymmdd') = t_limit.ds THEN 'N'
                            WHEN TO_CHAR(mbr_bill.first_bill_time,'yyyymmdd') != t_limit.ds THEN 'Y'
                            ELSE 'NO_BILL'
                    END
        ) AS is_old_mbr -- 是否新老会员
        ,(
                    CASE   WHEN t_limit.reg_channel = 1 THEN 'SNS社区'
                            WHEN t_limit.reg_channel = 2 THEN '统一订餐'
                            WHEN t_limit.reg_channel = 3 THEN 'ipad短信注册'
                            WHEN t_limit.reg_channel = 4 THEN '官网'
                            WHEN t_limit.reg_channel = 5 THEN '海底捞APP'
                            WHEN t_limit.reg_channel = 6 THEN '微信公众号'
                            WHEN t_limit.reg_channel = 7 THEN '支付宝公共账号'
                            WHEN t_limit.reg_channel = 8 THEN '百度轻应用'
                            WHEN t_limit.reg_channel = 9 THEN '百度地图'
                            WHEN t_limit.reg_channel = 10 THEN '美甲'
                            WHEN t_limit.reg_channel = 11 THEN 'WiFi'
                            WHEN t_limit.reg_channel = 12 THEN '门店注册'
                            WHEN t_limit.reg_channel = 14 THEN '手机客户端'
                            WHEN t_limit.reg_channel = 15 THEN '临时订餐'
                            WHEN t_limit.reg_channel = 16 THEN '外送系统'
                            WHEN t_limit.reg_channel = 17 THEN '众联'
                            WHEN t_limit.reg_channel = 18 THEN 'App运营后台（虚拟账户用）'
                            WHEN t_limit.reg_channel = 19 THEN '央视活动'
                            WHEN t_limit.reg_channel = 20 THEN '广发银行'
                            WHEN t_limit.reg_channel = 21 THEN '天猫渠道'
                            WHEN t_limit.reg_channel = 22 THEN '民生银行'
                            WHEN t_limit.reg_channel = 23 THEN '洞见者'
                            WHEN t_limit.reg_channel = 24 THEN '天猫会员通'
                            WHEN t_limit.reg_channel = 25 THEN '捞点好货小程序'
                            WHEN t_limit.reg_channel = 26 THEN '暖心等待小程序'
                            WHEN t_limit.reg_channel = 27 THEN '海底捞外送小程序'
                            WHEN t_limit.reg_channel = 28 THEN '喜马拉雅'
                            WHEN t_limit.reg_channel = 29 THEN '嗨奶茶'
                            WHEN t_limit.reg_channel = 30 THEN 'Hi茶饮区'
                            WHEN t_limit.reg_channel = 31 THEN '私域运营H5'
                            WHEN t_limit.reg_channel = 32 THEN '签到活动h5'
                            WHEN t_limit.reg_channel = 33 THEN '兑换活动h5'
                            WHEN t_limit.reg_channel = 34 THEN 'ipad扫码'
                            WHEN t_limit.reg_channel = 35 THEN '抖音团购券'
                            WHEN t_limit.reg_channel = 36 THEN '海底捞小程序'
                            WHEN t_limit.reg_channel = 37 THEN '美团'
                            WHEN t_limit.reg_channel = 38 THEN '大众点评'
                            WHEN t_limit.reg_channel = 39 THEN '支付宝大学生活动'
                            WHEN t_limit.reg_channel = 40 THEN '社群注册'
                            WHEN t_limit.reg_channel = 42 THEN '抖音夜宵卡'
                            ELSE '其他'
                    END
        ) AS reg_channel_name -- 注册渠道
        ,'' AS mbr_province_name -- 归属省份(维度不统一，删除)
        ,'' AS mbr_city_name -- 归属省份(维度不统一，删除)
        ,COUNT(DISTINCT CASE WHEN subject = 'LEVEL' AND (abs(value_after - value_before) = 1) THEN t_limit.mbr_id WHEN t_limit.reg_time = t_limit.ds THEN t_limit.mbr_id ELSE NULL END) AS mbr_register_num --新成为该级别的会员(升级,降级,注册)
        ,COUNT(DISTINCT sale.mbr_id) AS mbr_bill_num -- 会员消费数量
        ,COUNT(DISTINCT pos_id) AS mbr_order_num -- 会员消费订单
        ,SUM(actual_bill_money) AS mbr_actual_bill_money -- 会员消费账单实付款
        ,SUM(busi_table_cou) AS mbr_table_num -- 会员消费桌数
        ,SUM(person_cou) AS mbr_person_num -- 会员消费人数
        ,COUNT(DISTINCT CASE WHEN TO_CHAR(mbr_bill.last_bill_time,'yyyymmdd') = TO_CHAR(DATEADD(TO_DATE(t_limit.ds,'yyyymmdd'),-91,'dd'),'yyyymmdd') THEN mbr_bill.mbr_id END) AS lost_90days_mbr_person_num -- 当天90天流失会员人数
        ,NVL(SUM(CASE WHEN TO_CHAR(mbr_bill.last_bill_time,'yyyymmdd') = TO_CHAR(DATEADD(TO_DATE(t_limit.ds,'yyyymmdd'),-91,'dd'),'yyyymmdd') THEN mbr_bill.actual_amt_td END),0) AS lost_90days_mbr_actual_amt -- 当天90天流失会员消费总金额
        ,COUNT(DISTINCT CASE WHEN TO_CHAR(mbr_bill.last_bill_time,'yyyymmdd') = TO_CHAR(DATEADD(TO_DATE(t_limit.ds,'yyyymmdd'),-181,'dd'),'yyyymmdd') THEN mbr_bill.mbr_id END) AS lost_180days_mbr_person_num -- 当天180天流失会员人数
        ,NVL(SUM(CASE WHEN TO_CHAR(mbr_bill.last_bill_time,'yyyymmdd') = TO_CHAR(DATEADD(TO_DATE(t_limit.ds,'yyyymmdd'),-181,'dd'),'yyyymmdd') THEN mbr_bill.actual_amt_td END),0) AS lost_180days_mbr_actual_amt -- 当天180天流失会员消费总金额
        ,COUNT(DISTINCT CASE WHEN TO_CHAR(mbr_bill.last_bill_time,'yyyymmdd') = TO_CHAR(DATEADD(TO_DATE(t_limit.ds,'yyyymmdd'),-361,'dd'),'yyyymmdd') THEN mbr_bill.mbr_id END) AS lost_360days_mbr_person_num -- 当天360天流失会员人数
        ,NVL(SUM(CASE WHEN TO_CHAR(mbr_bill.last_bill_time,'yyyymmdd') = TO_CHAR(DATEADD(TO_DATE(t_limit.ds,'yyyymmdd'),-361,'dd'),'yyyymmdd') THEN mbr_bill.actual_amt_td END),0) AS lost_360days_mbr_actual_amt -- 当天360天流失会员消费总金额
        ,COUNT(DISTINCT CASE WHEN subject = 'LEVEL' AND (value_after - value_before = 1) THEN t_limit.mbr_id END) AS upgrade_nums
        ,COUNT(DISTINCT CASE WHEN subject = 'STATUS' AND (value_before = 0 AND value_after != 0) THEN t_limit.mbr_id END) AS logout_nums -- ,SUM(mbr_bill.actual_bill_money_90) AS actual_bill_money_90
        -- ,SUM(mbr_bill.actual_bill_money_180) AS actual_bill_money_180
        -- ,SUM(mbr_bill.actual_bill_money_360) AS actual_bill_money_360
        ,0 AS actual_bill_money_90
        ,0 AS actual_bill_money_180
        ,0 AS actual_bill_money_360
        ,GETDATE() AS etl_time -- 数据写入时间
        ,t_limit.ds
FROM    (
            -- 只考虑有效会员
            SELECT  mbr_id
                    ,mbr_level_name
                    ,mbr_level_code
                    ,reg_channel
                    ,TO_CHAR(reg_time,'yyyymmdd') AS reg_time
                    ,ds
            FROM    cmdm.dim_mbr_basic
            WHERE   SUBSTR(ds,1,6) = SUBSTR('${bizdate}',1,6)
            AND     mbr_status_code = '0'
        ) t_limit
LEFT OUTER JOIN (
                    -- 会员消费情况
                    SELECT  mbr_id -- 会员id
                            ,pos_id
                            ,TO_CHAR(busi_date,'yyyymmdd') AS busi_date -- 结账时间
                            ,actual_bill_money -- 实际收入
                            ,person_cou -- 就餐人数
                            ,busi_table_cou -- 统计桌数
                    FROM    edw_prd.dwd_trd_pos_bill_di
                    WHERE   SUBSTR(ds,1,6) = SUBSTR('${bizdate}',1,6) -- 获取一整个月的账单
                    AND     sales_mode = 1 -- '堂吃'
                    AND     is_empl_dining = 0 -- 非员工餐
                    AND     busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
                    AND     mbr_id IS NOT NULL
                    AND     mbr_id != ''
                    AND     store_type = '大陆'
                    AND     pay_status = '2'
                ) sale
ON      t_limit.mbr_id = sale.mbr_id
AND     t_limit.ds = sale.busi_date
LEFT OUTER JOIN (
                    -- 会员第一次消费时间
                    SELECT  DISTINCT ds
                            ,mbr_id
                            ,actual_amt_td
                            ,last_bill_time
                            ,first_bill_time
                            ,actual_bill_money_90
                            ,actual_bill_money_180
                            ,actual_bill_money_360
                    FROM    edw_prd.dws_mbr_bill_df
                    WHERE   SUBSTR(ds,1,6) = SUBSTR('${bizdate}',1,6)
                ) mbr_bill
ON      t_limit.mbr_id = mbr_bill.mbr_id
AND     t_limit.ds = mbr_bill.ds
LEFT OUTER JOIN (
                    SELECT  DISTINCT ds
                            ,member_id
                            ,subject
                            ,value_after
                            ,value_before
                    FROM    udi.src_mbr_member_opt_log_di
                    WHERE   SUBSTR(ds,1,6) = SUBSTR('${bizdate}',1,6)
                    AND     status = 0
                ) mbr_opt_log
ON      t_limit.ds = mbr_opt_log.ds
AND     t_limit.mbr_id = mbr_opt_log.member_id
AND     t_limit.mbr_level_code = mbr_opt_log.value_after
GROUP BY TO_DATE(t_limit.ds,'yyyymmdd')
         ,t_limit.ds
         ,mbr_level_name -- 会员等级
         ,(
                     CASE   WHEN TO_CHAR(mbr_bill.first_bill_time,'yyyymmdd') = t_limit.ds THEN 'N'
                             WHEN TO_CHAR(mbr_bill.first_bill_time,'yyyymmdd') != t_limit.ds THEN 'Y'
                             ELSE 'NO_BILL'
                     END
         )
         ,(
                     CASE   WHEN t_limit.reg_channel = 1 THEN 'SNS社区'
                             WHEN t_limit.reg_channel = 2 THEN '统一订餐'
                             WHEN t_limit.reg_channel = 3 THEN 'ipad短信注册'
                             WHEN t_limit.reg_channel = 4 THEN '官网'
                             WHEN t_limit.reg_channel = 5 THEN '海底捞APP'
                             WHEN t_limit.reg_channel = 6 THEN '微信公众号'
                             WHEN t_limit.reg_channel = 7 THEN '支付宝公共账号'
                             WHEN t_limit.reg_channel = 8 THEN '百度轻应用'
                             WHEN t_limit.reg_channel = 9 THEN '百度地图'
                             WHEN t_limit.reg_channel = 10 THEN '美甲'
                             WHEN t_limit.reg_channel = 11 THEN 'WiFi'
                             WHEN t_limit.reg_channel = 12 THEN '门店注册'
                             WHEN t_limit.reg_channel = 14 THEN '手机客户端'
                             WHEN t_limit.reg_channel = 15 THEN '临时订餐'
                             WHEN t_limit.reg_channel = 16 THEN '外送系统'
                             WHEN t_limit.reg_channel = 17 THEN '众联'
                             WHEN t_limit.reg_channel = 18 THEN 'App运营后台（虚拟账户用）'
                             WHEN t_limit.reg_channel = 19 THEN '央视活动'
                             WHEN t_limit.reg_channel = 20 THEN '广发银行'
                             WHEN t_limit.reg_channel = 21 THEN '天猫渠道'
                             WHEN t_limit.reg_channel = 22 THEN '民生银行'
                             WHEN t_limit.reg_channel = 23 THEN '洞见者'
                             WHEN t_limit.reg_channel = 24 THEN '天猫会员通'
                             WHEN t_limit.reg_channel = 25 THEN '捞点好货小程序'
                             WHEN t_limit.reg_channel = 26 THEN '暖心等待小程序'
                             WHEN t_limit.reg_channel = 27 THEN '海底捞外送小程序'
                             WHEN t_limit.reg_channel = 28 THEN '喜马拉雅'
                             WHEN t_limit.reg_channel = 29 THEN '嗨奶茶'
                             WHEN t_limit.reg_channel = 30 THEN 'Hi茶饮区'
                             WHEN t_limit.reg_channel = 31 THEN '私域运营H5'
                             WHEN t_limit.reg_channel = 32 THEN '签到活动h5'
                             WHEN t_limit.reg_channel = 33 THEN '兑换活动h5'
                             WHEN t_limit.reg_channel = 34 THEN 'ipad扫码'
                             WHEN t_limit.reg_channel = 35 THEN '抖音团购券'
                             WHEN t_limit.reg_channel = 36 THEN '海底捞小程序'
                             WHEN t_limit.reg_channel = 37 THEN '美团'
                             WHEN t_limit.reg_channel = 38 THEN '大众点评'
                             WHEN t_limit.reg_channel = 39 THEN '支付宝大学生活动'
                             WHEN t_limit.reg_channel = 40 THEN '社群注册'
                             WHEN t_limit.reg_channel = 42 THEN '抖音夜宵卡'
                             ELSE '其他'
                     END
         )
;

INSERT OVERWRITE TABLE uds.ads_mbr_member_control_detail_di_temp PARTITION (ms)
SELECT  data_id
        ,data_time
        ,adb_time
        ,mbr_level_name
        ,is_old_mbr
        ,reg_channel_name
        ,mbr_province_name
        ,mbr_city_name
        ,mbr_register_num
        ,mbr_bill_num
        ,mbr_order_num
        ,mbr_actual_bill_money
        ,mbr_table_num
        ,mbr_person_num
        ,lost_90days_mbr_person_num
        ,lost_90days_mbr_actual_amt
        ,lost_180days_mbr_person_num
        ,lost_180days_mbr_actual_amt
        ,lost_360days_mbr_person_num
        ,lost_360days_mbr_actual_amt
        ,upgrade_nums
        ,logout_nums
        ,actual_bill_money_90
        ,actual_bill_money_180
        ,actual_bill_money_360
        ,etl_time
        ,SUBSTR('${bizdate}',1,6) AS ms
FROM    uds.ads_mbr_member_control_detail_di
WHERE   SUBSTR(ds,1,6) = SUBSTR('${bizdate}',1,6)
;