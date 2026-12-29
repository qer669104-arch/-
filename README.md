# 锤子便签（SmartisanStyleNotes）

暖白纸感便签 App：卡片列表、置顶、搜索、Markdown 工具栏与预览、
长图分享、深色模式、URL Scheme `smartisannote://new` 新建、
最近便签小组件（App Group 共享，读不到时显示 fallback）。

数据本地持久化：Documents/notes.json，并同步一份到 App Group 供小组件读取。

构建：GitHub Actions 未签名 archive，产物 SmartisanStyleNotes-ipa，
下载后用 Feather 免费证书签名安装（7 天重签）。
