# 飞书读取配置与排障

## 凭据

应用模式使用 `app_id` 与 `app_secret`；用户模式使用 `access_token`、
`user_access_token` 或 `personal_access_token`。本地密钥放在
`config/feishu_reader.local.yaml`，不要提交到仓库。即使凭据有效，文档也必须对
对应应用或账号可见。

## 读取流程

1. 从 `/wiki/<token>` 解析 wiki 节点。
2. 调用 Wiki API 取得对象类型与对象 token。
3. 对 docx/doc 读取正文；`--metadata` 额外输出节点元数据。
4. `--output` 写入指定文件，否则打印正文。

当前实现只承诺单篇正文读取，不宣称支持不存在的 Wiki 树批量导出、白板下载或附件
递归导出。

## 常见失败

| 症状 | 边界 | 修复 |
| --- | --- | --- |
| 登录页或空白 | 当前凭据无效或文档私有 | 公开分享或改用有权限账号 |
| API 权限错误 | 应用/账号不在文档权限范围 | 授予云文档读取权限与对象权限 |
| 找不到凭据 | 本地配置和环境变量均未命中 | 补本地配置后重试 |
| 不支持对象类型 | 当前 reader 未覆盖该类型 | 扩展 `src/caseagent/integrations/feishu.py` |

需要诊断时可临时设置 `FEISHU_DOC_READER_DEBUG=1`；输出只用于判断凭据来源，不得
展示完整 token。
