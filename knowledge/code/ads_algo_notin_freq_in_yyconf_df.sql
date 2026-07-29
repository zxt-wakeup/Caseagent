--@exclude_input=argo_2.ads_yc_store_dish_df
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=argo_2.dwd_dish_status_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-06 10:03:20
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE IF NOT EXISTS argo_2.ads_algo_notin_freq_in_yyconf_df(
	pos_store_id STRING COMMENT '门店id',
	 store_code STRING COMMENT '门店编码',
	 store_name STRING COMMENT '门店名称',
	 material_code STRING COMMENT '物料编码',
	 material_name STRING COMMENT '物料名称',
	 parent_category_name STRING COMMENT '一级父项分类',
	 materia_group_code STRING COMMENT '物料集编码',
	 group_name STRING COMMENT '物料集名称',
	 is_sale STRING COMMENT '是否在售',
	 dish_code STRING COMMENT '菜品编码',
	 dish_name STRING COMMENT '菜品名称'
) 
PARTITIONED BY (ds STRING)
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='在运营配置但不在开货频率的店物料集') 
LIFECYCLE 36500;


with table1 as (
    select  a.store_code,a.materia_group_code
    FROM argo_2.ads_algo_yy_config_category_details_df a
    where not EXISTS (
        select 1
        from argo_2.ads_algo_freq_store_category_detail_df b
        where b.ds = '${todayhh}'
        and a.store_code = b.store_code
        and a.materia_group_code = b.materia_group_code
    )
    and  a.ds = '${todayhh}'
    and a.parent_category_name not in ('火锅底料','酒水','员工餐','成品菜')
)
,dish_unicode as (
    select * from argo_2.dwd_dish_status_df
    where ds=MAX_PT('argo_2.dwd_dish_status_df')
    and is_sale = 'Y'
    and is_delete = 'N'
)
,result as (
    SELECT
        a.pos_store_id,
        a.store_code,
        a.store_name,
        a.material_code,
        a.material_name,
        a.parent_category_name,
        a.materia_group_code,
        a.group_name,
        d.dish_unicode,
        d.is_sale
    FROM argo_2.ads_algo_yy_config_category_details_df a
    left join dish_unicode d
    on a.material_code = d.material_code
    and a.store_code = d.store_code
    where  EXISTS (
        select 1
        from table1 b
        where a.store_code = b.store_code
        and a.materia_group_code = b.materia_group_code
    )
    and  a.ds = '${todayhh}'
    and a.parent_category_name not in ('火锅底料','酒水','员工餐','成品菜')
)
,dish_code as (
    SELECT pos_store_id,
        dish_code,
        dish_name,
        dish_unicode,
        is_sale
    from cmdm.dim_itm_dish a 
    where a.ds=MAX_PT('cmdm.dim_itm_dish') 
    and a.dish_unicode is not null and a.dish_unicode<>'' 
    and dish_name NOT LIKE '%测试%'  and is_delete='N' and is_sale='Y'
    --and  pos_store_id = '402AB70A9677ACE2000163E06628F040'
    GROUP BY pos_store_id,
    dish_code,
    dish_name,
    dish_unicode,
    is_sale
    union 
    select shop_id as pos_store_id,
        dish_code,
        dish_name,
        dish_unicode,
        if(eff_status=1,'Y','N') as is_sale
    from argo_2.ads_yc_store_dish_df
    where ds=max_pt('argo_2.ads_yc_store_dish_df')
    and dish_unicode is not null and dish_unicode<>''
    and dish_name NOT LIKE '%测试%' and eff_status=1 and state=1
    group by shop_id,
    dish_code,
    dish_name,
    dish_unicode,
    if(eff_status=1,'Y','N')
)

insert overwrite table argo_2.ads_algo_notin_freq_in_yyconf_df PARTITION (ds = '${todayhh}')
select  a.pos_store_id,
    a.store_code,
    a.store_name,
    a.material_code,
    a.material_name,
    a.parent_category_name,
    a.materia_group_code,
    a.group_name,
    b.is_sale,
    b.dish_code,
    b.dish_name
from result a
left join dish_code b
on a.dish_unicode = b.dish_unicode
and a.pos_store_id = b.pos_store_id
GROUP BY a.pos_store_id,
    a.store_code,
    a.store_name,
    a.material_code,
    a.material_name,
    a.parent_category_name,
    a.materia_group_code,
    a.group_name,
    b.is_sale,
    b.dish_code,
    b.dish_name
;