--@exclude_input=argo_2.dwd_material_recommend_num_di
--odps sql 
--********************************************************************--
--create time:2025-11-05 17:06:14
--********************************************************************--
--odps sql 
--********************************************************************--
--创建时间:2024-11-07 15:42:39
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

 
-- INSERT OVERWRITE TABLE argo_2.ads_material_recommend_num_di PARTITION (ds = 'result')
-- SELECT
--   store_code,
--   shopid,
--   shopname,
--   material_name,
--   material_code,
--   recommendnum,
--   recommendunit,
--   recommendunitcode,
--   turnunitcode,
--   turnunitname,
--   sourcecode,
--   unitdenominator,
--   unitmolecule,
--   orderdate,
--   currentdate,
--   '${today}' || '${hh}' || '0000' AS version,
--   calc_log,
--   err_log,
--   status,
--   business_type
--  FROM argo_2.ads_material_recommend_num_di
--  WHERE ds LIKE 'batch%'
--  GROUP BY 
--    store_code,
--   shopid,
--   shopname,
--   material_name,
--   material_code,
--   recommendnum,
--   recommendunit,
--   recommendunitcode,
--   turnunitcode,
--   turnunitname,
--   sourcecode,
--   unitdenominator,
--   unitmolecule,
--   orderdate,
--   currentdate,
--   calc_log,
--   err_log,
--   status,
--   business_type
--  ;


INSERT OVERWRITE TABLE argo_2.ads_material_recommend_num_di PARTITION (ds = 'result')
select store_code,
        shopid,
        shopname,
        material_name,
        a.material_code,
        cast(if (recommendnum is null ,0,recommendnum) as DOUBLE) + cast(if(add_num is null,0,add_num) as DOUBLE) as recommendnum,
        recommendunit,
        recommendunitcode,
        turnunitcode,
        turnunitname,
        sourcecode,
        unitdenominator,
        unitmolecule,
        orderdate,
        currentdate,
        a.version,
        calc_log,
        err_log,
        status,
        business_type
from (
    select 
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
        business_type
    from argo_2.dwd_material_recommend_num_di
    where ds = '${todayhh}'
) a 
left join (
    select pos_store_id,material_code,add_num,version
    from argo_2.ads_jxc_algo_smooth_ordering_multi_round_df
    where ds = '${todayhh}'
) b
on a.shopid = b.pos_store_id
and a.material_code = b.material_code
and a.version = b.version
group by store_code,
    shopid,
    shopname,
    material_name,
    a.material_code,
    cast(if (recommendnum is null ,0,recommendnum) as DOUBLE) + cast(if(add_num is null,0,add_num) as DOUBLE),
    recommendunit,
    recommendunitcode,
    turnunitcode,
    turnunitname,
    sourcecode,
    unitdenominator,
    unitmolecule,
    orderdate,
    currentdate,
    a.version,
    calc_log,
    err_log,
    status,
    business_type
;


INSERT OVERWRITE TABLE argo_2.ads_material_recommend_num_di PARTITION (ds = '${today}')
select 
    a.store_code,
    a.shopid,
    a.shopname,
    a.material_name,
    a.material_code,
    if(b.recommendnum is null,a.recommendnum,b.recommendnum) as recommendnum,
    a.recommendunit,
    a.recommendunitcode,
    a.turnunitcode,
    a.turnunitname,
    a.sourcecode,
    a.unitdenominator,
    a.unitmolecule,
    a.orderdate,
    a.currentdate,
    a.version,
    a.calc_log,
    a.err_log,
    a.status,
    a.business_type
from (
    select 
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
        business_type
    from argo_2.ads_material_recommend_num_di
    where ds = '${today}'
) a 
left join (
    select 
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
        business_type
    from argo_2.ads_material_recommend_num_di
    where ds = 'result'
) b
on a.shopid = b.shopid
and a.material_code = b.material_code
and a.version = b.version
group by a.store_code,
    a.shopid,
    a.shopname,
    a.material_name,
    a.material_code,
    if(b.recommendnum is null,a.recommendnum,b.recommendnum),
    a.recommendunit,
    a.recommendunitcode,
    a.turnunitcode,
    a.turnunitname,
    a.sourcecode,
    a.unitdenominator,
    a.unitmolecule,
    a.orderdate,
    a.currentdate,
    a.version,
    a.calc_log,
    a.err_log,
    a.status,
    a.business_type
;


INSERT OVERWRITE TABLE argo_2.ads_material_recommend_num_di PARTITION (ds)
select 
    a.store_code,
    a.shopid,
    a.shopname,
    a.material_name,
    a.material_code,
    if(b.recommendnum is null,a.recommendnum,b.recommendnum) as recommendnum,
    a.recommendunit,
    a.recommendunitcode,
    a.turnunitcode,
    a.turnunitname,
    a.sourcecode,
    a.unitdenominator,
    a.unitmolecule,
    a.orderdate,
    a.currentdate,
    a.version,
    a.calc_log,
    a.err_log,
    a.status,
    a.business_type,
    a.ds
from (
    select 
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
    from argo_2.ads_material_recommend_num_di
    WHERE ds LIKE 'batch%'
) a 
left join (
    select 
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
        business_type
    from argo_2.ads_material_recommend_num_di
    where ds = 'result'
) b
on a.shopid = b.shopid
and a.material_code = b.material_code
and a.version = b.version
group by a.store_code,
    a.shopid,
    a.shopname,
    a.material_name,
    a.material_code,
    if(b.recommendnum is null,a.recommendnum,b.recommendnum),
    a.recommendunit,
    a.recommendunitcode,
    a.turnunitcode,
    a.turnunitname,
    a.sourcecode,
    a.unitdenominator,
    a.unitmolecule,
    a.orderdate,
    a.currentdate,
    a.version,
    a.calc_log,
    a.err_log,
    a.status,
    a.business_type,
    a.ds
;