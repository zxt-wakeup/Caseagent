--@exclude_input=udi.src_feishu_dish_category_df
--@exclude_input=alg_prd.src_feishu_taste_dish_df
--odps sql 
--********************************************************************--
--创建时间:2025-05-14 19:47:38
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE alg_prd.ads_alg_dish_recommend_base_data_history_agg_df PARTITION (ds = '${bizdate}')
SELECT 
    a.mbr_id,
    a.dish_category_code,
    CONCAT_WS(',',COLLECT_SET(dish_code)) AS dish_code_list,
    SIZE(COLLECT_SET(dish_code)) AS dish_list_size
FROM 
(
    select pos_id,store_name,mbr_id,a.dish_code,a.dish_name,a.ds,dish_category_code
        ,ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY order_dish_time) AS rn 
    from edw_prd.dwd_trd_order_di a
    INNER JOIN 
    (
        select dish_code,dish_category_code
        from alg_prd.src_feishu_taste_dish_df
        where ds=MAX_PT('alg_prd.src_feishu_taste_dish_df') and dish_category_code in ('3003')
        group by dish_code,dish_category_code
        UNION 
        SELECT dish_code,dish_category_code
        FROM udi.src_feishu_dish_category_df
        WHERE ds=MAX_PT('udi.src_feishu_dish_category_df') -- and dish_category_code in ('3003','3009','3012','3001','3004','3005','3008','3010','3013','3014' )
        GROUP BY dish_code,dish_category_code
    ) b
    ON a.dish_code = b.dish_code
    where a.ds > TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-730,'dd'),'yyyymmdd') 
        and nvl(dish_abnormal_status,'') not in ('retreat','freeCharge','gift','freeBenefit')--去除退赠免黑海权益
)a 
where rn<=50
GROUP BY a.mbr_id,a.dish_category_code

-- CREATE TABLE IF NOT EXISTS ads_alg_dish_recommend_base_data_history_agg_df(
-- 	mbr_id STRING COMMENT '会员ID',
--     mbr_label STRING COMMENT '会员标签',
-- 	dish_code_list STRING COMMENT '近2年购买菜品列表',
--     dish_list_size BIGINT COMMENT '近2年购买辣口味菜品数量'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '日期') 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='菜品推荐基础数据');


