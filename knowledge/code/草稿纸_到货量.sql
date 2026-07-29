SELECT
    material_code, --物料名称
    store_name, -- 门店名称
  real_inventory --实时库存
 FROM alg_prd_dev.ads_check_strategy_log_di
 WHERE ds = '2025061314' and store_name = '佛山七店' and material_code='1013256';

 --
 SELECT column_name,column_comment
FROM information_schema.columns
WHERE table_schema = 'alg_prd_dev' and table_name = 'ads_check_strategy_log_di';

--
SELECT column_name, column_comment FROM information_schema.columns 
WHERE table_schema = 'alg_prd_dev' AND table_name = 'ads_check_strategy_log_di' 
AND (column_comment LIKE '%物料%' OR column_comment LIKE '%分类%' OR column_name LIKE '%category%'
 OR column_name LIKE '%class%');

 --
 SELECT column_name, column_comment 
 FROM information_schema.columns WHERE table_schema = 'alg_prd_dev' AND table_name = 'ads_check_strategy_log_di';