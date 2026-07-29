-- 全国打败比例
-- 1-全国排名字段/全国注册人数，存储百分比，保留1位小数
DROP TABLE uat.c_xiao_dou_20231218_01;
CREATE TABLE uat.c_xiao_dou_20231218_01 LIFECYCLE 1 AS 
SELECT main.mbr_id AS 会员ID
        ,main.reg_time AS 注册时间
        ,main.reg_rn AS 第多少位会员
        ,main.accompany_days AS 陪伴天数
        ,NVL(bill.history_consume_count,0) AS 历史消费次数
        ,NVL(bill.year_consume_count,0) AS 本年消费次数 
        ,NVL(money.total_consume_money,0) AS 历史消费金额
        ,NVL(money.year_total_consume_money,0) AS 本年消费金额
        -- ,ROW_NUMBER() OVER(ORDER BY money.year_total_consume_money,bill.year_consume_count DESC) AS 全国排名
        ,belong.belong_province_name AS 归属省份
        -- ,ROW_NUMBER() OVER(PARTITION BY belong.belong_province_name ORDER BY money.year_total_consume_money,bill.year_consume_count DESC) AS 省份排名
        ,belong.belong_city_name AS 归属城市
        -- ,ROW_NUMBER() OVER(PARTITION BY belong.belong_city_name ORDER BY money.year_total_consume_money,bill.year_consume_count DESC) AS 城市排名
        -- ,1 - main.reg_rn/COUNT(main.mbr_id) OVER() AS 全国打败比例
        ,CEIL(NVL(money.year_avg_person,0)) AS 平均就餐人数
        ,NVL(bill2.bill_province_nums,0) AS 消费省份数
        ,29 AS 海底捞有门店的省份数
        ,bill2.bill_province_nums / 29 AS 有门店省份占比
        ,NVL(bill2.bill_city_nums,0) AS 消费城市数	
        ,NVL(bill2.bill_store_nums,0) AS 消费门店数
        ,bill3.store_name AS 最多消费门店名
        ,NVL(money.max_consume_money,0) AS 最高一次消费金额
        ,bill4.last_bill_time AS 最晚消费时间
        ,(CASE 
            WHEN SUBSTR(bill4.last_bill_time,12,5) >= '21:30' OR SUBSTR(bill4.last_bill_time,12,5) <= '07:59' THEN '晚上9点半(包含)-次日8点'
            WHEN SUBSTR(bill4.last_bill_time,12,5) >= '17:00' AND SUBSTR(bill4.last_bill_time,12,5) < '21:30' THEN '17点到晚上9点半'
         END) AS 最晚消费时间段
        ,NVL(bill2.bill_counts,0) AS 消费时间段内的消费次数
        ,bill.special_days_bill AS 特殊节日均消费会员数
        ,2954764 AS 会员生日消费人数
        ,dish.第一季度最爱菜品	
        ,dish.第二季度最爱菜品	
        ,dish.第三季度最爱菜品	
        ,dish.第四季度最爱菜品
        ,dish2.菜品名称 AS 全年最爱菜品
        ,NVL(dish2.下单次数,0) AS 全年最爱菜品的消费次数
        ,NVL(money.avg_bill_money,0) AS 平均账单金额
        ,dish3.新品尝鲜过的前五
FROM(
    SELECT mbr_id -- 会员ID
            ,NVL(reg_time,create_time) AS reg_time -- 注册时间
            ,ROW_NUMBER() OVER(ORDER BY mbr_id ASC) AS reg_rn -- 注册排名
            ,DATEDIFF(TO_DATE('20231231','yyyymmdd'),NVL(reg_time,create_time) ) AS accompany_days -- 陪伴时间
    FROM cmdm.dim_mbr_basic 
    WHERE ds = MAX_PT('cmdm.dim_mbr_basic')
        AND mbr_status_name IN('有效','潜在','禁用','作废')
)main
LEFT OUTER JOIN(
    SELECT mbr_id
            ,COUNT(1) AS history_consume_count -- 历史消费次数
            ,COUNT(CASE 
                    WHEN TO_CHAR(create_time,'yyyy') = '2023' THEN 1
                    ELSE NULL
                 END) AS year_consume_count -- 2023年消费次数
			,(CASE 
				WHEN WM_CONCAT('#',(CASE WHEN TO_CHAR(create_time,'yyyy') = '2023' THEN create_time ELSE '' END)) LIKE '%2023-02-14%' 
					AND WM_CONCAT('#',(CASE WHEN TO_CHAR(create_time,'yyyy') = '2023' THEN create_time ELSE '' END)) LIKE '%2023-05-20%' 
					AND WM_CONCAT('#',(CASE WHEN TO_CHAR(create_time,'yyyy') = '2023' THEN create_time ELSE '' END)) LIKE '%2023-08-22%' THEN 1
				ELSE 0
			 END) special_days_bill -- 特殊节日消费
    FROM edw_prd.dwd_mbr_score_detail_df
    WHERE ds = '${bizdate}'
        AND change_type = 1
        AND (source_code IN (1,14) OR (source_code =108 AND source_subtype_code =14)) 
    GROUP BY mbr_id
)bill
ON main.mbr_id = bill.mbr_id
LEFT OUTER JOIN(
    SELECT customer_key AS mbr_id 
                ,ROUND(MAX(CASE 
                            WHEN TO_CHAR(create_date,'yyyy') = '2023' OR t2.out_id IS NOT NULL THEN NVL(receipt_amt,0)
                            ELSE 0
                         END),2) AS max_consume_money -- 最高消费总金额
                ,ROUND(SUM(receipt_amt),2) AS total_consume_money -- 消费总金额
                ,ROUND(SUM(CASE 
                            WHEN TO_CHAR(create_date,'yyyy') = '2023' OR t2.out_id IS NOT NULL THEN NVL(receipt_amt,0)
                            ELSE 0
                         END),2) AS year_total_consume_money -- 消费总金额
                ,(CASE
                    WHEN COUNT(DISTINCT CASE WHEN TO_CHAR(create_date,'yyyy') = '2023' OR t2.out_id IS NOT NULL THEN expense_id ELSE NULL END) = 0 THEN 0
                    ELSE SUM(CASE 
                        WHEN TO_CHAR(create_date,'yyyy') = '2023' OR t2.out_id IS NOT NULL THEN NVL(repast_person_num,0)
                        ELSE 0
                     END) / COUNT(DISTINCT CASE WHEN TO_CHAR(create_date,'yyyy') = '2023' OR t2.out_id IS NOT NULL THEN expense_id ELSE NULL END)
                    END) AS year_avg_person -- 平均就餐人数
                ,(CASE
                    WHEN COUNT(DISTINCT CASE WHEN TO_CHAR(create_date,'yyyy') = '2023' OR t2.out_id IS NOT NULL THEN expense_id ELSE NULL END) = 0 THEN 0
                    ELSE ROUND(SUM(CASE 
                                WHEN TO_CHAR(create_date,'yyyy') = '2023' OR t2.out_id IS NOT NULL THEN NVL(receipt_amt,0)
                                ELSE 0
                             END),2) / COUNT(DISTINCT CASE WHEN TO_CHAR(create_date,'yyyy') = '2023' OR t2.out_id IS NOT NULL THEN expense_id ELSE NULL END)
                    END) AS avg_bill_money -- 平均账单金额 
    FROM(
        SELECT *
        FROM udi.ods_trade_order_main_di
        WHERE ds = '${bizdate}'
            AND country IN ('CN')
    )T1
    LEFT OUTER JOIN(
     SELECT mbr_id
            ,out_id
        FROM edw_prd.dwd_mbr_score_detail_df
        WHERE ds = '${bizdate}'
            AND change_type = 1
            AND (source_code IN (1,14) OR (source_code =108 AND source_subtype_code =14)) 
            AND TO_CHAR(create_time,'yyyy') = '2023' 
        GROUP BY out_id,mbr_id
    )T2
    ON t1.customer_key = t2.mbr_id
        AND t1.expense_id = t2.out_id
    GROUP BY T1.customer_key
)money 
ON main.mbr_id = money.mbr_id
LEFT OUTER JOIN(
    SELECT mbr_id
            ,belong_province_name -- 归属省份
            ,belong_city_name -- 归属城市
            ,belong_store_name -- 归属门店
    FROM(
        SELECT mbr_id
                ,belong_province_name -- 归属省份
                ,belong_city_name -- 归属城市
                ,belong_store_name -- 归属门店
                ,ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY flag ASC) AS rn
        FROM(
            SELECT mbr_id
                    ,belong_province_name -- 归属省份
                    ,belong_city_name -- 归属城市
                    ,belong_store_name -- 归属门店
                    ,1 AS flag 
            FROM edw_prd.dws_mbr_belong_df 
            WHERE ds  = MAX_PT('edw_prd.dws_mbr_belong_df')
            UNION 
            SELECT mbr_id
                    ,belong_province_name -- 归属省份
                    ,belong_city_name -- 归属城市
                    ,belong_store_name -- 归属门店
                    ,2 AS flag 
            FROM edw_prd_dev.dws_mbr_belong_df_temp
        )T
    )TEMP 
    WHERE rn = 1
)belong
ON main.mbr_id = belong.mbr_id
LEFT OUTER JOIN(
    SELECT t1.mbr_id
    		,COUNT(DISTINCT t2.province_name) AS bill_province_nums -- 消费省份数
    		,COUNT(DISTINCT t2.city_name) AS bill_city_nums -- 消费省份数
    		,COUNT(DISTINCT t1.store_code) AS bill_store_nums -- 消费门店数
            ,COUNT(CASE 
                        WHEN SUBSTR(t1.create_time,12,5) >= '21:30' OR SUBSTR(t1.create_time,12,5) <= '07:59' THEN 1
                        ELSE NULL
                     END) AS bill_counts -- 消费时间段内的消费次数
    FROM(
    	SELECT *
        FROM edw_prd.dwd_mbr_score_detail_df
        WHERE ds = '${bizdate}'
            AND change_type = 1
            AND (source_code IN (1,14) OR (source_code =108 AND source_subtype_code =14)) 
            AND TO_CHAR(create_time,'yyyy') = '2023'
    )t1
    LEFT OUTER JOIN(
    	SELECT store_code
    			,province_name -- 省份名称
    			,city_name -- 城市名称
    	FROM cmdm.dim_pub_store_basic_lite 
    	WHERE ds = '${bizdate}'
    )t2
    ON t1.store_code = t2.store_code
    GROUP BY t1.mbr_id
)bill2
ON main.mbr_id = bill2.mbr_id
LEFT OUTER JOIN(
    -- 消费最多门店
    SELECT mbr_id
            ,store_name 
    FROM(
        SELECT aaa.mbr_id
                ,aaa.store_name
                ,ROW_NUMBER() OVER(PARTITION BY aaa.mbr_id ORDER BY aaa.store_bill_counts DESC,bbb.year_total_consume_money DESC) AS rn 
        FROM(
            SELECT t1.mbr_id
                    ,t2.store_name
                    ,COUNT(1) AS store_bill_counts -- 门店消费次数
            FROM(
            	SELECT *
                FROM edw_prd.dwd_mbr_score_detail_df
                WHERE ds = '${bizdate}'
                    AND change_type = 1
                    AND (source_code IN (1,14) OR (source_code =108 AND source_subtype_code =14)) 
                    AND TO_CHAR(create_time,'yyyy') = '2023'
            )t1
            LEFT OUTER JOIN(
            	SELECT store_code
            			,store_name
            	FROM cmdm.dim_pub_store_basic_lite 
            	WHERE ds = '${bizdate}'
            )t2
            ON t1.store_code = t2.store_code
            GROUP BY t1.mbr_id,t2.store_name
        )aaa 
		LEFT OUTER JOIN(
    		SELECT a.customer_key AS mbr_id 
					,b.store_name
    		        ,ROUND(SUM(NVL(a.receipt_amt,0)),2) AS year_total_consume_money -- 消费总金额
    		FROM udi.ods_trade_order_main_di a 
			LEFT OUTER JOIN cmdm.dim_pub_store_basic_lite b 
			ON a.store_id = b.store_no
    		WHERE a.ds = '${bizdate}' AND b.ds = '${bizdate}' 
    		    AND a.country IN ('CN')
				AND TO_CHAR(a.create_date,'yyyy') = '2023'
    		GROUP BY customer_key,b.store_name
		)bbb
		ON aaa.mbr_id = bbb.mbr_id
			AND aaa.store_name = bbb.store_name
    )tmp
    WHERE rn = 1
)bill3 
ON main.mbr_id = bill3.mbr_id
LEFT OUTER JOIN(
    SELECT mbr_id
    		,create_time AS last_bill_time
    FROM(
    	SELECT mbr_id
    			,create_time
    	        ,ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY SUBSTR(DATEADD(create_time,-8,'HH'),12,5) DESC) AS rn 
    	FROM edw_prd.dwd_mbr_score_detail_df
    	WHERE ds = '${bizdate}'
    	    AND change_type = 1
    	    AND (source_code IN (1,14) OR (source_code =108 AND source_subtype_code =14)) 
    	    AND TO_CHAR(create_time,'yyyy') = '2023'
            AND (SUBSTR(create_time,12,5) >= '17:00' OR SUBSTR(create_time,12,5) <= '07:59')
    )temp 
    WHERE rn = 1
)bill4
ON main.mbr_id = bill4.mbr_id
LEFT OUTER JOIN(
 	SELECT mbr_id
            ,MAX(CASE 
                    WHEN 季度 = 1 THEN 菜品名称
                    ELSE NULL
                 END) AS 第一季度最爱菜品
            ,MAX(CASE 
                    WHEN 季度 = 2 THEN 菜品名称
                    ELSE NULL
                 END) AS 第二季度最爱菜品
            ,MAX(CASE 
                    WHEN 季度 = 3 THEN 菜品名称
                    ELSE NULL
                 END) AS 第三季度最爱菜品
            ,MAX(CASE 
                    WHEN 季度 = 4 THEN 菜品名称
                    ELSE NULL
                 END) AS 第四季度最爱菜品
    FROM(
        SELECT mbr_id
                ,REGEXP_REPLACE(dish_full_name,'\\[.+\\]|【.+】|\\(.+\\)|（.+）','') AS 菜品名称
                ,季度
                ,ROW_NUMBER() OVER(PARTITION BY mbr_id,季度 ORDER BY total_dish_nums DESC) AS rn
        FROM(
        SELECT mbr_id
                ,dish_full_name
                ,QUARTER(bill_time) AS 季度
                ,SUM(quantity) AS total_dish_nums -- 总下单次数
        FROM uds_dev.dwd_trd_order_di_temp t1
		LEFT OUTER JOIN(
			SELECT dish_code
            FROM UAT.out_dish_2023_tmp
            GROUP BY dish_code
		)t2
		ON t1.dish_code = t2.dish_code
        WHERE NVL(dish_abnormal_status,'') != 'retreat'
            AND dish_full_name NOT LIKE '%小料%'
            AND dish_full_name NOT LIKE '%服务员%'
            AND dish_full_name NOT LIKE '%饮料%'
            AND dish_full_name NOT LIKE '%小料%'
            AND dish_full_name NOT LIKE '%清水锅%'
            AND t2.dish_code IS NULL 
        GROUP BY mbr_id
                ,dish_full_name
                ,QUARTER(bill_time)
        )TEMP 
    )TMP 
    WHERE rn = 1
    GROUP BY mbr_id
)dish 
ON main.mbr_id = dish.mbr_id
LEFT OUTER JOIN(
 	SELECT mbr_id,菜品名称,下单次数
    FROM(
        SELECT mbr_id
                ,REGEXP_REPLACE(dish_full_name,'\\[.+\\]|【.+】|\\(.+\\)|（.+）','') AS 菜品名称
                ,total_dish_nums AS 下单次数
                ,ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY total_dish_nums DESC) AS rn
        FROM(
			SELECT mbr_id
        	        ,dish_full_name
        	        ,SUM(quantity) AS total_dish_nums -- 总下单次数
        	FROM uds_dev.dwd_trd_order_di_temp t1
			LEFT OUTER JOIN(
				SELECT dish_code
        	    FROM UAT.out_dish_2023_tmp
        	    GROUP BY dish_code
			)t2
			ON t1.dish_code = t2.dish_code
        	WHERE NVL(dish_abnormal_status,'') != 'retreat'
        	    AND dish_full_name NOT LIKE '%小料%'
        	    AND dish_full_name NOT LIKE '%服务员%'
        	    AND dish_full_name NOT LIKE '%饮料%'
        	    AND dish_full_name NOT LIKE '%小料%'
                AND dish_full_name NOT LIKE '%清水锅%'
        	    AND t2.dish_code IS NULL 
        	GROUP BY mbr_id
        	        ,dish_full_name
        )TEMP 
    )TMP 
    WHERE rn = 1
)dish2
ON main.mbr_id = dish2.mbr_id
LEFT OUTER JOIN(
 	SELECT mbr_id,WM_CONCAT(',',菜品名称) AS 新品尝鲜过的前五
    FROM(
        SELECT mbr_id
                ,REGEXP_REPLACE(dish_full_name,'\\[.+\\]|【.+】|\\(.+\\)|（.+）','') AS 菜品名称
                ,total_dish_nums AS 下单次数
                ,ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY total_dish_nums DESC) AS rn
        FROM(
            SELECT mbr_id
                    ,dish_full_name
                    ,SUM(quantity) AS total_dish_nums -- 总下单次数
            FROM uds_dev.dwd_trd_order_di_temp t1 
			LEFT OUTER JOIN(
				SELECT dish_code
        	    FROM UAT.new_dish_2023_tmp
        	    GROUP BY dish_code
			)t2
			ON t1.dish_code = t2.dish_code
            WHERE NVL(dish_abnormal_status,'') != 'retreat'
                AND dish_full_name NOT LIKE '%小料%'
                AND dish_full_name NOT LIKE '%服务员%'
                AND dish_full_name NOT LIKE '%饮料%'
                AND dish_full_name NOT LIKE '%小料%'
                AND dish_full_name NOT LIKE '%清水锅%'
				AND t2.dish_code IS NOT NULL
            GROUP BY mbr_id
                    ,dish_full_name
        )TEMP 
    )TMP 
    WHERE rn <= 5
	GROUP BY mbr_id
)dish3
ON main.mbr_id = dish3.mbr_id;



-- SELECT COUNT(DISTINCT mbr_id)
-- FROM(
-- 	SELECT mbr_id
-- 	FROM uds_dev.dwd_trd_order_di_20231219
-- 	WHERE dish_name = '长寿面'
-- 	GROUP BY mbr_id
-- 	UNION 
-- 	SELECT t1.mbr_id
-- 	FROM(
-- 		SELECT mbr_id,create_time
-- 		FROM edw_prd.dwd_mbr_score_detail_df
-- 		WHERE ds = '${bizdate}'
-- 		    AND change_type = 1
-- 		    AND (source_code IN (1,14) OR (source_code =108 AND source_subtype_code =14)) 
-- 			AND TO_CHAR(create_time,'yyyy') = '2023'
-- 	)t1
-- 	LEFT OUTER JOIN(
-- 			SELECT mbr_id -- 会员ID
-- 	    	        ,birthday_solar 
-- 	    	FROM cmdm.dim_mbr_basic 
-- 	    	WHERE ds = MAX_PT('cmdm.dim_mbr_basic')
-- 	    	    AND mbr_status_name IN('有效','潜在','禁用','作废')
-- 	)t2
-- 	ON t1.mbr_id = t2.mbr_id
-- 	WHERE TO_CHAR(t1.create_time,'mmdd') = TO_CHAR(t2.birthday_solar,'mmdd')
-- 	GROUP BY t1.mbr_id
-- )temp