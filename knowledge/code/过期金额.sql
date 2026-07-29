--odps sql 
--********************************************************************--
--创建时间:2026-05-11 11:07:08
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
select store_name,sum(expire_material_amount) from (
--select sum(expire_material_amount) from (
    select
        store_name,
        replace(substr(create_time, 1, 10),'-','') as create_time,
        problem_type,
        material_code,
        material_name,
        expire_material_amount
    from argo_2.src_feishu_store_material_manage_df
    where ds = max_pt('argo_2.src_feishu_store_material_manage_df')
      and problem_type = '过期'
        and store_name like '%深圳%'
        and store_name not in (
                '深圳七十一店',
                '深圳三十六店',
                '深圳四十二店',
                '深圳九店',
                '深圳三十七店',
                '深圳二十一店',
                '深圳五店',
                '深圳六十二店'
        )
       AND  replace(substr(create_time, 1, 10),'-','') >= 20260330
       AND  replace(substr(create_time, 1, 10),'-','') <= 20260419
)

GROUP BY store_name

;


        and store_name like '%深圳%'
        and store_name not in (
                '深圳七十一店',
                '深圳三十六店',
                '深圳四十二店',
                '深圳九店',
                '深圳三十七店',
                '深圳二十一店',
                '深圳五店',
                '深圳六十二店'
        )