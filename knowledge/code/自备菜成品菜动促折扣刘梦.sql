SELECT shop_name,discount
FROM scm_promotion_config
WHERE del_tag = 0
	-- AND replace(substr(create_time,1,10),'-','') >= 20230901
GROUP BY shop_name,discount;


SELECT activity_name,join_shop_name,discount
FROM udi.src_ikms_promotion_activity_df
WHERE ds = 20230904
  AND enable='Y' 
  AND del_flag=0
;