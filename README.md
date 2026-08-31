# goods-project

基于 **HarmonyOS NEXT** 开发的电商购物应用（演示项目）。

## 项目简介

`goods-project` 是一款运行于 HarmonyOS NEXT（API 24）的电商类移动应用，覆盖「逛、买、晒」完整购物链路：首页商品推荐、分类浏览、类微博动态社区（发现）、购物车、订单全流程（下单 / 支付 / 确认收货）以及用户中心。应用对接远程商城 Demo 后端，通过 JWT 认证访问全部业务接口。

> 配套后端接口文档见 [doc/api.md](doc/api.md)（客户端 API）与 [doc/api-mgmt.md](doc/api-mgmt.md)（商家后台 API）。

## 功能特性

### 首页
- 轮播图展示（服务端每次随机下发 5 张，支持跳转自定义落地页）
- 商品推荐瀑布流：基于 `seed` 的确定性乱序，同一种子翻页不重复、下拉刷新整体换一批
- 下拉刷新 / 上滑分页加载

### 分类
- 商品分类浏览（手机数码、电脑办公等）
- 多维排序（最新上架 / 销量 / 价格升降序）
- 浏览历史

### 发现（动态社区）
- 发布图文动态、图片上传
- 点赞 / 取消点赞、评论与评论删除
- 动态详情页，支持分页加载评论

### 购物车
- 服务端数据驱动，同商品同规格自动合并
- 商品详情页半屏购物车、底部 Tab 角标实时显示件数
- 勾选合计、数量修改、失效商品提示

### 商品详情
- 封面 / 图集切换、标签与规格展示
- 规格选择（半屏弹窗）、加入购物车 / 立即购买
- 富文本详情渲染、浏览量统计

### 订单
- 收货地址簿：省市区三级联动、默认地址管理
- 结算下单 → 模拟支付 → 商家发货 → 确认收货完整状态机
- 订单列表（按状态筛选）与订单详情（含商品快照与物流信息）

### 用户中心
- 注册 / 登录、个人资料编辑（昵称、头像上传）
- 设置、关于、退出登录

## 技术栈

| 分类 | 选型 |
|---|---|
| 运行平台 | HarmonyOS NEXT（API 24，SDK 6.1.1） |
| 开发语言 | ArkTS（ets 声明式 UI） |
| 状态管理 | V2 状态管理（`@ObservedV2` / `@Trace` / `@Local` / `@ComponentV2`） |
| 网络 | `@kit.NetworkKit`（http）+ 自研 HttpClient 封装 |
| 持久化 | `@kit.ArkUI` PersistenceV2（令牌与用户信息落盘） |
| 构建工具 | hvigor |
| 测试 | hypium + hamock |

## 架构设计

采用 **MVVM + Repository** 分层架构，页面（View）不直接发起网络请求，统一经由 ViewModel → Repository → HttpClient 完成数据流转：

```
View (view/) ──► ViewModel (viewmodel/) ──► Repository (repository/) ──► HttpClient (common/)
    ▲                 │                                                        │
    └──── @Trace 状态驱动 UI 刷新 ◄──── 数据回写 ViewModel ◄────────────────────┘
                         │
                         ▼
                  Model (model/) 数据模型
```

### 核心机制

- **JWT 滑动续期**：每次请求检查响应头 `X-New-Access-Token` 并替换本地令牌；收到 `1002` 时自动携带 `refresh_token` 换新并重放原请求。
- **全局刷新锁**：同一时刻仅允许一个 `/auth/refresh` 在途，并发 401 请求共享同一次刷新结果（Promise 去重）。
- **会话过期全局处理**：`refresh_token` 也无法换新时，通过注册的全局处理器清空各模块内存数据、提示并跳转登录页（`SessionExpiredError` 供调用方区分登录过期与普通网络错误）。
- **共享数据源**：首页商品、购物车、地址、订单等 ViewModel 由入口页（`Index.ets`）全局唯一持有，跨 Tab 与页面间数据互通（如详情页半屏购物车与购物车 Tab 共享同一实例）。
- **未登录 Tab 守卫**：未登录点击需鉴权 Tab 自动回退并跳转登录页，路由防重入避免登录页叠加。

## 项目结构

```
shopping/
├── AppScope/                       # 应用全局配置
│   ├── app.json5                   # 应用信息（bundleName、版本等）
│   └── resources/                  # 全局资源（应用图标、名称）
├── entry/                          # 主模块（entry）
│   ├── src/main/
│   │   ├── ets/
│   │   │   ├── entryability/       # EntryAbility（应用入口）
│   │   │   ├── entrybackupability/ # 备份能力
│   │   │   ├── common/             # HttpClient 封装、API 配置（域名/令牌管理）
│   │   │   ├── model/              # 数据模型（AuthModel、GoodsModel、CartItemModel 等）
│   │   │   ├── repository/         # 接口仓库层（Auth/Cart/Order/Feed 等）
│   │   │   ├── view/               # 页面视图（HomePage、GoodsDetailPage、CartPage 等 19 个）
│   │   │   ├── viewmodel/          # 视图模型（HomeViewModel、CartViewModel 等 14 个）
│   │   │   ├── components/         # 通用组件（PostCard、RefreshContainer）
│   │   │   └── pages/              # 入口页面 Index.ets（Tab 容器 + 路由表）
│   │   └── resources/              # 模块资源（字符串、颜色、图片、rawfile）
│   │   └── mock/                   # Mock 配置
│   ├── src/test/                   # 单元测试（hypium）
│   └── src/ohosTest/               # 集成测试（hypium + hamock）
├── doc/                            # 后端接口文档
│   ├── api.md                      # 商城客户端 API 文档
│   └── api-mgmt.md                 # 商家后台 API 文档
├── build-profile.json5             # 工程级构建配置（SDK 版本、签名）
├── hvigor/                         # 构建脚本配置
├── oh-package.json5                # 工程级依赖配置
└── code-linter.json5               # 代码检查配置
```

## 快速开始

### 环境要求

- DevEco Studio 6.0+（推荐 6.x）
- HarmonyOS SDK 6.1.1(24)
- 真机（HarmonyOS NEXT 设备）或模拟器

### 构建与运行

1. 使用 DevEco Studio 打开项目根目录（首次打开会自动同步 `oh_modules` 依赖）。
2. 在 `build-profile.json5` 中配置签名（Signing Configs），或使用 DevEco Studio 的「自动签名」。
3. 连接真机 / 启动模拟器，点击 **Run**（或执行 `hvigorw assembleHap` 构建 HAP 包）。
4. 应用安装后启动，首次进入会引导登录（未登录时自动跳转登录页）。

> 后端地址默认指向 `https://mall-demo.api.66ccff.love`，如需更换，修改 `entry/src/main/ets/common/ApiConfig.ets` 中的 `SERVER_ROOT`。

### 运行测试

```bash
# 单元测试
hvigorw test

# 集成测试
hvigorw onDeviceTest
```

## 接口文档

| 文档 | 说明 |
|---|---|
| [doc/api.md](doc/api.md) | 客户端 API：认证、动态、上传、商城浏览、购物车 / 地址 / 订单、WebSocket 聊天 |
| [doc/api-mgmt.md](doc/api-mgmt.md) | 商家后台 API：商品、轮播图、跳转页、资源管理 |

接口采用统一响应格式 `{code, message, data}`，`code = 0` 表示成功；受保护接口通过请求头 `Authorization: Bearer <access_token>` 鉴权。

## 许可证

本项目遵循开源许可证协议。