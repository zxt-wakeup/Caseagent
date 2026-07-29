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
--TOP10
WITH 
------成品菜
cpc AS (SELECT  store_code
        ,b.standard_code AS dish_unicode
        ,adb_time
        ,SUM(real_qty * switch_num) AS forecast_qty
        ,version
        ,source
FROM    alg_prd.ads_forecast_dish_sale_evaluation_di a
INNER JOIN  (
                SELECT  code
                        ,standard_code
                        ,switch_num
                FROM    udi.ods_ikms_dish_standard_df
                WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
                AND     dept_id = '109763'
                AND     enable = 'Y'
                AND     del_flag = '0'
                AND     standard_code IN ('40018','41076','41072','20014','98127','40160','78510','86617','42406','1001631')
            ) b
ON      a.dish_unicode = b.code
WHERE   a.ds >= '${bizdate}'
AND     a.ds <= '${bizdate_8}'
AND     a.model = 'final'
AND     a.store_code = '102244'
GROUP BY store_code
         ,b.standard_code
         ,adb_time
         ,version
         ,source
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
			a.dept_id = '109763' 
			AND a.CODE IN ('40018','41076','41072','20014','98127','40160','78510','86617','42406','1001631')
		) b 
	WHERE
		rn = 1 
    )
SELECT 
    b.material_code
    ,b.material_name
    ,SUM(forecast_qty)
    
FROM 
    cpc a 
INNER JOIN 
    bom b
ON  a.dish_unicode = b.code
GROUP BY 
    material_code,material_name
;


--全品类
WITH 
------成品菜
cpc AS (SELECT  store_code
        ,b.standard_code AS dish_unicode
        ,adb_time
        ,SUM(real_qty * switch_num) AS forecast_qty
        ,version
        ,source
FROM    alg_prd.ads_forecast_dish_sale_evaluation_di a
INNER JOIN  (
                SELECT  code
                        ,standard_code
                        ,switch_num
                FROM    udi.ods_ikms_dish_standard_df
                WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
                AND pos_shop_code = '102244'
                AND     switch_num = 1
                AND     del_flag = 0
                 AND     `enable` = 'Y'
                AND     finished_goods = 'Y'
                ) b
ON      a.dish_unicode = b.code
WHERE   a.ds >= '${bizdate}'
AND     a.ds <= '${bizdate_8}'
AND     a.model = 'final'
AND     a.store_code = '102244'
GROUP BY store_code
         ,b.standard_code
         ,adb_time
         ,version
         ,source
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
			a.dept_id = '109763' 
			AND a.CODE IN (SELECT  code
                FROM    udi.ods_ikms_dish_standard_df
                WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
                AND pos_shop_code = '102244'
                AND     switch_num = 1
                AND     del_flag = 0
                 AND     `enable` = 'Y'
                AND     finished_goods = 'Y')
		) b 
	WHERE
		rn = 1 
    )
SELECT 
    '${dinghuori}'
    ,b.material_code
    ,b.material_name
    ,SUM(forecast_qty)
    
FROM 
    cpc a 
INNER JOIN 
    bom b
ON  a.dish_unicode = b.code
GROUP BY 
    material_code,material_name
;