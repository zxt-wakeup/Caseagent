--odps sql 
--********************************************************************--
--创建时间:2023-04-06 16:01:21
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--全国门店盘点确认提交时间明细（20230306-0320）
set odps.sql.hive.compatible=true ;
CREATE TABLE IF NOT EXISTS uat.c_xiao_dou_202300407 LIFECYCLE 3 AS 
SELECT pdtj.shop_name AS 门店名称
        ,SUBSTR(create_time,1,10) AS 盘点日期
        ,confirm_time AS 确认接收任务时间
        ,create_time AS 盘点首次提交时间

        ,UNIX_TIMESTAMP(create_time,'yyyy-MM-dd HH:mm:ss') - UNIX_TIMESTAMP(confirm_time,'yyyy-MM-dd HH:mm:ss') AS 盘点间隔_秒数
FROM (SELECT shop_name,create_time
        FROM(
            SELECT shop_name,create_time
                    ,ROW_NUMBER() OVER(PARTITION BY shop_name,SUBSTR(create_time,1,10) ORDER BY create_time ASC) AS rn --取出最小提交时间
            FROM udi.ods_chain_scm_inventory_count_details_df 
            WHERE ds ='${bizdate}'
                AND REPLACE(SUBSTR(create_time,1,10),'-','') >= '20230306'
                AND REPLACE(SUBSTR(create_time,1,10),'-','') <= '20230320'
        )temp 
        WHERE rn = 1) AS pdtj
JOIN (SELECT shop_name,confirm_time
        FROM(
            SELECT shop_name,confirm_time
                    ,ROW_NUMBER() OVER(PARTITION BY shop_name,SUBSTR(confirm_time,1,10) ORDER BY confirm_time ASC) AS rn --取出最小提交时间
            FROM udi.ods_ikms_kpad_task_df
            WHERE ds ='${bizdate}'
                AND REPLACE(SUBSTR(confirm_time,1,10),'-','') >= '20230306'
                AND REPLACE(SUBSTR(confirm_time,1,10),'-','') <= '20230320'
        )temp 
        WHERE rn = 1) AS pdqs
    ON pdtj.shop_name = pdqs.shop_name
   AND SUBSTR(create_time,1,10) = SUBSTR(confirm_time,1,10)


;

上面那个数忘记了不能直接使用陈恒的那个sql，因为现在盘点时间点逻辑变了，
我主要统计门店从开始进入盘点任务到首次提交任务的时长
，方便时，辛苦再给导出下了，稍后我补上需求发群里，感谢


