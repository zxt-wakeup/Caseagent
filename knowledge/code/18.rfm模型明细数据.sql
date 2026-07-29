--odps sql 
--********************************************************************--
--创建时间:2023-11-13 10:34:01
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

SELECT  COUNT(1)
FROM    uds_dev.ads_mbr_rfm_detail_df
where ds = '${bizdate}' 
;

-- 日期	大区	省份	城市	门店名称	会员id	昵称	注册时间	
-- RFM标签	RFM标签结果	R最近一次到店时间	R评定结果	F近一年消费次数	F评定结果	M近一年消费金额	M评定结果	是否需要关注	
-- 本月消费次数	本月消费金额
DROP TABLE alg_prd_dev.ads_mbr_rfm_detail_df
;

CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_mbr_rfm_detail_df
(
    data_id                      STRING COMMENT '数据ID'
    ,busi_date                   STRING COMMENT '日期'
    ,manager_region_name         STRING COMMENT '大区'
    ,belong_province_name        STRING COMMENT '省份'
    ,belong_city_name            STRING COMMENT '城市'
    ,belong_store_name           STRING COMMENT '门店名称'
    ,mbr_id                      STRING COMMENT '会员id'
    ,mbr_name                    STRING COMMENT '姓名'
    ,nick_name                   STRING COMMENT '昵称(会员不可见)'
    ,app_pnp_name                STRING COMMENT '捞粉名(会员可见)'
    ,reg_time                    DATETIME COMMENT '注册时间'
    ,rfm_type                    STRING COMMENT 'RFM标签'
    ,label_result                STRING COMMENT 'RFM标签结果'
    ,r                           STRING COMMENT 'R最近一次到店时间'
    ,r_type                      STRING COMMENT 'R评定结果'
    ,f                           STRING COMMENT 'F近一年消费次数'
    ,f_type                      STRING COMMENT 'F评定结果'
    ,m                           STRING COMMENT 'M近一年消费金额'
    ,m_type                      STRING COMMENT 'M评定结果'
    ,pos_num_cur_month           STRING COMMENT '本月消费次数'
    ,actual_bill_money_cur_month STRING COMMENT '本月消费金额'
    ,etl_time                    DATETIME COMMENT '数据写入时间'
)
PARTITIONED BY 
(
    ds                           STRING COMMENT '日分区'
)
STORED AS ALIORC
TBLPROPERTIES ('comment' = 'rfm模型明细看板')
;

;

CREATE TABLE alg_prd_dev.ads_mbr_rfm_detail_df
LIFECYCLE 1 AS
SELECT  UUID() AS data_id -- 数据ID
        ,belong.ds AS adb_time --日期
        ,dim_store.manager_region_name --大区
        ,belong.belong_province_name --省份
        ,belong.belong_city_name --城市
        ,belong.belong_store_name --门店名称
        ,belong.mbr_id --会员id
        ,dim_mbr.mbr_name --昵称
        ,dim_mbr.nick_name --昵称
        ,dim_mbr.app_pnp_name --昵称
        ,dim_mbr.reg_time --注册时间
        ,rfm.rfm_type --RFM标签	
        ,rfm.label_result --RFM标签结果	
        ,rfm.r --R最近一次到店时间	
        ,rfm.r_type --R评定结果	
        ,rfm.f --F近一年消费次数	
        ,rfm.f_type --F评定结果	
        ,rfm.m --M近一年消费金额	
        ,rfm.m_type --M评定结果
        ,mbr_bill.pos_num_cur_month --本月消费次数
        ,mbr_bill.actual_bill_money_cur_month --本月消费金额
        ,GETDATE() AS etl_time -- 数据写入时间
FROM    (
            SELECT  mbr_id
                    ,rfm_type
                    ,CONCAT('R',r_type,'F',f_type,'M',m_type) AS label_result
                    ,r
                    ,r_type
                    ,f
                    ,f_type
                    ,m
                    ,m_type
            FROM    uds.ads_mbr_rfm_mi
            WHERE   ms = REPLACE(
                    SUBSTRING(ADD_MONTHS(TO_DATE('${bizdate}','yyyymmdd'),-1),1,7)
            ,'-','')
        ) rfm
LEFT JOIN   (
                SELECT  mbr_id
                        ,ds
                        ,belong_store_name
                        ,belong_city_name
                        ,belong_province_name
                FROM    edw_prd.dws_mbr_belong_df
                WHERE   ds = '${bizdate}'
            ) belong
ON      belong.mbr_id = rfm.mbr_id
LEFT JOIN   (
                SELECT  mbr_id
                        ,reg_time
                        ,mbr_name
                        ,nick_name
                        ,app_pnp_name
                FROM    cmdm.dim_mbr_basic
                WHERE   ds = '${bizdate}'
            ) dim_mbr
ON      belong.mbr_id = dim_mbr.mbr_id
LEFT JOIN   (
                SELECT  DISTINCT store_name
                        ,manager_region_name
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
            ) dim_store
ON      belong.belong_store_name = dim_store.store_name
LEFT JOIN   (
                SELECT  mbr_id
                        ,pos_num_cur_month
                        ,actual_bill_money_cur_month
                FROM    edw_prd_dev.dws_mbr_bill_df
                WHERE   ds = '${bizdate}'
            ) mbr_bill
ON      belong.mbr_id = mbr_bill.mbr_id
;


SELECT DISTINCT custom_sign from uds_dev.ads_mbr_rfm_detail_df where ds = 20231114;