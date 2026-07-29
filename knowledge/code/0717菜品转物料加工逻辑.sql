
WITH 
cpc AS (SELECT
		b.material_code
		--b.CODE AS dish_unicode
	FROM
		(
		SELECT
			a.material_code,
			a.CODE,
			a.dept_id,
			a.factory_code,
			a.flag,
			ROW_NUMBER ( ) OVER ( PARTITION BY a.CODE, dept_id ORDER BY flag ASC ) rn 
		FROM
			(
			SELECT
				material_code,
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
			a.dept_id = '110016' 
			--AND a.CODE IN ('40018','41076','41072','20014','98127','40160','78510','86617','42406','1001631')
		) b 
	WHERE
		--rn = 1 
    --AND b.material_code IN('3719618','3719964','3705814','3722547','3722554','3724964','3720626','3718160','3722466','3708788','3722553','3720140','3722551','3717476','3720062','3705853','3722586','3724734','3716372','3724364','3724357','3724768','3722556','3710955','3716285','3724358','3705839','3718170','3023689','3710943','3720065','3720141','3710965','3720297','3023752','3705833','3722639','3717931')

        GROUP BY b.material_code
        )

,md AS (SELECT a.store_code,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn 
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
)
,bom AS 
(SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn 
                    FROM 
                        d_bom
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        --,priority
                        --,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                --AND a.rn = 1
                --AND b.rn = 1
                )
    WHERE rn1 = 1
)
,st AS (SELECT store_code
      ,dish_code
      ,MAX(store_name) AS store_name
      ,dish_unicode
      ,MAX(dish_name) AS dish_name
      ,MAX(standard_name) AS standard_name --规格名称
      ,MAX(dish_type_parent_name) AS dish_type_parent_name      --大类名称
      ,MAX(dish_type_children_name) AS dish_type_children_name  --小类名称
FROM cmdm.dim_itm_dish AS a
WHERE ds >= 20230708
  AND store_name IN ( '北京一百零三店')
  AND is_delete = 'N' 
  AND is_sale = 'Y'
  GROUP BY store_code,dish_code,dish_unicode)
,pr AS( SELECT  b.store_name
               ,SUBSTR(a.matnr,12,7) AS material_code -- 物料编码 
               ,MAX(a.verpr) AS material_price -- 价格
        FROM    udi.ods_caiwu_mbew_di AS a
        LEFT JOIN cmdm.dim_pub_store_basic AS b 
               ON a.bwkey = b.sap_store_id
              AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
        WHERE   a.ds = '${bizdate}'
        GROUP BY b.store_name
               ,SUBSTR(a.matnr,12,7)
            )
SELECT st.store_code --门店编码
      ,st.store_name --门店名称
      ,st.dish_code --菜品编码
      ,st.dish_unicode --菜品短编码
      ,st.dish_name    --菜品名称
      ,st.standard_name --规格名称
      ,st.dish_type_parent_name      --大类名称
      ,st.dish_type_children_name  --小类名称
      ,bom.material_code    --物料编码
      ,w.material_name    --物料名称
      ,w.parent_category_name --物料大类名称
      ,w.category_name --物料小类名称
      ,pr.material_price   --单价
      ,IF(cpc.material_code IS NOT NULL,1,0) AS cpc
FROM st
JOIN bom
  ON st.store_code = bom.store_code
 AND st.dish_unicode = bom.dish_unicode
JOIN alg_prd.ads_jxc_material_grading_df AS w
  ON w.ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
 AND bom.material_code = w.material_code
LEFT JOIN pr
       ON st.store_name = pr.store_name
      AND bom.material_code = pr.material_code
LEFT JOIN cpc 
       ON cpc.material_code = w.material_code
       --ON cpc.dish_code = st.dish_code
      ;


--门店名称,菜品编码,菜品及规格信息,大类名称,子类名称,对应的物料名称,映射物料编码,物料类别（大类）,物料类别（子类）,单价（进货价）
--北京六十一店 北京六十店 北京二十六店 北京一百零三店

SELECT *
FROM cmdm.dim_pub_store_basic
WHERE ds = 20230716
;

; a.sap_code = f.sap_store_id 
AND a.material_code = f.material_code


SELECT *
FROM udi.ods_ikms_ikms_shop_df
WHERE ds = max_pt('udi.ods_ikms_ikms_shop_df')



----------------反向找菜


WITH 
cpc AS (SELECT
		b.material_code,b.CODE AS dish_unicode
		--b.CODE AS dish_unicode
	FROM
		(
		SELECT
			a.material_code,
			a.CODE,
			a.dept_id,
			a.factory_code,
			a.flag,
			ROW_NUMBER ( ) OVER ( PARTITION BY a.CODE, dept_id ORDER BY flag ASC ) rn 
		FROM
			(
			SELECT
				material_code,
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
			a.dept_id = '110016' 
			--AND a.CODE IN ('40018','41076','41072','20014','98127','40160','78510','86617','42406','1001631')
		) b 
	WHERE
		rn = 1 
    AND b.material_code IN('3719618','3719964','3705814','3722547','3722554','3724964','3720626','3718160','3722466','3708788','3722553','3720140','3722551','3717476','3720062','3705853','3722586','3724734','3716372','3724364','3724357','3724768','3722556','3710955','3716285','3724358','3705839','3718170','3023689','3710943','3720065','3720141','3710965','3720297','3023752','3705833','3722639','3717931')

        GROUP BY b.material_code,b.CODE
        )
SELECT a.store_code
      ,a.dish_code
      ,MAX(a.store_name) AS store_name
      ,a.dish_unicode
      ,MAX(a.dish_name) AS dish_name
      ,MAX(a.standard_name) AS standard_name --规格名称
      ,MAX(a.dish_type_parent_name) AS dish_type_parent_name      --大类名称
      ,MAX(a.dish_type_children_name) AS dish_type_children_name  --小类名称
      ,cpc.dish_unicode
FROM cmdm.dim_itm_dish AS a
LEFT JOIN cpc 
       ON a.dish_unicode = cpc.dish_unicode
WHERE ds >= 20230708
  AND store_name IN ( '北京一百零三店')
  AND is_delete = 'N' 
  AND is_sale = 'Y'
  GROUP BY a.store_code,a.dish_code,a.dish_unicode,cpc.dish_unicode
;