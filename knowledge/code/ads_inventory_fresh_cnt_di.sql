--odps sql 
--********************************************************************--
--创建时间:2025-11-03 11:28:48
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


----补昨天的数据
INSERT OVERWRITE TABLE alg_prd.ads_inventory_fresh_cnt_di PARTITION (type = 'store',ds = '${bizdate}')
SELECT date_time --业务日期
      ,shop_id --门店编码
      ,store_code --门店code
      ,city_name --城市名称
      ,store_name --门店名称
      ,manager_name --门店经理
      ,manager_region_name --大区经理
      ,area --大仓
      ,'' AS category_name  --物料二级分类
      ,SUM(ABS(inventory_lose))/SUM(actual_use) AS inventory_lose_loss --额外损耗率
      ,SUM(lose_amount) AS lose_amount --盘亏金额
      ,SUM(profit_amount) AS profit_amount --盘盈金额
      ,SUM(comp_amount) AS comp_amount --盘盈亏金额
      ,SUM(sell_inventory_lose)/SUM(actual_use) AS sell_inventory_lose_loss --剔除非售卖额外损耗率
      ,SUM(ABS(sell_loss_rate_amount)) AS sell_loss_rate_amount --剔除非售卖盘亏金额
      ,COUNT(DISTINCT material_code) AS material_cnt  --参与计算物料数
FROM alg_prd.ads_inventory_fresh_di
WHERE ds = '${bizdate}'
GROUP BY date_time --业务日期
      ,shop_id --门店编码
      ,store_code --门店code
      ,city_name --城市名称
      ,store_name --门店名称
      ,manager_name --门店经理
      ,manager_region_name --大区经理
      ,area --大仓
;
INSERT OVERWRITE TABLE alg_prd.ads_inventory_fresh_cnt_di PARTITION (type = 'day',ds = '${bizdate}')
SELECT date_time --业务日期
      ,'' AS shop_id --门店编码
      ,'' AS store_code --门店code
      ,'' AS city_name --城市名称
      ,'' AS store_name --门店名称
      ,'' AS manager_name --门店经理
      ,'' AS manager_region_name --大区经理
      ,'' AS area --大仓
      ,'' AS category_name  --物料二级分类
      ,SUM(ABS(inventory_lose))/SUM(actual_use) AS inventory_lose_loss --额外损耗率
      ,SUM(lose_amount) AS lose_amount --盘亏金额
      ,SUM(profit_amount) AS profit_amount --盘盈金额
      ,SUM(comp_amount) AS comp_amount --盘盈亏金额
      ,SUM(sell_inventory_lose)/SUM(actual_use) AS sell_inventory_lose_loss --剔除非售卖额外损耗率
      ,SUM(ABS(sell_loss_rate_amount)) AS sell_loss_rate_amount --剔除非售卖盘亏金额
      ,COUNT(DISTINCT material_code) AS material_cnt  --参与计算物料数
FROM alg_prd.ads_inventory_fresh_di
WHERE ds = '${bizdate}'
GROUP BY date_time --业务日期
;
INSERT OVERWRITE TABLE alg_prd.ads_inventory_fresh_cnt_di PARTITION (type = 'type',ds = '${bizdate}')
SELECT date_time --业务日期
      ,'' AS shop_id --门店编码
      ,'' AS store_code --门店code
      ,'' AS city_name --城市名称
      ,'' AS store_name --门店名称
      ,'' AS manager_name --门店经理
      ,'' AS manager_region_name --大区经理
      ,'' AS area --大仓
      ,category_name  --物料二级分类
      ,SUM(ABS(inventory_lose))/SUM(actual_use) AS inventory_lose_loss --额外损耗率
      ,SUM(lose_amount) AS lose_amount --盘亏金额
      ,SUM(profit_amount) AS profit_amount --盘盈金额
      ,SUM(comp_amount) AS comp_amount --盘盈亏金额
      ,SUM(sell_inventory_lose)/SUM(actual_use) AS sell_inventory_lose_loss --剔除非售卖额外损耗率
      ,SUM(ABS(sell_loss_rate_amount)) AS sell_loss_rate_amount --剔除非售卖盘亏金额
      ,COUNT(DISTINCT material_code) AS material_cnt  --参与计算物料数
FROM alg_prd.ads_inventory_fresh_di
WHERE ds = '${bizdate}'
GROUP BY date_time --业务日期
        ,category_name --物料二级分类
;



----跑今天的数据
INSERT OVERWRITE TABLE alg_prd.ads_inventory_fresh_cnt_di PARTITION (type = 'store',ds = '${today}')
SELECT date_time --业务日期
      ,shop_id --门店编码
      ,store_code --门店code
      ,city_name --城市名称
      ,store_name --门店名称
      ,manager_name --门店经理
      ,manager_region_name --大区经理
      ,area --大仓
      ,'' AS category_name  --物料二级分类
      ,SUM(ABS(inventory_lose))/SUM(actual_use) AS inventory_lose_loss --额外损耗率
      ,SUM(lose_amount) AS lose_amount --盘亏金额
      ,SUM(profit_amount) AS profit_amount --盘盈金额
      ,SUM(comp_amount) AS comp_amount --盘盈亏金额
      ,SUM(sell_inventory_lose)/SUM(actual_use) AS sell_inventory_lose_loss --剔除非售卖额外损耗率
      ,SUM(ABS(sell_loss_rate_amount)) AS sell_loss_rate_amount --剔除非售卖盘亏金额
      ,COUNT(DISTINCT material_code) AS material_cnt  --参与计算物料数
FROM alg_prd.ads_inventory_fresh_di
WHERE ds = '${today}'
GROUP BY date_time --业务日期
      ,shop_id --门店编码
      ,store_code --门店code
      ,city_name --城市名称
      ,store_name --门店名称
      ,manager_name --门店经理
      ,manager_region_name --大区经理
      ,area --大仓
;
INSERT OVERWRITE TABLE alg_prd.ads_inventory_fresh_cnt_di PARTITION (type = 'day',ds = '${today}')
SELECT date_time --业务日期
      ,'' AS shop_id --门店编码
      ,'' AS store_code --门店code
      ,'' AS city_name --城市名称
      ,'' AS store_name --门店名称
      ,'' AS manager_name --门店经理
      ,'' AS manager_region_name --大区经理
      ,'' AS area --大仓
      ,'' AS category_name  --物料二级分类
      ,SUM(ABS(inventory_lose))/SUM(actual_use) AS inventory_lose_loss --额外损耗率
      ,SUM(lose_amount) AS lose_amount --盘亏金额
      ,SUM(profit_amount) AS profit_amount --盘盈金额
      ,SUM(comp_amount) AS comp_amount --盘盈亏金额
      ,SUM(sell_inventory_lose)/SUM(actual_use) AS sell_inventory_lose_loss --剔除非售卖额外损耗率
      ,SUM(ABS(sell_loss_rate_amount)) AS sell_loss_rate_amount --剔除非售卖盘亏金额
      ,COUNT(DISTINCT material_code) AS material_cnt  --参与计算物料数
FROM alg_prd.ads_inventory_fresh_di
WHERE ds = '${today}'
GROUP BY date_time --业务日期
;
INSERT OVERWRITE TABLE alg_prd.ads_inventory_fresh_cnt_di PARTITION (type = 'type',ds = '${today}')
SELECT date_time --业务日期
      ,'' AS shop_id --门店编码
      ,'' AS store_code --门店code
      ,'' AS city_name --城市名称
      ,'' AS store_name --门店名称
      ,'' AS manager_name --门店经理
      ,'' AS manager_region_name --大区经理
      ,'' AS area --大仓
      ,category_name  --物料二级分类
      ,SUM(ABS(inventory_lose))/SUM(actual_use) AS inventory_lose_loss --额外损耗率
      ,SUM(lose_amount) AS lose_amount --盘亏金额
      ,SUM(profit_amount) AS profit_amount --盘盈金额
      ,SUM(comp_amount) AS comp_amount --盘盈亏金额
      ,SUM(sell_inventory_lose)/SUM(actual_use) AS sell_inventory_lose_loss --剔除非售卖额外损耗率
      ,SUM(ABS(sell_loss_rate_amount)) AS sell_loss_rate_amount --剔除非售卖盘亏金额
      ,COUNT(DISTINCT material_code) AS material_cnt  --参与计算物料数
FROM alg_prd.ads_inventory_fresh_di
WHERE ds = '${today}'
GROUP BY date_time --业务日期
        ,category_name --物料二级分类
;