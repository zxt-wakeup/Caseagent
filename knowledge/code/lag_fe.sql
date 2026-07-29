--odps sql 
--********************************************************************--
--创建时间:2022-09-30 16:05:58
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=lag_fe.py;
WITH pos_data AS (
  SELECT
  store_code
  ,pos_id
  ,open_time
  ,person_cou
  ,ds
  FROM
  edw_prd.dwd_trd_pos_bill_di
  WHERE
  ds >= ${ds_begin}
  AND
  pay_status = '2'
),
  store_dish_data AS (
    SELECT
    store_code
    ,dish_type_children_code
    ,dish_code
    ,standard_code
    ,mdm_dish_id
    ,ds
    FROM
    cmdm.dim_itm_dish
    WHERE
    ds >= ${ds_begin} 
    AND
    dish_type_children_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
    AND
    is_sale = 'Y'
    AND
    is_delete = 'N'
  ),
  dish_data AS (
    SELECT
    pos_id
    ,dish_connect_stan_id
    ,min(open_time_ex) as open_time
    ,sum(quantity) as quantity

    FROM
    edw_prd.dwd_trd_order_di
    WHERE
    ds >= ${ds_begin}  and actual_price>0
    GROUP BY pos_id,dish_connect_stan_id
  ),
  store_data AS (
    SELECT
    store_code
    ,area_city_id
    ,pro_id as prov_id
    FROM
    cmdm.dim_pub_store_basic
    WHERE
    ds = ${bizdate}
    AND store_type='大陆'
  ),
  ds_data AS (
    select
    to_char(date_time,"yyyymmdd") as ds,
    day_of_week
    from cmdm.dim_date_ya

  ),
  base_data AS (
    SELECT
    pos_data.*
    ,nvl(store_data.area_city_id,"0") as area_city_id
    ,store_data.prov_id as prov_id
    ,store_dish_data.dish_type_children_code
    ,store_dish_data.dish_code
    ,store_dish_data.standard_code
    ,store_dish_data.mdm_dish_id
    ,ds_data.day_of_week

    FROM
    pos_data
    JOIN store_dish_data
    ON pos_data.store_code = store_dish_data.store_code and pos_data.ds = store_dish_data.ds
    JOIN store_data
    ON pos_data.store_code = store_data.store_code
    JOIN ds_data
    ON pos_data.ds = ds_data.ds
  ),
  order_data AS (
    select
    base_data.store_code
    ,base_data.area_city_id
    ,base_data.prov_id
    ,base_data.dish_type_children_code
    ,base_data.dish_code
    ,base_data.standard_code
    ,base_data.day_of_week
    ,base_data.ds
    ,sum(if(dish_data.dish_connect_stan_id IS NOT NULL,quantity,0))
    FROM
    base_data
    LEFT OUTER JOIN
    dish_data
    ON
    base_data.pos_id = dish_data.pos_id and base_data.mdm_dish_id = dish_data.dish_connect_stan_id 
    group by
    base_data.store_code
    ,base_data.area_city_id
    ,base_data.prov_id
    ,base_data.dish_type_children_code
    ,base_data.dish_code
    ,base_data.standard_code
    ,base_data.day_of_week
    ,base_data.ds

  )
  select TRANSFORM(a.*) using 'python lag_fe.py'
  as (store_code,city_id,pro_id,dish_type,dish_code,standard_code,day_of_week,ds,qty,lag1,lag2,lag3,lag4,lag5,lag6,lag7,lag8,lag9,lag10,lag11,lag12,lag13,lag14,sum3,sum7,sum10,sum14,trend1,trend3,trend7,period)
  from (
  select order_data.*
  from order_data
  
  DISTRIBUTE BY store_code sort by store_code,dish_code,standard_code,ds
  ) a