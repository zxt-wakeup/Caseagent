--odps sql 
--********************************************************************--
--创建时间:2023-02-03 16:48:36
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

drop table alg_prd_dev.src_pos_pro_dish_list_detail_cptj_hi;
drop table alg_prd.src_pos_pro_dish_list_detail_cptj_hi;

CREATE TABLE IF NOT EXISTS alg_prd.src_pos_pro_dish_list_detail_cptj_hi_test(
	id STRING,
	shop_id STRING COMMENT '门店ID',
	company_id STRING COMMENT '商户ID',
	table_bill_id STRING COMMENT '菜单编号',
	dish_id STRING COMMENT '菜品ID（此处为菜品ID，不是菜品关联ID）',
	dish_name STRING COMMENT '菜品名称',
	dish_price DECIMAL(38,
	18
) 
COMMENT '菜品单价',
	member_price DECIMAL(38,
	18
) 
COMMENT '会员价',
	cost_price DECIMAL(38,
	18
) 
COMMENT '实际成本价格',
	unit STRING COMMENT '菜品单位',
	quantity BIGINT COMMENT '数量',
	actual_price DECIMAL(38,
	18
) 
COMMENT '实际价格',
	dish_status STRING COMMENT '菜品状态: 原菜品详细状态',
	dish_abnormal_status STRING COMMENT '[A]菜品异常状态:免单、折扣、奉送、退菜之一，互相覆盖，以最后为准',
	practice STRING COMMENT '菜品做法',
	remark STRING,
	order_time BIGINT COMMENT '点菜时间',
	oper_type STRING COMMENT '操作类型:只记录“加菜”、“转台”等操作类型（即只记录在菜单中新增菜品时的操作）',
	operator STRING COMMENT '操作人',
	served_quantity BIGINT COMMENT '已上数量',
	is_sync BIGINT COMMENT '是否已同步',
	dish_type BIGINT COMMENT '类型 ： 1-菜品 2-火锅 3-底料',
	standard_id STRING COMMENT '规格ID',
	dish_relate_id STRING COMMENT '菜品关联ID',
	dish_class_id STRING COMMENT '菜品分类ID',
	service_charge_money DECIMAL(38,
	18
) 
COMMENT '服务费分摊金额',
	parent_id STRING COMMENT '套餐和明细；锅底和底料关系；',
	deliver_id STRING COMMENT '上菜员',
	cook_id STRING COMMENT '厨师',
	waiter_id STRING COMMENT '服务员',
	dish_standard_id STRING,
	ts BIGINT,
	dr STRING,
	member_id STRING,
	dish_discount_money DECIMAL(38,
	18),
	avg_bill_discount_money DECIMAL(38,
	18),
	ignore_money DECIMAL(38,
	18
) 
COMMENT '自动抹零分摊金额',
	gift_card_money DECIMAL(38,
	18
) 
COMMENT '赠卡金额',
	is_print STRING,
	user_picture_url STRING,
	customer_id STRING,
	customer_name STRING,
	dish_status_phone STRING,
	temp_1 STRING,
	temp_2 STRING,
	temp_3 STRING,
	temp_4 STRING,
	temp_5 STRING,
	temp_6 STRING,
	temp_7 STRING,
	temp_8 STRING,
	temp_9 STRING,
	temp_10 STRING,
	gmttime DATETIME,
	gmttime2 DATETIME,
	gmttime3 DATETIME
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜单明细表') 
LIFECYCLE 36500;