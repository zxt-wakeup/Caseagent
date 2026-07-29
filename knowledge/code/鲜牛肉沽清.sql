--odps sql 
--********************************************************************--
--创建时间:2026-03-17 10:32:48
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as (
    SELECT store_name, city_name2, dish_name, dish_code, create_time
FROM (
    SELECT 
        store_name, 
        city_name2, 
        dish_name, 
        dish_code, 
        create_time,
        ROW_NUMBER() OVER (PARTITION BY store_name, dish_code ORDER BY create_time DESC) AS rn
    FROM uds.ads_itm_sell_out_increase_di
    WHERE ds >= 20260303
    and ds <= 20260316
    and store_name is not null
      AND dish_code IN (
          '90008488', '90008483', '90004338', '90007439', '90007440', 
          '90007441', '90007443', '90007444', '90007236', '90004294', 
          '90006683', '90001873', '90004661', '90008442', '90009271', 
          '90008487', '90008060', '90008544', '90008549', '90008550', 
          '90008547', '90008546', '90008545', '90008577', '90008576', 
          '90007424', '90008018', '90005933', '90007856', '90008953', 
          '90002014', '90002013', '90001866', '90007851', '90001872', 
          '90001871', '90006680', '90001874', '90006681', '90006682', 
          '90006841', '90006694', '90001870', '90001868', '70001216', 
          '90001875', '90005932', '90005520', '90007804', '90004292', 
          '90006679', '90004293', '90004496', '90006176', '90004875', 
          '90004499', '90004500', '90004795', '90004495', '90004497', 
          '90007409', '90009272', '90005387'
      )
) t
WHERE rn = 1
)
,tablehh as (
select store_name, city_name2, dish_name, dish_code, create_time,
REPLACE(SUBSTR(create_time,12,2),'-','') as create_hh
from table1
)
SELECT 
    create_hh, 
    COUNT(*) AS cnt,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM tablehh), 2) AS percentage
FROM tablehh
--WHERE city_name2 IN ('北京', '深圳')
GROUP BY create_hh
ORDER BY create_hh;
-- SELECT create_hh, COUNT(*) AS cnt
-- FROM tablehh
-- where city_name2 in ('北京','深圳')
-- GROUP BY create_hh
-- ORDER BY create_hh;



with table1 as (
SELECT
    store_name,
    store_code,
    city_name2,
    dish_name,
    dish_code,
    create_time,
    cancle_time
FROM (
    SELECT 
        store_name, 
        store_code,
        city_name2, 
        dish_name, 
        dish_code, 
        create_time,
        cancle_time,
        ROW_NUMBER() OVER (
            PARTITION BY store_name, dish_code
            ORDER BY create_time DESC
        ) AS rn
    FROM uds.ads_itm_sell_out_increase_di
    WHERE ds >= 20260303
    AND ds <= 20260314
      AND store_name IS NOT NULL
      AND dish_code IN (
          '90008488', '90008483', '90004338', '90007439', '90007440', 
          '90007441', '90007443', '90007444', '90007236', '90004294', 
          '90006683', '90001873', '90004661', '90008442', '90009271', 
          '90008487', '90008060', '90008544', '90008549', '90008550', 
          '90008547', '90008546', '90008545', '90008577', '90008576', 
          '90007424', '90008018', '90005933', '90007856', '90008953', 
          '90002014', '90002013', '90001866', '90007851', '90001872', 
          '90001871', '90006680', '90001874', '90006681', '90006682', 
          '90006841', '90006694', '90001870', '90001868', '70001216', 
          '90001875', '90005932', '90005520', '90007804', '90004292', 
          '90006679', '90004293', '90004496', '90006176', '90004875', 
          '90004499', '90004500', '90004795', '90004495', '90004497', 
          '90007409', '90009272', '90005387'
      )
) t
WHERE rn = 1
  AND (store_name LIKE '%北京%' OR store_name LIKE '%深圳%')
  AND TO_DATE(create_time, 'yyyy-mm-dd hh:mi:ss')
      < TO_DATE(CONCAT(SUBSTR(create_time, 1, 10), ' 22:00:00'), 'yyyy-mm-dd hh:mi:ss')
  AND TO_DATE(cancle_time, 'yyyy-mm-dd hh:mi:ss')
      >= TO_DATE(CONCAT(SUBSTR(create_time, 1, 10), ' 22:00:00'), 'yyyy-mm-dd hh:mi:ss')
)
,table2 as (
SELECT store_name,store_code, city_name2, dish_name, dish_code, create_time
FROM table1
WHERE SUBSTR(create_time, 12, 2) BETWEEN '08' AND '21'
)
,table_details as (
    select store_code,open_time,busi_table_cou
    from edw_prd.dwd_trd_pos_bill_di
    where --ds = MAX_PT('edw_prd.dwd_trd_pos_bill_di')
    ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
    and ds<='${bizdate}'
    and pay_status = 2
)
--沽清后 至22点门店桌数
,table3 as (
SELECT
    a.store_name,
    a.store_code,
    a.city_name2,
    a.dish_name,
    a.dish_code,
    a.create_time,
    COUNT(b.busi_table_cou) AS busi_table_cou_cnt
FROM table2 a
LEFT JOIN table_details b
    ON a.store_code = b.store_code
   AND TO_CHAR(TO_DATE(SUBSTR(b.open_time, 1, 19), 'yyyy-mm-dd hh:mi:ss'), 'yyyymmdd')
       = TO_CHAR(TO_DATE(SUBSTR(a.create_time, 1, 19), 'yyyy-mm-dd hh:mi:ss'), 'yyyymmdd')
   AND TO_DATE(SUBSTR(b.open_time, 1, 19), 'yyyy-mm-dd hh:mi:ss')
       >= TO_DATE(SUBSTR(a.create_time, 1, 19), 'yyyy-mm-dd hh:mi:ss')
   AND TO_DATE(SUBSTR(b.open_time, 1, 19), 'yyyy-mm-dd hh:mi:ss')
       <= TO_DATE(
            CONCAT(SUBSTR(a.create_time, 1, 10), ' 22:00:00'),
            'yyyy-mm-dd hh:mi:ss'
          )
GROUP BY
    a.store_name,
    a.store_code,
    a.city_name2,
    a.dish_name,
    a.dish_code,
    a.create_time
)
,

real_table as (
    select store_code,sum(real_qty) as real_qty,ds from alg_prd.ads_forecast_table_evaluation_di
where ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and ds<='${bizdate}'
and model = 'final'
and real_qty<> 0
GROUP BY store_code,ds,data_time
)



,sale_num as ( --店菜品的近15天销售明细数据
select a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','') as sale_date
from udi.ods_pos_rep_dish_sale_shop_df a
JOIN cmdm.dim_pub_store_basic AS st 
  ON a.shop_id = st.pos_store_id
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 left join (
     select * --dish_id,dish_unicode
     from cmdm.dim_itm_dish
     where ds=max_pt('cmdm.dim_itm_dish')
     ) b
     on a.dish_id = b.dish_id
     and a.standard_name =b.standard_name
where a.ds = 20260316
and REPLACE(SUBSTR(busi_date,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and REPLACE(SUBSTR(busi_date,1,10),'-','')<='${today}'
AND (a.shop_name LIKE '%北京%' OR a.shop_name LIKE '%深圳%')
      AND a.dish_code IN (
          '90008488', '90008483', '90004338', '90007439', '90007440', 
          '90007441', '90007443', '90007444', '90007236', '90004294', 
          '90006683', '90001873', '90004661', '90008442', '90009271', 
          '90008487', '90008060', '90008544', '90008549', '90008550', 
          '90008547', '90008546', '90008545', '90008577', '90008576', 
          '90007424', '90008018', '90005933', '90007856', '90008953', 
          '90002014', '90002013', '90001866', '90007851', '90001872', 
          '90001871', '90006680', '90001874', '90006681', '90006682', 
          '90006841', '90006694', '90001870', '90001868', '70001216', 
          '90001875', '90005932', '90005520', '90007804', '90004292', 
          '90006679', '90004293', '90004496', '90006176', '90004875', 
          '90004499', '90004500', '90004795', '90004495', '90004497', 
          '90007409', '90009272', '90005387'
      )
GROUP BY a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','') 
)
,table4 as (
select a.store_name,a.store_code, a.dish_name, a.dish_code,create_time, busi_table_cou_cnt,real_qty,c.sale_quantity,c.dish_unicode
from table3 a 
left join real_table b on a.store_code = b.store_code
and a.REPLACE(SUBSTR(create_time,1,10),'-','') =   b.ds
LEFT join sale_num c on a.store_code = c.store_code
and a.dish_code = c.dish_code
and a.REPLACE(SUBSTR(create_time,1,10),'-','') =  c.sale_date
)
,price as ( 
    SELECT
  shop_name,
  dish_code,
  dish_name,
  avg(dish_price) as dish_price,
  dish_unicode
 FROM udi.ods_pos_rep_dish_sale_shop_df
 WHERE ds = '20260316' 
 and REPLACE(SUBSTR(busi_date,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and REPLACE(SUBSTR(busi_date,1,10),'-','')<='${today}'
 GROUP BY shop_name,  dish_code,dish_name,
  dish_unicode
  )
,price1 as (
    select dish_code, avg(dish_price) as dish_price1 from price
    GROUP BY dish_code
)
  ,table5 as (
select store_name,
        store_code, 
        a.dish_name, 
        a.dish_code,
        a.dish_unicode,
        create_time 沽清时间,
        busi_table_cou_cnt  沽清后至当日22点的实际桌数,
        real_qty 全天实际桌数,
        nvl(dish_price,dish_price1)  菜品单价,
        sum(sale_quantity) 菜品当日销量,
        ceil(sum(sale_quantity/(real_qty-busi_table_cou_cnt) *real_qty - sale_quantity)) as 菜品损失量
from table4 a
left join price b 
on a.dish_code = b.dish_code
and a.dish_unicode = b.dish_unicode
and a.store_name = b.shop_name
left join price1 c on a.dish_code = c.dish_code
where sale_quantity is not null
and real_qty - busi_table_cou_cnt >10
GROUP BY store_name,
        store_code, 
        a.dish_name, 
        a.dish_code,
        a.dish_unicode,
        create_time,
        busi_table_cou_cnt,
        real_qty,nvl(dish_price,dish_price1)
  )
 INSERT OVERWRITE TABLE argo_2_dev.ads_beef_gq_df PARTITION(ds='${today14}')
select store_name,
        store_code, 
        dish_name, 
        dish_code,
        dish_unicode,
        沽清时间,
        沽清后至当日22点的实际桌数,
        全天实际桌数,
        菜品单价,
        菜品当日销量,
        菜品损失量 from table5;
,table6 as (
  select store_name,sum(门店损失价格) 门店损失价格 from (
select store_name,dish_name,
       dish_code,
        菜品损失量*菜品单价 门店损失价格
from table5
where 菜品单价 is not null
  )
  group by store_name
)

select city_name,sum(门店损失价格) from (
select a.store_name,门店损失价格,city_name from table6 a 
left join (
    select store_name,city_name from cmdm.dim_pub_store_basic
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
) b 
on a.store_name = b.store_name
)
group by city_name
;





CREATE TABLE IF NOT EXISTS argo_2_dev.ads_beef_gq_df(
	store_name STRING COMMENT '门店名称',
    store_code STRING COMMENT '门店编码',
    dish_name STRING COMMENT '菜品名称',
    dish_code STRING COMMENT '菜品编码',
    dish_unicode STRING COMMENT '菜品unicode',
    沽清时间 STRING COMMENT '沽清时间',
    沽清后至当日22点的实际桌数 double COMMENT '沽清后桌数',
    全天实际桌数 double COMMENT '全天桌数',
    菜品单价 double COMMENT '菜品单价',
    菜品当日销量 double COMMENT '菜品销量',
    菜品损失量 double COMMENT '菜品损失量'

) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='鲜牛肉沽清');










with table1 as (
    SELECT store_name, city_name2, dish_name, dish_code, create_time
FROM (
    SELECT 
        store_name, 
        city_name2, 
        dish_name, 
        dish_code, 
        create_time,
        ROW_NUMBER() OVER (PARTITION BY store_name, dish_code ORDER BY create_time DESC) AS rn
    FROM uds.ads_itm_sell_out_increase_di
    WHERE ds >= 20260303
    and store_name is not null
      AND dish_code IN (
          '90008488', '90008483', '90004338', '90007439', '90007440', 
          '90007441', '90007443', '90007444', '90007236', '90004294', 
          '90006683', '90001873', '90004661', '90008442', '90009271', 
          '90008487', '90008060', '90008544', '90008549', '90008550', 
          '90008547', '90008546', '90008545', '90008577', '90008576', 
          '90007424', '90008018', '90005933', '90007856', '90008953', 
          '90002014', '90002013', '90001866', '90007851', '90001872', 
          '90001871', '90006680', '90001874', '90006681', '90006682', 
          '90006841', '90006694', '90001870', '90001868', '70001216', 
          '90001875', '90005932', '90005520', '90007804', '90004292', 
          '90006679', '90004293', '90004496', '90006176', '90004875', 
          '90004499', '90004500', '90004795', '90004495', '90004497', 
          '90007409', '90009272', '90005387'
      )
) t
WHERE rn = 1
)
,tablehh as (
select store_name, city_name2, dish_name, dish_code, create_time,
REPLACE(SUBSTR(create_time,12,2),'-','') as create_hh
from table1
)
SELECT 
    create_hh, 
    COUNT(*) AS cnt,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM tablehh), 2) AS percentage
FROM tablehh
--WHERE city_name2 IN ('北京', '深圳')
GROUP BY create_hh
ORDER BY create_hh;
-- SELECT create_hh, COUNT(*) AS cnt
-- FROM tablehh
-- where city_name2 in ('北京','深圳')
-- GROUP BY create_hh
-- ORDER BY create_hh;



with table1 as (
SELECT
    store_name,
    store_code,
    city_name2,
    dish_name,
    dish_code,
    create_time,
    cancle_time
FROM (
    SELECT 
        store_name, 
        store_code,
        city_name2, 
        dish_name, 
        dish_code, 
        create_time,
        cancle_time,
        ROW_NUMBER() OVER (
            PARTITION BY store_name, dish_code
            ORDER BY create_time DESC
        ) AS rn
    FROM uds.ads_itm_sell_out_increase_di
    WHERE ds >= 20260303
    and ds <= 20260316
      AND store_name IS NOT NULL
      AND dish_code IN (
          '90008488', '90008483', '90004338', '90007439', '90007440', 
          '90007441', '90007443', '90007444', '90007236', '90004294', 
          '90006683', '90001873', '90004661', '90008442', '90009271', 
          '90008487', '90008060', '90008544', '90008549', '90008550', 
          '90008547', '90008546', '90008545', '90008577', '90008576', 
          '90007424', '90008018', '90005933', '90007856', '90008953', 
          '90002014', '90002013', '90001866', '90007851', '90001872', 
          '90001871', '90006680', '90001874', '90006681', '90006682', 
          '90006841', '90006694', '90001870', '90001868', '70001216', 
          '90001875', '90005932', '90005520', '90007804', '90004292', 
          '90006679', '90004293', '90004496', '90006176', '90004875', 
          '90004499', '90004500', '90004795', '90004495', '90004497', 
          '90007409', '90009272', '90005387'
      )
) t
WHERE rn = 1
  AND (store_name LIKE '%北京%' OR store_name LIKE '%深圳%')
  AND TO_DATE(create_time, 'yyyy-mm-dd hh:mi:ss')
      < TO_DATE(CONCAT(SUBSTR(create_time, 1, 10), ' 22:00:00'), 'yyyy-mm-dd hh:mi:ss')
  AND TO_DATE(cancle_time, 'yyyy-mm-dd hh:mi:ss')
      <= TO_DATE(CONCAT(SUBSTR(create_time, 1, 10), ' 22:00:00'), 'yyyy-mm-dd hh:mi:ss')
  AND SUBSTR(create_time, 12, 2)>8
)

,table2 as (
SELECT store_name,store_code, city_name2, dish_name, dish_code, create_time,cancle_time
FROM table1
)
,table_details as (
    select store_code,open_time,busi_table_cou
    from edw_prd.dwd_trd_pos_bill_di
    where --ds = MAX_PT('edw_prd.dwd_trd_pos_bill_di')
    ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
    and ds<='${bizdate}'
    and pay_status = 2
)
--沽清后 至22点门店桌数
,table3 AS (
    SELECT
        a.store_name,
        a.store_code,
        a.city_name2,
        a.dish_name,
        a.dish_code,
        a.create_time,
        a.cancle_time,
        SUM(NVL(b.busi_table_cou, 0)) AS busi_table_cou_sum
    FROM table2 a
    LEFT JOIN table_details b
        ON a.store_code = b.store_code
       AND TO_DATE(SUBSTR(b.open_time, 1, 19), 'yyyy-mm-dd hh:mi:ss')
           BETWEEN TO_DATE(SUBSTR(a.create_time, 1, 19), 'yyyy-mm-dd hh:mi:ss')
               AND TO_DATE(SUBSTR(a.cancle_time, 1, 19), 'yyyy-mm-dd hh:mi:ss')
    GROUP BY
        a.store_name,
        a.store_code,
        a.city_name2,
        a.dish_name,
        a.dish_code,
        a.create_time,
        a.cancle_time
)

,

real_table as (
    select store_code,sum(real_qty) as real_qty,ds from alg_prd.ads_forecast_table_evaluation_di
where ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and ds<='${bizdate}'
and model = 'final'
and real_qty<> 0
GROUP BY store_code,ds,data_time
)



,sale_num as ( --店菜品的近15天销售明细数据
select a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','') as sale_date
from udi.ods_pos_rep_dish_sale_shop_df a
JOIN cmdm.dim_pub_store_basic AS st 
  ON a.shop_id = st.pos_store_id
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 left join (
     select * --dish_id,dish_unicode
     from cmdm.dim_itm_dish
     where ds=max_pt('cmdm.dim_itm_dish')
     ) b
     on a.dish_id = b.dish_id
     and a.standard_name =b.standard_name
where a.ds = 20260316
and REPLACE(SUBSTR(busi_date,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and REPLACE(SUBSTR(busi_date,1,10),'-','')<='${today}'
AND (a.shop_name LIKE '%北京%' OR a.shop_name LIKE '%深圳%')
      AND a.dish_code IN (
          '90008488', '90008483', '90004338', '90007439', '90007440', 
          '90007441', '90007443', '90007444', '90007236', '90004294', 
          '90006683', '90001873', '90004661', '90008442', '90009271', 
          '90008487', '90008060', '90008544', '90008549', '90008550', 
          '90008547', '90008546', '90008545', '90008577', '90008576', 
          '90007424', '90008018', '90005933', '90007856', '90008953', 
          '90002014', '90002013', '90001866', '90007851', '90001872', 
          '90001871', '90006680', '90001874', '90006681', '90006682', 
          '90006841', '90006694', '90001870', '90001868', '70001216', 
          '90001875', '90005932', '90005520', '90007804', '90004292', 
          '90006679', '90004293', '90004496', '90006176', '90004875', 
          '90004499', '90004500', '90004795', '90004495', '90004497', 
          '90007409', '90009272', '90005387'
      )
GROUP BY a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','') 
)
,table4 as (
select a.store_name,a.store_code, a.dish_name, a.dish_code,create_time, busi_table_cou_sum,real_qty,c.sale_quantity,c.dish_unicode
from table3 a 
left join real_table b on a.store_code = b.store_code
and a.REPLACE(SUBSTR(create_time,1,10),'-','') =   b.ds
LEFT join sale_num c on a.store_code = c.store_code
and a.dish_code = c.dish_code
and a.REPLACE(SUBSTR(create_time,1,10),'-','') =  c.sale_date
)

,price as ( 
    SELECT
  shop_name,
  dish_code,
  dish_name,
  avg(dish_price) as dish_price,
  dish_unicode
 FROM udi.ods_pos_rep_dish_sale_shop_df
 WHERE ds = '20260316' 
 and REPLACE(SUBSTR(busi_date,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and REPLACE(SUBSTR(busi_date,1,10),'-','')<='${today}'
 GROUP BY shop_name,  dish_code,dish_name,
  dish_unicode
  )
  ,table5 as (
select store_name,
        store_code, 
        a.dish_name, 
        a.dish_code,
        a.dish_unicode,
        create_time 沽清时间,
        busi_table_cou_sum  沽清实际桌数,
        real_qty 全天实际桌数,
        dish_price 菜品单价,
        sum(sale_quantity) 菜品当日销量,
        ceil(sum(sale_quantity/(real_qty-busi_table_cou_sum) *real_qty - sale_quantity)) as 菜品损失量
from table4 a
left join price b 
on a.dish_code = b.dish_code
and a.dish_unicode = b.dish_unicode
and a.store_name = b.shop_name
where sale_quantity is not null
and real_qty - busi_table_cou_sum >10
GROUP BY store_name,
        store_code, 
        a.dish_name, 
        a.dish_code,
        a.dish_unicode,
        create_time,
        busi_table_cou_sum,
        real_qty,dish_price
  )
 
,table6 as (
  select store_name,sum(门店损失价格) 门店损失价格 from (
select store_name,dish_name,
       dish_code,
        菜品损失量*菜品单价*0.5 门店损失价格
from table5
where 菜品单价 is not null
  )
  group by store_name
)
select * from table6;
-- ,table7 as (
-- SELECT
-- a.store_name,a.门店损失价格 + b.门店损失价格 as 门店损失价格
--  FROM argo_2_dev.ads_beef_gq a 
--  left join table6 b on a.store_name = b.store_name
--  WHERE ds = '20260317' )
-- ;


select city_name,sum(门店损失价格) from (
select a.store_name,门店损失价格,city_name from table7 a 
left join (
    select store_name,city_name from cmdm.dim_pub_store_basic
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
) b 
on a.store_name = b.store_name
)
group by city_name
;





with table1 as (
SELECT
    NVL(a.store_name, b.store_name) AS store_name,
    NVL(a.store_code, b.store_code) AS store_code,
    NVL(a.dish_name, b.dish_name) AS dish_name,
    NVL(a.dish_code, b.dish_code) AS dish_code,
    NVL(a.dish_unicode, b.dish_unicode) AS dish_unicode,
    NVL(a.沽清时间, b.沽清时间) AS 沽清时间,
    NVL(a.沽清后至当日22点的实际桌数, b.沽清后至当日22点的实际桌数) AS 沽清后至当日22点的实际桌数,
    NVL(a.全天实际桌数, b.全天实际桌数) AS 全天实际桌数,
    NVL(a.菜品单价, b.菜品单价) AS 菜品单价,
    NVL(a.菜品当日销量, b.菜品当日销量) AS 菜品当日销量,
    NVL(a.菜品损失量, 0) + NVL(b.菜品损失量, 0) AS 菜品损失量,
    NVL(a.ds, b.ds) AS ds
FROM (
    SELECT
        store_name,
        store_code,
        dish_name,
        dish_code,
        dish_unicode,
        沽清时间,
        沽清后至当日22点的实际桌数,
        全天实际桌数,
        菜品单价,
        菜品当日销量,
        菜品损失量,
        ds
    FROM argo_2_dev.ads_beef_gq_df
    WHERE ds = '20260314'
) a
FULL OUTER JOIN (
    SELECT
        store_name,
        store_code,
        dish_name,
        dish_code,
        dish_unicode,
        沽清时间,
        沽清后至当日22点的实际桌数,
        全天实际桌数,
        菜品单价,
        菜品当日销量,
        菜品损失量,
        ds
    FROM argo_2_dev.ads_beef_gq_df2
    WHERE ds = '20260314'
) b
ON a.store_code = b.store_code
AND a.dish_unicode = b.dish_unicode
)

,table2 as (
  select store_name,sum(门店损失价格) 门店损失价格 from (
select store_name,dish_name,
       dish_code,
        菜品损失量*菜品单价 门店损失价格
from table1
where 菜品单价 is not null
  )
  group by store_name
)
--select * from table2;
select city_name,sum(门店损失价格) from (
select a.store_name,门店损失价格,city_name from table2 a 
left join (
    select store_name,city_name from cmdm.dim_pub_store_basic
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
) b 
on a.store_name = b.store_name
)
group by city_name
;

