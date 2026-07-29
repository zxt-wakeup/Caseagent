--odps sql 
--********************************************************************--
--创建时间:2023-04-25 10:49:35
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT sheet_token
      ,row_number() OVER (PARTITION BY ds ORDER BY etl_time DESC)
FROM alg_prd.ads_algo_material_recommend_check_token_di
WHERE ds=20230424

CREATE TABLE IF NOT EXISTS alg_prd.src_feishu_material_check_di(
	txzt_text STRING COMMENT '填写数据'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='智能开货稽核表');

CREATE TABLE IF NOT EXISTS alg_prd_dev.src_feishu_material_check_di(
	txzt_text STRING COMMENT '填写数据'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='智能开货稽核表');


SELECT REPLACE(SUBSTR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-1,'mm'),1,10),'-','')
----近30天最大日销量
SELECT 
        shop_id,material_code
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            edw_prd.dws_itm_scm_material_unit_conversion_df
        WHERE ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type IN ('REDUCE_SALE') 
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'mm'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id,material_code

----------------
SELECT shop_id,material_code,MAX(NVL(open_num_today,0)) AS max_qty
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
        AND change_time >= CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'mm'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        --AND (CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12 OR CAST(SUBSTR(change_time,12,2) AS BIGINT ) <8)
        GROUP BY shop_id,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
	)
group by shop_id,material_code

WITH tb AS (SELECT shop_id,material_code,MAX(NVL(open_num_today,0)) AS max_qty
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
                AND change_time >= CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'mm'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
                --AND (CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12 OR CAST(SUBSTR(change_time,12,2) AS BIGINT ) <8)
                GROUP BY shop_id,material_code
                ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
            group by shop_id,material_code)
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
			tb.max_qty AS max_30_sales,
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
			LEFT JOIN (SELECT store_code,material_code,sourcecode,status,shopid AS shop_id
					     FROM alg_prd.ads_material_recommend_num_di
					    WHERE ds = 'result'
						 ) AS b  
				ON a.store_code = b.store_code
			   AND a.material_code = b.material_code
			LEFT JOIN tb
				ON b.shop_id = tb.shop_id
			   AND b.material_code = tb.material_code
        WHERE 
            ds = ${today}
        ORDER BY 
            NVL(recommendnum,'-') DESC
;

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
			ROUND(tb.max_qty,2) AS max_30_sales,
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
			LEFT JOIN (SELECT store_code,material_code,sourcecode,status,shopid AS shop_id
					     FROM alg_prd.ads_material_recommend_num_di
					    WHERE ds = 'result'
						 ) AS b  
				ON a.store_code = b.store_code
			   AND a.material_code = b.material_code
			LEFT JOIN (SELECT shop_id,material_code,MAX(NVL(open_num_today,0)) AS max_qty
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
                            AND change_time >= CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE(MAX_PT ('udi.ods_chain_scm_material_change_record_df'),'yyyymmdd'),-2,'dd'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
                            --AND (CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12 OR CAST(SUBSTR(change_time,12,2) AS BIGINT ) <8)
                            GROUP BY shop_id,material_code
                            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                        )
                                group by shop_id,material_code) AS tb
				ON b.shop_id = tb.shop_id
			   AND b.material_code = tb.material_code
        WHERE 
            ds = {today}
        ORDER BY 
            NVL(recommendnum,'-') DESC

SELECT ROUND(null,2)



-----创建临时表
CREATE TABLE alg_prd_dev.tb11111 AS 
SELECT shop_id,material_code,MAX(NVL(open_num_today,0)) AS max_qty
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
                AND change_time >= CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'mm'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
                --AND (CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12 OR CAST(SUBSTR(change_time,12,2) AS BIGINT ) <8)
                GROUP BY shop_id,material_code
                ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
            group by shop_id,material_code
;

SELECT *
FROM alg_prd.dwd_feishu_material_check_df
WHERE ds = 20230426
;

------回传
SELECT * 
FROM alg_prd.dwd_feishu_material_check_df 
WHERE ds = '20230426'
  AND version = '20230425191515'
;

SELECT hs,version FROM alg_prd.ods_feishu_material_check_hi
WHERE hs > 0
group by hs,version
;

SELECT sheet_token
        FROM (SELECT sheet_token
                    ,row_number() OVER (PARTITION BY ds ORDER BY etl_time DESC) AS rn
                FROM alg_prd.ads_algo_material_recommend_check_token_di
                WHERE ds = ${today})
        WHERE rn = 1