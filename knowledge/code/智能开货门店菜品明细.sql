
---12月份菜品在售信息
create table st_dish_code AS 
WITH tb AS (
    SELECT  store_code, store_name,实际沽清是否剔除
    FROM    (
                SELECT  store_code, store_name, pos_store_id
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) a
    JOIN    (
                SELECT  门店名称,实际沽清是否剔除
                FROM    gyl_store a
                WHERE   实际沽清是否剔除 IN ('否','仅剔除果蔬')
            ) b
    ON      a.store_name = b.门店名称
)
,st AS (    
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb AS b
  ON a.store_code = b.store_code
WHERE ds like '202512%'
AND dish_type_parent_name not in ('小份菜','省心拼盘')
AND is_sale = 'Y'
AND is_delete = 'N'
AND a.dish_code not in (select dish_code from dish_code_0306 where 是否剔除 = '是')
AND 实际沽清是否剔除 = '否'
GROUP BY a.ds,a.store_name,a.dish_code
UNION
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb AS b
  ON a.store_code = b.store_code
WHERE ds like '202512%'
AND dish_type_parent_name not in ('小份菜','省心拼盘')
--AND dish_type_children_name NOT LIKE '%鲜切%'
--AND dish_type_children_name NOT IN ('蔬菜类','菌菇类','鲜榨果汁','鲜品特选','鲜活海鲜','鲜蔬季','河/海鲜类')
AND is_sale = 'Y'
AND is_delete = 'N'
AND a.dish_code not in (select dish_code from dish_code_0306 where 是否剔除 IN ('是','果蔬'))
AND 实际沽清是否剔除 = '仅剔除果蔬'
GROUP BY a.ds,a.store_name,a.dish_code
)
SELECT *
FROM st AS a
;

--按照门店日期汇总当日可售卖菜品数量
CREATE TABLE st_store_name_0306 AS 
SELECT a.ds,a.store_name,COUNT(DISTINCT a.dish_code) AS dish_cnt
FROM st_dish_code AS a
group by a.ds,a.store_name
;
--按门店汇总当月售卖日期及可售卖菜品数量
select store_name,COUNT(DISTINCT ds),SUM(dish_cnt)
from st_store_name_0306
;
--中台化门店
---2月份菜品在售信息
create table st_dish_code_10 AS 
WITH tb AS (
    SELECT  store_code, store_name
    FROM    (
                SELECT  store_code, store_name, pos_store_id
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) a
    -- JOIN    (
    --             SELECT  门店名称,实际沽清是否剔除
    --             FROM    gyl_store a
    --             WHERE   实际沽清是否剔除 IN ('否','仅剔除果蔬')
    --         ) b
    -- ON      a.store_name = b.门店名称
    WHERE store_name  in  ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    ,'北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十三店')
)
,st AS (    
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb AS b
  ON a.store_code = b.store_code
WHERE ds >= 20260305
AND ds <= 20260311
AND is_sale = 'Y'
AND is_delete = 'N'
GROUP BY a.ds,a.store_name,a.dish_code
UNION
SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
    ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
    ,MAX(a.dish_type_children_name) AS dish_type_children_name
FROM cmdm.dim_itm_dish AS a
JOIN tb AS b
  ON a.store_code = b.store_code
WHERE ds >= 20260305
AND ds <= 20260311
--AND dish_type_children_name NOT LIKE '%鲜切%'
--AND dish_type_children_name NOT IN ('蔬菜类','菌菇类','鲜榨果汁','鲜品特选','鲜活海鲜','鲜蔬季','河/海鲜类')
AND is_sale = 'Y'
AND is_delete = 'N'
-- AND a.dish_code not in (select dish_code from dish_code_0306 where 是否剔除 IN ('是','果蔬'))
-- AND 实际沽清是否剔除 = '仅剔除果蔬'
GROUP BY a.ds,a.store_name,a.dish_code
)
SELECT *
FROM st AS a
;

--按照门店日期汇总当日可售卖菜品数量
CREATE TABLE st_store_name_0306 AS 
SELECT a.ds,a.store_name,COUNT(DISTINCT a.dish_code) AS dish_cnt
FROM st_dish_code_02 AS a
group by a.ds,a.store_name
;
--按门店汇总当月售卖日期及可售卖菜品数量
select store_name,COUNT(DISTINCT ds),SUM(dish_cnt)
from st_store_name_0306


dish_type_parent_name not in ('小份菜','省心拼盘')
dish_type_children_name NOT LIKE '%鲜切%'
dish_type_children_name NOT IN ('蔬菜类','菌菇类','鲜榨果汁','鲜品特选','鲜活海鲜','鲜蔬季','河/海鲜类')


							

CREATE TABLE IF NOT EXISTS gyl_store(
	 门店名称 STRING COMMENT '门店名称',
	 大区 STRING COMMENT '大区',
	 物流 STRING COMMENT '物流',
	 试点品类1 STRING COMMENT '试点品类1',
	 试点品类2 STRING COMMENT '试点品类2',
	 试点品类3 STRING COMMENT '试点品类3',
	 试点品类4 STRING COMMENT '试点品类4',
	 试点品类5 STRING COMMENT '试点品类5',
	 试点品类6 STRING COMMENT '试点品类6',
	 状态 STRING COMMENT '状态',
	 原门店名称 STRING COMMENT '原门店名称',
	 备注 STRING COMMENT '备注',
	 实际沽清是否剔除 STRING COMMENT '实际沽清是否剔除'
) 
TBLPROPERTIES ('comment'='智能开货中台化收益评估');


CREATE TABLE IF NOT EXISTS dish_code_0306(
	 dish_code STRING COMMENT 'dish_code',
	 菜品名称 STRING COMMENT '菜品名称',
	 菜品大类 STRING COMMENT '菜品大类',
	 菜品小类 STRING COMMENT '菜品小类',
	 是否剔除 STRING COMMENT '是否剔除'
) 
TBLPROPERTIES ('comment'='菜品是否剔除');



SELECT * FROM gyl_store;


---自动化率
WITH tb AS (
    SELECT
  adb_time AS 开货日期,
  area AS 区域名称,
  parent_category_id AS 品类编码,
  parent_category_name AS 品类名称,
  sales_warning.store_code AS 门店编码,
  store_name AS 门店名称,
  sales_warning.material_code AS 物料编码,
  material_name AS 物料名称,
  material_qty AS 物料预测销量,
  mat_qty AS 物料实际销量,
  dish_for_qty AS 菜品预测销量,
  dish_real_qty AS 菜品实际销量,
  ql_qty AS 销售物料数量,
  gq_qty AS 沽清物料数量,
  top2 AS 连续2天高估店品,
  low2 AS 连续2天低估店品,
  algo_yy AS 运营采纳量,
  algo_st AS 门店采纳量,
  yy_st AS 门店采纳运营,
  zs - yy_st AS 门店修改量,
  zs AS 推荐量,
  CASE WHEN store_name = '北京新四十三店' AND adb_time <'20251229' 
        OR store_name = '北京六十一店'   AND adb_time < '20260114' 
        OR store_name = '深圳十五店'     AND adb_time < '20260124' 
        OR store_name = '深圳二十六店'   AND adb_time < '20260205' 
        OR store_name = '深圳十九店'     AND adb_time < '20260121' 
        OR store_name = '深圳六十二店'   AND adb_time < '20260205' 
        OR store_name = '深圳三十六店'   AND adb_time < '20260125' 
        OR store_name = '深圳三十八店'   AND adb_time < '20260129' 
        OR store_name = '深圳五店'       AND adb_time < '20260203'          
        THEN '接管前'
        ELSE '接管后'
    END AS 时期
 FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS sales_warning
WHERE ds >= 20251201
  AND store_name IN ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店')
  AND  (
      CASE 
      WHEN store_name = '北京新四十三店'
      THEN 
        adb_time >= TO_CHAR(DATEADD(TO_DATE('20251229','yyyymmdd'),-30,'dd'),'yyyymmdd') 
        AND adb_time <= 20260305
      WHEN store_name = '北京六十一店'
      THEN 
        adb_time >= TO_CHAR(DATEADD(TO_DATE('20260114','yyyymmdd'),-30,'dd'),'yyyymmdd') 
      AND adb_time <= 20260305
      WHEN store_name = '深圳十五店'   THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260124','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳二十六店' THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260205','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳十九店'   THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260121','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳六十二店' THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260205','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳三十六店' THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260125','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳三十八店' THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260129','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳五店'     THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260203','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
ELSE adb_time > 0
      END
     
  )
)
--按时期
SELECT 时期,门店名称,SUM(门店采纳运营)/SUM(推荐量) AS 门店采纳率
FROM tb  
WHERE  品类名称 IN ('保鲜','冷冻','常温','手作饮品类','杂货','果蔬','火锅底料','酒水')
GROUP BY 时期,门店名称
;


--分品类
SELECT 时期,门店名称,SUM(门店采纳运营)/SUM(推荐量) AS 门店采纳率
FROM tb  
WHERE  品类名称 IN ('保鲜','冷冻','常温','手作饮品类','杂货','果蔬','火锅底料','酒水')
GROUP BY 时期,门店名称




--分品类
SELECT 开货日期,门店名称,品类名称,SUM(门店采纳运营)/SUM(推荐量) AS 门店采纳率
      ,CASE 
        WHEN 门店名称 = '北京新四十三店' AND 开货日期 < '20251229' 
          OR 门店名称 = '北京六十一店'   AND 开货日期 < '20260114' 
          OR 门店名称 = '深圳十五店'     AND 开货日期 < '20260124' 
          OR 门店名称 = '深圳二十六店'   AND 开货日期 < '20260205' 
          OR 门店名称 = '深圳十九店'     AND 开货日期 < '20260121' 
          OR 门店名称 = '深圳六十二店'   AND 开货日期 < '20260205' 
          OR 门店名称 = '深圳三十六店'   AND 开货日期 < '20260125' 
          OR 门店名称 = '深圳三十八店'   AND 开货日期 < '20260129' 
          OR 门店名称 = '深圳五店'       AND 开货日期 < '20260203'          
        THEN '接管前'
        ELSE '接管后'
        END AS 时期
FROM tb  
WHERE  品类名称 IN ('保鲜','冷冻','常温','手作饮品类','杂货','果蔬','火锅底料','酒水')
GROUP BY 开货日期,门店名称,品类名称

--按门店

---自动化率
WITH tb AS (
    SELECT
  adb_time AS 开货日期,
  area AS 区域名称,
  parent_category_id AS 品类编码,
  parent_category_name AS 品类名称,
  sales_warning.store_code AS 门店编码,
  store_name AS 门店名称,
  sales_warning.material_code AS 物料编码,
  material_name AS 物料名称,
  material_qty AS 物料预测销量,
  mat_qty AS 物料实际销量,
  dish_for_qty AS 菜品预测销量,
  dish_real_qty AS 菜品实际销量,
  ql_qty AS 销售物料数量,
  gq_qty AS 沽清物料数量,
  top2 AS 连续2天高估店品,
  low2 AS 连续2天低估店品,
  algo_yy AS 运营采纳量,
  algo_st AS 门店采纳量,
  yy_st AS 门店采纳运营,
  zs - yy_st AS 门店修改量,
  zs AS 推荐量,
  CASE WHEN store_name = '北京新四十三店' AND adb_time <'20251229' 
        OR store_name = '北京六十一店'   AND adb_time < '20260114' 
        OR store_name = '深圳十五店'     AND adb_time < '20260124' 
        OR store_name = '深圳二十六店'   AND adb_time < '20260205' 
        OR store_name = '深圳十九店'     AND adb_time < '20260121' 
        OR store_name = '深圳六十二店'   AND adb_time < '20260205' 
        OR store_name = '深圳三十六店'   AND adb_time < '20260125' 
        OR store_name = '深圳三十八店'   AND adb_time < '20260129' 
        OR store_name = '深圳五店'       AND adb_time < '20260203'          
        THEN '接管前'
        ELSE '接管后'
    END AS 时期
 FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS sales_warning
WHERE ds >= 20251201
  AND store_name IN ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店')
  AND  (
      CASE 
      WHEN store_name = '北京新四十三店'
      THEN 
        adb_time >= TO_CHAR(DATEADD(TO_DATE('20251229','yyyymmdd'),-30,'dd'),'yyyymmdd') 
        AND adb_time <= 20260305
      WHEN store_name = '北京六十一店'
      THEN 
        adb_time >= TO_CHAR(DATEADD(TO_DATE('20260114','yyyymmdd'),-30,'dd'),'yyyymmdd') 
      AND adb_time <= 20260305
      WHEN store_name = '深圳十五店'   THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260124','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳二十六店' THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260205','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳十九店'   THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260121','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳六十二店' THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260205','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳三十六店' THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260125','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳三十八店' THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260129','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
        WHEN store_name = '深圳五店'     THEN adb_time >= TO_CHAR(DATEADD(TO_DATE('20260203','yyyymmdd'),-30,'dd'),'yyyymmdd') AND adb_time <= 20260305
ELSE adb_time > 0
      END
     
  )
)
--按门店
SELECT 开货日期,门店名称,SUM(门店采纳运营)/SUM(推荐量) AS 门店采纳率
      ,CASE 
        WHEN 门店名称 = '北京新四十三店' AND 开货日期 < '20251229' 
          OR 门店名称 = '北京六十一店'   AND 开货日期 < '20260114' 
          OR 门店名称 = '深圳十五店'     AND 开货日期 < '20260124' 
          OR 门店名称 = '深圳二十六店'   AND 开货日期 < '20260205' 
          OR 门店名称 = '深圳十九店'     AND 开货日期 < '20260121' 
          OR 门店名称 = '深圳六十二店'   AND 开货日期 < '20260205' 
          OR 门店名称 = '深圳三十六店'   AND 开货日期 < '20260125' 
          OR 门店名称 = '深圳三十八店'   AND 开货日期 < '20260129' 
          OR 门店名称 = '深圳五店'       AND 开货日期 < '20260203'          
        THEN '接管前'
        ELSE '接管后'
        END AS 时期
FROM tb  
WHERE  品类名称 IN ('保鲜','冷冻','常温','手作饮品类','杂货','果蔬','火锅底料','酒水')
GROUP BY 开货日期,门店名称
;


----近一周数据

---自动化率
WITH tb AS (
    SELECT
  adb_time AS 开货日期,
  area AS 区域名称,
  parent_category_id AS 品类编码,
  parent_category_name AS 品类名称,
  sales_warning.store_code AS 门店编码,
  store_name AS 门店名称,
  sales_warning.material_code AS 物料编码,
  material_name AS 物料名称,
  material_qty AS 物料预测销量,
  mat_qty AS 物料实际销量,
  dish_for_qty AS 菜品预测销量,
  dish_real_qty AS 菜品实际销量,
  ql_qty AS 销售物料数量,
  gq_qty AS 沽清物料数量,
  top2 AS 连续2天高估店品,
  low2 AS 连续2天低估店品,
  algo_yy AS 运营采纳量,
  algo_st AS 门店采纳量,
  yy_st AS 门店采纳运营,
  zs - yy_st AS 门店修改量,
  zs AS 推荐量,
  CASE WHEN store_name = '北京新四十三店' AND adb_time <'20251229' 
        OR store_name = '北京六十一店'   AND adb_time < '20260114' 
        OR store_name = '深圳十五店'     AND adb_time < '20260124' 
        OR store_name = '深圳二十六店'   AND adb_time < '20260205' 
        OR store_name = '深圳十九店'     AND adb_time < '20260121' 
        OR store_name = '深圳六十二店'   AND adb_time < '20260205' 
        OR store_name = '深圳三十六店'   AND adb_time < '20260125' 
        OR store_name = '深圳三十八店'   AND adb_time < '20260129' 
        OR store_name = '深圳五店'       AND adb_time < '20260203'          
        THEN '接管前'
        ELSE '接管后'
    END AS 时期
 FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS sales_warning
WHERE ds >= 20251201
  AND store_name IN ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店')
  AND  adb_time >= 20260225
)
--按门店
SELECT 门店名称,SUM(门店采纳运营)/SUM(推荐量) AS 门店采纳率
FROM tb  
WHERE  品类名称 IN ('保鲜','冷冻','常温','手作饮品类','杂货','果蔬','火锅底料','酒水')
GROUP BY 门店名称
;




