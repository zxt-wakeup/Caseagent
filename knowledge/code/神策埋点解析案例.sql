--odps sql 
--********************************************************************--
--创建时间:2023-07-21 11:30:37
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT  
DISTINCT all_platform
FROM    (
            SELECT  GET_JSON_OBJECT(value,'$.login_id') AS login_id
                    ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform
                    ,GET_JSON_OBJECT(value,'$.event') AS event
                    ,GET_JSON_OBJECT(value,'$.properties') AS text
                    ,GET_JSON_OBJECT(value,'$.properties.page_title') AS page_title
                    ,GET_JSON_OBJECT(value,'$.properties.$click_location') AS click_location
                    ,GET_JSON_OBJECT(value,'$.properties.func_title') AS func_title
                    ,GET_JSON_OBJECT(value,'$.properties.$referrer_title') AS referrer_title
            FROM    udi.src_shence_events_di
            WHERE   CONCAT(ys,ms,ds) = '20230601' --BETWEEN '20230601' AND '20230726'--CONCAT(ys,ms,ds) BETWEEN '20230704' AND '20230718'
        ) a

WHERE  all_platform = '会员小程序'
and text LIKE  "%外卖%"
LIMIT 9


--WHERE  all_platform = '海底捞App'
--WHERE  all_platform = '商城小程序'