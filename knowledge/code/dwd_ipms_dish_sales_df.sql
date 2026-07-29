--@exclude_input=argo_2.src_jxc_yq_dish_short_code_all
--odps sql 
--********************************************************************--
--创建时间:2025-12-09 19:31:34
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SET odps.sql.udf.getjsonobj.new=true;

--焰请数据：main-order.brancode=315

-- create table if not exists argo_2_dev.dwd_ipms_dish_sales_df(
--     order_id string comment '订单id',
--     store_name string comment '门店名称',
--     pos_store_id string comment 'pos门店id',
--     version string comment '版本',
--     create_by string comment '创建者',
--     update_by string comment '修改者',
--     create_time string comment '创建时间',
--     update_time string comment '修改时间',
--     data_state string comment '数据状态',
--     dish_code string comment '菜品编码',
--     sku_code string comment '商龙菜品编码',
--     dish_unicode string comment '菜品短编码',
--     dish_name string comment '菜品名称',
--     dish_quantity bigint comment '菜品数量',
--     dish_unit_name string comment '菜品单位名称',
--     order_time string comment '下单时间',
--     brand_code string comment '品牌编码，315-焰请',
--     sku_type string comment '商品类型',
--     pkg_code string comment '套餐编码',
--     pkg_name string comment '套餐名称'
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='菜品销量数据');


with order_decompress_data as (
    select id,order_id,section_key,version,create_by,update_by,create_time,update_time,data_state,order_item_decompress(section_value) as section_value_dec
    from udi.ods_ipms_dish_sales_df 
    where ds = '${bizdate}'
)
,need_order_id as (
    select order_id,get_json_object(section_value_dec,'$.brandCode') as brand_code
    from order_decompress_data
    where section_key = 'main-order' and get_json_object(section_value_dec,'$.brandCode')='315'
)
,order_shop_info as (
    select order_decompress_data.order_id as order_id,
    get_json_object(section_value_dec,'$.shopName') as store_name,
    get_json_object(section_value_dec,'$.posId') as pos_store_id
    from order_decompress_data
    inner join need_order_id
    on order_decompress_data.order_id = need_order_id.order_id
    where section_key = 'shop-info'
)
,order_product_list as (
    select order_decompress_data.order_id as order_id,version,create_by,update_by,create_time,update_time,data_state,
        section_value_dec,brand_code,GET_JSON_OBJECT(section_value_dec,'$.productList[*].skuInfo') as sku_list
    from order_decompress_data
    inner join need_order_id
    on order_decompress_data.order_id = need_order_id.order_id
    where section_key = 'product-info'
)
,order_data_union as (
    select product.order_id,version,create_by,update_by,create_time,update_time,data_state,section_value_dec,sku_list,
        store_name,pos_store_id,brand_code
    from order_product_list as product
    inner join order_shop_info as shop
    on product.order_id = shop.order_id
)
,sku_info as (
    select order_id,store_name,pos_store_id,version,create_by,update_by,create_time,update_time,data_state,brand_code,sku_info
    from order_data_union
    LATERAL VIEW JSON_EXPLODE(json_parse(if(sku_list like '[%' and sku_list like '%]',sku_list,concat('[',sku_list,']')))) sku_t as sku_key,sku_info
)
,sku_package as (
    select order_id,store_name,pos_store_id,version,create_by,update_by,create_time,update_time,data_state,brand_code,sku_info,pkg_code,pkg_name
    from (
        select order_id,store_name,pos_store_id,version,create_by,update_by,create_time,update_time,data_state,brand_code,sku_info as pkg_info,
        get_json_object(sku_info,'$.childSkuList') as pkg_sku_list,
        get_json_object(sku_info,'$.pkgCode') as pkg_code,get_json_object(sku_info,'$.pkgName') as pkg_name
        from sku_info
        where GET_JSON_OBJECT(sku_info,'$.skuType') = 'package'
    )
    LATERAL VIEW JSON_EXPLODE(json_parse(if(pkg_sku_list like '[%' and pkg_sku_list like '%]',pkg_sku_list,concat('[',pkg_sku_list,']')))) sku_t as sku_key,sku_info
    
)
,all_sku as (
    select order_id,store_name,pos_store_id,version,create_by,update_by,create_time,update_time,data_state,brand_code,sku_info,"normal" as sku_type,
        "" as pkg_code,"" as pkg_name
    from sku_info
    where GET_JSON_OBJECT(sku_info,'$.skuType') = 'normal'
    union all
    select order_id,store_name,pos_store_id,version,create_by,update_by,create_time,update_time,data_state,brand_code,sku_info,"package" as sku_type,
        pkg_code,pkg_name
    from sku_package
)
,sku_item as (
    select order_id,store_name,pos_store_id,version,create_by,update_by,create_time,update_time,data_state,brand_code,sku_type,pkg_code,pkg_name,
        GET_JSON_OBJECT(sku_info,'$.hdlDishCode') as hdlDishCode,
        GET_JSON_OBJECT(sku_info,'$.skuCode') as skuCode,
        GET_JSON_OBJECT(sku_info,'$.itemSpecCode') as itemSpecCode,
        GET_JSON_OBJECT(sku_info,'$.skuName') as skuName,
        cast(GET_JSON_OBJECT(sku_info,'$.skuCount') as BIGINT) as skuCount,
        GET_JSON_OBJECT(sku_info,'$.skuUnit') as skuUnit,
        GET_JSON_OBJECT(sku_info,'$.orderTime') as orderTime
    from all_sku
)
-- ,dish_short_code as (
--     select dish_code,unit_name,dish_short_code
--     from argo_2.src_jxc_yq_dish_short_code_all
-- )

insert overwrite table argo_2.dwd_ipms_dish_sales_df partition(ds='${bizdate}')
select order_id,store_name,pos_store_id,version,create_by,update_by,create_time,update_time,data_state,
    hdlDishCode,skuCode,itemSpecCode,skuName,skuCount,skuUnit,orderTime,brand_code,sku_type,pkg_code,pkg_name--,dish_short_code
from sku_item as t1
-- left join dish_short_code as t2
-- on t1.skuCode = t2.dish_code and t1.skuUnit = t2.unit_name
;