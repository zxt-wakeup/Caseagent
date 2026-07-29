--@exclude_input=udi.src_chain_scm_wf_largess_df
--@exclude_input=udi.src_ipms_wf_dish_report_di
--@exclude_input=alg_prd.src_algo_dish_new_is_regard_di
--odps sql 
--********************************************************************--
--创建时间:2024-12-05 14:18:04
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--CREATE TABLE IF NOT EXISTS alg_prd.ads_algo_dish_new_is_regard_di(
--	 dish_code STRING COMMENT '菜品编码',
--	 dish_name STRING COMMENT '菜品名称',
--	 source_type STRING COMMENT '上架类型',
--	 status_type STRING COMMENT '审批流程',
--	 submit_time STRING COMMENT '提报时间',
--	 create_time STRING COMMENT '创建时间',
--	 create_user_name STRING COMMENT '申请人',
--	 dish_type STRING COMMENT '提报类型',
--	 is_regard STRING COMMENT '是否需要预测关注'
--) 
--PARTITIONED BY (ds STRING) 
--STORED AS ALIORC  
--TBLPROPERTIES ('comment'='新菜品预警(过去7天至今)');

INSERT OVERWRITE TABLE alg_prd.ads_algo_dish_new_is_regard_di PARTITION(ds = '${today}')
SELECT dish_code
      ,dish_name
      ,CASE WHEN source = 2 THEN '选品'
            WHEN source = 3 THEN '招标'
            WHEN source = 4 THEN '新品储备'
            WHEN source = 5 THEN '新品上架'
            WHEN source = 6 THEN '储备上架'
        END AS source_type
      ,CASE WHEN status = 0 THEN '未提交'
            WHEN STATUS = 1 THEN '待审核'
            WHEN STATUS = 2 THEN '审核中'
            WHEN STATUS = 3 THEN '审核不通过'
            WHEN STATUS = 6 THEN '审核通过'
            WHEN STATUS = 7 THEN '归档'
          END AS status_type
       ,submit_time
       ,create_time
       ,create_user_name
      ,'新品提报' AS dish_type
      ,'关注' AS is_regard
FROM udi.src_ipms_wf_dish_report_di
WHERE ds = MAX_PT('udi.src_ipms_wf_dish_report_di')
  AND dr = 0
  AND REPLACE(SUBSTR(create_time,1,10),'-','') >= '${bizdate_7}'
UNION ALL
SELECT dish_code
      ,dish_name
      ,'赠品上架' AS source_type
      ,CASE WHEN status = 0 THEN '未提交'
            WHEN STATUS = 1 THEN '待审核'
            WHEN STATUS = 2 THEN '审核中'
            WHEN STATUS = 3 THEN '审核不通过'
            WHEN STATUS = 6 THEN '审核通过'
            WHEN STATUS = 7 THEN '归档'
        END AS status_type
     ,submit_time
     ,create_time
     ,create_user_name
     ,'赠品提报' AS dish_type
     ,'不关注' AS is_regard
FROM udi.src_chain_scm_wf_largess_df
WHERE ds = MAX_PT('udi.src_chain_scm_wf_largess_df') 
  AND dr = 0
  AND REPLACE(SUBSTR(create_time,1,10),'-','') >= '${bizdate_7}'
  ;



--回抽插入数据表
INSERT OVERWRITE TABLE alg_prd.ods_algo_dish_new_is_regard_di PARTITION (ds = '${today}')
SELECT 
    dish_code,
    dish_name,
    source_type,
    status_type,
    submit_time,
    create_time,
    create_user_name,
    dish_type,
    is_regard
FROM 
    (
    SELECT         
            dish_code,
            dish_name,
            source_type,
            status_type,
            submit_time,
            create_time,
            create_user_name,
            dish_type,
            is_regard,
        ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY rn DESC) rn 
    FROM 
        (
        SELECT            
            dish_code,
            dish_name,
            source_type,
            status_type,
            submit_time,
            create_time,
            create_user_name,
            dish_type,
            is_regard,
            0 AS rn
        FROM alg_prd.ods_algo_dish_new_is_regard_di
        WHERE   ds = MAX_PT ('alg_prd.ods_algo_dish_new_is_regard_di')
        UNION ALL 
        SELECT
            dish_code,
            dish_name,
            source_type,
            status_type,
            submit_time,
            create_time,
            create_user_name,
            dish_type,
            is_regard,
            1 AS rn
        FROM alg_prd.src_algo_dish_new_is_regard_di
        WHERE   ds = MAX_PT ('alg_prd.src_algo_dish_new_is_regard_di')
        ) 
    )
WHERE rn = 1
