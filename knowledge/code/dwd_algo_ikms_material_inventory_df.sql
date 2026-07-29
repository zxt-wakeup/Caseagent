--odps sql 
--********************************************************************--
--创建时间:2023-07-05 14:11:30
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH code AS 
	(SELECT  code,dish_name,dish_code,pos_shop_code,dept_id
        FROM    udi.ods_ikms_dish_standard_df
        WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
        AND     pos_shop_code IN ('102244','110919','110898','108128','101031') 
        AND     switch_num = 1
        AND     del_flag = 0
        AND     `enable` = 'Y'
        AND     is_delivery = '1'
        )
,store AS 
	(SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT ('cmdm.dim_pub_store_basic'))
,inventory AS 
    (SELECT
        dept_id,
        standard_code, 
        SUM(material_count) AS inventory
    FROM
        udi.src_ikms_shop_rfid_contrast_di 
    WHERE
        ds = '${bizdate}'
    AND  dept_id IN ('109791','109792','109763','110021','110047') 
    AND del_flag = 0 
    AND is_out = 0 
    AND standard_code IN (select code from code)
	AND from_unixtime( CAST(( manufacture_time + shelf_life )  / 1000 AS BIGINT)) >= GETDATE()
    GROUP BY
        dept_id,standard_code
    )
,bom AS
    (SELECT
		b.material_code,
		b.CODE,
		material_name,
		b.dept_id,
		b.factory_code,
		b.flag 
	FROM
		(
		SELECT
			a.material_code,
			a.CODE,
			material_name,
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
INSERT OVERWRITE TABLE alg_prd.dwd_algo_ikms_material_inventory_df PARTITION (ds = '${today}')
SELECT
    d.pos_store_id AS shop_id
    ,d.store_name AS shop_name
    ,b.material_code
    ,b.material_name
    ,CAST(a.inventory AS DOUBLE )
FROM
    inventory a 
INNER JOIN 
    bom b
ON  a.standard_code = b.code
AND a.dept_id = b.dept_id
INNER JOIN 
	(SELECT dept_id,pos_shop_code FROM code GROUP BY dept_id,pos_shop_code) c 
ON 	a.dept_id = c.dept_id
INNER JOIN 
	store d 
ON 	c.pos_shop_code = d.store_code
;
