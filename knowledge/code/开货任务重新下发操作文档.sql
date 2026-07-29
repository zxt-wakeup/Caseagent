
set odps.sql.type.system.odps2 = true;
--1.当前数据备份
INSERT OVERWRITE TABLE alg_prd_dev.dwd_scm_sales_order_task_forecast_hf PARTITION (ds)
SELECT  
    *
FROM    
    alg_prd.dwd_scm_sales_order_task_forecast_hf
WHERE 
    ds = MAX_PT ('alg_prd.dwd_scm_sales_order_task_forecast_hf');

--2.和运营确认核查数据已修改好
--3.重跑抽数实例，src_feishu_material_check_experiment_01_df 常规任务是17点30的实例，早结单任务是10：30实例
--4.和运营确认需要重新下发的数据范围（门店和品类），将数据插入到下发表,版本号在末位+1（不能和原版本号一致）
--查出版本号
SELECT version FROM alg_prd.src_feishu_extract_material_recommend_check_df 
WHERE hs = MAX_PT ('alg_prd.src_feishu_extract_material_recommend_check_df') AND check_status = '已核查'
AND type IN ('experiment02','experiment01') AND status IN ('0','3')
GROUP BY version;
--替换版本号，筛选需要下发的数据
INSERT OVERWRITE TABLE alg_prd.dwd_scm_sales_order_task_forecast_hf PARTITION (ds)
SELECT  b.shop_id
        ,b.store_name AS  shop_name
        ,b.material_code
        ,b.material_name
        ,a.source_code
        ,NVL(a.recommend,0) AS recommend
        ,a.recommend_unit
        ,'' AS recommend_unit_code
        ,a.bussiness_type
        ,'版本号+1' AS version
        ,(SELECT MIN(deliver_date) FROM alg_prd.src_feishu_extract_material_recommend_check_df WHERE hs = '${todayhh}' AND check_status = '已核查'
        AND type IN ('experiment02','experiment01') AND status IN ('0','3')
        ) AS deliver_date
        ,b.parent_category_id AS parent_category_id
        ,b.parent_category_name AS parent_category_name
        ,b.material_replace_code
        ,a.hs
FROM    
    (SELECT * FROM alg_prd.src_feishu_extract_material_recommend_check_df WHERE hs = '${todayhh}' AND check_status = '已核查'
    AND type IN ('experiment02','experiment01') AND status IN ('0','3')
    ) a 
LEFT JOIN 
    (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) = ${calc_data}) b  
ON  a.data_id = b.data_id
WHERE b.store_name IN ('') AND b.parent_category_name IN ('')
;
--5.和后端张腾确认，已下发的任务已经处理完毕，可以重新下发了
--6.重跑实例 de_dwd_scm_sales_order_task_forecast_hf，de_dwd_scm_sales_order_task_forecast_version_hf （常规任务是17点30的实例，早结单任务是10：30实例）
--7.上边两个实例重跑完后，重跑实例 de_scm_sales_order_task_forecast_hf（常规任务是17点30的实例，早结单任务是10：30实例）
--8.登陆海豹后台验证任务下发情况，并通知运营下发完成