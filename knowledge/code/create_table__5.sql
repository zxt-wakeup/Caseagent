--odps sql 
--********************************************************************--
--创建时间:2022-08-23 13:25:10
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
CREATE TABLE IF NOT EXISTS alg_prd.dwd_common_changepoint_di
(
    store_code           STRING   COMMENT '门店code',
    change_direction     INT COMMENT '方向',
    check_window_left    STRING     COMMENT '窗口左边日期',
    qty                  DOUBLE COMMENT '数量',        
) 
COMMENT '门店销售变点检测数据';
PARTITIONED BY
(
    ds        STRING
)