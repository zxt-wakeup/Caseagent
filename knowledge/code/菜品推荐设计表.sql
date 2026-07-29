--配置表
CREATE TABLE `pro_label_activity` (
  `id` varchar(32) NOT NULL,
  `company_id` varchar(32) DEFAULT NULL,
  `shop_id` varchar(32) DEFAULT NULL COMMENT '门店id',
  `activity_name` varchar(255) DEFAULT NULL COMMENT '活动名称',
  `start_time` datetime DEFAULT NULL COMMENT '开始时间',
  `end_time` datetime DEFAULT NULL COMMENT '结束时间',
  `enable` varchar(1) DEFAULT NULL COMMENT '停用N 启用Y',
  `pictures` varchar(1000) DEFAULT NULL COMMENT '标签图片',
  `label_name` varchar(32) DEFAULT NULL COMMENT '标签名称',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `creator` varchar(32) DEFAULT NULL COMMENT '创建人',
  `update_time` datetime DEFAULT NULL COMMENT '修改时间',
  `modifier` varchar(32) DEFAULT NULL COMMENT '修改人',
  `ts` bigint(20) DEFAULT NULL COMMENT '时间戳',
  `dr` varchar(1) DEFAULT NULL COMMENT 'Y删除 N正常',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='菜品标签活动';

CREATE TABLE `pro_activity_config_detail` (
  `id` varchar(32) NOT NULL,
  `company_id` varchar(32) DEFAULT NULL COMMENT '商户id',
  `shop_id` varchar(32) DEFAULT NULL COMMENT '门店id',
  `activity_type` int(2) DEFAULT NULL COMMENT '活动类型,label-标签活动，rank-热卖榜单活动，regular-常点标签活动',
  `activity_detail_type` int(2) DEFAULT NULL COMMENT '数据类型，1-菜品分类，2-不参与的菜品，3-参与热卖榜单的区域 ',
  `activity_id` varchar(32) DEFAULT NULL COMMENT '关联总部活动id',
  `dish_relate_id` varchar(32) DEFAULT NULL COMMENT '菜品关联id',
  `dish_type_relate_id` varchar(32) DEFAULT NULL COMMENT '菜品分类关联id',
  `org_h_id` varchar(32) DEFAULT NULL COMMENT '区域id',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `update_time` datetime DEFAULT NULL COMMENT '更新时间',
  `dr` varchar(1) DEFAULT NULL COMMENT '删除标志',
  `ts` bigint(20) DEFAULT NULL COMMENT '时间戳',
  PRIMARY KEY (`id`),
  KEY `idx_dish_relate_id` (`dish_relate_id`) USING BTREE,
  KEY `idx_activity_type_id` (`activity_id`,`activity_type`) USING BTREE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='活动关联的配置明细表';

--热卖榜单表
CREATE TABLE `pro_hot_list_activity` (
  `id` varchar(32) NOT NULL,
  `company_id` varchar(32) DEFAULT NULL,
  `shop_id` varchar(32) DEFAULT NULL COMMENT '门店id',
  `activity_name` varchar(255) DEFAULT NULL COMMENT '榜单名称',
  `external_name` varchar(255) DEFAULT NULL COMMENT '对外名称',
  `rank_level` int(8) DEFAULT NULL COMMENT '榜单级别，1-门店级，2-区域级，3-全国级',
  `dish_amount` int(8) DEFAULT NULL COMMENT '菜品数量',
  `rank_compute_cycle` int(8) DEFAULT NULL COMMENT '榜单计算周期（天数），1天（每日）、7天、14天、30天',
  `rank_update_cycle` int(8) DEFAULT NULL COMMENT '榜单更新周期，1-每天更新，不可更改',
  `rank_update_time` time DEFAULT NULL COMMENT '榜单更新时间，如8:00',
  `sales_display_rule` int(8) DEFAULT NULL COMMENT '销量展示规则，1-不展示、2-只展示总销量、3-只展示单菜品销量、4-展示总销量和单菜品销量',
  `rank_rule_detail` varchar(1000) DEFAULT NULL COMMENT '榜单规则介绍',
  `start_time` datetime DEFAULT NULL COMMENT '开始时间',
  `end_time` datetime DEFAULT NULL COMMENT '结束时间',
  `enable` varchar(1) DEFAULT NULL COMMENT '停用N 启用Y',
  `pictures` varchar(1000) DEFAULT NULL COMMENT '标签图片',
  `label_name` varchar(32) DEFAULT NULL COMMENT '标签名称',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `creator` varchar(32) DEFAULT NULL COMMENT '创建人',
  `update_time` datetime DEFAULT NULL COMMENT '修改时间',
  `modifier` varchar(32) DEFAULT NULL COMMENT '修改人',
  `ts` bigint(20) DEFAULT NULL COMMENT '时间戳',
  `dr` varchar(1) DEFAULT NULL COMMENT 'Y删除 N正常',
  `version` varchar(1) DEFAULT NULL COMMENT '版本号',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='热卖榜单活动';



--常点标签
CREATE TABLE `pro_regular_activity` (
  `id` varchar(32) NOT NULL,
  `company_id` varchar(32) DEFAULT NULL,
  `shop_id` varchar(32) DEFAULT NULL COMMENT '门店id',
  `activity_name` varchar(255) DEFAULT NULL COMMENT '活动名称',
  `start_time` datetime DEFAULT NULL COMMENT '开始时间',
  `end_time` datetime DEFAULT NULL COMMENT '结束时间',
  `enable` varchar(1) DEFAULT NULL COMMENT '停用N 启用Y',
  `pictures` varchar(1000) DEFAULT NULL COMMENT '标签图片',
  `label_name` varchar(32) DEFAULT NULL COMMENT '标签名称',
  `bill_amount` int(8) DEFAULT NULL COMMENT '账单数量',
  `dish_amount` int(8) DEFAULT NULL COMMENT '菜品数量',
  `create_time` datetime DEFAULT NULL COMMENT '创建时间',
  `creator` varchar(32) DEFAULT NULL COMMENT '创建人',
  `update_time` datetime DEFAULT NULL COMMENT '修改时间',
  `modifier` varchar(32) DEFAULT NULL COMMENT '修改人',
  `ts` bigint(20) DEFAULT NULL COMMENT '时间戳',
  `dr` varchar(1) DEFAULT NULL COMMENT 'Y删除 N正常',
  `version` varchar(1) DEFAULT NULL COMMENT '版本号',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='常点标签活动';