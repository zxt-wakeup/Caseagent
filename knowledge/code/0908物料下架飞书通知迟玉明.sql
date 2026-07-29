--odps sql 
--********************************************************************--
--创建时间:2023-09-08 17:46:39
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

每天两次日清开货门店的物料下架状态
10:30
17:30

--物料下架状态
gyl_t_customer_product_rel --客户商品关系表
status <> '1'


scm_open_goods_shop_material --门店开货物料配置
scm_open_goods_shop_category --门店开货分类




scm_open_goods_shop_material --门店开货物料配置 src_jxc_scm_open_goods_shop_material_df

scm_material_category_rel  --物料分类表 src_jxc_scm_material_category_rel_df

scm_open_goods_shop_category  --门店开货分类 src_jxc_scm_open_goods_shop_category_df

scm_material_unit_conversion  --物料单位换算表 src_jxc_scm_material_unit_conversion_df

scm_unit  --单位码表 src_jxc_scm_unit_df



SELECT
/*+ QUERY_TIMEOUT(500000000) */
	x.pos_store_id,
	x.shop_name,
	x.material_code,
	z.material_name,
IF
	( category_id IS NULL, 9999, category_id ) AS category_id,
	x.category_name,
	x.parent_category_id,
	x.parent_category_name,
	z.material_base_unit_code,
	w.unit_name AS material_base_unit_name,
	stock_days 
FROM
	(
SELECT
	a.shop_id AS pos_store_id,
	a.shop_name,
	a.material_code,
	a.stock_days 
FROM
	scm_open_goods_shop_material a
WHERE
	a.deleted = 0 
UNION

SELECT
	c.shop_id,
	c.shop_name,
	d.material_code,
	c.stock_days 
FROM
	src_jxc_scm_open_goods_shop_category_df c
	INNER JOIN scm_material_category_rel d ON c.category_id = d.category_id 
WHERE
	c.deleted = 0 
	AND c.type = 0 
	) X
	INNER JOIN ( SELECT * FROM scm_open_new_cycle_configuration_dwd ) q ON x.pos_store_id = q.pos_store_id 
	AND x.material_code = q.material_code
	LEFT JOIN src_jxc_scm_material_unit_conversion_df Z ON x.material_code = z.material_code
	LEFT JOIN src_jxc_scm_unit_df w ON z.material_base_unit_code = w.unit_code 
WHERE
	NOT EXISTS (
SELECT
	1 
FROM
	scm_open_goods_shop_material Y 
WHERE
	x.pos_store_id = y.shop_id 
	AND x.material_code = y.material_code 
	AND y.black_list_status = 1 
	AND y.deleted = 0 
	) 
GROUP BY
	pos_store_id,
	x.shop_name,
	x.material_code,
	z.material_name,
	category_id,
	x.category_name,
	x.parent_category_id,
	x.parent_category_name,
	z.material_base_unit_code,
	w.unit_name,
	stock_days