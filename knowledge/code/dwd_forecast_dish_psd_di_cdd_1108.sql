--@exclude_input=udi.ods_ikms_dish_standard_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd.ods_forecast_dish_sale_basedata_di
--@exclude_input=cmdm.dim_pub_store_basic_lite
--@exclude_input=udi.ods_ikms_dish_material_rel_df
--@exclude_input=udi.ods_ikms_dish_standard_rel_df
--@exclude_input=udi.ods_supply_scm_material_unit_conversion_view_df
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--功能说明：门店菜品销量psd
--加工逻辑：取门店近8周的工作日/节假日酒水销量，计算均值和方差
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH 
-----排除成品菜
cpc AS (
    SELECT 
    a.pos_shop_code AS store_code,c.material_code
FROM 
    (SELECT  code,dish_name,dish_code,pos_shop_code
    FROM    udi.ods_ikms_dish_standard_df
    WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
    AND     pos_shop_code = '102244'
    AND     switch_num = 1
    AND     del_flag = 0
    AND     `enable` = 'Y'
    AND     finished_goods = 'Y'
    ) a 
LEFT JOIN 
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
		) b 
	WHERE
		rn = 1 
    ) c 
ON  a.code = c.CODE
)
,tb AS 
    (SELECT 
            shop_id
            ,a.material_code
            ,MAX(material_name) AS material_name
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            AS busi_date
            ,ABS(ROUND(SUM(NVL((change_amount* b.unit_molecule) / b.unit_denominator,0)),2)) AS sale_quantity
            ,b.material_base_unit_name,b.material_base_unit_code,a.ds
            ,IF(WEEKDAY(TO_DATE(
                            IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                            ,'yyyymmdd')) >= 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'工作日','工作日') AS day_type
        FROM udi.ods_chain_scm_material_change_record_df a 
        LEFT JOIN 
            (SELECT 
                material_unit_code,material_code,unit_denominator,unit_molecule,material_base_unit_code,unit_name AS material_base_unit_name 
            FROM 
                alg_prd.dwd_jxc_scm_stock_material_unit_df a 
            LEFT JOIN 
                (SELECT 
                    msehi AS unit_code -- 单位编码
                    ,MAX(mseht) AS unit_name -- 单位名称
                FROM udi.ods_caiwu_t006a_df 
                WHERE ds = MAX_PT('udi.ods_caiwu_t006a_df')
                AND spras = '1'
                GROUP BY msehi
                ) b 
            ON  a.material_base_unit_code = b.unit_code
            WHERE 
                ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
            ) b
        ON a.material_unit_code = b.material_unit_code
        AND a.material_code = b.material_code
        INNER JOIN 
            (SELECT date_time,holiday_type,'black' AS flag FROM cmdm.dim_date_ya) c 
        ON TO_DATE(a.ds,'yyyymmdd') = c.date_time
        WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
        AND change_type = 'REDUCE_SALE' 
        AND change_time 
        BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate_55}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        AND CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        AND NOT EXISTS (SELECT 1 FROM alg_prd.ods_black_list_day_psd e 
                        where (e.shop_id = '*' or (a.shop_id = e.shop_id))
                        AND (e.material_code = '*' or (a.material_code = e.material_code ))
                        AND TO_CHAR(a.change_time,'yyyymmdd') >= e.begin_date 
                        AND TO_CHAR(a.change_time,'yyyymmdd') <= e.end_date
                        AND c.flag = e.flag
                        )
    --AND a.material_code = '3004565'
    --AND a.shop_name = '西安十一店'
        GROUP BY 
            shop_id
            ,a.material_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            ,b.material_base_unit_name,b.material_base_unit_code
            ,a.ds
            ,IF(WEEKDAY(TO_DATE(
                IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                ,'yyyymmdd')) >= 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'工作日','工作日'))
,tb2 AS 
    (SELECT st.store_code
        ,tb.material_code
        ,tb.material_name
        ,tb.material_base_unit_code
        ,tb.day_type
        ,ROUND(AVG(sale_quantity),2) AS avg
        ,ROUND(stddev(sale_quantity),2) AS sd
    FROM tb 
    JOIN cmdm.dim_pub_store_basic AS st 
    ON tb.shop_id = st.pos_store_id
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    AND store_status_code = 0
    AND store_type='大陆'
    GROUP BY st.store_code
        ,tb.material_code
        ,tb.material_name
        ,tb.material_base_unit_code
        ,tb.day_type)
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_psd_di_cdd_1108 PARTITION (ds = '${bizdate}')
SELECT 
     a.store_code
    ,a.material_code
    ,a.material_name
    ,a.material_base_unit_code
    ,TO_CHAR(b.date_time,'yyyymmdd') AS biz_date
    ,CAST(avg AS float) AS sale_avg
    ,CAST(sd AS float) AS sale_standard
    ,'${bizdate}' AS calc_date
    ,GETDATE()    AS etl_time
    ,'N' AS if_fg_dish
FROM tb2 AS a
INNER JOIN 
    (SELECT 
        date_time,holiday_type 
        ,IF(WEEKDAY(date_time) = 4 OR holiday_type IN (2,3,4,5,6,7,8,9,10),'工作日','工作日') AS day_type
    FROM cmdm.dim_date_ya
    WHERE 
        date_time > TO_DATE('${bizdate}','yyyymmdd')
    AND date_time <= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'dd')
    ) b 
ON  a.day_type = b.day_type
WHERE a.material_base_unit_code IS NOT NULL
---排除成品菜 店品
AND NOT EXISTS(SELECT 1
               FROM cpc AS aa 
               WHERE aa.store_code = a.store_code
                 AND aa.material_code = a.material_code
               )
;

---成品菜
WITH tb AS
    (SELECT 
    a.pos_shop_code AS store_code,c.material_code,a.code,c.material_name
FROM 
    (SELECT  code,dish_name,dish_code,pos_shop_code
    FROM    udi.ods_ikms_dish_standard_df
    WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
    AND     pos_shop_code = '102244'
    AND     switch_num = 1
    AND     del_flag = 0
    AND     `enable` = 'Y'
    AND     finished_goods = 'Y'
    ) a 
LEFT JOIN 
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
		) b 
	WHERE
		rn = 1 
    ) c 
ON  a.code = c.CODE
    )
,code AS 
	(SELECT  code,dish_name,dish_code,pos_shop_code
        FROM    udi.ods_ikms_dish_standard_df
        WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
        AND     pos_shop_code = '102244'
        AND     switch_num = 1
        AND     del_flag = 0
        AND     `enable` = 'Y'
        AND     finished_goods = 'Y'
        )
INSERT INTO TABLE alg_prd.dwd_forecast_dish_psd_di_cdd_1108 PARTITION (ds = '${bizdate}')
SELECT 
     a.store_code
    ,a.material_code
    ,a.material_name
    ,''
    ,TO_CHAR(b.date_time,'yyyymmdd') AS biz_date
    ,CAST(avg AS float) AS sale_avg
    ,CAST(sd AS float) AS sale_standard
    ,'${bizdate}' AS calc_date
    ,GETDATE()    AS etl_time
    ,'Y' AS if_fg_dish
FROM
    (SELECT 
        store_code
        ,a.material_code,a.material_name
        ,day_type,ROUND(AVG(sale_quantity),2) AS avg,ROUND(stddev(sale_quantity),2) AS sd
    FROM
        (SELECT 
            a.store_code,tb.material_code,tb.material_name,a.ds
            ,IF(a.wk >= 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'工作日','工作日') AS day_type
            --,SUM(sale_quantity*standard_code) AS sale_quantity
            ,CAST (SUM(IF(NVL(sale_quantity,0)>=0,NVL(sale_quantity,0),0)) AS FLOAT) AS sale_quantity
        FROM
            (SELECT 
                    store_code,b.standard_code AS dish_unicode
                    ,SUM(sale_quantity * switch_num) AS sale_quantity
                    ,ds,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS wk
                FROM     
                    alg_prd.ods_forecast_dish_sale_basedata_di a   
                INNER JOIN  (
                                SELECT  code
                                        ,standard_code
                                        ,switch_num
                                FROM    udi.ods_ikms_dish_standard_df
                                WHERE   ds = MAX_PT('udi.ods_ikms_dish_standard_df')
                                AND     dept_id = '109763'
                                AND     enable = 'Y'
                                AND     del_flag = '0'
                                AND     standard_code IN (select code from code)
                            ) b
                ON      a.dish_unicode = b.code                          
                WHERE     
                    ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-55,'dd'),'yyyymmdd')
                AND ds <= '${bizdate}'  
                --AND a.dish_unicode IN ('40018','41076','41072','20014','98127','40160','78510','86617','42406','1001631')
                AND a.store_code IN ('102244')
                GROUP BY store_code
                        ,b.standard_code
                        ,ds
            ) a  
        INNER JOIN 
            (SELECT date_time,holiday_type FROM cmdm.dim_date_ya) c 
        ON TO_DATE(a.ds,'yyyymmdd') = c.date_time
        INNER JOIN tb 
         ON a.dish_unicode = tb.code
        WHERE a.store_code IS NOT NULL
        GROUP BY 
            a.store_code,tb.material_code,tb.material_name,a.ds
            ,IF(a.wk>= 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'工作日','工作日') 
            
        ) AS a
    GROUP BY 
        a.store_code,a.material_code,a.material_name,day_type
    ) a 
INNER JOIN 
    (SELECT 
        date_time,holiday_type 
        ,IF(WEEKDAY(date_time) = 4 OR holiday_type IN (2,3,4,5,6,7,8,9,10),'工作日','工作日') AS day_type
    FROM cmdm.dim_date_ya
    WHERE 
        date_time > TO_DATE('${bizdate}','yyyymmdd')
    AND date_time <= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'dd')
    ) b 
ON  a.day_type = b.day_type
;
