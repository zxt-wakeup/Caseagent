
--@exclude_input=alg_prd.ads_algo_material_recommend_check_df
--odps sql 
--********************************************************************--
--创建时间:2025-03-04 10:56:40
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with sell_out as 
(-----沽清表
SELECT
  data_id,
  adb_time,
  data_time,
  id,
  stand_store_id,
  a.store_name,
  a.store_code,
  bus_open_date,
  manager_region_name,
  prov_name,
  city_name2,
  buss_status_descr,
  store_owner,
  dish_name,
  dish_code,
  dish_type_name1,
  dish_type_name2,
  create_time,
  cancle_time,
  employ_id,
  employ_name,
  etl_time,
  case when  (
     (substring(create_time,12,2)>='08' and  adb_time=${bizdate} ) or 
     ( substring(create_time,12,2)<'08' and  adb_time=replace(DATE_ADD(to_date(concat_ws('-',SUBSTR(${bizdate},1,4),SUBSTR(${bizdate},5,2),SUBSTR(${bizdate},7,2))),1),'-','')
     )) then ${bizdate}  
  when  substring(create_time,12,2)>='08' and  adb_time=replace(DATE_ADD(to_date(concat_ws('-',SUBSTR(${bizdate},1,4),SUBSTR(${bizdate},5,2),SUBSTR(${bizdate},7,2))),1),'-','')  then    
     replace(DATE_ADD(to_date(concat_ws('-',SUBSTR(${bizdate},1,4),SUBSTR(${bizdate},5,2),SUBSTR(${bizdate},7,2))),1),'-','')
     end  ds
 FROM uds.ads_itm_sell_out_increase_di a  
 inner join  
 (     --智能开货门店
    SELECT  a.shop_id,store_name,store_code,bus_open_date,manager_region_name
                    FROM    alg_prd.src_scm_white_list_common_configuration_shop_df  a 
                    left join 
                    (
                    SELECT  
                        distinct store_code,store_name,pos_store_id AS shop_id,
                        bus_open_date,manager_region_name
                    FROM cmdm.dim_pub_store_basic a
                    WHERE ds = '${bizdate}'
                    ) b 
                    on a.shop_id=b.shop_id
                    WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                    AND     config_id = 10062
                    AND     dr = 'N'
) b
 on a.store_name=b.store_name
 WHERE ds >= ${bizdate}
--  and adb_time=${bizdate}

),
filtered_data AS (
    SELECT
        data_id,
        adb_time,
        etl_time,
        store_name,
        store_code,
        shop_id,
        sap_store_id,
        customer_code,
        country_name,
        province_name,
        city_name,
        manager_region_name,
        store_type,
        store_status_name,
        material_code,
        material_name,
        parent_category_name,
        parent_category_id,
        category_name,
        category_id,
        storage_mode_label,
        material_base_unit_name,
        material_base_unit_code,
        is_abc,
        rel_status,
        dish_information,
        is_weekend,
        is_holiday,
        is_recommend,
        is_hx,
        forecast,
        version,
        recommendnum,
        real_order,
        inventory,
        sap_deal_inventory,
        inventory_count_change_amount,
        avg_hight_dailysales,
        avg_low_dailysales,
        sell_max_30,
        add_order_goods,
        reduce_sale_out,
        collect_out,
        order_date_recommend,
        order_date_real_order,
        simulation_inventory,
        avg_sale,
        order_data,
        order_date_recommend_byyy,
        ds,
        ROW_NUMBER() OVER (
            PARTITION BY ds, store_name, store_code, material_code
            ORDER BY order_data ASC
        ) AS rn
    FROM alg_prd.ads_seal_stock_all_index_di
    WHERE ds >=  ${bizdate}
    --WHERE substr(ds, 1, 8) >= replace(DATE_ADD(to_date(concat_ws('-', SUBSTR(${bizdate}, 1, 4), SUBSTR(${bizdate}, 5, 2), SUBSTR(${bizdate}, 7, 2))), -30), '-', '')
    --   AND store_name = '义乌三店'
    --   AND material_code = '4018820'
)
,seal_stock  as 
(SELECT
    data_id,
    adb_time,
    etl_time,
    store_name,
    store_code,
    shop_id,
    sap_store_id,
    customer_code,
    country_name,
    province_name,
    city_name,
    manager_region_name,
    store_type,
    store_status_name,
    material_code,
    material_name,
    parent_category_name,
    parent_category_id,
    category_name,
    category_id,
    storage_mode_label,
    material_base_unit_name,
    material_base_unit_code,
    is_abc,
    rel_status,
    dish_information,
    is_weekend,
    is_holiday,
    is_recommend,
    is_hx,
    forecast,
    version,
    recommendnum,
    real_order,
    inventory,
    sap_deal_inventory,
    inventory_count_change_amount,
    avg_hight_dailysales,
    avg_low_dailysales,
    sell_max_30,
    add_order_goods,
    reduce_sale_out,
    collect_out,
    order_date_recommend,
    order_date_real_order,
    simulation_inventory,
    avg_sale,
    order_data,
    order_date_recommend_byyy,
    ds
FROM filtered_data
WHERE rn = 1)
-- seal_stock  as 
--  (-----算法进销存智能开货
--  SELECT
--   data_id,
--   adb_time,
--   etl_time,
--   store_name,
--   store_code,
--   shop_id,
--   sap_store_id,
--   customer_code,
--   country_name,
--   province_name,
--   city_name,
--   manager_region_name,
--   store_type,
--   store_status_name,
--   material_code,
--   material_name,
--   parent_category_name,
--   parent_category_id,
--   category_name,
--   category_id,
--   storage_mode_label,
--   material_base_unit_name,
--   material_base_unit_code,
--   is_abc,
--   rel_status,
--   dish_information,
--   is_weekend,
--   is_holiday,
--   is_recommend,
--   is_hx,
--   forecast,
--   version,
--   recommendnum,
--   real_order,
--   inventory,
--   sap_deal_inventory,
--   inventory_count_change_amount,
--   avg_hight_dailysales,
--   avg_low_dailysales,
--   sell_max_30,
--   add_order_goods,
--   reduce_sale_out,
--   collect_out,
--   order_date_recommend,
--   order_date_real_order,
--   simulation_inventory,
--   avg_sale,
--   order_data,
--   order_date_recommend_byyy,
--   ds
--  FROM alg_prd.ads_seal_stock_all_index_di
--  WHERE ds >=  ${bizdate}
--  )
,
bom_dish as  
(
 ---------------bom biao------------------------
SELECT
  store_code,
  material_code,
  dish_code,
  a.dish_unicode,
   standard_name,
  is_sale,
  is_delete,
  ds
 FROM alg_prd.dwd_dish_status_df   a 
 left join  
 (
         SELECT
       -- mdm_dish_id,        --菜品主键
        dish_code,          --菜品统一编码
        dish_unicode,       --菜品短编码
        standard_name,      --规格名称
        max(dish_name) dish_name        --菜品名

       -- consumption_rate    --菜品税率
    FROM 
        cmdm.dim_itm_dish
    WHERE
     ds = max_pt('cmdm.dim_itm_dish')
     and is_sale='Y'
     and is_delete='N'
     group BY dish_code,dish_unicode,standard_name
 ) b  
on  a.dish_unicode=b.dish_unicode

WHERE ds = max_pt('alg_prd.dwd_dish_status_df')
and is_sale='Y'
and is_delete='N'
)
, hecha  as
(
select 
store_code,
material_code,
-- surplus_available_stock,
real_inventory,
reduce_last1,
trans_inventory_all,
sell_num_low,
sell_num_hight,
trans_inventory_all_real,
trans_inventory_today,
 substr(ds,1,8) ds
 FROM 
alg_prd.ads_algo_material_recommend_check_df
where substr(ds,1,8)>= replace(DATE_ADD(to_date(concat_ws('-',SUBSTR(${bizdate},1,4),SUBSTR(${bizdate},5,2),SUBSTR(${bizdate},7,2))),-30),'-','')
and substr(ds,9,2)=13
)

--------------------------------

,
sellout as (select 
distinct
a.ds ,   --沽清日期, ,
a.manager_region_name, --大区经理,
prov_name,
city_name2,
a.store_name,
buss_status_descr,
dish_type_name1,
dish_type_name2,
a.dish_code,
dish_name,
employ_name,-- 操作人,
create_time,
cancle_time,
-- SUBSTRING([营业时间(hh:mi-hh:mi)],7,2)
CASE WHEN SUBSTRING(bus_open_date,7,2) in ('02','03') THEN '3点结束批次'
WHEN SUBSTRING(bus_open_date,7,2) in ('04','05','06','07','08','09') THEN '7点结束批次'
else '其他' END shop_close_pici,

case when CASE WHEN SUBSTRING(bus_open_date,7,2) in ('02','03') THEN '3点结束批次'
WHEN SUBSTRING(bus_open_date,7,2) in ('04','05','06','07','08','09') THEN '7点结束批次'
else '其他' END='3点结束批次' and
  substring(create_time,12,2)>='00' and
     substring(create_time,12,2)<SUBSTRING(bus_open_date,7,2)
     then '沽清剔除'
when  CASE WHEN SUBSTRING(bus_open_date,7,2) in ('02','03') THEN '3点结束批次'
WHEN SUBSTRING(bus_open_date,7,2) in ('04','05','06','07','08','09') THEN '7点结束批次'
else '其他' END='7点结束批次' and
  substring(create_time,12,2)>='02' and
     substring(create_time,12,2)<SUBSTRING(bus_open_date,7,2)
     then '沽清剔除'
else '不剔除' 
end  igno_gongyinglian,
c.material_code,
c.material_name,
c.parent_category_name,
category_name,
storage_mode_label,
order_data,
order_date_recommend ,
order_date_recommend_byyy,
order_date_real_order,
case WHEN is_recommend=0 then '无推荐'
when  order_date_real_order>order_date_recommend_byyy then '门店加量'
WHEN  order_date_real_order=order_date_recommend_byyy then '相等'
 else '门店减量'  end  order_type
 ----新增
--  ,is_recommend 有无推荐 --有无推荐的标识
 ,d.real_inventory,-- 实时库存,
-- d.reduce_last1,
-- d.trans_inventory_all 实时在途 ,
d.sell_num_low,-- 低峰销量,
d.sell_num_hight,-- 高峰销量,
d.trans_inventory_all_real,-- 实时在途,
d.trans_inventory_today,-- 今日在途,
e.reduce_last1, --昨日出库  --取此值
-- ,b.material_code
-- ,c.material_code
a.store_code
from sell_out a 
left join bom_dish b 
on a.store_code=b.store_code
and a.dish_code=b.dish_code
left join  seal_stock c  
on a.store_code=c.store_code
and b.material_code=c.material_code
and a.ds=c.ds
left join hecha d 
on a.store_code=d.store_code
and b.material_code=d.material_code
and c.order_data=d.ds

left join hecha e 
on a.store_code=e.store_code
and b.material_code=e.material_code
and c.order_data=replace(DATE_ADD(to_date(concat_ws('-',SUBSTR(e.ds,1,4),SUBSTR(e.ds,5,2),SUBSTR(e.ds,7,2))),1),'-','')

where c.material_code is not null)
,

t1 AS (
    SELECT 
        s.ds,
        s.manager_region_name,  --  大区经理
        s.prov_name,
        s.city_name2,
        s.store_name,
        s.buss_status_descr,
        s.dish_type_name1,
        s.dish_type_name2,
        s.dish_code,
        s.dish_name,
        s.employ_name,   --操作人,
        s.create_time,
        s.cancle_time,
        s.shop_close_pici,
        s.igno_gongyinglian,
        s.material_code,
        s.material_name,
        s.parent_category_name,
        s.category_name,
        s.storage_mode_label,
        s.order_data,
        s.order_date_recommend ,
        s.order_date_recommend_byyy,
        s.order_date_real_order,
        s.order_type,
        s.real_inventory,-- 实时库存,
        -- d.reduce_last1,
        -- d.trans_inventory_all 实时在途 ,
        s.sell_num_low,-- 低峰销量,
        s.sell_num_hight,-- 高峰销量,
        s.trans_inventory_all_real,-- 实时在途,
        s.trans_inventory_today,-- 今日在途,
        s.reduce_last1, --昨日出库,  --取此值
        -- 将 adb_time 加一天并格式化为 YYYYMMDD 格式
        to_char(date_add(to_date(s.ds,'yyyymmdd'),1),'yyyymmdd') as next_day_time,
        store_code
    FROM sellout s
),
-- 筛选 alg_prd.ads_algo_material_recommend_check_df 表中分区第 9、10 位为 11 的数据
t2 AS (
    SELECT 
        store_code,  -- 门店编码
        material_code,              -- 物料编码
        reduce_last1 reduce_last1_sellout_time,   --核查表的昨日出库
        --real_inventory,
        substr(ds, 1, 8) as ds
    FROM 
        alg_prd.ads_algo_material_recommend_check_df
    WHERE 
        substr(ds, 9, 2) = '11'
)
,t3 AS (
    SELECT 
        store_code,  -- 门店编码
        material_code,              -- 物料编码
        --reduce_last1,
        real_inventory real_inventory_sell_outtime,  -- 核查表的实时库存
        substr(ds, 1, 8) as ds
    FROM 
        alg_prd.ads_algo_material_recommend_check_df
    WHERE 
        substr(ds, 9, 2) = '11'
)

   
INSERT OVERWRITE TABLE alg_prd.ads_sellout_sealstock_index_di PARTITION (ds = '${bizdate}')  
--一个分区两天的数，每天更新前天的，新增昨天的
select 
        t1.ds, --沽清日期
        t1.manager_region_name,  --  大区经理
        t1.prov_name,  --
        t1.city_name2, --
        t1.store_name,  --
        t1.buss_status_descr,  --
        t1.dish_type_name1,  --
        t1.dish_type_name2,  --
        t1.dish_code, --
        t1.dish_name, --
        t1.employ_name,   --操作人,
        t1.create_time,  
        t1.cancle_time, 
        t1.shop_close_pici,  
        t1.igno_gongyinglian,  
        t1.material_code,  
        t1.material_name,  
        t1.parent_category_name,  
        t1.category_name,   
        t1.storage_mode_label,  
        t1.order_data,
        t1.order_date_recommend ,
        t1.order_date_recommend_byyy,  
        t1.order_date_real_order,  
        t1.order_type,
        t1.real_inventory,-- 25实时库存,
        -- d.reduce_last1,
        -- d.trans_inventory_all 实时在途 ,
        t1.sell_num_low,-- 低峰销量,
        t1.sell_num_hight,-- 高峰销量,
        t1.trans_inventory_all_real,-- 实时在途,
        t1.trans_inventory_today,-- 今日在途,
        t1.reduce_last1,
        t2.reduce_last1_sellout_time,
        t3.real_inventory_sell_outtime,
        t1.store_code
FROM 
    t1 
left JOIN
    t2 
ON 
    t1.store_code = t2.store_code
    AND t1.material_code = t2.material_code
    AND t1.next_day_time = t2.ds
left join t3
on t1.store_code = t3.store_code
   AND t1.material_code = t3.material_code
   AND t1.ds = t3.ds

















-- drop table alg_prd.ads_sellout_sealstock_index_di

--建表

-- CREATE TABLE IF NOT EXISTS alg_prd.ads_sellout_sealstock_index_di(
-- 	 adb_time STRING COMMENT '沽清日期',
-- 	 manager_region_name  STRING COMMENT '大区经理',
-- 	 prov_name STRING COMMENT '省份',
-- 	 city_name STRING COMMENT '城市',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 buss_status_descr STRING COMMENT '营业状态',
-- 	 dish_type_name1 STRING COMMENT '菜品大类',
-- 	 dish_type_name2 STRING COMMENT '菜品小类',
-- 	 dish_code STRING COMMENT '菜品编码',
-- 	 dish_name STRING COMMENT '菜品名称',
-- 	 employ_name  STRING COMMENT '操作人',
-- 	 create_time STRING COMMENT '沽清时间',
-- 	 cancle_time STRING COMMENT '沽清结束时间',
-- 	 shop_close_pici STRING COMMENT '门店结束营业批次',
-- 	 igno_gongyinglian STRING COMMENT '进销存逻辑剔除',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 parent_category_name STRING COMMENT '物料分类',
-- 	 category_name STRING COMMENT '物料子类名称',
-- 	 storage_mode_label STRING COMMENT '温区',
-- 	 order_data STRING COMMENT '订单日期',
-- 	 order_date_recommend  DOUBLE COMMENT '订货日算法推荐量',
-- 	 order_date_recommend_byyy DOUBLE COMMENT '订货日运营推荐量',
-- 	 order_date_real_order DOUBLE COMMENT '订货日实际下单量',
-- 	 shop_order_type STRING COMMENT '门店操作分类'
	 
-- )PARTITIONED BY (ds STRING) 


----数据重复修正
-- TRUNCATE TABLE alg_prd.ads_sellout_sealstock_index_di

-- ALTER TABLE alg_prd.ads_sellout_sealstock_index_di DROP PARTITION (ds=20240522);