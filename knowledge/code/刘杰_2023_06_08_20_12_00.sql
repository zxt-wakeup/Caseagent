SELECT
  shop_name,
  shop_id,
  category_name,
  material_code,
  material_name,
  bussiness_type,
  source_code,
  status,
  version,
  check_result,
  check_status,
  recommend,
  recommend_unit,
  recommend_base,
  material_base_unit,
  inventory,
  count_inventory,
  real_out,
  receive_out,
  truns_inventory,
  low_peaks,
  high_peaks,
  max_30_sales,
  goods_cat,
  turnover_day,
  for_qty,
  real_inventory,
  trans_inventory_all_real,
  reduce_last1,
  hs
 FROM alg_prd.ods_feishu_material_check_hf
 WHERE hs = '2023061118' 
 ;

 SELECT 
            store_name,
            NVL(shop_id,'-'),
            category_name,
            a.material_code,
            material_name,
            NVL(business_type,'-'),
            NVL(IF(source_code='','-',source_code),'-'),
            NVL(status,'-'),
            NVL(version,'-'),
            CASE 
                WHEN a.status = 1 THEN '异常（入参异常）'
                WHEN a.status = 2 THEN '正常（符合预期的错误）'
                WHEN a.status IN (0,3) AND (surplus_available_stock + trans_inventory_all + recommendnum) < (sell_num_hight * 3) THEN '异常（库存不足）'
                WHEN a.status IN (0,3) AND (surplus_available_stock + trans_inventory_all ) > (sell_num_hight * 4) AND recommendnum > 0 THEN '异常（库存充足不需要订货）'
                WHEN a.status IN (0,3) AND real_calc_sell > sell_num_hight THEN '异常（今日出库量过大）'
                ELSE '正常'
            END ,
            '未核查',
            NVL(recommendnum_1,'-'),
            IF(recommendunit = '','-',recommendunit),
            NVL(recommendnum,'-'),
            NVL(material_base_unit_name,'-'),

            NVL(surplus_available_stock,'0'),
            NVL(change_amount,'0'),
            
            NVL(real_calc_sell,'0'),
            NVL(receive,'0'),
            NVL(real_inventory,'0'),
            NVL(trans_inventory_all_real,'0'),

            NVL(trans_inventory_all,'0'),
            NVL(ROUND(sell_num_low,2),'0'),
            NVL(ROUND(sell_num_hight,2),'0'),
            NVL(max_qty,'-') AS max_30_sales,

            NVL(divides,'-'),
            NVL(safe_day,'0'),
            NVL(forecast,'-'),
            NVL(reduce_last1,'0')
        FROM 
            alg_prd.ads_algo_material_recommend_check_df AS a
        WHERE 
            ds = ${today}
        AND a.store_name IN ('西安十一店','西安二十六店','西安二店','西安十五店','西安二十九店','西安三十三店','西安三十八店','西安四十二店','西安四十七店','西安五十八店','西安六店','西安九店','西安十店','西安十三店','西安十七店','西安十九店','西安二十店','西安二十二店','西安二十三店',
        '西安二十七店','西安三十四店','西安三十六店','西安三十七店','西安四十六店','西安四十八店','西安五十三店','西安五十五店','西安六十店','西安六十四店','宝鸡一店')
        AND parent_category_name IN ('酒水')
        ORDER BY 
            NVL(recommendnum,'-') DESC
        