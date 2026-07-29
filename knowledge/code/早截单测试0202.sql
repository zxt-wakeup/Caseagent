
主键	是否直送	蜀海sku	状态码	版本号	核查状态	最终值	推荐单位	预计交货日期	一级原因	二级原因	是否售罄	备注	核查结果	门店名称	pos门店id	二级分类	物料编码	物料名称	基本单位推荐开货数量	基本单位名称	计算时库存	今日盘差	今日实际出库	今日领用出库	实时库存	实时在途	在途库存	低峰日均销	高峰日均销	近30天最大日销	ABC分类	周转天数	预测值	昨日销量	是否短保品	保质期	短保品理论库存	期初库存(短保)	今日在途	新核查结果

 

WITH tb AS (
        SELECT
            a.store_code, 
            a.data_id,
            NVL(business_type,'-') AS business_type,
            NVL(IF(source_code='','-',source_code),'-') AS source_code,
            NVL(status,'-') AS status,
            NVL(version,'-') AS version,
            '未核查' AS hc,
            NVL(recommendnum_1,'-') AS recommendnum_1,
            IF(recommendunit = '','-',recommendunit) AS recommendunit,
            NVL(REPLACE(SUBSTR(dateadd(to_date(deliver_date, 'yyyymmdd'), 1, 'dd'),1,10),'-',''),'') AS deliver_date,
            '运营核查' AS primary_cause,
            '' AS secondary_cause,
            '' AS is_sell_out,
            '' AS notes,
            CASE 
        WHEN a.status = 1 THEN '异常（入参异常）'
        WHEN a.status = 2 THEN '正常（符合预期的错误）'
        WHEN a.status IN (0,3) AND (new_beginning_inventory+trans_inventory_today+recommendnum-forecast_tomorrow-forecast_today)> (2*sell_num_avg_sellday + delta) and recommendnum>0 THEN '异常（推荐过高需拦截）'
        WHEN a.status IN (0,3) AND reduce_last1>0 and (new_beginning_inventory+trans_inventory_today+recommendnum-forecast_tomorrow-forecast_today)/sell_num_avg_sellday<1 and recommendnum=0  THEN '异常（有消耗未出数）'
        WHEN a.status IN (0,3) AND reduce_last1<sell_num_avg_yesterday/3 and (real_inventory+trans_inventory_today)>0  THEN '异常（昨日销量异常少）'
        WHEN a.status IN (0,3) AND redeuce_today > sell_num_hight THEN '异常（今日出库过大）'
        WHEN a.status IN (0,3) AND new_beginning_inventory + forecast_today < sell_num_avg_today THEN '异常（今日库存不足）'
        WHEN a.status IN (0,3) AND new_beginning_inventory + trans_inventory_today - forecast_today <  forecast_tomorrow  THEN '异常（明日库存不足）'
        WHEN a.status IN (0,3) AND (new_beginning_inventory+trans_inventory_today+recommendnum-forecast_today) > (forecast_tomorrow + forecast_after_tomorrow) * 2 and recommendnum>0 THEN '异常（库存过多）'
        ELSE '正常'
        END is_type,
            store_name,
            NVL(shop_id,'-') AS shop_id,
            category_name,
            a.material_code,
            material_name,
        
            NVL(recommendnum,'-') AS recommendnum,
            NVL(material_base_unit_name,'-') AS material_base_unit_name,

            NVL(surplus_available_stock,'0') AS surplus_available_stock,
            NVL(change_amount,'0') AS change_amount,
            
            NVL(real_calc_sell,'0') AS real_calc_sell,
            NVL(receive,'0') AS receive,
            NVL(real_inventory,'0') AS real_inventory,
            NVL(trans_inventory_all_real,'0') AS trans_inventory_all_real,

            NVL(trans_inventory_all,'0') AS trans_inventory_all,
            NVL(ROUND(sell_num_low,2),'0') AS sell_num_low,
            NVL(ROUND(sell_num_hight,2),'0') AS sell_num_hight,
            NVL(max_qty,'-') AS max_30_sales,

            NVL(divides,'-') AS divides,
            NVL(safe_day,'0') AS safe_day,
            NVL(forecast,'-') AS forecast,
            NVL(reduce_last1,'0') AS reduce_last1,
            NVL(is_short_sku,'false') AS is_short_sku,
            NVL(expiration_date,'-1') AS expiration_date,
            NVL(short_insurance_inventory,'0') AS short_insurance_inventory,
            NVL(beginning_inventory,'0') AS beginning_inventory,
            NVL(trans_inventory_today,'0') AS trans_inventory_today,
            rule_value,

            NVL(IF(
                (
                    (
                        CASE WHEN store_name = '重庆二店'
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            WHEN store_name IN ('重庆一店','重庆三店','重庆四店','重庆五店','重庆六店','重庆九店','重庆十店','重庆十一店','重庆二十三店','万州一店')
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+4 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            WHEN store_name IN ('重庆三十二店')
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+4 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+5 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            ELSE 0 END
                    * IF(category_name = '蔬菜',1.6,2)
                    )
                -
                    (NVL(real_inventory,0) + NVL(trans_inventory_all_real,0) 
                        -
                        (IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))   IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                        IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+1 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                        IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+2 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) )
                    ) 
                )
                < 0,0
                ,(
                    (
                        CASE WHEN store_name = '重庆二店'
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            WHEN store_name IN ('重庆一店','重庆三店','重庆四店','重庆五店','重庆六店','重庆九店','重庆十店','重庆十一店','重庆二十三店','万州一店')
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+4 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            WHEN store_name IN ('重庆三十二店')
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+4 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+5 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            ELSE 0 END
                    * IF(category_name = '蔬菜',1.6,2)
                    )
                -
                    (NVL(real_inventory,0) + NVL(trans_inventory_all_real,0) 
                        -
                        (IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))   IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                        IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+1 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                        IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+2 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) )
                    ) 
                )
                ),0) * unitdenominator / unitmolecule 
          AS zztj
        FROM 
        (
            SELECT tmp.*,
                if(tmp.beginning_inventory>0, tmp.beginning_inventory, 0) as new_beginning_inventory,
                if (hour(current_timestamp()) < 19, 0.3, 0.8) as sell_rate,
                if (is_thaw_time==1, tmp.sell_num_avg_today+tmp.sell_num_avg_tomorrow+tmp.sell_num_avg_sellday, tmp.sell_num_avg_today+tmp.sell_num_avg_tomorrow) as sell_num2,
                CASE 
                    WHEN tmp.material_base_unit_name in ('包','袋') THEN 5 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("千克","公斤") THEN 10 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("盒") THEN 20 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("筐") THEN 2 * tmp.spec_proportion
                    ELSE 4 * tmp.spec_proportion
                END as delta
            FROM 
                alg_prd.ads_algo_material_recommend_check_df tmp
            WHERE 
                tmp.ds = '${today}'
                AND tmp.parent_category_name in ('果蔬','保鲜')
                AND tmp.store_name IN ('重庆一店',
                                    '重庆二店',
                                    '重庆三店',
                                    '重庆四店',
                                    '重庆五店',
                                    '重庆六店',
                                    '重庆九店',
                                    '重庆十店',
                                    '重庆十一店',
                                    '重庆二十三店',
                                    '重庆三十二店',
                                    '万州一店')
            ) a
            LEFT JOIN (
                SELECT store_code
                      ,material_code
                      ,unitdenominator 
                      ,unitmolecule    
                    FROM alg_prd.ads_material_recommend_num_di 
                    WHERE ds = 'result'
            ) AS b
             ON a.store_code = b.store_code
            AND a.material_code = b.material_code
            ORDER BY 
        store_name,material_replace_code,NVL(recommendnum,'-') DESC
)
SELECT store_code, 
            data_id,
            business_type,
            source_code,
            status,
            version,
            hc,
            recommendnum_1,
            recommendunit,            
            deliver_date,
            primary_cause,
            secondary_cause,
            is_sell_out,
            notes,
            is_type,
            store_name,
            shop_id,
            category_name,
            material_code,
            material_name,        
            recommendnum,
            material_base_unit_name,
            surplus_available_stock,
            change_amount,            
            real_calc_sell,
            receive,
            real_inventory,
            trans_inventory_all_real,
            trans_inventory_all,
            sell_num_low,
            sell_num_hight,
            max_30_sales,
            divides,
            safe_day,
            forecast,
            reduce_last1,
            is_short_sku,
            expiration_date,
            short_insurance_inventory,
            beginning_inventory,
            trans_inventory_today,
            rule_value,



     NVL(real_inventory,0) AS "实际库存"
    ,NVL(trans_inventory_all_real,0) AS "实时在途"
--消耗量=【t+(t+1)+(t+2)】对应日高低峰，
--注：高峰和昨日销量取高，低峰和昨日销量为低峰取高
    ,IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))   IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
       IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+1 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
       IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+2 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
       AS xhl
--目标库存=实际库存+实时在途-消耗量+【本单位推荐开货数量】
      ,NVL(real_inventory,0) + NVL(trans_inventory_all_real,0) 
       -
       (IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))   IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
       IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+1 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
       IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+2 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) )
       +
       (IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
        * IF(category_name = '蔬菜',1.6,2)
       )
       AS mbkc
--当天高低峰阈值
      ,(IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
        * IF(category_name = '蔬菜',1.6,2)
       )
       AS yz
--实际库存+实时在途-消耗量=期初库存
      ,NVL(real_inventory,0) + NVL(trans_inventory_all_real,0) 
       -
       (IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))   IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
       IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+1 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
       IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+2 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) )
      AS qckc
--基本单位开货量  IF(基本单位开货量-期初库存<0,0,基本单位开货量-期初库存)
     ,IF(
        (
            (IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
            * IF(category_name = '蔬菜',1.6,2)
            )
         -
            (NVL(real_inventory,0) + NVL(trans_inventory_all_real,0) 
                -
                (IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))   IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+1 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+2 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) )
            ) 
         )
         < 0,0
         ,(
            (IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
            * IF(category_name = '蔬菜',1.6,2)
            )
         -
            (NVL(real_inventory,0) + NVL(trans_inventory_all_real,0) 
                -
                (IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))   IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+1 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+2 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) )
            ) 
         )
         )
     AS jbdwkhl
    ,zztj AS "最终推荐量"
    ,CASE 
                WHEN material_code IN ('1013148','1000155','3721952')
                THEN (ROUND(NVL(zztj)/10,0))*10

                
                WHEN material_code IN ('4034851','4001923')
                THEN NVL(zztj,'-')

            ELSE NVL(CEIL(zztj),'-')END zzdw
FROM tb



;

SELECT GETDATE()
;
SELECT WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd')) AS week_day
      ,WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+1 AS week_day
      ,WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+2 AS week_day
;

SELECT WEEKDAY(TO_DATE('20240129','yyyymmdd')) AS week_day
;
SELECT replace(substr(dateadd(to_date(REPLACE(SUBSTR(GETDATE(),1,10),'-',''), 'yyyymmdd'), 1, 'dd'),1,10),'-','')

;

-------------------------


WITH tb AS (
        SELECT
            a.store_code, 
            a.data_id,
            NVL(business_type,'-') AS business_type,
            NVL(IF(source_code='','-',source_code),'-') AS source_code,
            NVL(status,'-') AS status,
            NVL(version,'-') AS version,
            '未核查' AS hc,
            NVL(recommendnum_1,'-') AS recommendnum_1,
            IF(recommendunit = '','-',recommendunit) AS recommendunit,
            NVL(REPLACE(SUBSTR(dateadd(to_date(deliver_date, 'yyyymmdd'), 1, 'dd'),1,10),'-',''),'') AS deliver_date,
            '运营核查' AS primary_cause,
            '' AS secondary_cause,
            '' AS is_sell_out,
            '' AS notes,
            CASE 
        WHEN a.status = 1 THEN '异常（入参异常）'
        WHEN a.status = 2 THEN '正常（符合预期的错误）'
        WHEN a.status IN (0,3) AND (new_beginning_inventory+trans_inventory_today+recommendnum-forecast_tomorrow-forecast_today)> (2*sell_num_avg_sellday + delta) and recommendnum>0 THEN '异常（推荐过高需拦截）'
        WHEN a.status IN (0,3) AND reduce_last1>0 and (new_beginning_inventory+trans_inventory_today+recommendnum-forecast_tomorrow-forecast_today)/sell_num_avg_sellday<1 and recommendnum=0  THEN '异常（有消耗未出数）'
        WHEN a.status IN (0,3) AND reduce_last1<sell_num_avg_yesterday/3 and (real_inventory+trans_inventory_today)>0  THEN '异常（昨日销量异常少）'
        WHEN a.status IN (0,3) AND redeuce_today > sell_num_hight THEN '异常（今日出库过大）'
        WHEN a.status IN (0,3) AND new_beginning_inventory + forecast_today < sell_num_avg_today THEN '异常（今日库存不足）'
        WHEN a.status IN (0,3) AND new_beginning_inventory + trans_inventory_today - forecast_today <  forecast_tomorrow  THEN '异常（明日库存不足）'
        WHEN a.status IN (0,3) AND (new_beginning_inventory+trans_inventory_today+recommendnum-forecast_today) > (forecast_tomorrow + forecast_after_tomorrow) * 2 and recommendnum>0 THEN '异常（库存过多）'
        ELSE '正常'
        END is_type,
            store_name,
            NVL(shop_id,'-') AS shop_id,
            category_name,
            a.material_code,
            material_name,
        
            NVL(recommendnum,'-') AS recommendnum,
            NVL(material_base_unit_name,'-') AS material_base_unit_name,

            NVL(surplus_available_stock,'0') AS surplus_available_stock,
            NVL(change_amount,'0') AS change_amount,
            
            NVL(real_calc_sell,'0') AS real_calc_sell,
            NVL(receive,'0') AS receive,
            NVL(real_inventory,'0') AS real_inventory,
            NVL(trans_inventory_all_real,'0') AS trans_inventory_all_real,

            NVL(trans_inventory_all,'0') AS trans_inventory_all,
            NVL(ROUND(sell_num_low,2),'0') AS sell_num_low,
            NVL(ROUND(sell_num_hight,2),'0') AS sell_num_hight,
            NVL(max_qty,'-') AS max_30_sales,

            NVL(divides,'-') AS divides,
            NVL(safe_day,'0') AS safe_day,
            NVL(forecast,'-') AS forecast,
            NVL(reduce_last1,'0') AS reduce_last1,
            NVL(is_short_sku,'false') AS is_short_sku,
            NVL(expiration_date,'-1') AS expiration_date,
            NVL(short_insurance_inventory,'0') AS short_insurance_inventory,
            NVL(beginning_inventory,'0') AS beginning_inventory,
            NVL(trans_inventory_today,'0') AS trans_inventory_today,
            rule_value,

            NVL(IF(
                (
                    (
                        CASE WHEN store_name = '重庆二店'
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            WHEN store_name IN ('重庆一店','重庆三店','重庆四店','重庆五店','重庆六店','重庆九店','重庆十店','重庆十一店','重庆二十三店','万州一店')
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+4 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            WHEN store_name IN ('重庆三十二店')
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+4 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+5 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            ELSE 0 END
                    * IF(category_name = '蔬菜',1.6,2)
                    )
                -
                    (NVL(real_inventory,0) + NVL(trans_inventory_all_real,0) 
                        -
                        (IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))   IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                        IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+1 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                        IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+2 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) )
                    ) 
                )
                < 0,0
                ,(
                    (
                        CASE WHEN store_name = '重庆二店'
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            WHEN store_name IN ('重庆一店','重庆三店','重庆四店','重庆五店','重庆六店','重庆九店','重庆十店','重庆十一店','重庆二十三店','万州一店')
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+4 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            WHEN store_name IN ('重庆三十二店')
                            THEN IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+3 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+4 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                                + IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+5 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0))
                            ELSE 0 END
                    * IF(category_name = '蔬菜',1.6,2)
                    )
                -
                    (NVL(real_inventory,0) + NVL(trans_inventory_all_real,0) 
                        -
                        (IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))   IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                        IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+1 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) +
                        IF(WEEKDAY(TO_DATE(REPLACE(SUBSTR(GETDATE(),1,10),'-',''),'yyyymmdd'))+2 IN ('4','5','6'),NVL(sell_num_hight,0),NVL(sell_num_low,0)) )
                    ) 
                )
                ),0) * unitdenominator / unitmolecule 
          AS zztj
        FROM 
        (
            SELECT tmp.*,
                if(tmp.beginning_inventory>0, tmp.beginning_inventory, 0) as new_beginning_inventory,
                if (hour(current_timestamp()) < 19, 0.3, 0.8) as sell_rate,
                if (is_thaw_time==1, tmp.sell_num_avg_today+tmp.sell_num_avg_tomorrow+tmp.sell_num_avg_sellday, tmp.sell_num_avg_today+tmp.sell_num_avg_tomorrow) as sell_num2,
                CASE 
                    WHEN tmp.material_base_unit_name in ('包','袋') THEN 5 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("千克","公斤") THEN 10 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("盒") THEN 20 * tmp.spec_proportion
                    WHEN  tmp.material_base_unit_name in ("筐") THEN 2 * tmp.spec_proportion
                    ELSE 4 * tmp.spec_proportion
                END as delta
            FROM 
                alg_prd.ads_algo_material_recommend_check_df tmp
            WHERE 
                tmp.ds = '${today}'
                AND tmp.parent_category_name in ('果蔬','保鲜')
                AND tmp.store_name IN ('重庆一店',
                                    '重庆二店',
                                    '重庆三店',
                                    '重庆四店',
                                    '重庆五店',
                                    '重庆六店',
                                    '重庆九店',
                                    '重庆十店',
                                    '重庆十一店',
                                    '重庆二十三店',
                                    '重庆三十二店',
                                    '万州一店')
            ) a
            LEFT JOIN (
                SELECT store_code
                      ,material_code
                      ,unitdenominator 
                      ,unitmolecule    
                    FROM alg_prd.ads_material_recommend_num_di 
                    WHERE ds = 'result'
            ) AS b
             ON a.store_code = b.store_code
            AND a.material_code = b.material_code
            ORDER BY 
        store_name,material_replace_code,NVL(recommendnum,'-') DESC
)
SELECT store_code, 
            data_id,
            business_type,
            source_code,
            status,
            version,
            hc,
            recommendnum_1,
            recommendunit,            
            deliver_date,
            primary_cause,
            secondary_cause,
            is_sell_out,
            notes,
            is_type,
            store_name,
            shop_id,
            category_name,
            material_code,
            material_name,        
            recommendnum,
            material_base_unit_name,
            surplus_available_stock,
            change_amount,            
            real_calc_sell,
            receive,
            real_inventory,
            trans_inventory_all_real,
            trans_inventory_all,
            sell_num_low,
            sell_num_hight,
            max_30_sales,
            divides,
            safe_day,
            forecast,
            reduce_last1,
            is_short_sku,
            expiration_date,
            short_insurance_inventory,
            beginning_inventory,
            trans_inventory_today,
            rule_value
    ,zztj AS "最终推荐量"
    ,CASE 
                WHEN material_code IN ('1013148','1000155','3721952')
                THEN (ROUND(NVL(zztj,0)/10,0))*10

                
                WHEN material_code IN ('4034851','4001923')
                THEN (ROUND(NVL(zztj,0)/2.5,0))*2.5

            ELSE NVL(CEIL(zztj),'-')END zzdw
FROM tb
;