--odps sql 
--********************************************************************--
--创建时间:2025-04-08 19:58:32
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
*
FROM 
(
    SELECT 
       *
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a
       WHERE a.ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-2,'mm')
    and a.material_code='4051839' and a.shop_name='杭州二十五店'
    
)t

    