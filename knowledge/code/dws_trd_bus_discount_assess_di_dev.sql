

set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.dws_trd_bus_discount_assess_di_dev PARTITION (ds)
SELECT 
    TO_DATE(t_scope.busi_date,'yyyymmdd')       -- 营业日期
    ,t_scope.store_code                         -- 门店编码
    ,t_scope.store_name                         -- 门店名称
    ,t_scope.discount_code                      -- 折扣率(50员工餐5折,80员工餐8折,69大学生69折,88大学生88折,90其他9折,-1其他)
    ,t_scope.discount_scope                     -- 折扣范围(实收金额/原始金额，10:无折扣,88:88折-无折扣,8:8折-88折,7:7折--8折,0:7折及一下,null其他)
    ,t_scope.sale_pattern                       -- 销售模式(in堂吃,out外卖,send 外送，more 创收)
    ,SUM(t_scope.table_num_am) AS table_num_am	-- 营业桌数(考核折合前)-上午
    ,SUM(t_scope.table_num_pm) AS table_num_pm	-- 营业桌数(考核折合前)-下午
    ,SUM(t_scope.busi_table_cou) AS table_num   -- 营业桌数(考核折合前)
    ,SUM(
        CASE 
            WHEN t_scope.discount_code in(69,88,6901) OR t_scope.discount_scope in(100,88) THEN t_scope.busi_table_cou
            WHEN t_scope.discount_scope in (80) THEN t_scope.busi_table_cou * 0.9
            WHEN t_scope.discount_scope in (70) THEN t_scope.busi_table_cou * 0.7
            ELSE 0 END 
        ) AS table_num_assess                   -- 营业桌数(考核)
    ,SUM(t_scope.person_cou) AS person_cou      -- 就餐人数
    ,SUM(t_scope.account_actual_ti) AS account_actual_ti    -- 营业收入(含税)(账单应付款-赠卡金额-积分抵现金额-现金券金额)
    ,SUM((t_scope.account_dish_ti/(1+coalesce(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))
 		+ t_scope.goods_money_ti/(1+nvl(nvl(t_rate.goods_tax_rate,t_rate_def.goods_tax_rate),0))))
        AS account_actual		                            -- 营业收入 (不含税)(【菜品收入】/(1+【菜品税率】)+【商品收入】/(1+【商品税率】))
    ,SUM(t_scope.service_money_ti) AS account_service_ti    -- 服务费(含税)
    ,SUM(t_scope.service_money_ti/(1+coalesce(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0)))
        AS account_service		                            -- 服务费(不含税)
    ,SUM(t_scope.account_room_ti) AS account_room_ti        -- 包间收入(含税)
    ,SUM(t_scope.account_room_ti/(1+coalesce(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0)))					
        AS account_room      	                            -- 包间收入(含税)
    ,SUM(t_scope.goods_money_ti) AS account_goods_ti        -- 销售商品收入(含税)
    ,SUM(t_scope.goods_money_ti/(1+coalesce(t_rate.goods_tax_rate,t_rate_def.goods_tax_rate,0)))					
        AS account_goods		                            -- 销售商品收入(不含税)
    ,SUM(t_scope.account_dish_ti) AS account_dish_ti        -- 菜品收入(含税)(实际收入-商品收入)
    ,SUM(t_scope.account_dish_ti/(1+coalesce(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0)))	   				
        AS account_dish		                                -- 菜品收入(不含税)
    ,SUM(t_scope.bill_origin_money_ti) AS origin_money_ti	-- 账单原始金额(含税)
    ,SUM((t_scope.origin_dish_ti/(1+coalesce(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))
 		+ t_scope.goods_money_ti/(1+nvl(nvl(t_rate.goods_tax_rate,t_rate_def.goods_tax_rate),0))))
        AS origin_money                                     -- 账单原始金额(不含税)(【原始金额-商品收入】/(1+【菜品税率】)+（【商品收入】/(1+【商品税率】)
    ,SUM(t_scope.account_money_ti) AS account_payable       -- 账单应付款(含税)
    ,SUM(t_scope.busi_table_cou_org) AS table_num_org       -- 营业桌数
    ,SUM(t_scope.table_money_ti) AS table_money_ti			-- 桌台费用(含税)
    ,SUM(t_scope.table_money_ti/(1+coalesce(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS table_money -- 桌台费用(不含税)
    ,SUM(t_scope.taxation_money) AS taxation_money -- 税金
    ,t_scope.sales_mode --销售模式（不建议使用，11月之前的没有历史数据）
    ,SUM(t_scope.pay_miscellaneous_ti) AS pay_miscellaneous_ti  -- 杂项代付金额(含税)
    ,SUM(t_scope.pay_miscellaneous_ti/(1+coalesce(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0)))
        AS pay_miscellaneous		                            -- 杂项代付金额(不含税)
    ,t_scope.ds
FROM (
    SELECT 
        t_pos.busi_date                 -- 营业日期
        ,t_pos.store_code               -- 门店编码
        ,t_pos.store_name               -- 门店名称
        ,t_pos.pos_id                   -- pos账单id
        ,t_pos.discount_rate            -- 账单折扣率
        ,t_pos.is_empl_dining           -- 是否员工餐
        ,t_pos.is_ustu_discount         -- 是否大学支付宝
        ,t_pos.sale_pattern             -- 销售模式(in堂吃,out外卖,send 外送，more 创收)
        ,t_pos.sales_mode               -- 销售模式编码
        ,CASE 
            WHEN is_ustu_vip_discount = '1' AND nvl(rate,0) >= 0.69 
                THEN 6901
            WHEN is_ustu_vip_discount = '1' AND nvl(rate,0) < 0.69 
                THEN 6900
            WHEN t_pos.is_empl_dining = '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <=50 
                THEN 50
            WHEN t_pos.is_empl_dining = '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <=80 AND t_pos.discount_rate >50 
                THEN 80
            WHEN t_pos.is_ustu_discount = '1' AND t_pos.discount_rate <=69 
                THEN 69
            WHEN t_pos.is_ustu_discount = '1' AND t_pos.discount_rate <=88 AND t_pos.discount_rate >69
                THEN 88
            WHEN t_pos.is_empl_dining != '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <=90 AND t_pos.discount_rate >0
                THEN 90
            ELSE -1 END AS discount_code  -- 折扣率(50员工餐5折,80员工餐8折,69大学生69折,88大学生88折,90其他9折,-1其他)
        ,CASE 
            WHEN is_ustu_vip_discount = '1' AND nvl(rate,0) >= 0.69 
                THEN 6901
            WHEN is_ustu_vip_discount = '1' AND nvl(rate,0) < 0.69 
                THEN 6900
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
        ,CASE  
            WHEN to_char(t_pos.bill_time,'HH') >= '08' AND to_char(t_pos.bill_time,'HH') <= '15'
            THEN nvl(t_pos.busi_table_cou,0)
            ELSE 0 END AS table_num_am		-- 营业桌数(考核折合前)-上午	
        ,CASE 
            WHEN to_char(t_pos.bill_time,'HH') < '08' OR to_char(t_pos.bill_time,'HH') > '15'
            THEN nvl(t_pos.busi_table_cou,0)
            ELSE 0 END AS table_num_pm	    -- 营业桌数(考核折合前)-下午
        ,t_pos.busi_table_cou               -- 营业桌数(考核折合前)
        ,t_pos.busi_table_cou_org           -- 营业桌数
        ,t_pos.person_cou                   -- 就餐人数
        ,t_pos.account_actual_ti            -- 营业收入
        ,t_pos.service_money_ti             -- 服务费(含税)
        ,t_pos.account_room_ti              -- 包间收入(含税)
        ,t_pos.goods_money_ti               -- 销售商品收入(含税)
        ,t_pos.account_dish_ti              -- 菜品收入(含税)(实际收入-商品收入)
        ,t_pos.bill_origin_money_ti		    -- 账单原始金额(含税)
        ,t_pos.origin_dish_ti 	            -- 原始菜品收入（原始金额-商品收入）
        ,t_pos.account_money_ti             -- 账单应付款(含税)
        ,t_pos.rate                         -- 账单实际折扣率(实收金额/原始金额)
        ,t_pos.table_money_ti				-- 桌台费用
        ,t_pos.taxation_money 				-- 税金
        ,t_pos.pay_miscellaneous_ti         -- 杂项代付金额(含税)
        ,t_pos.ds
    FROM (
        SELECT 
            TO_CHAR(busi_date,'yyyymmdd') AS busi_date      -- 营业日期
            ,store_code                                     -- 门店编码
            ,store_name                                     -- 门店名称
            ,pos_id                                         -- pos账单id
            ,discount_rate                                  -- 账单折扣率
            ,is_empl_dining			                        -- 是否员工餐
            ,is_ustu_discount		                        -- 是否大学支付宝
            ,is_ustu_vip_discount                           -- 是否大学生专项
            ,sales_mode                                     -- 销售模式类型
            ,DECODE(CAST(sales_mode AS INT),1,'in',2,'out',3,'send',4,'more',CAST(sales_mode AS STRING )) AS sale_pattern -- 销售模式(in堂吃,out外卖,send 外送，more 销售模式为创收)
            ,bill_time                                      -- 结账时间
            ,CASE 
                WHEN bill_origin_money >= 50 AND bill_origin_money != nvl(goods_money,0)
                THEN CASE WHEN bill_origin_money >= 300 AND nvl(busi_table_cou,0) = 0 THEN 1 ELSE nvl(busi_table_cou,0) END
                ELSE 0 
            END AS busi_table_cou       -- 营业桌数(考核折合前)
            -- ,CASE 
            -- 	WHEN is_take_out_table = '1' THEN 0 
            -- 	ELSE CASE 
		    --             WHEN bill_origin_money >= 50 AND bill_origin_money != nvl(goods_money,0)
		    --             THEN CASE WHEN bill_origin_money >= 300 AND nvl(busi_table_cou,0) = 0 THEN 1 ELSE nvl(busi_table_cou,0) END
		    --             ELSE 0 
		    --         END 
		    -- END AS busi_table_cou                -- 营业桌数(考核折合前)
            ,busi_table_cou AS busi_table_cou_org           -- 营业桌数
            ,nvl(person_cou,0) AS person_cou                -- 就餐人数
            ,nvl(service_money,0) AS service_money_ti       -- 服务费(含税)
            ,IF(is_area_room=1,nvl(actual_bill_money,0),0) AS account_room_ti   -- 包间收入(含税)
            ,nvl(goods_money,0) AS goods_money_ti                               -- 销售商品收入(含税)
            ,nvl(actual_bill_money,0)-nvl(goods_money,0) AS account_dish_ti     -- 菜品收入(含税)(实际收入-商品收入)
            ,nvl(bill_origin_money,0)-nvl(goods_money,0) AS origin_dish_ti 	    -- 原始菜品收入（原始金额-商品收入）
            ,nvl(bill_origin_money,0) AS bill_origin_money_ti		            -- 账单原始金额(含税)
            ,nvl(account_money,0) AS account_money_ti                           -- 账单应付款(含税)
            ,nvl(actual_bill_money,0) AS account_actual_ti                      -- 营业收入(含税)(账单应付款-赠卡金额-积分抵现金额-现金券金额)
            ,actual_bill_money/NULLIF(bill_origin_money,0) AS rate              -- 账单实际折扣率(实收金额/原始金额)
            ,ds
            ,table_money AS table_money_ti -- 桌台费用
            ,taxation_money AS taxation_money -- 税金
            ,is_take_out_table
            ,nvl(pay_miscellaneous,0) AS pay_miscellaneous_ti                   -- 杂项代付金额（含税）
        FROM alg_prd.dwd_trd_pos_bill_di_dev
        WHERE SUBSTR(ds,1,6) = ${month}
        AND pay_status='2'
        -- AND store_name='武汉三店'
        -- AND TO_CHAR(busi_date,'yyyymmdd')='20220222'
        ) t_pos
    )t_scope
-- 门店信息表
INNER JOIN (
    SELECT 
        store_code			    -- 门店
        ,store_name		 		-- 门店名称
        ,country_name  			-- 国家
        ,ds
    FROM cmdm.dim_pub_store_basic_simple
	WHERE SUBSTR(ds,1,6) = ${month}
    ) t_store
ON t_scope.store_code = t_store.store_code
AND t_scope.ds = t_store.ds
-- 门店税率
LEFT JOIN udi.manual_tax_rate t_rate -- 门店税率
ON t_scope.ds = t_rate.stat_date
AND t_store.country_name = t_rate.country_name
AND t_scope.store_code = t_rate.store_code 
AND t_rate.ds = '19700101'	
-- 默认门店税率	
LEFT JOIN  udi.manual_tax_rate t_rate_def -- 默认门店税率
ON t_scope.ds = t_rate_def.stat_date
AND t_store.country_name = t_rate_def.country_name
AND t_rate_def.store_code ='默认'
AND t_rate_def.ds = '19700101'
GROUP BY 
    t_scope.busi_date              -- 营业日期
    ,t_scope.store_code            -- 门店编码
    ,t_scope.store_name            -- 门店名称
    ,t_scope.sale_pattern          -- 销售模式
    ,t_scope.discount_code         -- 折扣率
    ,t_scope.discount_scope        -- 折扣范围
    ,t_scope.ds
    ,t_scope.sales_mode
    ;


WITH tb AS (
    SELECT ds
      ,store_name
      ,SUM(table_num) AS buss_table_num_total_mainland_new
      ,SUM(table_num_assess) AS buss_table_assess_new
FROM alg_prd.dws_trd_bus_discount_assess_di_dev
WHERE ds >= '20250701'
  AND store_name IN ('郑州二十三店','郑州二十五店')
GROUP BY ds,store_name
)
SELECT a.adb_time AS "业务时间"
      ,a.store_name AS "门店名称"
      ,a.buss_table_num_total_mainland AS "营业桌数"
      ,b.buss_table_num_total_mainland_new AS "营业桌数_new"
      ,a.buss_table_assess AS "考核桌数"
      ,b.buss_table_assess_new AS "考核桌数_new"
      , ROUND(a.buss_table_assess/a.tabs_num_mainland,2) AS "考核翻台率"
      , ROUND(b.buss_table_assess_new/a.tabs_num_mainland,2) AS "考核翻台率_new"
FROM uds.ads_trd_assess_daily_report_mi AS a
LEFT JOIN tb AS b
    ON a.store_name = b.store_name
   AND a.adb_time = b.ds
WHERE a.ms = '202507'
  AND a.store_name IN ('郑州二十三店','郑州二十五店')
;
