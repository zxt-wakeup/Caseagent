--odps sql 
--********************************************************************--
--创建时间:2023-07-05 15:51:00
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT DISTINCT
        b.goods_bill_no, #销售订单编号
        b.shop_code,  #门店编码
        b.order_time, #下单时间
        b.send_time,#预计发送时间
        p.STATUS, # 订单状态1：已签收  0：未签收
        p.modify_time  #签收时间
FROM
        udi.src_ikms_ckms_goods_bill_di b
        LEFT JOIN udi.src_ikms_ckms_send_plan_di c ON b.send_plan_id = c.id
        LEFT JOIN ckms_operate.ckms_sh_send_bill sh ON c.id = sh.send_plan_id
        LEFT JOIN udi.src_ikms_ckms_send_package_df p ON sh.sh_send_bill_code = p.send_batch_no 
WHERE
        b.shop_code = '106147' 
        AND c.id IS NOT NULL 
        AND b.del_flag = 0 
        AND c.del_flag = 0 
        AND sh.del_flag = 0 
        AND p.del_flag = 0 
ORDER BY
        b.order_time DESC
;

CREATE TABLE IF NOT EXISTS udi_dev.src_ikms_ckms_sh_send_bill_di(
`id`                            BIGINT COMMENT '主键',
`sh_send_bill_code`             STRING COMMENT '蜀海配送单号',
`send_plan_id`                  BIGINT COMMENT '合并后的配送计划单id',
`send_status`                   STRING COMMENT '配送状态 1、待发运；2、已发运；3、已收货',
`send_driver`                   STRING COMMENT '配送司机',
`send_phone`                    STRING COMMENT '配送司机联系电话',
`send_platenumber`              STRING COMMENT '车牌号',
`shipments_time`                DATETIME COMMENT '发货时间',
`del_flag`                      STRING COMMENT '是否删除',
`tenant_id`                     BIGINT COMMENT '租户id',
`dept_id`                       BIGINT COMMENT '工厂id',
`ts`                            BIGINT COMMENT '时间戳',
`creator_id`                    STRING COMMENT '创建人',
`create_time`                   BIGINT COMMENT '创建时间',
`modifier_id`                   STRING COMMENT '更新人',
`modify_time`                   BIGINT COMMENT '更新时间'
)
COMMENT '蜀海配送单 '
PARTITIONED BY (ds STRING) 
lifecycle 36500;