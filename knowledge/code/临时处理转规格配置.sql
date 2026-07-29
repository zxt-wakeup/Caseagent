CREATE TABLE uat.spec_round_linshi(
	shop_name STRING,
	material_code STRING,
	round_unit_code STRING,
	round_safe STRING,
	round_threshold STRING
) 
TBLPROPERTIES ('comment'='转规格配置临时表') 
LIFECYCLE 36500;
truncate table uat.spec_round_linshi;
SELECT shop_name,material_code,MAX(round_unit_code) AS round_unit_code,MAX(round_safe) AS round_safe,MAX(round_threshold) AS round_threshold FROM uat.spec_round_linshi GROUP BY shop_name,material_code
