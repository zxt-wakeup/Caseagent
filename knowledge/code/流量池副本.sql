--odps sql 
--********************************************************************--
--创建时间:2023-07-05 09:53:01
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 累计门店总数       新开业门店数  总销售额    总订单数    单均消费金额  店均翻台率   总接待人次   
-- 人均客单价        会员人均消费频次        单均用餐时
SELECT main.日期
        ,main.累计门店总数
        ,info.新开业门店数
        ,main.总销售额
        ,main.总订单数
        ,main.单均消费金额
        ,assess.店均翻台率
        ,main.总接待人次
        ,main.人均客单价
        ,main.会员人均消费频次
        ,main.单均用餐时长
FROM(
    SELECT SUBSTR(ds,1,4) AS 日期
            ,COUNT(DISTINCT store_code) AS 累计门店总数
            ,SUM(actual_bill_money) AS 总销售额
            ,COUNT(DISTINCT pos_id) AS 总订单数
            ,SUM(actual_bill_money) / COUNT(DISTINCT pos_id) AS 单均消费金额
            ,SUM(person_cou) AS 总接待人次
            ,SUM(actual_bill_money) / SUM(person_cou) AS 人均客单价
            ,COUNT(CASE 
                        WHEN (mbr_id IS NOT NULL OR mbr_id != '') THEN pos_id
                        ELSE NULL
                     END) / COUNT(DISTINCT mbr_id) AS 会员人均消费频次
            ,AVG(ROUND((UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time)) / 3600)) AS 单均用餐时长
    FROM edw_prd.dwd_trd_pos_bill_di
    WHERE SUBSTR(ds,1,6) BETWEEN '202101' AND '202305'
        AND pay_status = '2'
        AND store_type = '大陆'
        -- AND (mbr_id IS NOT NULL OR mbr_id != '')
        AND sales_mode = 1  -- '堂吃'
        AND is_empl_dining = 0 -- 非员工餐
        AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
    GROUP BY SUBSTR(ds,1,4)
)main
LEFT OUTER JOIN(
    SELECT SUBSTR(REPLACE(formal_open_date,'-',''),1,4) AS 日期
            ,COUNT(DISTINCT store_code) AS 新开业门店数
    FROM cmdm.dim_pub_store_basic
    WHERE ds = '20230611'
        AND store_type = '大陆'
        AND store_status_code NOT IN ('2','3','4','5') 
    GROUP BY SUBSTR(REPLACE(formal_open_date,'-',''),1,4)
)info
ON main.日期 = info.日期
LEFT OUTER JOIN(
    SELECT SUBSTR(adb_time,1,4) AS 日期
            ,SUM(buss_table_assess) AS 考核营业桌数
            ,SUM(tabs_num_mainland) AS 所有餐位数
            ,SUM(buss_table_assess) / SUM(tabs_num_mainland) AS 店均翻台率
    FROM uds.ads_trd_assess_daily_report_mi 
    WHERE ms BETWEEN '202101' AND '202305'
    GROUP BY SUBSTR(adb_time,1,4) 
)assess
ON main.日期 = assess.日期;

                                                                
SELECT main.日期
        ,main.是否为会员
        ,info.注册用户数
        ,main.消费用户数     
        ,main.总销售额      
        ,main.总接待人次     
        ,main.人均客单价     
        ,main.总订单数      
        ,main.单均消费金额
        ,main.会员人均消费频次  
        ,main.单均用餐时长    
        ,main.复购人数
        ,main.复购人数 / main.消费用户数 AS 复购率
        ,main.总销售额 / main.消费用户数 AS 人均ARUP
FROM(
    SELECT SUBSTR(ds,1,4) AS 日期
            ,(CASE 
                    WHEN mbr_id IS NOT NULL OR mbr_id != '' THEN '是会员'
                    ELSE '不是会员'
                END) AS 是否为会员
            ,COUNT(DISTINCT mbr_id) AS 消费用户数
            ,SUM(actual_bill_money) AS 总销售额
            ,SUM(person_cou) AS 总接待人次
            ,SUM(actual_bill_money) / SUM(person_cou) AS 人均客单价
            ,COUNT(DISTINCT pos_id) AS 总订单数
            ,SUM(actual_bill_money) / COUNT(DISTINCT pos_id) AS 单均消费金额
            ,(CASE 
                    WHEN COUNT(DISTINCT mbr_id) != 0 THEN COUNT(DISTINCT pos_id) / COUNT(DISTINCT mbr_id)
                    ELSE 0
                 END) AS 会员人均消费频次
            ,AVG(ROUND((UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time)) / 3600)) AS 单均用餐时长       
            ,COUNT(DISTINCT CASE 
                                WHEN total_bill_count > 1 THEN mbr_id 
                                ELSE NULL
                             END) AS 复购人数                        
    FROM( 
        SELECT *
                ,COUNT(pos_id) OVER(PARTITION BY mbr_id,SUBSTR(ds,1,4)) AS total_bill_count -- 每年的总消费次数
        FROM edw_prd.dwd_trd_pos_bill_di
        WHERE SUBSTR(ds,1,6) BETWEEN '202101' AND '202305'
            AND pay_status = '2'
            AND store_type = '大陆'
            -- AND (mbr_id IS NOT NULL OR mbr_id != '')
            AND sales_mode = 1  -- '堂吃'
            AND is_empl_dining = 0 -- 非员工餐
            AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
    )temp 
    GROUP BY SUBSTR(ds,1,4)
            ,(CASE 
                    WHEN mbr_id IS NOT NULL OR mbr_id != '' THEN '是会员'
                    ELSE '不是会员'
                END)
)main
LEFT OUTER JOIN(
    SELECT TO_CHAR(reg_time,'yyyy') AS 日期
            ,COUNT(mbr_id) AS 注册用户数
    FROM cmdm.dim_mbr_basic 
    WHERE ds = '20230611' 
        GROUP BY TO_CHAR(reg_time,'yyyy')
)info
ON main.日期 = info.日期
LEFT OUTER JOIN(
    SELECT SUBSTR(adb_time,1,4) AS 日期
            ,SUM(buss_table_assess) / SUM(tabs_num_mainland) AS 店均翻台率
    FROM uds.ads_trd_assess_daily_report_mi 
    WHERE ms BETWEEN '202101' AND '202305'
    GROUP BY SUBSTR(adb_time,1,4) 
)assess
ON main.日期 = assess.日期;


-- 门店级别
SELECT TO_CHAR(main.busi_date,'yyyy') AS 日期
        ,level.store_level AS 门店级别
        ,COUNT(DISTINCT main.store_code) AS 门店数量
        ,COUNT(DISTINCT main.mbr_id) / COUNT(DISTINCT main.store_code) AS 店均消费会员数
        ,COUNT(DISTINCT CASE 
                            WHEN info.is_old_new = '新用户' THEN main.mbr_id
                            ELSE NULL
                         END) AS 新消费会员数量 
        ,SUM(CASE 
                WHEN info.is_old_new = '新用户' THEN main.actual_bill_money
                ELSE 0
             END) AS 新消费会员销售额 
        ,COUNT(DISTINCT CASE 
                            WHEN info.is_old_new = '新用户' THEN main.pos_id
                            ELSE 0
                         END) AS 新消费会员订单数 
        ,SUM(CASE 
                WHEN info.is_old_new = '新用户' THEN main.actual_bill_money
                ELSE 0
             END) / COUNT(DISTINCT CASE 
                            WHEN info.is_old_new = '新用户' THEN main.mbr_id
                            ELSE NULL
                         END) AS 新消费会员客单价
        ,COUNT(DISTINCT CASE 
                            WHEN info.is_old_new = '新用户' THEN main.pos_id
                            ELSE 0
                         END)  / COUNT(DISTINCT CASE 
                            WHEN info.is_old_new = '新用户' THEN main.mbr_id
                            ELSE NULL
                         END)  AS 新消费会员消费频次
        ,COUNT(DISTINCT CASE 
                            WHEN info.is_old_new = '老用户' THEN main.mbr_id
                            ELSE NULL
                         END) AS 老消费会员数量 
        ,SUM(CASE 
                WHEN info.is_old_new = '老用户' THEN main.actual_bill_money
                ELSE 0
             END) AS 老消费会员销售额 
        ,COUNT(DISTINCT CASE 
                            WHEN info.is_old_new = '老用户' THEN main.pos_id
                            ELSE 0
                         END) AS 老消费会员订单数 
        ,SUM(CASE 
                WHEN info.is_old_new = '老用户' THEN main.actual_bill_money
                ELSE 0
             END) / COUNT(DISTINCT CASE 
                            WHEN info.is_old_new = '老用户' THEN main.mbr_id
                            ELSE NULL
                         END) AS 老消费会员客单价
        ,COUNT(DISTINCT CASE 
                            WHEN info.is_old_new = '老用户' THEN main.pos_id
                            ELSE 0
                         END)  / COUNT(DISTINCT CASE 
                            WHEN info.is_old_new = '老用户' THEN main.mbr_id
                            ELSE NULL
                         END)  AS 老消费会员消费频次
FROM(
    SELECT t1.*
    FROM edw_prd.dwd_trd_pos_bill_di t1
    WHERE SUBSTR(t1.ds,1,6) BETWEEN '202301' AND '202303'
        AND t1.pay_status = '2'
        AND t1.store_type = '大陆'
        AND (mbr_id IS NOT NULL OR mbr_id != '')
        AND t1.sales_mode = 1  -- '堂吃'
        AND t1.is_empl_dining = 0 -- 非员工餐
        AND t1.busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
)main
LEFT OUTER JOIN(
    -- 查看每个会员是否在Q1季度内是新会员
    SELECT bill.mbr_id
            ,(CASE 
                   WHEN TO_CHAR(MIN(bill.busi_date),'yyyymm') BETWEEN '202301' AND '202303' THEN '新用户'
                   ELSE '老用户'
                END) AS is_old_new -- 新老会员
    FROM(
        SELECT mbr_id -- 会员id
                ,pos_id
                ,busi_date -- 结账时间
                ,actual_bill_money -- 实际收入
                ,person_cou -- 就餐人数
                ,busi_table_cou -- 统计桌数
                ,'A' AS conn_tag
                ,ds
        FROM edw_prd.dwd_trd_pos_bill_di 
        WHERE ds <= '${bizdate}' AND ds > '20230331'
            AND sales_mode = 1  -- '堂吃'
            AND is_empl_dining = 0 -- 非员工餐
            AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
            -- AND mbr_id IS NOT NULL AND mbr_id != ''
            AND store_type = '大陆'
            AND pay_status = '2'
        -- 20230331之前的历史数据已经备份
        UNION
        SELECT mbr_id -- 会员id
                    ,pos_id
                    ,busi_date -- 结账时间
                    ,actual_bill_money -- 实际收入
                    ,person_cou -- 就餐人数
                    ,busi_table_cou -- 统计桌数
                    ,'A' AS conn_tag
                    ,TO_CHAR(busi_date,'yyyymmdd') AS ds
        FROM edw_prd_dev.dwd_trd_pos_bill_di 
        WHERE ds = '19700101'
            AND sales_mode = 1  -- '堂吃'
            AND is_empl_dining = 0 -- 非员工餐
            AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
            -- AND mbr_id IS NOT NULL AND mbr_id != ''
            AND store_type = '大陆'
            AND pay_status = '2'  
    )bill  
    GROUP BY bill.mbr_id    
)info
ON main.mbr_id = info.mbr_id
LEFT OUTER JOIN(
    SELECT store_code,store_level
    FROM  uds.ads_pub_store_publicity_level_df
    WHERE ds = '20230614'
    AND year_desc = '2023' AND country_name = '中国'
)level
ON main.store_code = level.store_code
GROUP BY TO_CHAR(main.busi_date,'yyyy')
        ,level.store_level;


-- 城市级别
SELECT TO_CHAR(main.busi_date,'yyyy') AS 日期
        ,(CASE 
                WHEN level.area_level LIKE '一线%' THEN '一线城市'
                WHEN level.area_level LIKE '新一线%' THEN '新一线城市'
                WHEN level.area_level LIKE '%二线%' THEN '二线城市'
                WHEN level.area_level != '非大陆' THEN '三线及以下'
                WHEN (main.store_name LIKE '%香港%' OR main.store_name LIKE '%澳门%' OR main.store_name LIKE '%台湾%') THEN '港澳台地区'
            END) AS 城市级别
        ,COUNT(DISTINCT main.store_code) AS 当前等级门店数量
        ,COUNT(DISTINCT main.mbr_id) / COUNT(DISTINCT main.store_code) AS 店均消费会员数
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END) AS 新消费会员数量 
        ,SUM(CASE 
                WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.actual_bill_money
                ELSE 0
             END) AS 新消费会员销售额 
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.pos_id
                            ELSE 0
                         END) AS 新消费会员订单数 
        ,SUM(CASE 
                WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.actual_bill_money
                ELSE 0
             END) / COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END) AS 新消费会员客单价
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.pos_id
                            ELSE 0
                         END)  / COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END)  AS 新消费会员消费频次
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END) AS 老消费会员数量 
        ,SUM(CASE 
                WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.actual_bill_money
                ELSE 0
             END) AS 老消费会员销售额 
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.pos_id
                            ELSE 0
                         END) AS 老消费会员订单数 
        ,SUM(CASE 
                WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.actual_bill_money
                ELSE 0
             END) / COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END) AS 老消费会员客单价
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.pos_id
                            ELSE 0
                         END)  / COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END)  AS 老消费会员消费频次
FROM(
    SELECT t1.*
    FROM edw_prd.dwd_trd_pos_bill_di t1
    WHERE SUBSTR(t1.ds,1,6) BETWEEN '202101' AND '202305'
        AND t1.pay_status = '2'
        AND (t1.store_type = '大陆' OR (t1.store_name LIKE '%香港%' OR t1.store_name LIKE '%澳门%' OR t1.store_name LIKE '%台湾%'))
        AND (mbr_id IS NOT NULL OR mbr_id != '')
        AND t1.sales_mode = 1  -- '堂吃'
        AND t1.is_empl_dining = 0 -- 非员工餐
        AND t1.busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
)main
LEFT OUTER JOIN(
    -- 查询会员第一次消费时间
    SELECT bill.mbr_id
            ,MIN(bill.busi_date) AS first_busi_date -- 最新一次消费时间
    FROM(
        SELECT mbr_id -- 会员id
                ,pos_id
                ,busi_date -- 结账时间
                ,actual_bill_money -- 实际收入
                ,person_cou -- 就餐人数
                ,busi_table_cou -- 统计桌数
                ,'A' AS conn_tag
                ,ds
        FROM edw_prd.dwd_trd_pos_bill_di 
        WHERE ds <= '${bizdate}' AND ds > '20230331'
            AND sales_mode = 1  -- '堂吃'
            AND is_empl_dining = 0 -- 非员工餐
            AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
            -- AND mbr_id IS NOT NULL AND mbr_id != ''
            AND (store_type = '大陆' OR (store_name LIKE '%香港%' OR store_name LIKE '%澳门%' OR store_name LIKE '%台湾%'))
            AND pay_status = '2'
        -- 20230331之前的历史数据已经备份
        UNION
        SELECT mbr_id -- 会员id
                    ,pos_id
                    ,busi_date -- 结账时间
                    ,actual_bill_money -- 实际收入
                    ,person_cou -- 就餐人数
                    ,busi_table_cou -- 统计桌数
                    ,'A' AS conn_tag
                    ,TO_CHAR(busi_date,'yyyymmdd') AS ds
        FROM edw_prd_dev.dwd_trd_pos_bill_di 
        WHERE ds = '19700101'
            AND sales_mode = 1  -- '堂吃'
            AND is_empl_dining = 0 -- 非员工餐
            AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
            -- AND mbr_id IS NOT NULL AND mbr_id != ''
            AND (store_type = '大陆' OR (store_name LIKE '%香港%' OR store_name LIKE '%澳门%' OR store_name LIKE '%台湾%'))
            AND pay_status = '2'  
    )bill  
    GROUP BY bill.mbr_id    
)info
ON main.mbr_id = info.mbr_id
LEFT OUTER JOIN(
    SELECT store_code,area_level
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '20230614'
)level
ON main.store_code = level.store_code
GROUP BY TO_CHAR(main.busi_date,'yyyy')
        ,(CASE 
                WHEN level.area_level LIKE '一线%' THEN '一线城市'
                WHEN level.area_level LIKE '新一线%' THEN '新一线城市'
                WHEN level.area_level LIKE '%二线%' THEN '二线城市'
                WHEN level.area_level != '非大陆' THEN '三线及以下'
                WHEN (main.store_name LIKE '%香港%' OR main.store_name LIKE '%澳门%' OR main.store_name LIKE '%台湾%') THEN '港澳台地区'
            END) ;

-- 翻台率分级
SELECT TO_CHAR(main.busi_date,'yyyy') AS 日期
        ,COUNT(DISTINCT main.store_code) AS 门店数量
        ,(CASE 
                WHEN level.table_turn_rate < 2 THEN '2以下'
                WHEN level.table_turn_rate >= 2 AND level.table_turn_rate < 3 THEN '2-3'
                WHEN level.table_turn_rate >= 3 AND level.table_turn_rate < 4 THEN '3-4'
                WHEN level.table_turn_rate >= 4 AND level.table_turn_rate < 5 THEN '4-5'
                WHEN level.table_turn_rate >= 5 THEN '5以上'
            END) AS 翻台率级别
        ,COUNT(DISTINCT main.mbr_id) / COUNT(DISTINCT main.store_code) AS 店均消费会员数
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END) AS 新消费会员数量 
        ,SUM(CASE 
                WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.actual_bill_money
                ELSE 0
             END) AS 新消费会员销售额 
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.pos_id
                            ELSE 0
                         END) AS 新消费会员订单数 
        ,SUM(CASE 
                WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.actual_bill_money
                ELSE 0
             END) / COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END) AS 新消费会员客单价
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.pos_id
                            ELSE 0
                         END)  / COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') = TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END)  AS 新消费会员消费频次
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END) AS 老消费会员数量 
        ,SUM(CASE 
                WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.actual_bill_money
                ELSE 0
             END) AS 老消费会员销售额 
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.pos_id
                            ELSE 0
                         END) AS 老消费会员订单数 
        ,SUM(CASE 
                WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.actual_bill_money
                ELSE 0
             END) / COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END) AS 老消费会员客单价
        ,COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.pos_id
                            ELSE 0
                         END)  / COUNT(DISTINCT CASE 
                            WHEN TO_CHAR(info.first_busi_date,'yyyy') != TO_CHAR(main.busi_date,'yyyy') THEN main.mbr_id
                            ELSE NULL
                         END)  AS 老消费会员消费频次
FROM(
    SELECT t1.*
    FROM edw_prd.dwd_trd_pos_bill_di t1
    WHERE SUBSTR(t1.ds,1,6) BETWEEN '202101' AND '202305'
        AND t1.pay_status = '2'
        AND t1.store_type = '大陆'
        AND (mbr_id IS NOT NULL OR mbr_id != '')
        AND t1.sales_mode = 1  -- '堂吃'
        AND t1.is_empl_dining = 0 -- 非员工餐
        AND t1.busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
)main
LEFT OUTER JOIN(
    -- 查询会员第一次消费时间
    SELECT bill.mbr_id
            ,MIN(bill.busi_date) AS first_busi_date -- 最新一次消费时间
    FROM(
        SELECT mbr_id -- 会员id
                ,pos_id
                ,busi_date -- 结账时间
                ,actual_bill_money -- 实际收入
                ,person_cou -- 就餐人数
                ,busi_table_cou -- 统计桌数
                ,'A' AS conn_tag
                ,ds
        FROM edw_prd.dwd_trd_pos_bill_di 
        WHERE ds <= '${bizdate}' AND ds > '20230331'
            AND sales_mode = 1  -- '堂吃'
            AND is_empl_dining = 0 -- 非员工餐
            AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
            -- AND mbr_id IS NOT NULL AND mbr_id != ''
            AND store_type = '大陆'
            AND pay_status = '2'
        -- 20230331之前的历史数据已经备份
        UNION
        SELECT mbr_id -- 会员id
                    ,pos_id
                    ,busi_date -- 结账时间
                    ,actual_bill_money -- 实际收入
                    ,person_cou -- 就餐人数
                    ,busi_table_cou -- 统计桌数
                    ,'A' AS conn_tag
                    ,TO_CHAR(busi_date,'yyyymmdd') AS ds
        FROM edw_prd_dev.dwd_trd_pos_bill_di 
        WHERE ds = '19700101'
            AND sales_mode = 1  -- '堂吃'
            AND is_empl_dining = 0 -- 非员工餐
            AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
            -- AND mbr_id IS NOT NULL AND mbr_id != ''
            AND store_type = '大陆'
            AND pay_status = '2'  
    )bill  
    GROUP BY bill.mbr_id    
)info
ON main.mbr_id = info.mbr_id
LEFT OUTER JOIN(
    SELECT SUBSTR(adb_time,1,4) AS adb_year
            ,store_code
            ,SUM(buss_table_assess) / SUM(tabs_num_mainland) AS table_turn_rate -- 翻台率
    FROM uds.ads_trd_assess_daily_report_mi 
    WHERE ms BETWEEN '202101' AND '202305'
    GROUP BY SUBSTR(adb_time,1,4)
            ,store_code
)level
ON main.store_code = level.store_code
    AND TO_CHAR(main.busi_date,'yyyy') = level.adb_year
GROUP BY TO_CHAR(main.busi_date,'yyyy')
        ,(CASE 
                WHEN level.table_turn_rate < 2 THEN '2以下'
                WHEN level.table_turn_rate >= 2 AND level.table_turn_rate < 3 THEN '2-3'
                WHEN level.table_turn_rate >= 3 AND level.table_turn_rate < 4 THEN '3-4'
                WHEN level.table_turn_rate >= 4 AND level.table_turn_rate < 5 THEN '4-5'
                WHEN level.table_turn_rate >= 5 THEN '5以上'
            END);


--odps sql 
--********************************************************************--
--创建时间:2023-06-12 20:12:40
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH bill AS 
    (SELECT *
        FROM edw_prd.dwd_trd_pos_bill_di
        WHERE 
            ds >= '20210101'
            AND ds <= '20230531'
            AND pay_status = '2'
            AND store_type = '大陆'
            AND (mbr_id IS NOT NULL OR mbr_id != '')
            AND sales_mode = 1  -- '堂吃'
            AND is_empl_dining = 0 -- 非员工餐
            AND busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
    )
,mbr AS 
    (SELECT 
        CASE WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') <= 18 THEN '18以下'
            WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') > 18 AND DATEDIFF (GETDATE(), birthday_solar,'yyyy') <= 24 THEN '18-24'
            WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') > 24 AND DATEDIFF (GETDATE(), birthday_solar,'yyyy') <= 35 THEN '24-35'
            WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') > 35 AND DATEDIFF (GETDATE(), birthday_solar,'yyyy') <= 45 THEN '35-45'
            WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') > 45 AND DATEDIFF (GETDATE(), birthday_solar,'yyyy') <= 60 THEN '45-60'
            WHEN DATEDIFF (GETDATE(), birthday_solar,'yyyy') > 60 THEN '60以上'
        ELSE '没有年龄' 
        END type
        ,mbr_id
    FROM cmdm.dim_mbr_basic 
    WHERE ds = '20230611' 

    )

SELECT 
    a.year
    ,a.type 年龄区间
    ,a.mbr_num 用户数
    ,ROUND(a.mbr_num / b.mbr_num  ,4) 用户占比
    ,ROUND(a.mbr_actual_bill_money ,2) 销售额
    ,ROUND(a.mbr_actual_bill_money / b.mbr_actual_bill_money ,4) 销售额占比
    ,ROUND(a.mbr_price ,2) 客单价
    ,a.pos_num 订单数
    ,ROUND(a.pos_num / b.pos_num ,4) 订单占比
FROM 
    (
    SELECT
        SUBSTR(ds,1,4) AS year 
        ,type
        ,COUNT(DISTINCT bill.mbr_id) mbr_num 
        ,SUM(actual_bill_money) mbr_actual_bill_money
        ,COUNT(pos_id) pos_num
        ,SUM(actual_bill_money) / SUM(person_cou) mbr_price
        ,'A' AS flag
    FROM
        mbr 
    INNER JOIN 
        bill 
    ON bill.mbr_id = mbr.mbr_id
    GROUP BY 
        SUBSTR(ds,1,4)
        ,type
    ) a 
LEFT JOIN 
    (SELECT SUBSTR(ds,1,4) AS year,SUM(actual_bill_money) mbr_actual_bill_money,COUNT(pos_id) pos_num,COUNT(DISTINCT bill.mbr_id) mbr_num FROM bill GROUP BY SUBSTR(ds,1,4)) b
ON a.year = b.year

;

-- 会员等级



-- 翻台率分级

注册会员人数  消费会员数   消费会员占比  会员销售额   销售额占比   消费会员订单数 订单数占比   单均消费金额（客单价）     消费频次

SELECT TO_CHAR(main.busi_date,'yyyy') AS 日期
        ,level.mbr_level_name AS 会员等级
        -- ,COUNT(DISTINCT CASE 
        --                     WHEN TO_CHAR(main.busi_date,'yyyy') = TO_CHAR(reg_time,'yyyy') THEN main.mbr_id
        --                     ELSE NULL
        --                  END) AS 注册会员人数 
        ,COUNT(DISTINCT main.mbr_id) AS 消费会员数
        ,SUM(main.actual_bill_money) AS 会员销售额
        ,COUNT(DISTINCT main.pos_id) AS 消费会员订单数
FROM(
    SELECT t1.*
    FROM edw_prd.dwd_trd_pos_bill_di t1
    WHERE SUBSTR(t1.ds,1,4) = '2021'
        AND t1.pay_status = '2'
        AND t1.store_type = '大陆'
        AND (mbr_id IS NOT NULL OR mbr_id != '')
        AND t1.sales_mode = 1  -- '堂吃'
        AND t1.is_empl_dining = 0 -- 非员工餐
        AND t1.busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
)main
LEFT OUTER JOIN(
    SELECT '2021' AS adb_year
            ,mbr_id
            ,(CASE 
                WHEN mbr_level_code = '1' THEN '红海会员'
                WHEN mbr_level_code = '2' THEN '银海会员'
                WHEN mbr_level_code = '3' THEN '金海会员'
                WHEN mbr_level_code = '4' THEN '黑海会员'
               END) AS mbr_level_name
    FROM cmdm.dim_mbr_basic 
    WHERE ds = '20211231'
)level
ON main.mbr_id = level.mbr_id
    AND TO_CHAR(main.busi_date,'yyyy') = level.adb_year
GROUP BY TO_CHAR(main.busi_date,'yyyy')
        ,level.mbr_level_name;



    
    SELECT (CASE 
                WHEN mbr_level_code = '1' THEN '红海会员'
                WHEN mbr_level_code = '2' THEN '银海会员'
                WHEN mbr_level_code = '3' THEN '金海会员'
                WHEN mbr_level_code = '4' THEN '黑海会员'
               END) AS mbr_level_name
            ,COUNT(mbr_id)
    FROM cmdm.dim_mbr_basic 
    WHERE ds = '20211231'
        AND mbr_status_code = '0'
        AND TO_CHAR(reg_time,'yyyy') <= '2021'
    GROUP BY (CASE 
                WHEN mbr_level_code = '1' THEN '红海会员'
                WHEN mbr_level_code = '2' THEN '银海会员'
                WHEN mbr_level_code = '3' THEN '金海会员'
                WHEN mbr_level_code = '4' THEN '黑海会员'
               END)

    SELECT *
    FROM cmdm.dim_mbr_basic 
    WHERE ds = '20211231'
        AND mbr_status_code = '0'
        AND TO_CHAR(reg_time,'yyyy') <= '2021'





    SELECT store_name
    FROM edw_prd.dwd_trd_pos_bill_di t1
    WHERE SUBSTR(t1.ds,1,6) BETWEEN '202301' AND '202305'
        AND t1.pay_status = '2'
        AND t1.store_type = '大陆'
        AND (mbr_id IS NOT NULL OR mbr_id != '')
        AND t1.sales_mode = 1  -- '堂吃'
        AND t1.is_empl_dining = 0 -- 非员工餐
        AND t1.busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
    GROUP BY store_name

    MINUS 

    SELECT store_name
    FROM edw_prd.dwd_trd_pos_bill_di t1
    WHERE SUBSTR(t1.ds,1,6) BETWEEN '202301' AND '202303'
        AND t1.pay_status = '2'
        AND t1.store_type = '大陆'
        AND (mbr_id IS NOT NULL OR mbr_id != '')
        AND t1.sales_mode = 1  -- '堂吃'
        AND t1.is_empl_dining = 0 -- 非员工餐
        AND t1.busi_table_cou > 0 -- 桌数大于0，也就是下了锅底的订单
    GROUP BY store_name
