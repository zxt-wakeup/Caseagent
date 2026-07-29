--odps sql 
--********************************************************************--
--创建时间:2022-11-04 16:25:48
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


select *
                            from cmdm.dim_pub_store_basic 
                            where ds = 20221106;

--查询门店情况
select *
FROM (SELECT store_code,status
    FROM uds.ads_kunlun_epidemic_effect_df b
                WHERE b.ds = '20221027' 
                    AND replace(substr(b.d_date,1,10),'-','') = '20221025'
                    AND store_code IN (select store_code 
                        from cmdm.dim_pub_store_basic 
                        where ds = 20221025 
                        and store_type = '大陆' AND store_status_code = '0')) a
    JOIN (SELECT store_code,status
        FROM uds.ads_kunlun_epidemic_effect_df b
                    WHERE b.ds = '20221027' 
                        AND replace(substr(b.d_date,1,10),'-','') = '20221026'
                        AND store_code IN (select store_code 
                            from cmdm.dim_pub_store_basic 
                            where ds = 20221026 
                            and store_type = '大陆' AND store_status_code = '0')) b
    ON a.store_code = b.store_code
    AND a.status <> b.status
;

--25号之前填报疫情

SELECT b.*,ba.store_status_code
        FROM uds.ads_kunlun_epidemic_effect_df b 
        LEFT JOIN (select store_code,ds,store_status_code
                            from cmdm.dim_pub_store_basic 
                            where ds = 20221106
                            and store_type = '大陆' AND store_status_code = '0') ba
        ON replace(substr(b.d_date,1,10),'-','') = ba.ds
       AND b.store_code = ba.store_code
    WHERE b.ds = '20221107' 
    --AND replace(substr(b.d_date,1,10),'-','') <= 20221106
    AND store_name like '%银川三%'
    AND replace(substr(b.d_date,1,10),'-','') >= 20221030
;

--查询连续25，6，7，8，9连续填报疫情门店
SELECT b.*,ba.store_status_code
        FROM uds.ads_kunlun_epidemic_effect_df b 
        LEFT JOIN (select store_code,ds,store_status_code
                            from cmdm.dim_pub_store_basic 
                            where ds IN (20221025,20221026,20221027,20221028,20221029)
                            and store_type = '大陆' AND store_status_code = '0') ba
        ON replace(substr(b.d_date,1,10),'-','') = ba.ds
       AND b.store_code = ba.store_code
    WHERE b.ds = '20221029'
    AND b.store_code in (SELECT store_code
        FROM uds.ads_kunlun_epidemic_effect_df b1
        WHERE b1.ds = 20221029
        AND replace(substr(b1.d_date,1,10),'-','') = 20221025 )
    AND b.store_code in (SELECT store_code
        FROM uds.ads_kunlun_epidemic_effect_df b1
        WHERE b1.ds = 20221029
        AND replace(substr(b1.d_date,1,10),'-','') = 20221026 )
    AND b.store_code in (SELECT store_code
        FROM uds.ads_kunlun_epidemic_effect_df b1
        WHERE b1.ds = 20221029
        AND replace(substr(b1.d_date,1,10),'-','') = 20221027 )
    AND b.store_code in (SELECT store_code
        FROM uds.ads_kunlun_epidemic_effect_df b1
        WHERE b1.ds = 20221029
        AND replace(substr(b1.d_date,1,10),'-','') = 20221028 )
    AND b.store_code in (SELECT store_code
        FROM uds.ads_kunlun_epidemic_effect_df b1
        WHERE b1.ds = 20221029
        AND replace(substr(b1.d_date,1,10),'-','') = 20221029 )
    AND replace(substr(b.d_date,1,10),'-','') IN (20221025,20221026,20221027,20221028,20221029)


--疫情特征查看 1025
SELECT *
FROM alg_prd.dwd_forecast_dish_calssify_features_di_yq
WHERE ds = 20221031
AND store_code = '108400'
;
--疫情特征查看 1025
SELECT *
FROM alg_prd.dwd_forecast_dish_calssify_features_di_yq
WHERE ds = 20221026
AND store_code = '114450'
AND type = '0301'
;

--实际销量


SELECT *
FROM alg_prd.ads_forecast_dish_calssify_evaluation_di
WHERE ds >= 20220801
AND store_code = '119959'
AND model = 'lgbm'
;

--疫情模型销量

SELECT *
FROM alg_prd_Dev.dwd_forecast_dish_calssify_model_di
WHERE ds >= 20220801
AND store_code = '119959'
AND source = 'lgbm'
AND dish_type_children_code = '0301'
;

--准确率比对

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221027'
              AND ds = 20221025
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221027' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221025' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221025'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                ) 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
--AND a.store_code = '101591'
group by adb_time

union all

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221028'
              AND ds = 20221026
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221028'  
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221026' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221026'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                ) 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
--AND a.store_code = '101591'
group by adb_time

union all

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221029'
              AND ds = 20221027
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221029'   
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221027' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221027'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
--AND a.store_code = '101591'
AND a.store_code IN ('105041','118620','114450','104446','120801','102256','109325','108766','101777','116220','122827','111280','116094','122295','110183','106908','121010','118155','109540','111745','111781','112833','111849','111735','103831','105474','102140','123917','104519','108267','108200','103870','105692','118954','105284','112884','105915','123085','115439','117982','103473','108435','105031','121948','114629','118974','118401','116848','110245','108724','105522','123556','120969','103752','111755','109429','110354','108669','121735','124061','101629','117305','110776','121442','107763','120631','106715','109591','114018','108007','114387','120651','110766','111664','119852','112011','110344','115439','122179','106840','105135','105234','114672','118512','106576','101591','112252','108652','124259','114261','106534','116156','111859','114171','114998','101103','120042','116670','115407','103076','123604','105427','121510','104190','116858','104406','123646','104036','123006')
group by adb_time;


--将填报疫情门店营业数据列出来

---准确率
select  adb_time,count(distinct a.store_code)
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221027'
              AND ds = 20221025
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221027' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221025' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221025'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                ) 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
--AND a.store_code = '101591' 
group by adb_time

union all

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221028'
              AND ds = 20221026
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221028'  
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221026' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221026'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                )  
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
--AND a.store_code = '101591'
group by adb_time

union all

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221029'
              AND ds = 20221027
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221029'   
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221027' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221027'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                )
 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time
union all

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221030'
              AND ds = 20221028
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221030'   
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221028' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221028'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                )
 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time
union all

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221031'
              AND ds = 20221029
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221031'   
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221029' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221029'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                )
 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time
union all

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221101'
              AND ds = 20221030
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221101'   
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221030' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221030'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                )
 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time
union all

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221102'
              AND ds = 20221031
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221102'   
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221031' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221031'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                )
 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time
union all

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221103'
              AND ds = 20221101
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221103'   
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221101' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221101'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                )
 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time
union all

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221104'
              AND ds = 20221102
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221104'   
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221102' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221102'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                )
 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;


------29日差别大27日差别小

--25预测27特征
select  a.adb_time,a.store_code,a.dish_type_children_code
    ,a.pred_qty AS "预测销量"
    ,a.real_qty AS "实际销量"
    ,IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0)/real_qty AS "正向综合"
    ,IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0)/real_qty AS "负向综合"
    ,ABS(a.real_qty-a.pred_qty)/real_qty AS "综合"
    ,IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0)/1 AS "正向badcase"
    ,IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0)/1 AS "负向badcase"
    ,IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0)/1 AS "综合badcase"


    , b.forecast_qty AS "预测销量"
    ,IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0)/real_qty AS "正向综合"
    ,IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0)/real_qty AS "负向综合"
    ,ABS(a.real_qty-b.forecast_qty)/real_qty AS "综合"
    ,IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0)/1 AS "正向badcase"
    ,IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0)/1 AS "负向badcase"
    ,IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0)/1 AS "综合badcase"
    ,tz.*
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221027'
              AND ds = 20221025
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
    LEFT JOIN (SELECT * FROM alg_prd.dwd_forecast_dish_calssify_features_di_yq 
                WHERE ds = 20221027
                AND store_code = '115439'
                AND adb_time >= 20221025) tz
        ON  a.store_code = tz.store_code
        AND a.dish_type_children_code = tz.type
        AND a.adb_time = tz.adb_time + 2
WHERE MODEL = 'lgbm'
AND a.ds = '20221027'   
AND a.store_code = '115439'  
union all

--26预测28特征
select  a.adb_time,a.store_code,a.dish_type_children_code
    ,a.pred_qty AS "预测销量"
    ,a.real_qty AS "实际销量"
    ,IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0)/real_qty AS "正向综合"
    ,IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0)/real_qty AS "负向综合"
    ,ABS(a.real_qty-a.pred_qty)/real_qty AS "综合"
    ,IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0)/1 AS "正向badcase"
    ,IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0)/1 AS "负向badcase"
    ,IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0)/1 AS "综合badcase"


    , b.forecast_qty AS "预测销量"
    ,IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0)/real_qty AS "正向综合"
    ,IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0)/real_qty AS "负向综合"
    ,ABS(a.real_qty-b.forecast_qty)/real_qty AS "综合"
    ,IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0)/1 AS "正向badcase"
    ,IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0)/1 AS "负向badcase"
    ,IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0)/1 AS "综合badcase"
    ,tz.*
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221028'
              AND ds = 20221026
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
    LEFT JOIN (SELECT * FROM alg_prd.dwd_forecast_dish_calssify_features_di_yq WHERE ds = 20221027
                AND store_code = '115439'
                AND adb_time >= 20221026) tz
        ON  a.store_code = tz.store_code
        AND a.dish_type_children_code = tz.type
        AND a.adb_time = tz.adb_time + 2
WHERE MODEL = 'lgbm'
AND a.ds = '20221028'   
AND a.store_code = '115439'  
union all
--27预测29特征
select  a.adb_time,a.store_code,a.dish_type_children_code
    ,a.pred_qty AS "预测销量"
    ,a.real_qty AS "实际销量"
    ,IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0)/real_qty AS "正向综合"
    ,IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0)/real_qty AS "负向综合"
    ,ABS(a.real_qty-a.pred_qty)/real_qty AS "综合"
    ,IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0)/1 AS "正向badcase"
    ,IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0)/1 AS "负向badcase"
    ,IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0)/1 AS "综合badcase"


    , b.forecast_qty AS "预测销量"
    ,IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0)/real_qty AS "正向综合"
    ,IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0)/real_qty AS "负向综合"
    ,ABS(a.real_qty-b.forecast_qty)/real_qty AS "综合"
    ,IF(b.forecast_qty-a.real_qty>20 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.3,1,0)/1 AS "正向badcase"
    ,IF(a.real_qty-b.forecast_qty>20 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0)/1 AS "负向badcase"
    ,IF(ABS(a.real_qty-b.forecast_qty)>20 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.3,1,0)/1 AS "综合badcase"
    ,tz.*
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221029'
              AND ds = 20221027
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
    LEFT JOIN (SELECT * FROM alg_prd.dwd_forecast_dish_calssify_features_di_yq WHERE ds = 20221027
                AND store_code = '115439'
                AND adb_time >= 20221027) tz
        ON  a.store_code = tz.store_code
        AND a.dish_type_children_code = tz.type
        AND a.adb_time = tz.adb_time + 2
WHERE MODEL = 'lgbm'
AND a.ds = '20221029'   
AND a.store_code = '115439'  
;