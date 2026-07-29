--odps sql 
--********************************************************************--
--创建时间:2023-07-26 10:42:22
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

CREATE EXTERNAL TABLE IF NOT EXISTS alg_prd_dev.task22_complaint_tb_0726
(
    data_id         STRING
    ,time_id        STRING
    ,mobile         STRING
    ,is_consumption STRING
    ,day30_pos_num  STRING
)
STORED AS textfile
TBLPROPERTIES ('comment' = '客户服务部提供投诉顾客手机号')
;

SELECT  *
FROM    alg_prd_dev.task22_complaint_tb_0726
LIMIT   10
;

SELECT  COUNT(*) AS cnt
        ,COUNT(DISTINCT mobile) mobile_cnt
        ,COUNT(DISTINCT data_id,time_id,mobile) grp_cnt
FROM    alg_prd_dev.task22_complaint_tb_0726
;
-- cnt	mobile_cnt	grp_cnt
-- 24995	20723	24924

CREATE TABLE task22_complaint_tb_0726_result
LIFECYCLE 10 AS
SELECT  t.data_id
        ,t.time_id
        ,t.mobile
        ,IF(t.pos_num != 0,'是','否') is_consumption1
        ,t.pos_num
FROM    (
            SELECT  task22.data_id
                    ,task22.time_id
                    ,task22.mobile
                    ,COUNT(DISTINCT CASE WHEN DATEDIFF(TO_DATE(pos.ds,'yyyymmdd'),TO_DATE(task22.data_id,'yyyymmdd'),'dd') BETWEEN 0 AND 30 THEN pos.pos_id ELSE NULL END) AS pos_num
            FROM    alg_prd_dev.task22_complaint_tb_0726 task22
            LEFT OUTER JOIN (
                                SELECT  DISTINCT mbr_id
                                        ,mbr_mobile
                                FROM    cmdm.dim_mbr_basic
                                WHERE   ds = '${bizdate}'
                            ) mbr
            ON      task22.mobile = mbr.mbr_mobile
            LEFT OUTER JOIN (
                                SELECT  DISTINCT mbr_id
                                        ,ds
                                        ,pos_id
                                FROM    edw_prd.dwd_trd_pos_bill_di
                                WHERE   ds BETWEEN '20230401' AND '${bizdate}'
                                AND     pay_status = '2'
                                AND     store_type = '大陆'
                                AND     sales_mode = 1
                                AND     busi_table_cou > 0
                                AND     (
                                            mbr_id IS NOT NULL
                                            AND     mbr_id != ''
                                )
                                AND     (
                                            is_empl_dining = 0
                                            OR      discount_rate > 80
                                )
                            ) pos
            ON      mbr.mbr_id = pos.mbr_id
            GROUP BY task22.data_id
                     ,task22.time_id
                     ,task22.mobile
        ) t
;

SELECT  DATEDIFF(TO_DATE('20230630','yyyymmdd'),TO_DATE('20230620','yyyymmdd'),'dd')
;

-- 验数
SELECT  *
FROM    alg_prd_dev.task22_complaint_tb_0726_result
LIMIT   100
;

SELECT  COUNT(*) AS cnt
        ,COUNT(DISTINCT mobile) mobile_cnt
FROM    alg_prd_dev.task22_complaint_tb_0726_result
;