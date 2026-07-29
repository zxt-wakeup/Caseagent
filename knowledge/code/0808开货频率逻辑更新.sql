--数据源
--url: jdbc:mysql://t4ptuv8y87azk.oceanbase.aliyuncs.com:3306/test_seal_stock
--    username: test_seal_stock
--    password: test_seal_stock@2023

--表
--老表： scm_open_cycle_configuration
--新表： scm_open_new_cycle_configuration
--逻辑加工表： scm_open_new_cycle_configuration_dwd

--shop_id 门店id
--material_code 物料编码
--parent_category_id 自建一级分类id
--config_type 0:门店-物料； 1:门店； 2:门店-分类
SELECT *
FROM cmdm.dim_itm_dish 
WHERE ds = 20230809
  AND dish_code = '90000163'
;

SELECT /*+ QUERY_TIMEOUT(500000000) */ 
       pos_store_id
      ,x.shop_name
      ,x.material_code
      ,z.material_name
      ,IF(category_id is null,9999,category_id) AS category_id
      ,x.category_name
      ,x.parent_category_id
      ,x.parent_category_name
      ,z.material_base_unit_code
      ,w.unit_name AS material_base_unit_name
      ,stock_days 
      FROM (select a.shop_id AS pos_store_id
                  ,a.shop_name
                  ,a.material_code
                  ,b.category_id
                  ,b.category_name
                  ,b.parent_category_id
                  ,b.parent_category_name
                  ,a.stock_days 
                  from "+table1+" a 
                left join "+table2+" b 
                     ON a.material_code = b.material_code 
                where a.deleted = 0 
                union 
                select c.shop_id 
                      ,c.shop_name
                      ,d.material_code
                      ,c.category_id
                      ,d.category_name
                      ,d.parent_category_id
                      ,d.parent_category_name
                      ,c.stock_days 
                from "+table3+" c 
                inner join "+table2+" d 
                      on c.category_id = d.category_id 
                where c.deleted = 0 and c.type = 0
            ) X 
        INNER JOIN (select * from scm_open_cycle_configuration where dr = 'N') q 
                ON x.pos_store_id = q.shop_id 
               AND x.material_code = q.material_code 
            left join "+table4+" Z 
                   on x.material_code = z.material_code 
            left join "+table5+" w 
                   on z.material_base_unit_code = w.unit_code 
         WHERE NOT EXISTS (SELECT 1 FROM "+table1+" Y 
                            WHERE x.pos_store_id = y.shop_id 
                            AND x.material_code = y.material_code 
                            AND y.black_list_status = 1 
                            and y.deleted = 0)  
        group by pos_store_id,x.shop_name,x.material_code,z.material_name,category_id,x.category_name,x.parent_category_id,x.parent_category_name,z.material_base_unit_code,w.unit_name,stock_days



----inputOrderFreqConf 模块
select shop_id AS pos_store_id
      ,material_code
      ,cycle_type
      ,time_interval
      ,no_open_date_type
      ,no_open_date 
from "+table+" 
WHERE  dr = 'N'
;


CREATE TABLE IF NOT EXISTS alg_prd_dev.src_jxc_scm_open_new_cycle_configuration_df(
	id BIGINT COMMENT '主键',
	shop_id STRING COMMENT '门店id',
	shop_name STRING COMMENT '门店名称',
	material_code STRING COMMENT '物料编码',
	material_name STRING COMMENT '物料名称',
	parent_category_id STRING COMMENT '自建一级分类id',
	parent_category_name STRING COMMENT '自建一级分类名称',
	config_type BIGINT COMMENT '0:门店-物料； 1:门店； 2:门店-分类',
	cycle_type STRING COMMENT '周期类型（开货频率） 日:day 周:week 月:month',
	time_interval BIGINT COMMENT '间隔',
	cycle STRING COMMENT '周期 （周一、周三等或者1日、3日等）',
	no_open_date_type BIGINT COMMENT '不开货日期类型 1：重复日期 2：固定日期',
	no_open_date STRING COMMENT '不开货日期 （重复日期或者固定时间段）',
	open_goods_status BIGINT COMMENT '门店是否可开货,1:可开货，0:不可开货',
	dr STRING COMMENT '删除标识  N:正常  Y:删除',
	creator STRING COMMENT '创建人',
	modifier STRING COMMENT '更新人',
	create_time DATETIME COMMENT '创建时间',
	modify_time DATETIME COMMENT '更新时间'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
LIFECYCLE 36500;


SELECT  /*+ QUERY_TIMEOUT(500000000) */ pos_store_id
        ,x.shop_name
        ,x.material_code
        ,z.material_name
        ,IF(category_id IS null,9999,category_id) AS category_id
        ,x.category_name
        ,x.parent_category_id
        ,x.parent_category_name
        ,z.material_base_unit_code
        ,w.unit_name AS material_base_unit_name
        ,stock_days
FROM    (
            SELECT  a.shop_id AS pos_store_id
                    ,a.shop_name
                    ,a.material_code
                    ,b.category_id
                    ,b.category_name
                    ,b.parent_category_id
                    ,b.parent_category_name
                    ,a.stock_days
            FROM    "+table1+" a
            LEFT JOIN "+table2+" b
            ON      a.material_code = b.material_code
            WHERE   a.deleted = 0
            UNION
            SELECT  c.shop_id
                    ,c.shop_name
                    ,d.material_code
                    ,c.category_id
                    ,d.category_name
                    ,d.parent_category_id
                    ,d.parent_category_name
                    ,c.stock_days
            FROM    "+table3+" c INNER
            JOIN    "+table2+" d
            ON      c.category_id = d.category_id
            WHERE   c.deleted = 0
            AND     c.type = 0
        ) X INNER
JOIN    (
            SELECT  *
            FROM    scm_open_cycle_configuration
            WHERE   dr = 'N'
        ) q
ON      x.pos_store_id = q.pos_store_id
AND     x.material_code = q.material_code
LEFT JOIN "+table4+" Z
ON      x.material_code = z.material_code
LEFT JOIN "+table5+" w
ON      z.material_base_unit_code = w.unit_code
WHERE NOT EXISTS (
                     SELECT  1
                     FROM    "+table1+" Y
                     WHERE   x.pos_store_id = y.shop_id
                     AND     x.material_code = y.material_code
                     AND     y.black_list_status = 1
                     AND     y.deleted = 0
                 ) 
GROUP BY pos_store_id
         ,x.shop_name
         ,x.material_code
         ,z.material_name
         ,category_id
         ,x.category_name
         ,x.parent_category_id
         ,x.parent_category_name
         ,z.material_base_unit_code
         ,w.unit_name
         ,stock_days
