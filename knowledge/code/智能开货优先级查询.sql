---
SELECT  
        pos_store_id,store_code ,sap_store_id,store_name, code,1 AS flag
    FROM    
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM    
            udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   
            ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND     
            hh = (SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b
    ON  a.sap_store_id = sap_code
    WHERE   
        ds = MAX_PT('cmdm.dim_pub_store_basic') and store_name='佛山八店';
---- 
SELECT *
FROM alg_prd_dev.dwd_material_relate_priority_df
WHERE ds >= 2025012101
  AND store_name = '天津三十四店'
  AND dish_code = '03010013';
--
SELECT *
FROM alg_prd_dev.dwd_material_relate_priority_df
WHERE ds >= 2025012101
  AND store_name = '上海一店'
  AND dish_code = '03010013';

--
select a.*,b.store_name from (
  SELECT 
       * FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf AS a
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')  and sap_code='3001899'
    AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))         AND   EXISTS(
                        SELECT 1
                        FROM alg_prd.dwd_algo_material_price_df AS b
                        WHERE b.ds = 2025012215
                        AND a.customer_code = b.customer_id
                        AND a.source_code = b.product_id
                    )  ) a left join 
                    (SELECT  
                        pos_store_id,store_code ,sap_store_id,store_name, code,1 AS flag
                    FROM    
                        cmdm.dim_pub_store_basic a
                    LEFT JOIN   
                        (SELECT  
                            code,sap_code
                        FROM    
                            udi.ods_supc_gyl_t_base_organization_hh_df
                        WHERE   
                            ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                        AND     
                            hh = (SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')) 
                        ) b
                    ON  a.sap_store_id = sap_code
                    WHERE   
                        ds = MAX_PT('cmdm.dim_pub_store_basic')) b
                        ON a.customer_code = b.code;
--
  SELECT 
       * FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf AS a
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')  and sap_code='3001899' and customer_code='0N50001831'
    AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'));
---
  SELECT 
       * FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf AS a
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')  and sap_code='3001899' and customer_code='0N50001831'
    AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))         AND  EXISTS(
                        SELECT 1
                        FROM alg_prd.dwd_algo_material_price_df AS b
                        WHERE b.ds = 2025012215
                        AND a.customer_code = b.customer_id
                        AND a.source_code = b.product_id
                    ); 
---
SELECT * FROM alg_prd.dwd_algo_material_price_df AS b
                        WHERE b.ds = MAX_PT('alg_prd.dwd_algo_material_price_df')  and b.product_id='3001899002';

--- 

SELECT COUNT(1)
FROM    alg_prd.oned_mbr_marketing_user_coupon_type b
left JOIN (SELECT   ds
            ,mbr_id
        ,reg_time --注册时间
        ,mbr_mobile --注册渠道(参考枚举值)
        ,encrypt_decrypt(mbr_mobile,'decrypt') AS  decrypt_mobile-- 解密
        ,mbr_level_name
FROM    cmdm.dim_mbr_basic --会员基础信息表
WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
AND     mbr_country = 'CN') c
on b.mbr_id = c.mbr_id
WHERE   b.ds = 20250121
and decrypt_mobile is not null
and EXISTS (SELECT 1 from udi.src_cdp_segmentations_detail_di_new d 
    where d.ds ='20250122' and s_id='1009950' and d.mbr_id=b.mbr_id);
--
SELECT * FROM alg_prd.ads_material_recommend_num_di a
where a.ds = '20250122' and shopname='天津三十四店' and material_code='3001899';

--
SELECT 
       * FROM alg_prd_dev.ods_sealstock_gyl_t_customer_product_rel_hf AS a
        WHERE ds = 2025011511  and sap_code='4047590' and customer_code='0N50000414'
    AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'));

--
SELECT *
FROM alg_prd_dev.dwd_material_relate_priority_df
WHERE ds >= 2025011409 and ds<=2025011715
  AND store_name = '佛山八店' and material_code='4047590';
--

--
SELECT * FROM alg_prd.ads_material_recommend_num_di a
where a.ds = '20250115' and shopname='佛山八店' and material_code='4047590';

--
SELECT * FROM alg_prd.ads_material_recommend_num_di a
where a.ds = '20250115' and shopname='佛山八店' and material_name like '%蝴蝶虾%';


--
with kh1 AS (
    SELECT 
          store_name
          ,store_code
          ,material_code
          ,avg_sale --近7日均销
          ,inventory --海豹库存 customer_code
          ,customer_code
          ,order_date_real_order --订货日实际下单数
    FROM alg_prd.ads_seal_stock_all_index_di
    WHERE ds = MAX_PT('alg_prd.ads_seal_stock_all_index_di') 
    AND data_id IN (SELECT MAX(data_id) AS data_id
                FROM alg_prd.ads_seal_stock_all_index_di
                WHERE ds = MAX_PT('alg_prd.ads_seal_stock_all_index_di') 
                GROUP BY store_code
                        ,material_code
                )
)
    SELECT 
        kh1.store_code
       ,b.material_code
       ,b.unit_no   
       ,unit_name
       ,order_data
    FROM 
        (SELECT  
            order_code,customer_code,create_time AS order_data
        FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '${bizdate}' AND hh = '23'
        AND order_status IN ('finish','process')
        AND TO_CHAR(create_time,'yyyymmdd') >= '${bizdate_4}'
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code AS material_code,unit_no,unit_name      
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${bizdate}' AND hh = '23'
        AND item_status IN ('ready','delivery','init','receipt')
        AND nvl(real_ship_num,order_num) > 0
        ) b 
    ON a.order_code = b.order_code
    JOIN kh1
      ON kh1.customer_code = a.customer_code
     AND kh1.material_code = b.material_code
    where kh1.store_name = '运城一店' and b.material_code='4000629';