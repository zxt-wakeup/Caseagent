--@exclude_input=udi.manual_tax_rate
--odps sql 
--********************************************************************--
--创建时间:2022-08-30 11:12:49
--创建者:孙文润 
--所属主题：算法
--功能说明：销售额、桌数预测合并
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



INSERT OVERWRITE TABLE alg_prd.ods_forecast_sale_table_basedata_di PARTITION (ds )
SELECT 
    t_pos.store_code
    ,t_pos.busi_date
    ,if(t_pos.time_region!="22:00-(次)07:59","day","night") AS time_region
    ,SUM((t_pos.account_dish_ti/(1+coalesce(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))
 		+ t_pos.goods_money_ti/(1+nvl(nvl(t_rate.goods_tax_rate,t_rate_def.goods_tax_rate),0))))
        AS buss_income_total	
    ,SUM(qty) AS real_qty
    ,GETDATE() etl_time
    ,t_pos.ds
FROM (
    SELECT 
        store_code
        ,busi_date
        ,time_region
        ,nvl(actual_bill_money,0)-nvl(goods_money,0) AS account_dish_ti     -- 菜品收入(含税)(实际收入-商品收入)
        ,nvl(goods_money,0) AS goods_money_ti                               -- 销售商品收入(含税)
        ,NVL(busi_table_cou,0) AS qty
        ,ds
    FROM edw_prd.dwd_trd_pos_bill_di 
    WHERE ds>='${bizone}'
    AND ds<='${bizdate}'
    and pay_status=2  
    ) t_pos
-- 门店信息表
LEFT JOIN (
    SELECT 
        store_code			    -- 门店
        ,store_name		 		-- 门店名称
        ,country_name  			-- 国家
        ,ds
    FROM cmdm.dim_pub_store_basic_simple
	WHERE ds='${bizdate}'
    ) t_store
ON t_pos.store_code = t_store.store_code
LEFT JOIN udi.manual_tax_rate t_rate -- 门店税率
ON t_pos.ds = t_rate.stat_date
AND t_store.country_name = t_rate.country_name
AND t_pos.store_code = t_rate.store_code 
AND t_rate.ds = '19700101'	
-- 默认门店税率	
LEFT JOIN  udi.manual_tax_rate t_rate_def -- 默认门店税率
ON t_pos.ds = t_rate_def.stat_date
AND t_store.country_name = t_rate_def.country_name
AND t_rate_def.store_code ='默认'
AND t_rate_def.ds = '19700101'
GROUP BY 
    t_pos.store_code
    ,t_pos.busi_date
    ,if(t_pos.time_region!="22:00-(次)07:59","day","night")
    ,t_pos.ds
    ;