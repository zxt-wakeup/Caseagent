--odps sql 
--********************************************************************--
--创建时间:2023-08-14 17:16:20
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd_dev.dwd_scm_sales_order_task_forecast_hf PARTITION (ds)
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4002270'
        ,'省略'
        ,'4002270011'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231218102961'
        ,'20231218'
        ,'112'
        ,'果蔬'
        ,'2023121813'
UNION ALL 
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4002157'
        ,'省略'
        ,'4002157003'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231218102961'
        ,'20231218'
        ,'112'
        ,'果蔬'
        ,'2023121813'
        UNION ALL 
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4000963'
        ,'省略'
        ,'4000963021'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231218102961'
        ,'20231218'
        ,'112'
        ,'果蔬'
        ,'2023121813'
        UNION ALL 
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4002837'
        ,'省略'
        ,'4002837009'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231218102961'
        ,'20231218'
        ,'112'
        ,'果蔬'
        ,'2023121813'
UNION ALL 
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4720041'
        ,'省略'
        ,'4720041003'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231218102961'
        ,'20231218'
        ,'112'
        ,'果蔬'
        ,'2023121813'
    UNION ALL 
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4001501'
        ,'省略'
        ,'4001501005'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231218102961'
        ,'20231218'
        ,'112'
        ,'果蔬'
        ,'2023121813'
UNION ALL 
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4001247'
        ,'省略'
        ,'4001247021'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231218102961'
        ,'20231218'
        ,'112'
        ,'果蔬'
        ,'2023121813'
        UNION ALL 
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4001054'
        ,'省略'
        ,'4001054007'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231218102961'
        ,'20231218'
        ,'112'
        ,'果蔬'
        ,'2023121813'
UNION ALL 
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4003393'
        ,'省略'
        ,'4003393005'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231218102961'
        ,'20231218'
        ,'112'
        ,'果蔬'
        ,'2023121813'

;









SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4000970'
        ,'省略'
        ,'4000970010'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'112'
        ,'果蔬'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4019307'
        ,'省略'
        ,'4019307002'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'112'
        ,'果蔬'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'1000155'
        ,'省略'
        ,'18645203001'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'112'
        ,'果蔬'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4006788'
        ,'省略'
        ,'4006788010'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'112'
        ,'果蔬'
        ,'2023120513'
UNION ALL  
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4000630'
        ,'省略'
        ,'4000630019'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231206102960'
        ,'20231206'
        ,'110'
        ,'保鲜'
        ,'2023120513'
UNION ALL  
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4000857'
        ,'省略'
        ,'4000857057'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231206102960'
        ,'20231206'
        ,'110'
        ,'保鲜'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4002837'
        ,'有籽麒麟西瓜'
        ,'4002837009'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'ZS'
        ,'20231206102960'
        ,'20231206'
        ,'112'
        ,'果蔬'
        ,'2023120513'
UNION ALL 
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4016829'
        ,'84消毒液（标洁，4L*4桶/件）'
        ,'4016829005'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'114'
        ,'杂货'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4000571'
        ,'荷兰黄瓜-0'
        ,'4000571021'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'112'
        ,'果蔬'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'3012738'
        ,'小郡肝（2KG/包）'
        ,'12497150001'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'113'
        ,'冷冻'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'3012050'
        ,'脆口青笋丁调味料（140G/包）'
        ,'3012050002'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'112'
        ,'果蔬'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'3000061'
        ,'麻辣滑牛（8KG/包）'
        ,'13871605041'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'113'
        ,'冷冻'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'1000168'
        ,'八角'
        ,'1000168134'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'114'
        ,'杂货'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'1000166'
        ,'香葱'
        ,'1000166031'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'112'
        ,'果蔬'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'1000099'
        ,'莲菜'
        ,'1000099015'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'112'
        ,'果蔬'
        ,'2023120513'
UNION ALL
SELECT  'C133524D90000000A60000000016E000'
        ,'西安十店'
        ,'4001694'
        ,'西凤华山论剑10年45度（500M*6瓶/件）'
        ,'4001694007'
        ,1
        ,''
        ,'' AS recommend_unit_code
        ,'FZS'
        ,'20231206102960'
        ,'20231206'
        ,'C25A97FCD00000008E0000000035700A'
        ,'酒水'
        ,'2023120513'
;

INSERT OVERWRITE TABLE alg_prd_dev.alg_backflow_flag PARTITION (type = 'scm_sales_order_task_forecast')
SELECT 
    'scm_sales_order_task_forecast' AS key
    ,CAST(version AS bigint) AS value
FROM 
    alg_prd_dev.dwd_scm_sales_order_task_forecast_hf
WHERE 
    ds = '${today}'
GROUP BY
    version
;


SELECT 
    a.shop_id
    ,a.shop_name
    ,material_code
    ,material_name
    ,source_code
    ,recommend
    ,recommend_unit
    ,'' AS recommend_unit_code
    ,bussiness_type
    ,version
    ,deliver_date
    ,'${today}'
FROM 
    (SELECT  
        a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.source_code
        ,a.recommend
        ,a.recommend_unit
        ,a.bussiness_type
        ,a.version
        ,a.deliver_date
        ,b.material_replace_code
    FROM    alg_prd.ods_feishu_material_recommend_check_di a
    INNER JOIN 
        (SELECT 
            material_code,MAX(material_replace_code) AS material_replace_code
        FROM alg_prd.src_algo_material_recommend_replace_df
        WHERE ds = MAX_PT ('alg_prd.src_algo_material_recommend_replace_df')
        GROUP BY material_code
        ) b
    ON a.material_code = b.material_code
    WHERE   a.hs = '${today}'
    AND a.type = 'full_category'
    ) a 
INNER JOIN 
    (SELECT 
    a.shop_id,a.shop_name,b.material_replace_code
    ,SUM(IF(a.status IN (0,3),1,0)) AS flag
FROM 
    (SELECT  
        shop_id
        ,shop_name
        ,status
        ,material_code
    FROM    alg_prd.ods_feishu_material_recommend_check_di
    WHERE   hs = '${today}'
    AND     check_status = '已核查'
    AND type = 'full_category'
    ) a 
INNER JOIN 
    (SELECT 
        material_code,MAX(material_replace_code) AS material_replace_code
    FROM alg_prd.src_algo_material_recommend_replace_df
    WHERE ds = MAX_PT ('alg_prd.src_algo_material_recommend_replace_df')
    GROUP BY material_code
    ) b   
ON  a.material_code = b.material_code
GROUP BY 
    a.shop_id,a.shop_name,b.material_replace_code
HAVING 
    SUM(IF(a.status IN (0,3),1,0)) = 0
    ) b 
ON a.material_replace_code = b.material_replace_code AND a.shop_id = b.shop_id

