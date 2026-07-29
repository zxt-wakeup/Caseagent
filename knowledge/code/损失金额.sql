--odps sql 
--********************************************************************--
--创建时间:2026-05-26 15:23:36
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH daily_shop_consume AS (
  SELECT
    r.ds,
    SUBSTR(r.ds, 1, 6) AS consume_ms,
    r.shop_id,
    r.shop_code,
    r.shop_name,
    r.material_code,
    r.material_name,
    r.material_unit,
    r.material_unit_code,
    SUM(ABS(r.change_amount)) AS consume_qty
  FROM udi.src_chain_scm_material_change_record_hi r
  WHERE r.ds BETWEEN '20260518' AND '20260524'
    AND r.material_code = '1000538'
    AND r.change_type_name LIKE '%领用_员工餐%'
    AND r.shop_id IN (
        '49E73CB00FC64452000163E32A49200E',  -- 一百店
        '683D24F9C82DB5DB000163E32A492010',  -- 新四十三店
	--   'C133532EFC000000A60000000016E000',  -- 北京十一店
	--   '6C48433B70A98302000163E32A492048',  -- 北京新八十六店
        'C133527B74000000A60000000016E000'   -- 二十二店
        -- '6A6E7A27CCF8A7BE000163E32A49206E',  -- 北京一百三十六店
        -- 'C1335267BC000000A60000000016E000',  -- 北京二十六店
        -- '45E66B47D4F7EC3C000163E06011D03D',  -- 北京八十二店
        -- '4270A558C4C80CB1000163E06628F016',  -- 北京七十二店
        -- '4A0622D666C64452000163E32A492022'   -- 北京九十九店
    )
  GROUP BY
    r.ds,
    SUBSTR(r.ds, 1, 6),
    r.shop_id,
    r.shop_code,
    r.shop_name,
    r.material_code,
    r.material_name,
    r.material_unit,
    r.material_unit_code
),

price AS (
  SELECT
    material_code,
    city_name,
    ms,
    city_avg_price
  FROM uds.ads_fin_materials_average_price_mi
  WHERE ms BETWEEN TO_CHAR(DATEADD(TO_DATE('20260501', 'yyyymmdd'), -1, 'mm'), 'yyyymm')
               AND TO_CHAR(DATEADD(TO_DATE('20260521', 'yyyymmdd'), -1, 'mm'), 'yyyymm')
    AND material_code = '1000538'
    AND city_name = '北京市'
),

daily_shop_amount AS (
  SELECT
    c.ds,
    c.consume_ms,
    p.ms AS price_ms,
    c.shop_id,
    c.shop_code,
    c.shop_name,
    c.material_code,
    c.material_name,
    c.material_unit,
    c.material_unit_code,
    c.consume_qty,
    p.city_avg_price,
    c.consume_qty * p.city_avg_price AS consume_amount
  FROM daily_shop_consume c
  LEFT JOIN price p
    ON c.material_code = p.material_code
   AND p.ms = TO_CHAR( DATEADD(TO_DATE(CONCAT(c.consume_ms, '01'), 'yyyymmdd'), -1, 'mm'), 'yyyymm')
),

total_stat AS (
  SELECT
    CONCAT('20260518', '-', '20260524') AS date_range,
    material_code,
    material_name,
    material_unit,
    material_unit_code,
    SUM(consume_qty) AS total_consume_qty,
    SUM(consume_amount) AS total_consume_amount,
    COUNT(DISTINCT ds) AS consume_days,
    COUNT(DISTINCT shop_id) AS shop_cnt
  FROM daily_shop_amount
  GROUP BY
    material_code,
    material_name,
    material_unit,
    material_unit_code
)

SELECT
  date_range,
  material_code,
  material_name,
  material_unit,
  material_unit_code,
  total_consume_qty,
  total_consume_amount,
  consume_days,
  shop_cnt,
  CASE
    WHEN consume_days > 0 AND shop_cnt > 0
      THEN total_consume_amount / consume_days / shop_cnt
    ELSE 0
  END AS avg_consume_amount_per_shop_per_day
FROM total_stat
;





select * from argo_2.ads_algo_material_recommend_check_df
where ds = 2026052511
and store_name  = "北京八十三店"
;

select * from 
argo_2.ads_gyl_real_order_num_item_hi
where ds = 20260527
and hh = 10
and store_name = "北京八十三店"

;


select * from argo_2.dwd_strategy_inputdata_merge_hf
WHERE ds = 2026052511
and shop_name  = "北京八十三店"
and material_code = '3004564'
;


SELECT *
FROM argo_2.ads_check_strategy_log_di
WHERE ds = '2026052511'
  AND store_name = '北京八十三店'
  AND material_code IN ('3002557','3001915','3002927','3004564','3004565')
  ;


  SELECT
  store_code,
  shopid,
  shopname,
  material_name,
  material_code,
  recommendnum,
  recommendunit,
  recommendunitcode,
  turnunitcode,
  turnunitname,
  sourcecode,
  unitdenominator,
  unitmolecule,
  orderdate,
  currentdate,
  version,
  calc_log,
  err_log,
  status,
  business_type,
  ds
 FROM argo_2.dwd_material_recommend_num_di
 WHERE ds = '2026052511'
  AND shopname = '北京八十三店'
  AND material_code IN ('3002557','3001915','3002927','3004564','3004565')