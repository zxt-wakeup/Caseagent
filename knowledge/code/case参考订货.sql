---- 

select COUNT(1) from(
SELECT
 store_name,product_name,product_id
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260615' GROUP BY  store_name,product_name,product_id
);
--
SELECT
 store_name
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260615' GROUP BY  store_name
;
SELECT
 product_name
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260615' GROUP BY  product_name
;

---
select COUNT(1) from(
SELECT
 store_name,product_name,product_id
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260615'
  and template_type = '兑换券'
   GROUP BY  store_name,product_name,product_id
);
--
SELECT
 store_name
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260615'   and template_type = '兑换券'
 GROUP BY  store_name
;
SELECT
 product_name
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260615'   and template_type = '兑换券'
 GROUP BY  product_name
;
---
SELECT
 store_name,product_name,product_id
 FROM alg_prd.ads_mbr_marketing_dy_product_info_alg_df
 WHERE ds = '20260615'
  and template_type = '兑换券'
  AND  store_name ='北京一百店'
   GROUP BY  store_name,product_name,product_id
;