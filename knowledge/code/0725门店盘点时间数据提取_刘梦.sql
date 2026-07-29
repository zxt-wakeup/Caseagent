--odps sql 
--********************************************************************--
--创建时间:2023-07-25 17:14:00
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;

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
                AND REPLACE(SUBSTR(create_time,1,10),'-','') IN (20230713,20230724)
                --AND REPLACE(SUBSTR(create_time,1,10),'-','') <= '20230320'
        )temp 
        WHERE rn = 1) AS pdtj
JOIN (SELECT shop_name,confirm_time
        FROM(
            SELECT shop_name,confirm_time
                    ,ROW_NUMBER() OVER(PARTITION BY shop_name,SUBSTR(confirm_time,1,10) ORDER BY confirm_time ASC) AS rn --取出最小提交时间
            FROM udi.ods_ikms_kpad_task_df
            WHERE ds ='${bizdate}'
                AND REPLACE(SUBSTR(confirm_time,1,10),'-','')  IN (20230713,20230724)
                --AND REPLACE(SUBSTR(confirm_time,1,10),'-','') <= '20230320'
        )temp 
        WHERE rn = 1) AS pdqs
    ON pdtj.shop_name = pdqs.shop_name
   AND SUBSTR(create_time,1,10) = SUBSTR(confirm_time,1,10)
WHERE pdtj.shop_name IN ('北京七十一店','北京七十三店','北京七十九店','北京七十二店','北京七十五店',
'北京七十四店','北京三十五店','北京三十店','北京三店','北京九十三店','北京九十二店',
'北京九十八店','北京二十一店','北京二十七店','北京二十八店','北京二十六店',
'北京五十一店','北京五十三店','北京五十五店','北京五十六店','北京五十四店',
'北京五十店','北京八十三店','北京六十七店','北京六十九店','北京六十五店',
'北京六十六店','北京十七店','北京十九店','北京四十三店','北京四十五店',
'北京四十店','北京新八店','哈尔滨七店','西安三十八店','西安十一店','西安四十七店')
;