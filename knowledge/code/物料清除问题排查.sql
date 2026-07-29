
----明细回填数据
SELECT * FROM alg_prd.act_swr_0424;

DROP TABLE alg_prd.act_swr_0425;
CREATE TABLE alg_prd.act_swr_0425 AS 
WITH tb AS (SELECT b.shop_id,b.sap_code
FROM (SELECT sap_product_code
        ,unit_no
        ,customer_code
    FROM (SELECT sap_product_code
                ,unit_no
                ,customer_code
                ,ROW_NUMBER() OVER(PARTITION BY sap_product_code,unit_no,customer_code ORDER BY order_code) AS rn
            FROM udi.ods_supc_gyl_t_hi_order_item_df
            WHERE ds = '${bizdate}' 
            AND REPLACE(SUBSTR(create_time,1,10),'-','') >= '20230124')
    WHERE rn = 1) AS a
JOIN (    select customer_code
                ,shop_id
                ,sap_code
            FROM udi.ods_chain_scm_customer_product_rel_df 
            WHERE ds = MAX_PT('udi.ods_chain_scm_customer_product_rel_df')
        group by customer_code
                    ,shop_id
                    ,sap_code) AS b 
    ON a.customer_code = b.customer_code
    AND a.sap_product_code = b.sap_code
WHERE  NOT EXISTS(SELECT 1 FROM udi.ods_chain_scm_inventory_df AS c 
                    WHERE b.shop_id = c.shop_id
                      AND b.sap_code = c.material_code
                      AND c.ds = MAX_PT('udi.ods_chain_scm_inventory_df')))
,tb2 AS (SELECT sap_code,base_unit_code,base_unit_name
        FROM (SELECT sap_code,base_unit_code,base_unit_name,ROW_NUMBER() OVER(PARTITION BY sap_code ORDER BY base_unit_code,base_unit_name) AS rn
                    FROM udi.gyl_t_product_sku_3
                    WHERE ds = 20230425)
        WHERE rn = 1)
SELECT shop_code,shop_name,shop_id,province_name,province_code,city_name,city_code,material_code,
              material_name,material_unit_code,material_unit,goods_name,goods_code,mapping_goods_py_full,mapping_goods_py_short,
       CONCAT('INSERT INTO `seal_stock`.`scm_inventory` (`shop_code`,	`shop_name`,	`shop_id`,	`province_name`,	`province_code`,	`city_name`,	`city_code`,	`depots_name`,	`depots_code`,	`material_code`,	`material_name`,	`material_unit_code`,	`material_unit`,	`goods_name`,	`goods_code`,	`total_inventory`,	`surplus_available_stock`,	`loss_inventory`,	`differences_inventory`,	`refund_lock_inventory`,	`refund_inventory`,	`status`,	`dr`,	`creator`,	`modifier`,	`mapping_goods_py_full`,	`mapping_goods_py_short`,	`version`,	`available_stock`,	`seal_order_lock_inventory`)VALUES	(\'',shop_code,'\','
             ,'\'',shop_name,'\','
             ,'\'',shop_id,'\','
             ,'\'',province_name,'\','
             ,'\'',province_code,'\','
             ,'\'',city_name,'\','
             ,'\'',city_code,'\','
             ,'\'默认物料分库\','
             ,'\'0\','
             ,'\'',material_code,'\','
             ,'\'',material_name,'\','
             ,'\'',NVL(material_unit_code,tb2.base_unit_code),'\','
             ,'\'',NVL(material_unit,tb2.base_unit_name),'\','
             ,'\'',NVL(goods_name,''),'\','
             ,'\'',goods_code,'\','
             ,'0.00,'
             ,'0.00,'
             ,'0.00,'
             ,'0.00,'
             ,'0.00,'
             ,'0.00,'
             ,'\'0\','
             ,'\'N\','
             ,'\'admin\','
             ,'\'admin\','
             ,'\'',mapping_goods_py_full,'\','
             ,'\'',mapping_goods_py_short,'\','
             ,'1,'
             ,'0.00,'
             ,'0.00'
             ,');'
             )
FROM udi.ods_chain_scm_inventory_df AS c 
LEFT JOIN tb2 ON c.material_code = tb2.sap_code
WHERE EXISTS(SELECT 1 FROM tb WHERE tb.shop_id = c.shop_id
                                AND tb.sap_code = c.material_code)
  AND c.ds = '20230228'
  AND shop_name = '渭南三店'
  AND material_code IN ('4000088','4003383','4000304','4000264','4500285')
;

SELECT *
FROM udi.ods_chain_scm_inventory_df
WHERE ds >= 20230201
  AND shop_name = '渭南三店'
  AND material_code = '4000304'

SELECT MAX(ID) FROM udi.ods_chain_scm_inventory_df AS c 
                    WHERE c.ds = MAX_PT('udi.ods_chain_scm_inventory_df')















SELECT 
            city_name,
            store_name,
            parent_category_name,
            category_name,
            a.material_code,
            material_name,
            NVL(recommendnum,'-'),
            NVL(material_base_unit_name,'-'),
            NVL(material_base_unit_code,'-'),
            NVL(surplus_available_stock,'0'),
            NVL(real_calc_sell,'0'),
            NVL(trans_inventory_all,'0'),
            NVL(ROUND(sell_num_low,2),'0'),
            NVL(ROUND(sell_num_hight,2),'0'),
            NVL(divides,'-'),
            NVL(safe_day,'0'),
            NVL(forecast,'-'),
            NVL(business_type,'-'),
            NVL(version,'-'),
			NVL(IF(sourcecode='','-',sourcecode),'-'),
			NVL(b.status,'-'),
			NVL(b.shop_id,'-'),
			NVL(b.max_qty,'-') AS max_30_sales,
            CASE 
                WHEN a.status = 1 THEN '异常（入参异常）'
                WHEN a.status = 2 THEN '正常（符合预期的错误）'
                WHEN a.status IN (0,3) AND (surplus_available_stock + trans_inventory_all + recommendnum) < (sell_num_hight * 3) THEN '异常（库存不足）'
                WHEN a.status IN (0,3) AND (surplus_available_stock + trans_inventory_all ) > (sell_num_hight * 4) AND recommendnum > 0 THEN '异常（库存充足不需要订货）'
                WHEN a.status IN (0,3) AND real_calc_sell > sell_num_hight THEN '异常（今日出库量过大）'
                ELSE '正常'
            END ,
            '未核查',
            NVL(recommendnum,'-')    
        FROM 
            alg_prd.ads_algo_material_recommend_check_df AS a
			LEFT JOIN (SELECT a.store_code,a.material_code,a.sourcecode,a.status,a.shopid AS shop_id,CAST(tb.max_qty AS string) AS max_qty
					     FROM alg_prd.ads_material_recommend_num_di AS a
                         LEFT JOIN (SELECT shop_id,material_code,ROUND(MAX(NVL(open_num_today,0)),2) AS max_qty
                                    FROM(SELECT 
                                            shop_id,material_code
                                            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                                            AS busi_date
                                            ,ABS(CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE)) as open_num_today 
                                        FROM udi.ods_chain_scm_material_change_record_df a 
                                        LEFT JOIN 
                                            (SELECT 
                                                material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
                                            FROM 
                                                edw_prd.dws_itm_scm_material_unit_conversion_df
                                            WHERE ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
                                            ) b 
                                        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
                                        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
                                        AND change_type = 'REDUCE_SALE'
                                        AND change_time >= CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
                                        --AND (CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12 OR CAST(SUBSTR(change_time,12,2) AS BIGINT ) <8)
                                        GROUP BY shop_id,material_code
                                        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                            )
                                    group by shop_id,material_code) AS tb
                            ON tb.shop_id = a.shopid AND tb.material_code = a.material_code
					    WHERE a.ds = 'result'
						 ) AS b  
				ON a.store_code = b.store_code
			   AND a.material_code = b.material_code
        WHERE 
            ds = ${today}










-------------------------数据查询


SELECT info2.bukrs -- 公司编码
        ,info.werks -- 工厂代码
        ,t_inventory.material_code AS MATNR -- 物料编码
        ,conn.store_name
        ,(CASE 
            WHEN t_inventory.surplus_available_stock > t_limit2.labst THEN t_limit2.labst
            ELSE t_inventory.surplus_available_stock
         END) AS MENGE_PD -- 库存值
        ,t_inventory.material_unit_code AS MSEHI1 -- 单位code
        ,'${bizdate}' AS pdate -- 盘点日期
        ,GETDATE()
FROM(
    -- 盘点快照
    SELECT shop_id,material_code
            ,(CASE 
                WHEN surplus_available_stock < 0 THEN 0 
                ELSE surplus_available_stock
             END) AS surplus_available_stock -- 剩余可用库存
            ,material_unit_code -- 单位编码
    FROM udi_dev.src_chain_scm_inventory_df 
    WHERE ds = '${bizdate}'
)t_inventory
LEFT OUTER JOIN(
    SELECT sap_store_id AS sap_store_code,pos_store_id,store_name
    FROM cmdm.dim_pub_store_basic_lite 
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
)conn
ON t_inventory.shop_id = conn.pos_store_id
LEFT OUTER JOIN(
    SELECT bwkey,werks
    FROM udi.ods_caiwu_t001w_df
    WHERE ds = MAX_PT('udi.ods_caiwu_t001w_df')
)info 
ON conn.sap_store_code = info.bwkey
LEFT OUTER JOIN(
    SELECT bwkey,bukrs
    FROM udi.ods_caiwu_t001k_df
    WHERE ds = MAX_PT('udi.ods_caiwu_t001k_df')
)info2
ON conn.sap_store_code = info2.bwkey
LEFT OUTER JOIN(
    SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
    FROM udi_dev.src_caiwu_marc_df 
    WHERE ds = '${bizdate}'
        AND mandt = '800'
        AND lvorm != 'X'
)t_limit
ON conn.sap_store_code = t_limit.sap_store_code 
    AND t_inventory.material_code = t_limit.material_code
LEFT OUTER JOIN(
    SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
            ,labst
    FROM udi_dev.src_caiwu_mard_df 
    WHERE ds = '${bizdate}'
        AND mandt = '800'
        AND labst != 0
)t_limit2
ON conn.sap_store_code = t_limit2.sap_store_code 
    AND t_inventory.material_code = t_limit2.material_code
WHERE conn.store_name IN ('深圳七店')
AND (t_limit.material_code IS NULL OR t_limit2.material_code is NULL)
;
