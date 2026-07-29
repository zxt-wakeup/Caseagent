--odps sql 
--********************************************************************--
--创建时间:2025-04-17 13:51:33
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--- 1664
SELECT
 *
FROM  
(
    SELECT 
    material_code,shop_id,COUNT(1) cnt
    FROM 
    alg_prd.ads_algo_material_recommend_check_df
    WHERE ds=2025042512
    GROUP BY material_code,shop_id
)
WHERE cnt > 1;

SELECT
 *
FROM  
(
    SELECT 
    material_code,store_code,COUNT(1) cnt
    FROM 
    (
    select store_code,material_code,hecha_group
    from alg_prd.ads_result_doudi_order_df
    where ds=MAX_PT('alg_prd.ads_result_doudi_order_df')
    )
    GROUP BY material_code,store_code
)
WHERE cnt > 1;

select store_code,material_code,hecha_group
from alg_prd.ads_result_doudi_order_df
where ds=MAX_PT('alg_prd.ads_result_doudi_order_df') GROUP BY store_code,material_code,hecha_group



SELECT
 *
FROM  
(
    SELECT 
    material_code,pos_store_id,COUNT(1) cnt
    FROM 
    alg_prd.dwd_strategy_inputdata_merge_di
    WHERE ds=2025042510
    GROUP BY material_code,pos_store_id
)
WHERE cnt > 1;

SELECT * FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds=2025042511 AND shop_id='E0141CDA38000000B800000000140000' 
AND material_code='3009269';

SELECT * FROM 
alg_prd.dwd_strategy_inputdata_sealstock_normal_remake
WHERE ds=2025042511 and pos_store_id='40590FF86A7CD7B9000163E06628F045'
 and material_code='4001081';



SELECT *
FROM alg_prd.dwd_strategy_inputdata_merge_di
WHERE ds=2025042116 and pos_store_id='46F75C3596641452000163E32A492095'
 and material_code='4041385';


SELECT *
FROM alg_prd.dwd_strategy_inputdata_remake
WHERE ds=2025042111 and pos_store_id='46F75C3596641452000163E32A492095'
 and material_code='4041385';

SELECT 
        *
FROM alg_prd.src_algo_material_inspec_hood_df 
WHERE ds = MAX_PT('alg_prd.src_algo_material_inspec_hood_df')
 and pos_store_id='46F75C3596641452000163E32A492095'
 and material_code='4041385'

SELECT * FROM alg_prd.dwd_algo_material_recommend_abnormal_flag_di
WHERE ds = MAX_PT("alg_prd.dwd_algo_material_recommend_abnormal_flag_di") AND ds >='${bizdate}'
 and shop_id='46F75C3596641452000163E32A492095'
 and material_code='4041385'


SELECT shop_id,material_code,count(1) cnt FROM alg_prd.dwd_algo_material_recommend_abnormal_flag_di
WHERE ds = MAX_PT("alg_prd.dwd_algo_material_recommend_abnormal_flag_di") 
GROUP BY shop_id,material_code
HAVING cnt>1



SELECT order_data,material_code,shop_id,material_name
FROM alg_prd.ads_seal_stock_all_index_di
WHERE ds >= '${biz-7}'
 and shop_id='46F75C3596641452000163E32A492095'
 and material_code='4041385'
 GROUP BY order_data,material_code,shop_id,material_name




SELECT *
    FROM 
    alg_prd.ads_algo_material_recommend_check_df
    WHERE ds=2025041711 and shop_id='C133536B68000000A60000000016E000'
     and material_code='3023676';


SELECT
 *
FROM  
(
    SELECT 
    version,COUNT(1) cnt
    FROM 
    alg_prd.ads_material_recommend_num_di
    WHERE ds='20250420'
    GROUP BY version
)
WHERE cnt > 1;

SELECT 
*
FROM 
alg_prd.ads_material_recommend_num_di
WHERE ds='result' AND shopid='4010F6F09A77ACE2000163E06628F01F'
    and material_code='4029156';


SELECT shop_id,material_code,change_type,busi_date,COUNT(1) cnt 
FROM alg_prd.dws_chain_scm_material_change_record_df
WHERE ds=20250416
GROUP BY shop_id,material_code,change_type,busi_date
HAVING cnt > 1;


SELECT pos_store_id,material_code,COUNT(1) cnt 
FROM alg_prd.dwd_strategy_inputdata_merge_di
WHERE ds=2025042110
GROUP BY pos_store_id,material_code
HAVING cnt > 1;





SELECT
 COUNT(1)
FROM  
(
    SELECT 
    material_code,shop_id
    FROM 
    alg_prd.ads_algo_material_recommend_check_df
    -- WHERE ds=2025041711
    where ds=2025041611
)

