--odps sql 
--********************************************************************--
--创建时间:2023-09-05 16:35:53
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- ads表 ads_mbr_member_bill_channel_mi


CREATE TABLE IF NOT EXISTS uds_dev.ads_mbr_member_bill_channel_weight_mi
(
    data_id                         STRING COMMENT '数据id'
    ,adb_time                       STRING COMMENT '业务时间'
    ,etl_time                       DATETIME COMMENT '数据时间'
    ,store_code                     STRING COMMENT '门店编码'
    ,store_name                     STRING COMMENT '门店名称'
    ,activity_parent_type           STRING COMMENT '父活动类型'
    ,activity_type                  STRING COMMENT '子活动类型'
    ,activity_name                  STRING COMMENT '活动名称'
    ,busi_table_cou_weight          DOUBLE COMMENT '统计桌数_权重'
    ,table_num_assess_before_weight DOUBLE COMMENT '考核桌数_折算前_权重'
    ,table_num_assess_weight        DOUBLE COMMENT '考核桌数_权重'
)
PARTITIONED BY 
(
    ms                              STRING
)
STORED AS ALIORC
TBLPROPERTIES ('comment' = '会员消费优惠渠道区分权重')
;

SELECT  UUID() AS data_id -- 数据ID
        ,busi_date AS adb_time
        ,GETDATE() AS etl_time
        ,store_code
        ,store_name
        ,activity_parent_type
        ,activity_type
        ,activity_name
        ,SUM(busi_table_cou_weight) AS busi_table_cou_weight
        ,SUM(table_num_assess_before_weight) AS table_num_assess_before_weight
        ,SUM(table_num_assess_weight) AS table_num_assess_weight
FROM    (
            SELECT  busi_date
                    ,store_code
                    ,store_name
                    ,activity_parent_type
                    ,activity_type
                    ,activity_name
                    ,pos_id
                    ,(
                                busi_table_cou * weight
                    ) AS busi_table_cou_weight --统计桌数_权重
                    ,(
                                table_num_assess_before * weight
                    ) table_num_assess_before_weight --考核桌数_折算前_权重
                    ,(
                                table_num_assess * weight
                    ) table_num_assess_weight --考核桌数_权重
            FROM    (
                        SELECT  busi_date
                                ,store_code
                                ,store_name
                                ,activity_parent_type
                                ,activity_type
                                ,activity_name
                                ,pos_id
                                ,busi_table_cou --统计桌数
                                ,table_num_assess_before --考核桌数_折算前
                                ,table_num_assess --考核桌数
                                ,(
                                            reduce_money / total_reduce_money
                                ) AS weight
                        FROM    edw_prd_dev.dwd_mbr_bill_assess_detail_mi
                        WHERE   ms = '${month}'
                    ) t
        ) t
GROUP BY busi_date
         ,store_code
         ,store_name
         ,activity_parent_type
         ,activity_type
         ,activity_name
;


