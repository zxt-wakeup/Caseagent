--@exclude_input=udi.ods_ikms_dish_material_rel_df
--@exclude_input=udi.ods_ikms_dish_standard_rel_df
--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di
--odps sql 
--********************************************************************--
--创建时间:2023-07-05 18:27:18
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH 
------成品菜
code AS 
    (SELECT 
        a.dish_code,a.dish_name,b.dish_unicode,dept_id
    FROM 
        (SELECT  code,dish_name,dish_code,pos_shop_code,dept_id
        FROM    udi.ods_ikms_dish_standard_df
        WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
        AND     pos_shop_code IN ('102244','110919','110898','108128','101031') 
        AND     switch_num = 1
        AND     del_flag = 0
        AND     `enable` = 'Y'
        AND     is_delivery = '1'
        ) a 
    INNER JOIN 
        (SELECT 
            store_code,dish_code,dish_unicode
        FROM 
            cmdm.dim_itm_dish 
        WHERE
            ds = MAX_PT ('cmdm.dim_itm_dish')
        AND is_sale = 'Y'
        AND is_delete = 'N'
        GROUP BY 
            store_code,dish_code,dish_unicode
        ) b
    ON  a.pos_shop_code = b.store_code
    AND a.dish_code = b.dish_code 
    )
,cpc AS (SELECT  store_code,dept_id
        ,b.standard_code AS dish_unicode
        ,adb_time
        ,SUM(forecast_qty * switch_num) AS forecast_qty
        ,MAX(version) AS version
        ,max(source) AS source
FROM    alg_prd.ads_forecast_dish_sale_evaluation_di a
INNER JOIN  (
                SELECT  code
                        ,standard_code
                        ,switch_num
                        ,pos_shop_code
                        ,dept_id
                FROM    udi.ods_ikms_dish_standard_df
                WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
                AND     pos_shop_code IN ('102244','110919','110898','108128','101031') 
                AND     enable = 'Y'
                AND     del_flag = '0'
                AND     standard_code IN (select dish_unicode from code)
            ) b
ON      replace(a.dish_unicode,'pg_','') = b.code
WHERE   a.ds > '${bizdate}'
AND     a.ds <= '${bizdate_8}'
AND     a.model = 'final'
AND     a.store_code = b.pos_shop_code
GROUP BY store_code
         ,dept_id
         ,b.standard_code
         ,adb_time
        )
,bom AS
    (SELECT
		b.material_code,
        material_name,
		b.CODE,
		b.dept_id,
		b.factory_code,
		b.flag 
	FROM
		(
		SELECT
			a.material_code,
            material_name,
			a.CODE,
			a.dept_id,
			a.factory_code,
			a.flag,
			ROW_NUMBER ( ) OVER ( PARTITION BY a.CODE, dept_id ORDER BY flag ASC ) rn 
		FROM
			(
			SELECT
				material_code,
                material_name,
				CODE,
				factory_code,
				dept_id,
				1 AS flag 
			FROM
                udi.ods_ikms_dish_standard_rel_df
            WHERE 
                ds = MAX_PT ('udi.ods_ikms_dish_standard_rel_df')
			AND 	del_flag = '0' UNION ALL
			SELECT
				material_code,
                material_name,
				CODE,
				a1.factory_code,
				a2.dept_id,
				2 AS flag 
			FROM    
                udi.ods_ikms_dish_material_rel_df a1
            LEFT JOIN ( SELECT factory_code, dept_id FROM udi.ods_ikms_dish_standard_rel_df  WHERE ds = MAX_PT ('udi.ods_ikms_dish_standard_rel_df') GROUP BY factory_code, dept_id ) a2 ON a1.factory_code = a2.factory_code 
            WHERE 
                ds = MAX_PT ('udi.ods_ikms_dish_standard_rel_df')
			AND
				del_flag = '0' 
			) a 
		WHERE
			a.dept_id IN ('109791','109792','109763','110021','110047')
			--AND a.CODE IN ('40018','41076','41072','20014','98127','40160','78510','86617','42406','1001631')
		) b 
	WHERE
		rn = 1 
    )
,qty_add AS 
    (SELECT 
        shop_code
        ,standard_code
        ,busi_date
        ,day_weather
        ,WEEKDAY(TO_DATE(busi_date,'yyyymmdd'))
        ,CASE WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) AND day_weather LIKE '%雨%' THEN rain_1_4
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) AND day_weather NOT LIKE '%雨%' THEN n_rain_1_4
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4,5,6) AND day_weather LIKE '%雨%' THEN rain_5_7
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4,5,6) AND day_weather NOT LIKE '%雨%' THEN n_rain_5_7
            ELSE 0
            END AS qty_add
        ,CASE WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) THEN week1_4_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4) THEN week_5_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (5) THEN week_6_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (6) THEN week_7_ratio
            ELSE 1
            END AS up_ratio
        ,moq
        FROM 
            (SELECT 
                shop_code,standard_code,rain_1_4,rain_5_7,n_rain_1_4,n_rain_5_7,'${busi_date}' AS busi_date,week1_4_ratio,week_5_ratio,week_6_ratio,week_7_ratio,moq
                FROM udi.src_ikms_takeaway_forecast_df
            WHERE ds = '${bizdate}'
            ) a 
        LEFT JOIN 
            (SELECT
                area,daytime,day_weather
            FROM alg_prd.ods_future_weather_info_di
            WHERE ds = '${today}'
            AND area = '海淀'
            ) b  
        ON  a.busi_date = b.daytime
    )
INSERT OVERWRITE TABLE alg_prd.dwd_algo_ikms_material_forecast_df PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,b.material_code
    ,b.material_name
    ,'盒' AS material_unit
    ,a.adb_time
    ,ceil(CAST((a.forecast_qty * (1+NVL(up_ratio,0.0)) + NVL(c.qty_add,0)) AS float)/ NVL(moq,1)) * NVL(moq,1) AS forecast_qty
    ,a.version
    ,a.source
    ,'${today}'
    ,GETDATE() AS etl_time
    ,10000 AS flag
FROM 
    cpc a 
LEFT JOIN 
    qty_add c  
ON  a.store_code = c.shop_code AND a.dish_unicode = c.standard_code AND a.adb_time = c.busi_date
INNER JOIN 
    bom b
ON  a.dish_unicode = b.code
AND a.dept_id = b.dept_id
;
