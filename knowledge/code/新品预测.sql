--odps sql 
--********************************************************************--
--创建时间:2023-04-11 21:14:04
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT * FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di
WHERE ds = 20230410
AND source = 'lgbm_new_dish'



SELECT * FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di
WHERE ds = 20230410
AND source = 'final'
AND dish_unicode = '1001753'


SELECT *
FROM alg_prd.dwd_forecast_dish_sale_model_di
WHERE ds = 20230410
AND source = 'lgbm'
AND dish_unicode = '1001753'

SELECT *
FROM alg_prd.dws_forecast_dish_sale_result_di
WHERE ds = 20230410
AND dish_unicode = '1001753'

SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_di
WHERE ds = 20230410
AND dish_unicode = '1001753'
AND model = 'final'

SELECT * FROM cmdm.dim_itm_dish where ds = 20230410 AND dish_unicode = '1001753'




SELECT *
FROM cmdm.dim_itm_dish 
where ds = 20230410
AND dish_unicode = '1001753'



--------------------------------
WITH act_dish AS (SELECT package_dish_code --套餐编码
                    ,package_dish_name --套餐名称
                    ,type_name         --菜品类型
                    ,dish_code         --菜品编码
                    ,dish_name         --菜品名称
                    ,standard_name     --规格/数量
                    ,dish_unicode      --菜品短编码
                    ,act_dish_type     --套餐类型
                    ,act_dish_class    --菜品类别
                    ,act_dish_pro      --菜品原始比重
                  FROM alg_prd.ods_activity_dish_df  --活动套餐菜品信息
                WHERE ds = MAX_PT('alg_prd.ods_activity_dish_df')
                ) 

    
    --G4 饮料    
    ,g4 AS (SELECT dish_unicode,SUM(sale_quantity) AS qty
            FROM alg_prd.ods_forecast_dish_sale_pocket_basedata_di
            WHERE ds >= replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), -8, 'dd'),1,10),'-','')
            AND ds < '${bizdate}'
            --AND dish_unicode IN ('13105','71034','77261','13103','1001427') --多选n
            AND dish_unicode IN (SELECT dish_unicode FROM act_dish WHERE act_dish_class = 'G4') --多选n
            GROUP BY dish_unicode)
    ,g41 AS (SELECT dish_unicode,qty,(SELECT SUM(qty) FROM g4) AS qty_num,(SELECT SUM(act_dish_pro) FROM act_dish WHERE package_dish_name LIKE '%双人%' AND act_dish_class = 'G4') AS pg_num,'c02' AS act_dish_type FROM g4
            UNION ALL
             SELECT dish_unicode,qty,(SELECT SUM(qty) FROM g4) AS qty_num,(SELECT SUM(act_dish_pro) FROM act_dish WHERE package_dish_name LIKE '%四人%' AND act_dish_class = 'G4') AS pg_num,'c04' AS act_dish_type  FROM g4
            )
 SELECT dish_unicode
                    ,act_dish_type
                    ,qty/qty_num*pg_num AS pg_size  --单品销量/总销量*套餐销量
            FROM g41


SELECT
        store_code,mdm_dish_id,pos_store_id
        ,dish_code
        ,dish_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,ds
        ,is_delete
        ,is_sale
        ,ts
    FROM cmdm.dim_itm_dish
    WHERE --is_delete = 'N'
    --AND is_sale = 'Y'
    store_code IS NOT NULL
    AND ds >= '${bizdate}'
    AND store_code = '107515'
    --AND mdm_dish_id = '5B54761530AC8FA9000163E0E565E000-E66F7658D00000008A0000000014B00C'
    AND dish_code IN ('1000000186','1000000187')
;

5B58C627C1AC8FA9000163E0E565E000-E66F7658D00000008A0000000014B00C

    SELECT order_dish_id,
        a.dish_connect_stan_id,                           	--菜品主键
        a.saleQuantity-a.retreatQuantity-a.freeQuantity-a.giftQuantity 					AS pay_quantity   --实收数量
        ,open_time
        ,replace(a.busi_date,'-','') 	AS ds
    from
    (
        SELECT dish_connect_stan_id
           ,order_dish_id
           ,open_time
            , SUM(quantity) 											AS saleQuantity
            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
            , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
            , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
            , busi_date
            ,ds
            ,store_code
        FROM edw_prd.dwd_trd_order_di 
        where ds = '${bizdate}' 
            AND dish_type = '4'
            --AND dish_code IN ('1000000145','1000000146','1000000132','1000000133','1000000151','1000000152')
            --AND dish_code IN (SELECT package_dish_code FROM act_pg)
            AND dish_code IN ('1000000186','1000000187')
            AND ds <= '20230428' --活动结束日期
            AND store_code = '107515'
            --AND dish_connect_stan_id = '5B54761530AC8FA9000163E0E565E000-E66F7658D00000008A0000000014B00C'
            AND pos_id IN(
                SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2'
            )
        GROUP BY dish_connect_stan_id,ds,store_code,busi_date,order_dish_id,open_time
    ) a



-----------------------------
select *
FROM alg_prd.ads_material_recommend_num_di 
where ds = 'result' and status = '1'
;