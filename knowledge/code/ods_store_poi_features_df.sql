--odps sql 
--********************************************************************--
--创建时间:2022-09-20 14:06:44
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



--CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_store_poi_features_df
--(
--    store_code               STRING COMMENT '门店id',
--    store_name              STRING COMMENT '门店名称',
--    num_residence                  STRING COMMENT '住宅数量（380m）',
--    num_school               STRING COMMENT '学校数量（380m）',
--    num_shopping    STRING COMMENT '购物数量（380m）',
--    num_catering        STRING COMMENT '餐饮数量（380m）',
--    num_sights      STRING COMMENT '风景名胜数量（500m）',
--    etl_time              STRING COMMENT '数据写入时间'
--) 
--COMMENT '门店poi特征数量汇总表'
--PARTITIONED BY
--(
--    ds                    STRING
--);


INSERT OVERWRITE TABLE alg_prd.ods_store_poi_features_df PARTITION (ds='${bizdate}')
SELECT store_code,store_name
            ,SUM(CASE WHEN type LIKE '%商务住宅%' AND type LIKE '%住宅小区%' AND distance < 380 THEN 1 ELSE 0 END) num_residence    --住宅
            ,SUM(CASE WHEN type LIKE '%科教文化服务%' AND type LIKE '%学校%' AND distance < 380 THEN 1 ELSE 0 END) num_school    --学校
            ,SUM(CASE WHEN type LIKE '%购物服务%' AND (type LIKE '%商场%' 
                    OR type LIKE '%超级市场%' 
                    OR type LIKE '%综合市场%' 
                    OR type LIKE '%特色商业街%') AND distance < 380 THEN 1 ELSE 0 END) num_shopping --购物
            ,SUM(CASE WHEN type LIKE '%餐饮服务%' AND type LIKE '%中餐厅%' AND distance < 380 THEN 1 ELSE 0 END) num_catering    --餐饮
            ,SUM(CASE WHEN type LIKE '%风景名胜%' AND distance < 500 THEN 1 ELSE 0 END) num_sights    --风景名胜
      ,GETDATE() AS etl_time
            FROM alg_prd.ods_store_around_poi_mf WHERE ds = MAX_PT('alg_prd.ods_store_around_poi_mf')
            --AND store_code = '117252'
            group by store_code,store_name;



