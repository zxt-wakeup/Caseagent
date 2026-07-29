--odps sql 
--********************************************************************--
--创建时间:2025-04-01 10:46:29
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT shop_id,
        MAX(shop_name) AS shop_name,
        material_code,
        MAX(material_name) AS material_name
FROM udi.ods_chain_scm_material_change_record_df
WHERE ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE'
    AND change_time BETWEEN
        CONCAT(TO_CHAR(TO_DATE('${today-42}', 'yyyymmdd'),
                    'yyyy-mm-dd'),
            ' ',
            '08:00:00') AND
        CONCAT(TO_CHAR(TO_DATE('${today}', 'yyyymmdd'), 'yyyy-mm-dd'),
            ' ',
            '08:00:00')
    AND IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
        TO_CHAR(change_time, 'yyyymmdd'),
        TO_CHAR(dateadd(change_time, -1, 'dd'), 'yyyymmdd')) !=
        '20241231'
        AND shop_id='C13353E4E8000000A60000000016E000' AND material_code='3005198'
GROUP BY shop_id, material_code

SELECT *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025062811 and material_code='4700060' and store_name='新派合肥品牌一店'


	
SELECT * FROM 
alg_prd.src_algo_material_inspec_hood_df
WHERE ds=MAX_PT('src_algo_material_inspec_hood_df') 
and pos_store_id='C13353E4E8000000A60000000016E000' AND material_code='3005198'

SELECT 
    *
FROM alg_prd.dwd_strategy_inputdata_merge_di
WHERE ds=MAX_PT('alg_prd.dwd_strategy_inputdata_merge_di')
limit 1000


SELECT parent_category_name，
status,COUNT(1) cnt
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025050111 and is_distribute='是'
GROUP BY parent_category_name,status;


SELECT parent_category_name,
status,COUNT(1) cnt
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025042011 and is_distribute='是'
GROUP BY parent_category_name,status;


SELECT data_status,
status,COUNT(1) cnt
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025050111 and is_distribute='是' and status=2
GROUP BY data_status,status;




SELECT data_status,
status,COUNT(1) cnt
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025041912 and is_distribute='是' and status=2
GROUP BY data_status,status;


SELECT data_status,forecast,material_name,parent_category_name,store_name,status
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025042110 and is_distribute='是' and status=2


SELECT data_status,forecast,material_name,parent_category_name,store_name,status
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025041912 and is_distribute='是' and status=2




SELECT parent_category_name，
status,COUNT(1) cnt
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025041112 and is_distribute='是'
GROUP BY parent_category_name,status;

SELECT 
* 
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025041713
and material_code='4001543' and store_name in ('和海南京品牌一店','会丰泰州品牌一店');

SELECT 
*
FROM 
(
    SELECT 
        customer_code,sap_code 
        FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
) where sap_code='4001543'

SELECT * FROM 
alg_prd.ads_material_recommend_num_di
WHERE ds = 'result' AND material_code = '4001543' and shopname in ('和海南京品牌一店','会丰泰州品牌一店')   



SELECT * 
FROM 
alg_prd.ads_material_recommend_num_di t1 
INNER  JOIN 
(
    SELECT material_code,store_code
    FROM alg_prd.ads_algo_material_recommend_check_df
    WHERE ds = 2025061011 AND is_distribute='是' and recent_order_forbid_date_cnt>7
)t2 ON t1.material_code = t2.material_code AND t1.store_code = t2.store_code
WHERE ds = 'result'  limit 1000

