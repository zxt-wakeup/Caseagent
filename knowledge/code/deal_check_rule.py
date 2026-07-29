import sys,datetime,json

class udf_log(object):
    def __init__(self):
        pass    
    def evaluate(self, config_values_json,city_name,store_code,store_name,parent_category_name,parent_category_id,category_name,category_id,material_code,material_name,real_qty_last5,open_num_last7,
            forecast_qty_2,recommendnum,sorting_inventory,change_amount,sorting_inventory_last1,change_amount_last1,open_num_low,open_num_high,material_base_unit_code,
            material_base_unit_name,safe_inventory,surplus_available_stock,version,business_type,divides,safe_day,add_last1,reduce_last1,sell_num,trans_inventory_all,
            sell_num_low,sell_num_hight,safe_inventory_avg,forecast_inventory_avg,recommendnum_hc,status,real_calc_sell,forecast,recommendnum_1,recommendunit,
            max_qty,shop_id,source_code,real_inventory,receive,trans_inventory_all_real,trans_inventory_today,trans_inventory_tomorrow,material_replace_code,is_short_sku,
            expiration_date,max_inventory_date,date_of_stocking,non_daily_leading_time,recent_order_forbid_date_cnt,inventory_level,store_delivery_type,order_type,
            hood_sign,deliver_date,short_insurance_inventory,leading_time,sell_num_avg_today,sell_num_avg_tomorrow,sell_num_avg_after_tomorrow,
            sell_num_avg_yesterday,sell_num_avg_begin_inventory,sell_num_avg_sellday,trans_sell_num_avg,spec_proportion,real_order_num,min_target_inventory,
            max_target_inventory,is_weekend,next_order_date,is_order_day,sales_days,is_open_gyl,is_sale,recommendunitcode,is_thaw_time
            ,forecast_today,forecast_tomorrow,forecast_after_tomorrow,forecast_today_4,forecast_today_5,forecast_today_6,forecast_today_7,forecast_yesterday
            ,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale,data_status,replace_material_status,today_plan_shipment,recent_delivery_date,recent_ship_num,
            recent_delivery_date1,open_store_type,days_since_inventory,days_since_opengoods   
            ,recent_open_days,count_is_normal,dish_dd,dish_new_online_dd,is_new_type,future_onthewaynum,t_one_refer_order,t1_one_refer_order
            ,t2_one_refer_order,t3_one_refer_order,t4_one_refer_order,t5_one_refer_order,t6_one_refer_order,t7_one_refer_order
            ,t_set_refer_order,t1_set_refer_order,t2_set_refer_order,t3_set_refer_order,t4_set_refer_order,t5_set_refer_order,t6_set_refer_order,t7_set_refer_order
            ,theory_stock,one_low_goods_arrived,one_tall_goods_arrived,limit_quantity_day,onthewaynum,day_diff,base_recommend1,base_recommend_count,wastage,yc_brand_code,yc_brand_name,wastage_type
            ,predict_order,t_minus1_expired_num,t_expired_base_unit_num,t1_expired_base_unit_num,t2_expired_base_unit_num,t3_expired_base_unit_num,t4_expired_base_unit_num,t5_expired_base_unit_num
            ,t6_expired_base_unit_num,t7_expired_base_unit_num,is_over_short_shelf_life,cutoff_flag
    ):
        #计算字段空置处理
        real_qty_last5 = 0 if real_qty_last5 is None else float(real_qty_last5)
        open_num_last7 = 0 if open_num_last7 is None else float(open_num_last7)
        forecast_qty_2 = 0 if forecast_qty_2 is None else float(forecast_qty_2)
        recommendnum = 0 if recommendnum is None else float(recommendnum)
        sorting_inventory = 0 if sorting_inventory is None else float(sorting_inventory)
        change_amount = 0 if change_amount is None else float(change_amount)
        sorting_inventory_last1 = 0 if sorting_inventory_last1 is None else float(sorting_inventory_last1)
        change_amount_last1 = 0 if change_amount_last1 is None else float(change_amount_last1)
        open_num_low = 0 if open_num_low is None else float(open_num_low)
        open_num_high = 0 if open_num_high is None else float(open_num_high)
        safe_inventory = 0 if safe_inventory is None else float(safe_inventory)
        surplus_available_stock = 0 if surplus_available_stock is None else float(surplus_available_stock)
        safe_day = 0 if safe_day is None else float(safe_day)
        add_last1 = 0 if add_last1 is None else float(add_last1)
        reduce_last1 = 0 if reduce_last1 is None else float(reduce_last1)
        sell_num = 0 if sell_num is None else float(sell_num)
        sell_num_low = 0 if sell_num_low is None else float(sell_num_low)
        sell_num_hight = 0 if sell_num_hight is None else float(sell_num_hight)
        safe_inventory_avg = 0 if safe_inventory_avg is None else float(safe_inventory_avg)
        forecast_inventory_avg = 0 if forecast_inventory_avg is None else float(forecast_inventory_avg)
        recommendnum_hc = 0 if recommendnum_hc is None else float(recommendnum_hc)
        real_calc_sell = 0 if real_calc_sell is None else float(real_calc_sell)
        recommendnum_1 = 0 if recommendnum_1 is None else float(recommendnum_1)
        max_qty = 0 if max_qty is None else float(max_qty)
        real_inventory = 0 if real_inventory is None else float(real_inventory)
        receive = 0 if receive is None else float(receive)
        trans_inventory_all_real = 0 if trans_inventory_all_real is None else float(trans_inventory_all_real)
        trans_inventory_today = 0 if trans_inventory_today is None else float(trans_inventory_today)
        trans_inventory_tomorrow = 0 if trans_inventory_tomorrow is None else float(trans_inventory_tomorrow)
        date_of_stocking = 0 if date_of_stocking is None or date_of_stocking.strip() == '' else float(date_of_stocking)
        trans_inventory_all = 0 if trans_inventory_all is None else float(trans_inventory_all)
        non_daily_leading_time = 0 if non_daily_leading_time is None or non_daily_leading_time.strip() == '' else float(non_daily_leading_time)
        recent_order_forbid_date_cnt = 0 if recent_order_forbid_date_cnt is None or recent_order_forbid_date_cnt.strip() == '' else float(recent_order_forbid_date_cnt)
        inventory_level = 0 if inventory_level is None or inventory_level.strip() == '' else float(inventory_level)
        short_insurance_inventory = 0 if short_insurance_inventory is None else float(short_insurance_inventory)
        expiration_date = 0 if expiration_date is None else float(expiration_date)
        leading_time = 0 if leading_time is None or leading_time.strip() == '' else float(leading_time)
        sell_num_avg_today = 0 if sell_num_avg_today is None else float(sell_num_avg_today)
        sell_num_avg_tomorrow = 0 if sell_num_avg_tomorrow is None else float(sell_num_avg_tomorrow)
        sell_num_avg_after_tomorrow = 0 if sell_num_avg_after_tomorrow is None else float(sell_num_avg_after_tomorrow)
        sell_num_avg_yesterday = 0 if sell_num_avg_yesterday is None else float(sell_num_avg_yesterday)
        sell_num_avg_begin_inventory = 0 if sell_num_avg_begin_inventory is None else float(sell_num_avg_begin_inventory)
        sell_num_avg_sellday = 0 if sell_num_avg_sellday is None else float(sell_num_avg_sellday)
        spec_proportion = 0 if spec_proportion is None else float(spec_proportion)
        real_order_num = 0 if real_order_num is None else float(real_order_num)
        min_target_inventory = 0 if min_target_inventory is None else float(min_target_inventory)
        max_target_inventory = 0 if max_target_inventory is None else float(max_target_inventory)
        status = 2 if status is None else str(status)
        business_type = '是' if business_type == 'ZS' else '否'
        is_short_sku = '是' if is_short_sku == 1 else '否'
        is_order_day = '否' if is_order_day is None else is_order_day
        is_open_gyl = '否' if is_open_gyl is None else is_open_gyl
        is_sale = '否' if is_sale is None else is_sale
        sales_days = 0 if sales_days is None else int(sales_days)
        recommendunitcode = '-' if recommendunitcode is None else recommendunitcode
        is_thaw_time = '否' if is_thaw_time is None else is_thaw_time

        forecast_today = 0 if forecast_today is None else float(forecast_today)
        forecast_tomorrow = 0 if forecast_tomorrow is None else float(forecast_tomorrow)
        forecast_after_tomorrow = 0 if forecast_after_tomorrow is None else float(forecast_after_tomorrow)
        forecast_today_4 = 0 if forecast_today_4 is None else float(forecast_today_4)
        forecast_today_5 = 0 if forecast_today_5 is None else float(forecast_today_5)
        forecast_today_6 = 0 if forecast_today_6 is None else float(forecast_today_6)
        forecast_today_7 = 0 if forecast_today_7 is None else float(forecast_today_7)
        forecast_yesterday = 0 if forecast_yesterday is None else float(forecast_yesterday)
        calc_date_4_sale = 0 if calc_date_4_sale is None else float(calc_date_4_sale)
        calc_date_5_sale = 0 if calc_date_5_sale is None else float(calc_date_5_sale)
        calc_date_6_sale = 0 if calc_date_6_sale is None else float(calc_date_6_sale)
        calc_date_7_sale = 0 if calc_date_7_sale is None else float(calc_date_7_sale)
        data_status = '未知' if data_status is None else data_status
        replace_material_status = '未知' if replace_material_status is None else replace_material_status
        today_plan_shipment = 0 if today_plan_shipment is None else float(today_plan_shipment)
        recent_delivery_date = 0 if recent_delivery_date is None else float(recent_delivery_date)
        recent_ship_num = 0 if recent_ship_num is None else float(recent_ship_num)
        recent_delivery_date1 = 0 if recent_delivery_date1 is None else float(recent_delivery_date1)
        open_store_type = '未知' if open_store_type is None else open_store_type
        days_since_inventory = '未知' if days_since_inventory is None else days_since_inventory
        days_since_opengoods = 999 if days_since_opengoods is None else float(days_since_opengoods)
        recent_open_days = 999 if recent_open_days is None else float(recent_open_days)
        count_is_normal = '未知' if count_is_normal is None else count_is_normal
        dish_dd = 0 if dish_dd is None else dish_dd
        dish_new_online_dd = 0 if dish_new_online_dd is None else dish_new_online_dd
        is_new_type = '未知' if is_new_type is None else is_new_type
        future_onthewaynum = 0 if future_onthewaynum is None else float(future_onthewaynum)
        t_one_refer_order = 0 if t_one_refer_order is None else float(t_one_refer_order)
        t1_one_refer_order = 0 if t1_one_refer_order is None else float(t1_one_refer_order)
        t2_one_refer_order = 0 if t2_one_refer_order is None else float(t2_one_refer_order)
        t3_one_refer_order = 0 if t3_one_refer_order is None else float(t3_one_refer_order)
        t4_one_refer_order = 0 if t4_one_refer_order is None else float(t4_one_refer_order)
        t5_one_refer_order = 0 if t5_one_refer_order is None else float(t5_one_refer_order)
        t6_one_refer_order = 0 if t6_one_refer_order is None else float(t6_one_refer_order)
        t7_one_refer_order = 0 if t7_one_refer_order is None else float(t7_one_refer_order)
        t_set_refer_order = 0 if t_set_refer_order is None else float(t_set_refer_order)
        t1_set_refer_order = 0 if t1_set_refer_order is None else float(t1_set_refer_order)
        t2_set_refer_order = 0 if t2_set_refer_order is None else float(t2_set_refer_order)
        t3_set_refer_order = 0 if t3_set_refer_order is None else float(t3_set_refer_order)
        t4_set_refer_order = 0 if t4_set_refer_order is None else float(t4_set_refer_order)
        t5_set_refer_order = 0 if t5_set_refer_order is None else float(t5_set_refer_order)
        t6_set_refer_order = 0 if t6_set_refer_order is None else float(t6_set_refer_order)
        t7_set_refer_order = 0 if t7_set_refer_order is None else float(t7_set_refer_order)
        theory_stock = 0 if theory_stock is None else float(theory_stock)
        one_low_goods_arrived = 0 if one_low_goods_arrived is None else float(one_low_goods_arrived)
        one_tall_goods_arrived = 0 if one_tall_goods_arrived is None else float(one_tall_goods_arrived)
        limit_quantity_day = 0 if limit_quantity_day is None else float(limit_quantity_day)
        onthewaynum = 0 if onthewaynum is None else float(onthewaynum)
        day_diff = 0 if day_diff is None else day_diff
        base_recommend1 = 0 if base_recommend1 is None else base_recommend1
        base_recommend_count = 0 if base_recommend_count is None else base_recommend_count        
        wastage = '否' if wastage is None else wastage
        wastage_type = '无' if wastage_type is None else wastage_type
        predict_order = 0 if predict_order is None  else float(predict_order)
        t_minus1_expired_num = 0.0 if t_minus1_expired_num is None else float(t_minus1_expired_num)
        t_expired_base_unit_num = 0.0 if t_expired_base_unit_num is None else float(t_expired_base_unit_num)
        t1_expired_base_unit_num = 0.0 if t1_expired_base_unit_num is None else float(t1_expired_base_unit_num)
        t2_expired_base_unit_num = 0.0 if t2_expired_base_unit_num is None else float(t2_expired_base_unit_num)
        t3_expired_base_unit_num = 0.0 if t3_expired_base_unit_num is None else float(t3_expired_base_unit_num)
        t4_expired_base_unit_num = 0.0 if t4_expired_base_unit_num is None else float(t4_expired_base_unit_num)
        t5_expired_base_unit_num = 0.0 if t5_expired_base_unit_num is None else float(t5_expired_base_unit_num)
        t6_expired_base_unit_num = 0.0 if t6_expired_base_unit_num is None else float(t6_expired_base_unit_num)
        t7_expired_base_unit_num = 0.0 if t7_expired_base_unit_num is None else float(t7_expired_base_unit_num)
        is_over_short_shelf_life = '否' if is_over_short_shelf_life is None else is_over_short_shelf_life
        cutoff_flag = '否' if cutoff_flag is None else cutoff_flag
        
        #规则处理
        try:
            config_values_json = json.loads(config_values_json)
            formula = config_values_json["formula"]
            result = formula.format(onTheWayCycleConsumeNum = 'trans_sell_num_avg'
                                    ,salesDateInitialNum = 'sell_num_avg_begin_inventory'
                                    ,cityNameList = 'city_name'
                                    ,recommendUnitName = 'recommendunit'
                                    ,materialBaseUnitName = 'material_base_unit_name'
                                    ,orderGoodsSpecifications = 'spec_proportion'
                                    ,surplusAvailableStock = 'surplus_available_stock'
                                    ,todayInventoryChangeNum = 'change_amount'
                                    ,todayRealityOutInventoryNum = 'real_calc_sell'
                                    ,todayCollectOutInventoryNum = 'receive'
                                    ,realTimeInventoryNum = 'real_inventory'
                                    ,realTimeOnTheWayInventoryNum = 'trans_inventory_all_real'
                                    ,onTheWayInventoryNum = 'trans_inventory_all'
                                    ,LowAverageSalesNum = 'sell_num_low'
                                    ,highAverageSalesNum = 'sell_num_hight'
                                    ,thirtyDaysMaxSalesNum = 'max_qty'
                                    ,yesterdaySalesNum = 'reduce_last1'
                                    ,todayOnTheWay = 'trans_inventory_today'
                                    ,todayorderGoodsNum= 'trans_inventory_tomorrow'
                                    ,originalNum = 'recommendnum_1'
                                    ,baseUnitRecommendOrderGoodsNum = 'recommendnum'
                                    ,finalOrderNum = 'recommendnum_1'
                                    ,arrivalGoodsDays = 'non_daily_leading_time'
                                    ,totalArrivalGoodsDays = 'date_of_stocking'
                                    ,safetyInventoryNum = 'safe_inventory'
                                    ,minTargetInventoryNum = 'min_target_inventory'
                                    ,maxTargetInventoryNum = 'max_target_inventory'
                                    ,shopNameList = 'store_name'
                                    ,shopIdList = 'shop_id'
                                    ,categoryList = 'category_name'
                                    ,materialCodeList = 'material_code'
                                    ,materialNameList = 'material_name'
                                    ,businessType = 'business_type'
                                    ,sourceCode = 'source_code'
                                    ,status = 'status'
                                    ,divides = 'divides'
                                    ,dateNature = 'is_weekend'
                                    ,shopType = 'store_delivery_type'
                                    ,orderGoodsWay = 'order_type'
                                    ,sellNumAvgToday = 'sell_num_avg_today'
                                    ,sellNumAvgTomorrow = 'sell_num_avg_tomorrow'
                                    ,sellNumAvgAfterTomorrow = 'sell_num_avg_after_tomorrow'
                                    ,sell_num_avg_4 = 'calc_date_4_sale'
                                    ,sell_num_avg_5 = 'calc_date_5_sale'
                                    ,sell_num_avg_6 = 'calc_date_6_sale'
                                    ,sell_num_avg_7 = 'calc_date_7_sale'
                                    ,sellNumAvgYesterday = 'sell_num_avg_yesterday'
                                    ,openNumLow = 'open_num_low'
                                    ,openNumHigh = 'open_num_high'
                                    ,isShortSku = 'is_short_sku'
                                    ,inventoryLevel = 'inventory_level'
                                    ,shortInsuranceInventory = 'short_insurance_inventory'
                                    ,sellNumAvgSellday = 'sell_num_avg_sellday'
                                    ,parentCategoryName = 'parent_category_name'
                                    ,expirationDate = 'expiration_date'
                                    ,orderGoodsCycle = 'leading_time'
                                    ,materialOpenGoodsAllow = 'is_open_gyl'
                                    ,dishOnLineAllow = 'is_sale'
                                    ,toDayOpenGoodsAllow = 'is_order_day'
                                    ,orderGoodsSpecificationUnits = 'recommendunitcode'
                                    ,stockUpDays = 'sales_days'
                                    ,isThawTime = 'is_thaw_time'
                                    ,forecastToday = 'forecast_today'
                                    ,forecastTomorrow = 'forecast_tomorrow'
                                    ,forecastAfterTomorrow = 'forecast_after_tomorrow'
                                    ,forecastToday4 = 'forecast_today_4'
                                    ,forecastToday5 = 'forecast_today_5'
                                    ,forecastToday6 = 'forecast_today_6'
                                    ,forecastToday7 = 'forecast_today_7'
                                    ,forecastYesterday = 'forecast_yesterday'
                                    ,dataStatus = 'data_status'
                                    ,replaceMaterialStatus = 'replace_material_status'
                                    ,todayPlanShipment = 'today_plan_shipment'   
                                    ,recent_delivery_date = 'recent_delivery_date'
                                    ,recentShipNum = 'recent_ship_num'         
                                    ,recentDeliveryDate1 = 'recent_delivery_date1'  
                                    ,openStoreType = 'open_store_type' 
                                    ,daysSinceInventory = 'days_since_inventory'  
                                    ,daysSinceOpengoods ='days_since_opengoods' 
                                    ,recentOpenDays = 'recent_open_days'
                                    ,countIsNormal = 'count_is_normal'   
                                    ,dishDd = 'dish_dd'              
                                    ,dishNewOnlineDd = 'dish_new_online_dd'   
                                    ,isNewType = 'is_new_type'            
                                    ,futureOnthewaynum = 'future_onthewaynum'   
                                    ,tOneReferOrder = 't_one_refer_order'   
                                    ,t1OneReferOrder = 't1_one_refer_order'
                                    ,t2OneReferOrder = 't2_one_refer_order'
                                    ,t3OneReferOrder = 't3_one_refer_order'
                                    ,t4OneReferOrder = 't4_one_refer_order'
                                    ,t5OneReferOrder = 't5_one_refer_order'
                                    ,t6OneReferOrder = 't6_one_refer_order'
                                    ,t7OneReferOrder = 't7_one_refer_order'
                                    ,tSetReferOrder = 't_set_refer_order'    
                                    ,t1SetReferOrder = 't1_set_refer_order'
                                    ,t2SetReferOrder = 't2_set_refer_order'
                                    ,t3SetReferOrder = 't3_set_refer_order'
                                    ,t4SetReferOrder = 't4_set_refer_order'
                                    ,t5SetReferOrder = 't5_set_refer_order'
                                    ,t6SetReferOrder = 't6_set_refer_order'
                                    ,t7SetReferOrder = 't7_set_refer_order'
                                    ,oneLowGoodsArrived='one_low_goods_arrived'
                                    ,oneTallGoodsArrived='one_tall_goods_arrived'
                                    ,limitQuantityDay = 'limit_quantity_day'
                                    ,theoryStock= 'theory_stock'
                                    ,onthewaynum= 'onthewaynum'
                                    ,dayDiff= 'day_diff'
                                    ,baseRecommend1 = 'base_recommend1'
                                    ,baseRecommendCount = 'base_recommend_count'
                                    ,wastage = 'wastage'
                                    ,wastageType = 'wastage_type'
                                    ,ycBrandCode='yc_brand_code'
                                    ,ycBrandName='yc_brand_name'
                                    ,predictOrder='predict_order'
                                    ,tMinus1ExpiredNum='t_minus1_expired_num'
                                    ,tExpiredBaseUnitNum='t_expired_base_unit_num'
                                    ,t1ExpiredBaseUnitNum='t1_expired_base_unit_num'
                                    ,t2ExpiredBaseUnitNum='t2_expired_base_unit_num'
                                    ,t3ExpiredBaseUnitNum='t3_expired_base_unit_num'
                                    ,t4ExpiredBaseUnitNum='t4_expired_base_unit_num'
                                    ,t5ExpiredBaseUnitNum='t5_expired_base_unit_num'
                                    ,t6ExpiredBaseUnitNum='t6_expired_base_unit_num'
                                    ,t7ExpiredBaseUnitNum='t7_expired_base_unit_num'
                                    ,isOverShortShelfLife='is_over_short_shelf_life'
                                    ,cutoffFlag='cutoff_flag'
                                    )
            value  = str(eval(result))
        except Exception as e:
            value = str(e)
        return value

