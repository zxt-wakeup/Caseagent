--odps sql 
--********************************************************************--
--创建时间:2025-04-25 10:57:12
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH unit AS 
    (SELECT 
        material_unit_code,c.unit_name AS material_unit_name,material_code,unit_denominator ,unit_molecule,material_base_unit_code,b.unit_name 
        ,unit_molecule/unit_denominator rate
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) c 
    ON  a.material_unit_code = c.unit_code
    WHERE 
        ds = '${bizdate}'
    ),
unit_groupby_1 AS (
    SELECT material_unit_name,material_code,COUNT(distinct rate) cnt
    FROM unit
    WHERE material_code is not null
    GROUP BY material_unit_name,material_code
    HAVING cnt > 1
)
,unit_new AS (
    SELECT 
    a.*,c.unit_denominator ,c.unit_molecule,c.rate
    FROM unit_groupby_1 a
    LEFT JOIN unit c
    ON a.material_unit_name=c.material_unit_name AND a.material_code=c.material_code
)

SELECT * FROM unit 
where material_code='4050985' and material_unit_name='瓶';

SELECT count(DISTINCT material_code) --  a.material_code,a.material_base_unit_name
FROM 
    alg_prd.ads_algo_material_recommend_check_df a
    LEFT ANTI JOIN  unit b
    ON a.material_code = b.material_code AND a.material_base_unit_name = b.material_unit_name AND a.material_base_unit_code = b.material_unit_code
WHERE 
    ds = MAX_PT('alg_prd.ads_algo_material_recommend_check_df')
;

SELECT *
FROM 
    alg_prd.dwd_jxc_scm_stock_material_unit_df a 
WHERE a.ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df') 
AND material_code='4050985' ;

SELECT * FROM 
alg_prd.ads_algo_material_recommend_check_df a
WHERE 
ds = MAX_PT('alg_prd.ads_algo_material_recommend_check_df')
and material_code='4050985'
;


SELECT 
 *
FROM 
(
    SELECT * FROM 
    alg_prd_dev.ads_algo_material_recommend_check_df a
    WHERE 
    ds = 2025042713
)t1
LEFT ANTI  JOIN 
(
    SELECT * FROM 
    alg_prd.ads_algo_material_recommend_check_df a
    WHERE 
    ds = 2025042713
)t2 ON t1.material_code = t2.material_code and t1.shop_id = t2.shop_id



