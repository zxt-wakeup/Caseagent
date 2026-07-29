--odps sql 
--********************************************************************--
--创建时间:2023-04-14 14:01:22
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--菜品编码，名称，菜品一级分类，菜品二级分类

SELECT dish_type_parent_code AS "菜品大类编码"
      ,MAX(dish_type_parent_name) AS "菜品大类名称"
      ,dish_type_children_code AS "菜品小类编码"
      ,MAX(dish_type_children_name) AS "菜品小类名称"
      ,dish_code AS "菜品统一编码"
      ,dish_unicode AS "菜品短编码"
      ,MAX(dish_name) AS "菜品名称"
FROM cmdm.dim_itm_dish AS a
WHERE a.is_sale = 'Y'
  AND a.is_delete = 'N'
  AND a.ds = '${bizdate}'
  AND a.store_code IN (SELECT store_code
                        FROM
                        cmdm.dim_pub_store_basic
                        WHERE
                        ds = '${bizdate}'
                        AND store_status_code = 0
                        AND country_name LIKE '%中国%'
                        --AND store_type='大陆'
                        )
GROUP BY dish_type_parent_code,dish_type_children_code,dish_code,dish_unicode
;
