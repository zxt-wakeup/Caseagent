--odps sql 
--********************************************************************--
--创建时间:2024-12-26 16:34:15
--创建者:侯明辉-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT store_code,
       data_id,
       NVL(business_type, '-') AS 是否直送,
       NVL(IF(source_code = '', '-', source_code), '-') AS 蜀海sku,
       NVL(status, '-') AS 状态码,
       NVL(version, '-') AS 版本号,
       '未核查' AS 核查状态,
       NVL(recommendnum_1, '-') AS 最终值,
       IF(recommendunit = '', '-', recommendunit) AS 推荐单位,
       NVL(deliver_date, '') AS 预计交货日期,
       '运营核查' AS 一级原因,
       '' AS 二级原因,
       '' AS 是否售罄,
       '' AS 备注,
       CASE
         WHEN a.status = 1 THEN
          '异常（入参异常）'
         WHEN a.status = 2 THEN
          '正常（符合预期的错误）'
         WHEN a.status IN (0, 3) AND real_calc_sell > sell_num_hight THEN
          '异常（今日出库量过大）'
         WHEN a.status IN (0, 3) AND a.divides = 'A' AND recommendnum > 0 AND
              ((real_inventory + trans_inventory_today +
              trans_inventory_tomorrow) > (sell_num_hight * 6) or
              (real_inventory + trans_inventory_today +
              trans_inventory_tomorrow) <= (sell_num_hight * 6) AND
              (real_inventory + trans_inventory_today +
              trans_inventory_tomorrow) > (max_qty * 3)) THEN
          '异常（库存充足不需要订货）'
         WHEN a.status IN (0, 3) AND a.divides IN ('B', 'C') AND
              recommendnum > 0 AND
              ((real_inventory + trans_inventory_today +
              trans_inventory_tomorrow) > (sell_num_hight * 5) or
              (real_inventory + trans_inventory_today +
              trans_inventory_tomorrow) <= (sell_num_hight * 5) AND
              (real_inventory + trans_inventory_today +
              trans_inventory_tomorrow) > (max_qty * 3)) THEN
          '异常（库存充足不需要订货）'
         WHEN a.status IN (0, 3) AND a.divides = 'A' AND
              (real_inventory + trans_inventory_tomorrow +
              trans_inventory_today) > (sell_num_hight * 4) AND
              recommendnum > 0 AND (real_inventory + trans_inventory_today +
              trans_inventory_tomorrow + recommendnum) >
              (sell_num_hight * 6) THEN
          '异常（推荐异常高需拦截）'
         WHEN a.status IN (0, 3) AND a.divides IN ('B', 'C') AND
              (real_inventory + trans_inventory_tomorrow +
              trans_inventory_today) > (sell_num_hight * 3) AND
              recommendnum > 0 AND (real_inventory + trans_inventory_today +
              trans_inventory_tomorrow + recommendnum) >
              (sell_num_hight * 6) THEN
          '异常（推荐异常高需拦截）'
         WHEN a.status IN (0, 3) AND a.divides = 'A' AND
              (real_inventory + trans_inventory_today +
              trans_inventory_tomorrow + recommendnum) <
              (sell_num_hight * 5) THEN
          '异常（库存不足）'
         WHEN a.status IN (0, 3) AND a.divides IN ('B', 'C') AND
              (real_inventory + trans_inventory_today +
              trans_inventory_tomorrow + recommendnum) <
              (sell_num_hight * 4) THEN
          '异常（库存不足）'
         WHEN a.status IN (0, 3) AND
              (real_inventory + trans_inventory_today +
              trans_inventory_tomorrow + recommendnum) < (max_qty * 3) THEN
          '正常（加量评估）'
         WHEN a.status IN (0, 3) AND (real_inventory) < (sell_num_hight) THEN
          '异常（今日缺货预警）'
         WHEN a.status IN (0, 3) AND (real_inventory + trans_inventory_today) <
              (sell_num_hight * 2) THEN
          '异常（明日缺货预警）'
         ELSE
          '正常'
       END AS 核查结果,
       store_name,
       NVL(shop_id, '-') AS pos门店id,
       replace_material_status AS 替换物料数据集状态,
       order_type AS 订货方式,
       inventory_level AS 安全库存水位,
       parent_category_name AS 一级分类,
       category_name AS 二级分类,
       a.material_code AS 物料编码,
       material_name AS 物料名称,
       open_num_last7,
       version,
       hood_sign,
       NVL(recommendnum, '-') AS 基本单位推荐开货数量,
       NVL(material_base_unit_name, '-') AS 基本单位名称,
       NVL(surplus_available_stock, '0') AS 计算时库存,
       NVL(change_amount, '0') AS 今日盘差,
       NVL(max_inventory_date, '0') AS 盘点时间,
       NVL(real_calc_sell, '0') AS 今日实际出库,
       NVL(receive, '0') AS 今日领用,
       NVL(real_inventory, '0') AS 实时库存,
       NVL(trans_inventory_today, '0') AS 今日在途,
       NVL(trans_inventory_tomorrow, '0') AS 今日已开,
       NVL(trans_inventory_all_real, '0') AS 实时在途,
       NVL(trans_inventory_all, '0') AS 在途库存,
       NVL(ROUND(sell_num_low, 2), '0') AS 低峰日均销,
       NVL(ROUND(sell_num_hight, 2), '0') AS 高峰日均销,
       NVL(max_qty, '-') AS 近30天最大日销,
       NVL(divides, '-') AS ABC分类,
       NVL(safe_day, '0') AS 周转天数,
       NVL(forecast, '-') AS 预测值,
       NVL(ROUND(reduce_last1, 2), '0') AS 昨日销量,
       next_order_date AS 下个订货日,
       rule_value AS 新核查结果,
       is_order_day AS 今日是否开货,
       sales_days AS 备货天数,
       data_status AS 数据状态,
       area AS 大仓信息,
       order_inspection AS 数据检测结果,
       if_manual_buffer AS 预测干预信息,
       foc_rate AS 销售日销量波动,
       min_quantity AS 最小起订量,
       final_date AS 实际可用日期
  FROM alg_prd.ads_algo_material_recommend_check_df a
 WHERE a.ds = '${todayhh}'
   AND a.store_name = '安吉一店'
   AND a.material_code = '3010766'
   AND a.is_distribute = '是'