--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2022-10-17 10:27:03
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH base1 AS 
  (SELECT   
    store_code,ds,sum(busi_table_cou) as qty
    ,if(time_region!="22:00-(次)07:59","day","night") AS time_region
  FROM 
    edw_prd.dwd_trd_pos_bill_di 
  WHERE 
    pay_status=2 AND ds >= 20200101  AND store_type = '大陆' 
  GROUP BY 
    store_code,if(time_region!="22:00-(次)07:59","day","night"),ds 
  )
,base2 AS 
  (SELECT store_code,ds FROM base1 GROUP BY ds,store_code HAVING sum(qty) > 5)
,base3 AS 
  (SELECT
        store_code,
        time_region,
        buss_income_total AS qty,
        ds
    FROM alg_prd.ods_forecast_sale_basedata_di
    WHERE ds >= '20200101' 
  )
,base4 AS 
   (SELECT 
        a.store_code
        ,a.dish_type_children_code
        ,SUM(b.quantity) AS qty
        ,ds
    FROM 
        (SELECT
            store_code,mdm_dish_id
             ,case when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567'
                  when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
                  when dish_type_children_name = '饮料' then '1301' 
                  else dish_type_children_code END AS dish_type_children_code
        FROM cmdm.dim_itm_dish
        WHERE is_delete = 'N' 
          AND dish_type IN ('1','2')
          AND ds = MAX_PT ('cmdm.dim_itm_dish')
          AND (dish_type_children_code IN ('0902','1001','0901','1002','0904','0903','1003',
                                    '0301','1101','1104')
          OR dish_type_parent_name IN ('酒水','锅底类') )
        ) a 
    INNER JOIN 
        (SELECT 
            dish_connect_stan_id,ds,store_code,SUM(quantity) AS quantity
        FROM edw_prd.dwd_trd_order_di 
        WHERE 
            ds >= '20200101'
        AND (is_combo_detail IS NULL OR is_combo_detail = 'N')
        AND dish_type IN ('1', '3', '4')
        GROUP BY dish_connect_stan_id,ds,store_code
        ) b
    ON a.mdm_dish_id=b.dish_connect_stan_id
    GROUP BY 
        a.store_code,a.dish_type_children_code,b.ds 
  )
,store AS 
  (SELECT ds,store_code,area_city_id,area_level,pro_id,if(mj_store_id is not null,1,0) as mj 
  FROM cmdm.dim_pub_store_basic WHERE ds >= '20200101'  AND store_type = '大陆' ) 

INSERT OVERWRITE TABLE alg_prd.ods_forecast_resumption_di PARTITION (ds = '${bizdate}') 
SELECT 
  b.store_code,c.time_region,a.day_of_week,a.holiday_type,b.area_city_id
  ,CASE WHEN b.area_level = '一线城市' THEN 'a'
     WHEN b.area_level = '新一线城市' THEN 'b'
     WHEN b.area_level = '二线城市' THEN 'c'
     WHEN b.area_level = '三线城市' THEN 'd'
     WHEN b.area_level = '四线城市' THEN 'e'
     WHEN b.area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level,b.pro_id,b.mj,b.ds,c.qty,'table' AS flag
FROM
  cmdm.dim_date_ya a
INNER JOIN
  store b 
ON TO_CHAR(a.date_time,'yyyymmdd') = b.ds
LEFT JOIN 
  (SELECT a.ds,a.store_code,a.time_region,a.qty
  FROM 
    base1 a
  INNER JOIN 
    base2 b
  ON a.store_code = b.store_code AND a.ds = b.ds
  ) c
ON b.ds = c.ds AND b.store_code = c.store_code
UNION ALL
SELECT 
  b.store_code,c.time_region,a.day_of_week,a.holiday_type,b.area_city_id
  ,CASE WHEN b.area_level = '一线城市' THEN 'a'
     WHEN b.area_level = '新一线城市' THEN 'b'
     WHEN b.area_level = '二线城市' THEN 'c'
     WHEN b.area_level = '三线城市' THEN 'd'
     WHEN b.area_level = '四线城市' THEN 'e'
     WHEN b.area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level,b.pro_id,b.mj,b.ds,c.qty,'income' AS flag
FROM
  cmdm.dim_date_ya a
INNER JOIN
  store b 
ON TO_CHAR(a.date_time,'yyyymmdd') = b.ds
LEFT JOIN 
  (SELECT a.ds,a.store_code,a.time_region,a.qty
  FROM 
    base3 a
  INNER JOIN 
    base2 b
  ON a.store_code = b.store_code AND a.ds = b.ds
  ) c
ON b.ds = c.ds AND b.store_code = c.store_code
UNION ALL
SELECT 
  b.store_code,c.dish_type_children_code,a.day_of_week,a.holiday_type,b.area_city_id
  ,CASE WHEN b.area_level = '一线城市' THEN 'a'
     WHEN b.area_level = '新一线城市' THEN 'b'
     WHEN b.area_level = '二线城市' THEN 'c'
     WHEN b.area_level = '三线城市' THEN 'd'
     WHEN b.area_level = '四线城市' THEN 'e'
     WHEN b.area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level,b.pro_id,b.mj,b.ds,c.qty,'dish' AS flag
FROM
  cmdm.dim_date_ya a
INNER JOIN
  store b 
ON TO_CHAR(a.date_time,'yyyymmdd') = b.ds
LEFT JOIN 
  (SELECT a.ds,a.store_code,a.dish_type_children_code,a.qty
  FROM 
    base4 a
  INNER JOIN 
    base2 b
  ON a.store_code = b.store_code AND a.ds = b.ds
  ) c
ON b.ds = c.ds AND b.store_code = c.store_code

;

