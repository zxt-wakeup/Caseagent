--odps sql 
--********************************************************************--
--创建时间:2023-07-03 16:10:34
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
 

CREATE TABLE IF NOT EXISTS uat.ly_0703 (
	id                      STRING COMMENT '',
    corp_code               STRING COMMENT '',
    customer_code           STRING COMMENT '',
    order_code              STRING COMMENT '',
    sku_code                STRING COMMENT '',
    sku_name                STRING COMMENT '',
    sap_code                STRING COMMENT '',
    unit_code               STRING COMMENT '',
    unit_name               STRING COMMENT '',
    quantity                STRING COMMENT '',
    price                   STRING COMMENT '',
    batch_number            STRING COMMENT '',
    in_order_id             STRING COMMENT '',
    in_stock_price          STRING COMMENT '',
    creator                 STRING COMMENT '',
    create_time             STRING COMMENT '',
    last_modifier           STRING COMMENT '',
    last_modify_time        STRING COMMENT '',
    write_off_id            STRING COMMENT '',
    conversion_unit_code    STRING COMMENT '',
    conversion_unit_name    STRING COMMENT '',
    conversion_quantity     STRING COMMENT '',
    conversion_price        STRING COMMENT '',
    tag                     STRING COMMENT '',
    tenant_code             STRING COMMENT '',
    instance_code           STRING COMMENT '',
    standard_desc           STRING COMMENT ''
)
STORED AS ALIORC ;

--物料、领用次数、领用数量

SELECT sap_code AS "物料编码"
      ,MAX(sku_name) AS "物料名称"
      ,COUNT(DISTINCT id) AS "领用次数"
      ,ROUND(SUM(quantity),2) AS "领用数量"
FROM uat.ly_0703
WHERE id <> 'id'
GROUP BY sap_code
;