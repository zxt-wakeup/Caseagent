
create table cym_0703 AS 
SELECT ds,store_name,dish_code,dish_unicode,dish_name,channel,item_spec
      ,SUM(sale_quantity) "销售量"
      ,SUM(actaul_amount) "实收金额"
FROM alg_prd.dwd_takeaway_dish_sale_di
WHERE ds like '%202506%'
  AND store_name in ('郑州新一店','郑州二十三店','郑州二十四店','郑州二十五店','郑州三十四店')
GROUP BY ds,store_name,dish_code,dish_unicode,dish_name,channel,item_spec
;