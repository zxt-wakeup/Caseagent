--odps sql 
--********************************************************************--
--创建时间:2023-06-30 18:14:16
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

日期	门店名称	营业时间	菜品一级分类	菜品二级分类	菜品名称	推荐备菜数量	实际销售数量	发起动促数量	成功动促数量
6月5日 和 6月16日

SELECT *
FROM uat.cym_0704
;

DROP TABLE uat.cym_0704;
create table uat.cym_0704 AS 
WITH dc AS (SELECT store_code,dish_unicode,ds,SUM(inventory) AS inventory
                FROM edw_prd.dwd_trd_order_task_di
                WHERE ds IN ('20230605','20230616')
                GROUP BY store_code,dish_unicode,ds)
,dccg AS (SELECT a.store_code,a.dish_unicode,a.ds,SUM(b.quantity) AS qty
           FROM edw_prd.dwd_trd_order_task_di AS a
           JOIN edw_prd.dwd_trd_order_di AS b
             ON a.order_dish_id = b.order_dish_id
            AND a.store_code = b.store_code
            AND a.ds = b.ds
            AND b.ds IN ('20230605','20230616')
           WHERE a.ds IN ('20230605','20230616')
           GROUP BY a.store_code,a.dish_unicode,a.ds)
,dh AS (SELECT store_code,dish_code,MAX(dish_name) AS dish_name,dish_unicode
              ,dish_type_parent_code,MAX(dish_type_parent_name) AS dish_type_parent_name
        FROM cmdm.dim_itm_dish
        WHERE ds IN ('20230605','20230616')
        GROUP BY store_code,dish_code,dish_unicode,dish_type_parent_code
        )
SELECT a.ds AS "业务日期"
      ,a.store_code AS "门店编码"
      ,st.store_name AS "门店名称"
      ,dh.dish_type_parent_code AS "菜品一级分类编码"
      ,dh.dish_type_parent_name AS "菜品一级分类名称"
      ,a.dish_type_children_code AS "菜品二级分类编码"
      ,a.dish_type_children_name AS "菜品二级分类名称"
      ,a.dish_unicode AS "菜品唯一编码"
      ,dh.dish_name AS "菜品名称"
      ,a.forecast_qty AS "推荐备菜数量"
      ,a.real_qty     AS "实际销售数量"
      ,dc.inventory AS "发起动促数量"
      ,dccg.qty AS "成功动促数量"
FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
LEFT JOIN dc
       ON a.store_code = dc.store_code
      AND a.dish_unicode = dc.dish_unicode
      AND a.ds = dc.ds
LEFT JOIN dccg
       ON a.store_code = dccg.store_code
      AND a.dish_unicode = dccg.dish_unicode
      AND a.ds = dccg.ds
      AND dccg.qty < a.real_qty
LEFT JOIN dh
       ON a.store_code = dh.store_code
      AND a.dish_unicode = dh.dish_unicode
LEFT JOIN cmdm.dim_pub_store_basic_lite AS st
       ON a.store_code = st.store_code
      AND st.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
WHERE a.ds IN ('20230605','20230616')
  AND model = 'final'
  AND dh.dish_type_parent_code IS NOT NULL
;

SELECT COUNT(1),COUNT(DISTINCT order_dish_id)
FROM edw_prd.dwd_trd_order_task_di
WHERE ds = 20230702
;