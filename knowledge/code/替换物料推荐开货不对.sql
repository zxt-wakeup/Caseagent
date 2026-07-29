--odps sql 
--********************************************************************--
--创建时间:2025-03-24 10:10:54
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT 
    shopid,bp_material_code,
    count(distinct case when b.status=0 then b.material_code end) AS type_1,
    count(distinct case when b.status=1 then b.material_code end) AS type_2,
    SUM(case when b.material_code is null then 1 else 0 end) AS type_3,
    case when count(distinct case when b.status=0 then b.material_code end)>0 then '替换物料的其他物料开货'
        when count(distinct case when b.status in (1,2) then b.material_code end)>0 then '替换物料的其他物料未正常开货'
        when SUM(case when b.material_code is null then 1 else 0 end)>0 then '替换物料的其他物料未配置智能开货'
    else '其他' END type_name
FROM 
(
    SELECT 
        t1.material_code bp_material_code
        ,t2.material_code relate_material_code
    FROM 
    (
        SELECT bom_relate_id,material_code
        FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df as a
        WHERE ds = MAX_PT ('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
        GROUP BY bom_relate_id,material_code
    )t1
    LEFT JOIN 
    (
        SELECT bom_relate_id,material_code
        FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df as a
        WHERE ds = MAX_PT ('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
        GROUP BY bom_relate_id,material_code
    )t2 ON t1.bom_relate_id=t2.bom_relate_id and t1.material_code<>t2.material_code
    WHERE t2.material_code IS NOT NULL AND t2.material_code <> ''
    GROUP BY t1.material_code,t2.material_code
)a
LEFT JOIN 
(
    SELECT shopid,material_code,status
    FROM  alg_prd.ads_material_recommend_num_di AS a
    WHERE a.ds = 'result'
)b ON a.relate_material_code = b.material_code
GROUP BY shopid,bp_material_code





SELECT *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds=MAX_PT('alg_prd.ads_algo_material_recommend_check_df') 
and material_code='3722504' and store_name='北京八十七店';
