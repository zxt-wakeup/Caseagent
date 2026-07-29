SELECT 
        store_code as s1,material_code as m1,
        onthewaynum AS onthewaynum  
    FROM 
        alg_prd.dws_stock_opengoods_ontheway_material_replace_df 
        WHERE ds = MAX_PT('alg_prd.dws_stock_opengoods_ontheway_material_replace_df')
        and REPLACE(SUBSTR(onthewaydate,1,10),'-','') = ${today};

---
select ds from alg_prd.ads_algo_material_recommend_check_df
where ds>='2025022411' and store_name='南宁五店' 
and material_code in ('90002771');


--- 唐山
select * from alg_prd.ads_openstore_material_df 
WHERE ds = MAX_PT('alg_prd.ads_openstore_material_df') and shop_name='唐山三店' ;

----
select * from alg_prd.ads_scm_order_freq_conf_df 
where hs>'2025022214'  and pos_store_id='473002287C245608000163E32A492029' 
and material_code in ('4038486','4046585');

--
SELECT  
    DISTINCT shop_name
FROM  alg_prd.src_scm_order_goods_shop_material_frequency_config_df AS a
WHERE hs = '${todayhh}';

---
---- 门店配置 店维度配置
 SELECT  shop_id AS pos_store_id
                        ,config_date
                        ,1 AS rel
                FROM    alg_prd.src_scm_order_goods_shop_forecast_frequency_df AS a
    WHERE   hs = 2025022210 and shop_id = '473002287C245608000163E32A492029';
--
SELECT  pos_store_id
            ,code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic') and pos_store_id='473002287C245608000163E32A492029';
--
SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds >=20250223  and customer_code='0N50001064'
        --  and sap_code='4038486'
    GROUP BY 
        customer_code,sap_code;
---
select * from alg_prd.ads_algo_material_recommend_check_df
where ds>='2025022411' and store_name='唐山三店' 
and material_code in ('4038486');
---
SELECT * from(
SELECT shopid AS pos_store_id
        ,material_code
        ,ds
    FROM alg_prd.dws_stock_opengoods_ontheway_hh_df
    WHERE ds = 20250225
    AND NVL(onthewaynum,0) > 0
    UNION
    SELECT shop_id AS pos_store_id
        ,material_code
        ,ds
    FROM alg_prd.dwd_seal_stock_scm_inventory_df
    WHERE ds =  20250225
    AND NVL(surplus_available_stock,0) > 0) where pos_store_id='473002287C245608000163E32A492029' and material_code='4038486';
--
SELECT
    material_code,MAX(material_group_id) AS material_replace_code
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N' and material_code in ('1701690','4019021')
    GROUP BY material_code;
--
select * from  alg_prd.ads_alg_materia_relate_di WHERE ds = 2025022710
 AND shopid = 'F875B84FB0000000CC0000000014B009' AND 
material_code in ('1701690','4019021');

--
SELECT  pos_store_id
            ,code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic') and store_name='广州二十七店';


--
with store AS 
    (SELECT 
        store_code,store_name,pos_store_id,sap_store_id,code AS customer_code,city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = '${today}' 
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '${today}') 
        ) b 
    ON a.sap_store_id = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
,customer_product AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    )
SELECT shopid,materia_relate_id,COUNT(1)
            FROM alg_prd.ads_alg_materia_relate_di AS a
                INNER JOIN 
                    store c  
                ON  a.shopid = c.pos_store_id
                INNER JOIN 
                    customer_product cp1
                ON  c.customer_code = cp1.customer_code
                AND a.material_code = cp1.sap_code
            WHERE ds =2025022610
            AND shopid = 'F875B84FB0000000CC0000000014B009' and materia_relate_id='68070B5F18EB981500000000138F8000'
            GROUP BY shopid,materia_relate_id;

SELECT shopid,materia_relate_id,count(1) from (
SELECT shopid,materia_relate_id,material_code
            FROM alg_prd.ads_alg_materia_relate_di AS a
                INNER JOIN 
                    store c  
                ON  a.shopid = c.pos_store_id
                INNER JOIN 
                    customer_product cp1
                ON  c.customer_code = cp1.customer_code
                AND a.material_code = cp1.sap_code
            WHERE ds = MAX_PT('alg_prd.ads_alg_materia_relate_di') and shopid='F875B84FB0000000CC0000000014B009'
            and materia_relate_id='68070B5F18EB981500000000138F8000' and material_code in (1701690,4019021)) GROUP BY shopid,materia_relate_id;
            --AND shopid = '45E66B47D4F7EC3C000163E06011D03D';

SELECT a.shopid,a.material_code
        FROM alg_prd.ads_alg_materia_relate_di AS a
        JOIN (SELECT shopid,materia_relate_id
            FROM alg_prd.ads_alg_materia_relate_di AS a
                INNER JOIN 
                    store c  
                ON  a.shopid = c.pos_store_id
                INNER JOIN 
                    customer_product cp1
                ON  c.customer_code = cp1.customer_code
                AND a.material_code = cp1.sap_code
            WHERE ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
            --AND shopid = '45E66B47D4F7EC3C000163E06011D03D'
            GROUP BY shopid,materia_relate_id HAVING COUNT(1) = 1) AS b
        ON a.materia_relate_id = b.materia_relate_id
        AND a.shopid = b.shopid
        WHERE a.ds = MAX_PT('alg_prd.ads_alg_materia_relate_di') and a.shopid='F875B84FB0000000CC0000000014B009' and a.material_code in ('1701690','4019021')
        GROUP BY a.shopid,a.material_code;