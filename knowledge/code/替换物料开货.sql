--odps sql 
--********************************************************************--
--创建时间:2025-03-24 13:36:05
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
select 
        a.shopid,
        a.materia_relate_id,
        a.material_code,
        count(distinct b.material_code) materia_relate_cnt,
        count(distinct case when c.status=0 then c.material_code end) AS type_1,
        count(distinct case when c.status in (1,2) then c.material_code end) AS type_2,
        SUM(case when c.material_code is null then 1 else 0 end) AS type_3
    from
    alg_prd.ads_alg_materia_relate_di AS a
    LEFT JOIN 
    alg_prd.ads_alg_materia_relate_di AS b
    ON a.shopid = b.shopid 
        and a.materia_relate_id = b.materia_relate_id
        and a.material_code <> b.material_code
    LEFT JOIN 
    (
        SELECT shopid,material_code,status
        FROM  alg_prd.ads_material_recommend_num_di AS a
        WHERE a.ds = 'result'
    ) c ON a.shopid = c.shopid and b.material_code = c.material_code
    where a.ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
    and b.ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
    GROUP BY a.shopid,a.materia_relate_id,a.material_code;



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
FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df as a
WHERE ds = MAX_PT ('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
    -- and material_code='1500381'
    and bom_relate_id='5DE382EBC1C32615000163E2C3110000'



SELECT *
FROM  alg_prd.ads_material_recommend_num_di AS a
WHERE a.ds = 'result' AND 
 material_code in ('1000012',
'1000154',
'1500381',
'4025935',
'4517520') and shopid='4010F6F09A77ACE2000163E06628F014'




SELECT *
FROM (SELECT bom_relate_id,material_code
FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df as a
WHERE ds = MAX_PT ('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
GROUP BY bom_relate_id,material_code)
where bom_relate_id=''

where bom_relate_id='005acbeb5d4d41fe81c33d3a72e1964f'


SELECT material_code,COUNT(1) cnt
FROM (SELECT bom_relate_id,material_code
FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df as a
WHERE ds = MAX_PT ('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
GROUP BY bom_relate_id,material_code)t
GROUP BY material_code
ORDER BY cnt desc



SELECT 
*
FROM 
alg_prd.dwd_material_relate_priority_df
WHERE ds = MAX_PT('alg_prd.dwd_material_relate_priority_df') 
 and dish_code='90004988'

SELECT *
FROM 
    udi.src_aidish_pro_bom_stock_consume_df 
WHERE 
    ds = MAX_PT ('udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
    AND dish_unicode='1010882' and bom_relate_id='67F28ED592D0829A00193D49E6FB1000'


SELECT *
FROM  alg_prd.ads_alg_materia_relate_di t1
LEFT JOIN cmdm.dim_itm_dish
where ds=MAX_PT('alg_prd.ads_alg_materia_relate_di') 

SELECT * from cmdm.dim_itm_dish
where ds=MAX_PT('cmdm.dim_itm_dish') 

--bom物料集 6859168E102CF0DC0000000013965000 有536个物料
WITH test as (
    select a.*,b.material_code,c.status
        -- a.shopid,
        -- a.materia_relate_id,
        -- a.material_code,
        -- count(distinct b.material_code) materia_relate_cnt,
        -- count(distinct case when c.status=0 then c.material_code end) AS type_1,
        -- count(distinct case when c.status=1 then c.material_code end) AS type_2,
        -- SUM(case when c.material_code is null then 1 else 0 end) AS type_3
    from
    alg_prd.ads_alg_materia_relate_di AS a
    LEFT JOIN 
    alg_prd.ads_alg_materia_relate_di AS b
    ON a.shopid = b.shopid 
        and a.materia_relate_id = b.materia_relate_id
        and a.material_code <> b.material_code
    LEFT JOIN 
    (
        SELECT shopid,material_code,status
        FROM  alg_prd.ads_material_recommend_num_di AS a
        WHERE a.ds = 'result'
    ) c ON a.shopid = c.shopid and b.material_code = c.material_code
    where a.ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
    and b.ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
    -- GROUP BY a.shopid,a.materia_relate_id,a.material_code
)
SELECT * from test where
    a.material_code=3053796 and shopid='47449BA26A741771000163E32A49205C';



 and a.materia_relate_id='6859168E102CF0DC0000000013965000' 
 and a.shopid='47449BA26A741771000163E32A49205C'



SELECT *
FROM  alg_prd.ads_alg_materia_relate_di t1
where ds=MAX_PT('alg_prd.ads_alg_materia_relate_di') 
and materia_relate_id='6859168E102CF0DC0000000013965000' 
and shopid='47449BA26A741771000163E32A49205C'



SELECT 
    t1.shopid,t1.material_code,t1.materia_relate_id,type_1,type_2,type_3,
    case when type_1>0 then 1
        when type_2>0 then 2
        else 3 END AS type_id
FROM  alg_prd.ads_alg_materia_relate_di t1
LEFT JOIN
(SELECT a.shopid,a.materia_relate_id,
    count(distinct case when b.status=0 then b.material_code end) AS type_1,
    count(distinct case when b.status=1 then b.material_code end) AS type_2,
    max(if(b.material_code is null,1,0)) type_3
FROM alg_prd.ads_alg_materia_relate_di AS a
LEFT JOIN 
(
    SELECT shopid,material_code,status
    FROM  alg_prd.ads_material_recommend_num_di AS a
    WHERE a.ds = 'result'
)b ON a.shopid = b.shopid and a.material_code = b.material_code
WHERE a.ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
GROUP BY a.shopid,a.materia_relate_id
)t2 ON t1.shopid = t2.shopid and t1.materia_relate_id = t2.materia_relate_id
WHERE t1.ds=MAX_PT('alg_prd.ads_alg_materia_relate_di')
and t1.material_code=3053796 and t1.shopid='47449BA26A741771000163E32A49205C';


SELECT *
FROM alg_prd.ads_material_recommend_num_di 
where  ds = 'result' and  shopname='长沙二十三店' and material_code=4047361;


SELECT *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds=MAX_PT('alg_prd.ads_algo_material_recommend_check_df') and material_code=3053796
 and store_name='新余一店'; 

SELECT *
FROM  alg_prd.ads_alg_materia_relate_di t1
where ds=MAX_PT('alg_prd.ads_alg_materia_relate_di') and material_code=3053796
 and shopid='47449BA26A741771000163E32A49205C';


SELECT *
FROM  alg_prd.ads_alg_materia_relate_di t1
where ds=MAX_PT('alg_prd.ads_alg_materia_relate_di') 
and materia_relate_id='6859168E102CF0DC0000000013965000'


SELECT 
*
FROM (
    SELECT shopid,material_code,status
    FROM  alg_prd.ads_material_recommend_num_di AS a
    WHERE a.ds = 'result'
)t1
LEFT JOIN 
(
    SELECT a.shopid,a.material_code,a.materia_relate_id,b.status
    FROM alg_prd.ads_alg_materia_relate_di ) t2
    ON t1.shopid = t2.shopid and t1.material_code = t2.material_code
LEFT JOIN 
(SELECT a.shopid,a.material_code,a.materia_relate_id,b.status
    FROM alg_prd.ads_alg_materia_relate_di AS a
    LEFT JOIN 
    (
        SELECT shopid,material_code,status
        FROM  alg_prd.ads_material_recommend_num_di AS a
        WHERE a.ds = 'result'
    )b ON a.shopid = b.shopid and a.material_code = b.material_code
)t3 ON t1.shopid = t3.shopid and t1.materia_relate_id = t3.materia_relate_id







LEFT ANTI JOIN (SELECT shopid,materia_relate_id
    FROM alg_prd.ads_alg_materia_relate_di AS a
        INNER JOIN 
            store c  
        ON  a.shopid = c.pos_store_id
        INNER JOIN 
            customer_product cp1
        ON  c.customer_code = cp1.customer_code
        AND a.material_code = cp1.sap_code
    WHERE ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
    GROUP BY shopid,materia_relate_id HAVING COUNT(1) != 1) AS b
ON a.materia_relate_id = b.materia_relate_id
AND a.shopid = b.shopid
WHERE a.ds = MAX_PT('alg_prd.ads_alg_materia_relate_di')
GROUP BY a.shopid,a.material_code