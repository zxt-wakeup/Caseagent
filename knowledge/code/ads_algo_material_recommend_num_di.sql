--@exclude_input=alg_prd.algo_smartorder_order_task_hi
--@exclude_input=alg_prd.ads_material_recommend_num_di
--odps sql 
--********************************************************************--
--创建时间:2023-01-16 18:47:34
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SET odps.pypy.enabled = FALSE;
SET odps.isolation.session.enable=true;
SET odps.sql.python.version=cp37;

INSERT INTO TABLE alg_prd.ads_algo_material_recommend_num_di PARTITION (ds='${calc_date}')
SELECT 
    uuid() AS data_id,
    store_code
    , shopid
    , shopname
    , material_name
    , a.material_code
    , recommendnum
    , recommendunit
    , recommendunitcode
    , turnunitcode
    , turnunitname
    , sourcecode
    , unitdenominator
    , unitmolecule
    , orderdate
    , currentdate
    , a.version
    , calc_log
    , err_log
    ,'${calc_date}'   AS  adb_time
    ,SUBSTR(version,9,2) AS adb_hour
    ,TO_DATE('${calc_date}','yyyymmdd') AS data_time
    ,getdate() AS etl_time
    ,a.status
    ,c.category_name
    ,c.parent_category_name
    ,NVL(GET_JSON_OBJECT(a.calc_log,'$.order_type'),"") AS order_type
    FROM 
    alg_prd.ads_material_recommend_num_di a 
    JOIN 
        (SELECT 
            material_code,category_name,parent_category_name
        FROM 
            udi.src_chain_scm_material_category_rel_df
        WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
        GROUP BY material_code,category_name,parent_category_name
        ) c 
    ON  a.material_code = c.material_code
    WHERE a.ds = 'result'
;