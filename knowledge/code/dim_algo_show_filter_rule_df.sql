--odps sql 
--********************************************************************--
--创建时间:2026-05-14 14:52:56
--创建者:骆云鹏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

-- CREATE TABLE IF NOT EXISTS dim_algo_show_filter_rule_df (
--   rule_group      string comment '规则组：event_type_white/title_white/title_black/title_drop/final_drop/city_alias等',
--   rule_code       string comment '规则编码',
--   rule_pattern    string comment '正则表达式或匹配值',
--   rule_replace    string comment '替换值，仅 alias 类规则使用',
--   priority        bigint comment '优先级，数值越小越先处理',
--   enabled         bigint comment '1启用，0停用',
--   remark          string comment '规则说明'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='情报数据过滤规则表')
-- ;


set odps.sql.type.system.odps2=true;

insert overwrite table alg_prd.dim_algo_show_filter_rule_df partition (ds='${bizdate}')

select 'event_type_white' as rule_group, 'event_type_concert' as rule_code, '演唱会' as rule_pattern, null as rule_replace, 10 as priority, 1 as enabled, 'event_type演唱会白名单' as remark
union all select 'title_white', 'title_concert', '演唱会', null, 10, 1, '标题包含演唱会'

union all select 'title_black', 'black_fanmeeting', 'fan meeting|fanmeeting|粉丝见面会|粉絲見面會|fan concert|fanconcert', null, 10, 1, '粉丝见面会/Fan Concert过滤'
union all select 'title_black', 'black_fes', '\\bfes\\b|idol fes', null, 20, 1, 'Fes/IDOL Fes过滤'
union all select 'title_black', 'black_public_show', '公演|旅游季|嘉年华|盛典|歌舞晚会|亲子剧|脱口秀|开放麦', null, 30, 1, '泛化非演唱会过滤'
union all select 'title_black', 'black_club_noise', '脱口秀俱乐部|电音俱乐部|dj set|djset|电子音乐', null, 40, 1, '俱乐部/电音类噪声过滤'

union all select 'title_alias', 'alias_liang_jing_ru', '梁靜茹', '梁静茹', 10, 1, '繁体转简体'
union all select 'title_alias', 'alias_ye_qian_wen', '叶蒨文', '叶倩文', 20, 1, '艺人名异体字统一'
union all select 'title_alias', 'alias_britney', '小甜甜布兰妮', '布兰妮', 30, 1, '艺人别名统一'
union all select 'title_alias', 'alias_sheng_sheng_bu_xi', '声生不息', '声声不息', 40, 1, '声声不息错别字统一'
union all select 'title_alias', 'alias_fower', 'fower', 'power', 50, 1, 'fower拼写修正'
union all select 'title_alias', 'alias_women_fower', 'womenfower', 'womenpower', 60, 1, 'women fower拼写修正'
union all select 'title_alias', 'alias_live_variant', 'liⅴe', 'live', 70, 1, 'live特殊字符修正'
union all select 'title_alias', 'alias_beyond_fullwidth', 'ｂｅｙｏｎｄ', 'beyond', 80, 1, 'beyond全角转半角'
union all select 'title_alias', 'alias_0ne', '0ne', 'one', 90, 1, '0ne拼写修正'
union all select 'title_alias', 'alias_exploer', 'exploer', 'explorer', 100, 1, 'explorer拼写修正'
union all select 'title_alias', 'alias_fang_hua', '访华', '芳华', 110, 1, '芳华错别字统一'
union all select 'title_alias', 'alias_gang_tai_fa', '港台发', '港台风', 120, 1, '港台风错别字统一'
union all select 'title_alias', 'alias_huai_jiu_qing', '怀旧情', '怀旧', 130, 1, '怀旧情归一'
union all select 'title_alias', 'alias_cheng_xian_trad', '呈獻', '呈献', 170, 1, '繁体呈獻转简体'
union all select 'title_alias', 'alias_time_trad', '時間', '时间', 180, 1, '繁体時間转简体'
union all select 'title_alias', 'alias_concert_trad', '演唱會', '演唱会', 190, 1, '繁体演唱會转简体'

union all select 'city_alias', 'city_bangkok_noi', 'Bangkok Noi', '曼谷', 10, 1, '曼谷城市归一'
union all select 'city_alias', 'city_bangkok', 'Bangkok', '曼谷', 20, 1, '曼谷城市归一'
union all select 'city_alias', 'city_macau', '澳门', '中国澳门', 30, 1, '澳门城市归一'
union all select 'city_alias', 'city_hongkong', '香港', '中国香港', 40, 1, '香港城市归一'

union all select 'title_drop', 'drop_ticket_desc', '内场站票|看台坐票|观演免费登记|人，票，证信息不匹配无法入场|人票证信息不匹配无法入场|免费接驳车|双人联票', null, 10, 1, '票务说明'
union all select 'title_drop', 'drop_project_channel', '合作项目|自营-|自营|文旅消费券|哈尔滨文旅消费券|南京市文旅消费政府补贴剧目-|南京市文旅消费政府补贴剧目|大剧场-演唱会-|大剧场演唱会|保利城市岛屿音乐季|亲民特惠|可选座|新春演出季|国风跨界|双人联票', null, 20, 1, '渠道/项目/冠名噪声'
union all select 'title_drop', 'drop_promo', '特惠不选座|武陵酒|亲民特惠|可选座|买1赠1|赠送酒水', null, 30, 1, '促销噪声'
union all select 'title_drop', 'drop_discount', '购票[0-9一二三四五六七八九十]+折|限时[0-9一二三四五六七八九十]+折|[0-9一二三四五六七八九十]+折早鸟|早鸟|早鸟特惠', null, 40, 1, '折扣早鸟噪声'
union all select 'title_drop', 'drop_tour', '全国巡演|世界巡回演唱会|巡回演出|巡回演唱会|专场巡回演唱会|巡演|巡回', null, 50, 1, '巡演泛化词'

union all select 'final_drop', 'drop_final_package', '黄金年代|华流金曲|华语流行金曲|流行金曲|港台金曲|港乐金曲|经典金曲|经典作品|经典名段|经典老歌|经典歌曲|金曲榜|华语必听经典|港乐经典|港台经典|一人一首成名曲|全新演绎|重回乐坛巅峰时代|重回乐坛巅峰|宝岛季|五一假期|五一专场|母亲节专场|生日特别专场|榜中榜|华语榜中榜', null, 10, 1, '最终兜底包装词'
union all select 'final_drop', 'drop_final_theme', '致敬传奇|致敬beyond|纪念beyond|追忆家驹|beyond|致敬|纪念|经典|超级|群星|流行|怀旧|影视|影视金曲|情歌|青春|金曲|歌曲|摇滚|交响|作品|专场|华流|港台风|港乐|港台|古风|国风|侠情|民谣音乐|开放麦|情缘|怀旧情|情人节|521我爱你|我爱你|给未来的自己|终极', null, 20, 1, '最终兜底主题/风格词'
union all select 'final_drop', 'drop_final_show_type', '全国巡演|世界巡回演唱会|巡回演出|巡回演唱会|专场巡回演唱会|巡演|巡回|演唱会|音乐会|音乐演唱会|歌友会|演出|现场|live|音乐现场|主题|专场', null, 30, 1, '最终兜底演出类型词'
union all select 'final_drop', 'drop_final_prefix_suffix', '珍珠剧场|thepearl|三里屯|戏梦时空剧场|西岸艺术馆|云峰剧院|长安大戏院|大剧场|小剧场|剧场|剧院|庆王府专场|站点', null, 40, 1, '标题中的场馆/区域/站点噪声'
union all select 'final_drop', 'drop_final_campaign', '军营民谣|不插电|保利院线|赴青春|光致蜕变|lightitup|sallylamweareone|sallylam|weareone|潮流之夜|牛栏山金标之夜|牛栏山金标|金标之夜|巨星演唱会|巨星|我们的歌|我们的\\[歌\\]|我们的【歌】|经典欧美女歌手|欧美女歌手|华语流行季|流行季|王杰作品|回响|1039乐队|千人大合唱|致敬演唱会|非明星演唱会|非明星|明星|以歌为礼|致敬母亲|母亲|经典华语soul|华语soul|soul|经典华语Soul|华语Soul|Soul|传递|现场live|live现场|金曲live|音乐现场|合作项目|新春演出季|国风跨界|亲民特惠|亲民|特惠|可选座|双人联票|文旅消费券|消费券|政府补贴剧目|遇见live|艺灵音乐|流行经典|经典流行|给未来的自己|声影鎏金|情缘芳华|港台发|好爱港台|专场交响|极光乐队|大剧场演唱会', null, 50, 1, '最终兜底活动/冠名/括号/系列噪声'
union all select 'final_drop', 'drop_final_number', '^[\\s　]*20[0-9]{2}[./-]\\d{1,2}[./-]\\d{1,2}[\\s　]*|20[0-9]{2}|[0-9一二三四五六七八九十]+周年|[0-9]+\\.[0-9]+|[0-9]+\\.[0-9]+\\.[0-9]+', null, 60, 1, '日期/年份/周年/版本号'

union all select 'city_suffix', 'city_suffix_common', '北京|上海|天津|重庆|广州|深圳|成都|杭州|南京|苏州|武汉|西安|长沙|郑州|沈阳|大连|青岛|济南|宁波|厦门|福州|合肥|南昌|南宁|昆明|贵阳|太原|石家庄|呼和浩特|包头|绵阳|忻州|南通|启东|洛阳|常州|金华|大同|佛山|东莞|哈尔滨|嘉兴|乌鲁木齐|兰州|吉林|台州|中山|临沂|丽水|义乌|保定|信阳|六安|唐山|商丘|商洛|大庆|宜宾|安康|太仓|吴忠|咸宁|东营|临沧', null, 10, 1, '常用城市后缀'
union all select 'city_suffix', 'city_suffix_more', '宝鸡|张家口|沧州|潍坊|邯郸|扬州|南充|孝感|济宁|宜昌|宝应|余姚|海宁|温岭|邹城|萍乡|湘东|无锡|湖州|镇江|晋城|榆林', null, 20, 1, '补充城市/区县后缀'
;