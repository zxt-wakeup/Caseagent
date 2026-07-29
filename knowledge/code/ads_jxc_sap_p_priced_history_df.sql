--@exclude_input=udi.src_supply_td_shop_df
--odps sql 
--********************************************************************--
--创建时间:2023-09-25 17:25:08
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（采购信息同步）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_jxc_sap_p_priced_history_df PARTITION (ds = '${bizdate}')
SELECT
	td.shop_id as shop_id,
	a.supplier_code as supply_code,
	MAX(a.supplier_name) as supply_name,
	a.spu_id as material_code,
	MAX(a.spu_name) as material_name,
	a.unit_code as unit_code,
	MAX(a.unit_name) as unit_name,
	MAX(a.price) as price
FROM alg_prd.src_jxc_sap_p_priced_history_df AS a
LEFT JOIN udi.src_supply_td_shop_df AS td 
       ON a.factory_code=td.sap_shop_code
      AND td.ds = MAX_PT('udi.src_supply_td_shop_df')
	LEFT JOIN (
        SELECT factory_code,
                    spu_id,
                    spu_name,
                    unit_code,
                    unit_name,
                    supplier_code,
                    supplier_name,
                    price_start_date,
                    price_end_date,
                    price,
                    create_time
         FROM (SELECT
                    factory_code,
                    spu_id,
                    spu_name,
                    unit_code,
                    unit_name,
                    supplier_code,
                    supplier_name,
                    price,
                    create_time,
                    price_start_date,
                    price_end_date,
                    row_number() OVER (PARTITION BY factory_code,spu_id,unit_code,supplier_code ORDER BY create_time DESC) AS rn
                FROM
                    alg_prd.src_jxc_sap_p_priced_history_df 
                WHERE delete_flag = 1 
                    AND `status` = 0 
                    --AND price_start_date <= GETDATE() AND price_end_date >= GETDATE()
                    AND REPLACE(SUBSTR(price_start_date,1,10),'-','') <= REPLACE(SUBSTR(GETDATE(),1,10),'-','')
                     AND REPLACE(SUBSTR(price_end_date,1,10),'-','') >= REPLACE(SUBSTR(GETDATE(),1,10),'-','')
                    AND ds = '${bizdate}'
                --GROUP BY
                --	factory_code,
                --	spu_id,
                --	unit_code,
                --	supplier_code
                )
        WHERE rn = 1
	) AS b 
     ON a.factory_code = b.factory_code 
	AND a.spu_id = b.spu_id
	AND a.unit_code = b.unit_code 
	AND a.supplier_code = b.supplier_code 
	AND a.create_time = b.create_time
WHERE a.ds = '${bizdate}'
  AND a.delete_flag = '1'
	AND a.`status` = '0'
    --AND a.price_start_date <= GETDATE() AND a.price_end_date >= GETDATE()
                    AND REPLACE(SUBSTR(a.price_start_date,1,10),'-','') <= REPLACE(SUBSTR(GETDATE(),1,10),'-','')
                     AND REPLACE(SUBSTR(a.price_end_date,1,10),'-','') >= REPLACE(SUBSTR(GETDATE(),1,10),'-','')
    AND td.shop_id IS NOT NULL
GROUP BY td.shop_id,
	a.supplier_code,
	a.spu_id,
	a.unit_code,
	a.factory_code
;

