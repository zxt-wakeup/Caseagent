--odps sql 
--********************************************************************--
--创建时间:2023-12-22 14:19:01
--创建者:刘杰 
--所属主题：
--功能说明：全门店全品类推荐数
--加工逻辑：取该物料近三次订货量的均值
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.dwd_material_recommend_num_result_all_di PARTITION (ds = '${today}')
    SELECT 
        d.store_code
        ,MAX(d.pos_store_id) AS pos_store_id
        ,MAX(d.store_name) AS store_name
        ,MAX(b.product_name) AS material_name
        ,b.sap_product_code AS material_code
        ,ROUND(AVG(b.real_ship_num)) AS recommendnum
        ,MAX(b.unit_name) AS recommendunit
        ,MAX(b.unit_no) AS recommendunitcode
        ,MAX(e.material_base_unit_code) AS material_base_unit_code
        ,MAX(e.material_base_unit_name) AS material_base_unit_name
        ,MAX(b.gaia_product_code) AS sourcecode
        ,MAX(e.unit_denominator) AS unit_denominator
        ,MAX(e.unit_molecule) AS unit_molecule
        ,'${today}' AS order_date
        ,'${today}' AS currentdate
        ,TO_CHAR(GETDATE(),'yyyymmddhhmmss') AS version
        ,0 AS status
        ,MAX(IF(b.delivery_type='ZS','ZS','FZS')) AS bussiness_type
        ,IF(WEEKDAY(a.create_time) < 4,0,1) AS is_week_day
    FROM 
        (SELECT  
            order_code,customer_code,create_time 
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${bizdate} AND hh= 23
        AND create_time >= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd')
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code,nvl(real_ship_num,order_num) as real_ship_num,unit_no ,gaia_product_code,product_name
            ,unit_name,delivery_type
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds=${bizdate} AND hh= 23
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN
        (SELECT  
            code,sap_code       
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE ds=${bizdate} AND hh= 23
        ) c 
    ON a.customer_code = c.code
    INNER JOIN 
        (SELECT 
            *
        FROM cmdm.dim_pub_store_basic 
        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic ')
        ) d
    ON c.sap_code = d.sap_store_id
    LEFT JOIN 
        (SELECT 
            material_code,material_base_unit_code,material_base_unit_name,material_unit_code,material_unit_name,unit_denominator,unit_molecule
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) e 
    ON b.sap_product_code = e.material_code AND b.unit_no = e.material_unit_code
    GROUP BY 
        d.store_code,b.sap_product_code,IF(WEEKDAY(a.create_time) < 4,0,1)

;

INSERT OVERWRITE TABLE alg_prd.dwd_material_recommend_num_result_all_di PARTITION (ds = '${today}')
SELECT 
    a.store_code
    ,a.shopid
    ,a.shopname
    ,a.material_name
    ,a.material_code
    ,NVL(b.recommendnum,0)
    ,NVL(b.recommendunit,a.recommendunit)
    ,NVL(b.recommendunitcode,a.recommendunitcode)
    ,NVL(b.turnunitcode,a.turnunitcode)
    ,NVL(b.turnunitname,a.turnunitname)
    ,NVL(b.sourcecode,a.sourcecode)
    ,NVL(b.unitdenominator,a.unitdenominator)
    ,NVL(b.unitmolecule,a.unitmolecule)
    ,a.orderdate
    ,a.currentdate
    ,a.version
    ,a.status
    ,NVL(b.business_type,a.business_type)
    ,b.is_week_day
FROM 
    (SELECT store_code,shopid,shopname,material_name,material_code,orderdate,currentdate,version,status
            ,MAX(recommendunit) recommendunit,MAX(recommendunitcode) recommendunitcode
            ,MAX(turnunitcode) turnunitcode,MAX(turnunitname) turnunitname
            ,MAX(sourcecode) sourcecode,MAX(unitdenominator) unitdenominator
            ,MAX(unitmolecule) unitmolecule,MAX(business_type) business_type
    FROM alg_prd.dwd_material_recommend_num_result_all_di WHERE ds = '${today}'
    GROUP BY store_code,shopid,shopname,material_name,material_code,orderdate,currentdate,version,status
    ) a 
LEFT JOIN 
    (SELECT * FROM alg_prd.dwd_material_recommend_num_result_all_di WHERE ds = '${today}'
    AND is_week_day = IF(WEEKDAY(TO_DATE('${today}','yyyymmdd')) < 4,0,1)
    ) b  
ON  a.store_code = b.store_code AND a.material_code = b.material_code
;
