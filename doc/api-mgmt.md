# 商城商家后台 API 文档

## 1. 基本信息

- 后台入口：`http://<host>:8080/mallmg`（GoTemplate + Vue 3 + Element Plus + Pinia 的 SPA，前端库 UMD 本地引入，无构建步骤）
- API Base URL：`http://<host>:8080/api/v1/mgmt`
- 统一响应格式：`{"code": 0, "message": "success", "data": ...}`（与客户端 API 一致，错误码表见第 2 节）
- 认证方式：请求头 `Authorization: Bearer <access_token>`（登录/注册复用客户端 `POST /api/v1/auth/login`、`POST /api/v1/auth/register`）
- **同一账号既是客户也是商家**：登录商家后台后即可管理商品、轮播图、跳转页与上传资源，但**只能操作自己创建的资源**，操作他人资源返回 `4002`/`4102`/`4302`
- 分类由系统预置（`docs/api.md` 6.3 同源数据），商家不可新增/修改分类
- 商品图片、轮播图图片、富文本插图：先调 `POST /api/v1/upload/image` 上传（字段名 `file`，见客户端文档 5.2），把返回的 URL 填入表单；大小上限见 4.2 `upload-config`（前端据此自适应校验）

## 2. 错误码表

| code | 含义 | HTTP 状态 |
|---|---|---|
| 0 | 成功 | 200 |
| 1001 | 请求参数不合法 | 400 |
| 1002 | 未登录或登录态失效 | 401 |
| 1003 | 无权限 | 403 |
| 1004 | 资源不存在 | 404 |
| 2003 | 用户名或密码错误 | 200 |
| 2004 | 账号被锁定/禁用 | 200 |
| 2201 | 图片文件类型不支持（仅 jpg/png/webp/gif） | 200 |
| 2202 | 图片文件过大 | 200 |
| 4001 | 商品不存在或已删除 | 200 |
| 4002 | 无权操作该商品（只能操作自己创建的） | 200 |
| 4003 | 分类不存在 | 200 |
| 4101 | 轮播图不存在或已删除 | 200 |
| 4102 | 无权操作该轮播图（只能操作自己创建的） | 200 |
| 4201 | 资源不存在或已删除 | 200 |
| 4202 | 无权操作该资源（只能操作自己上传的） | 200 |
| 4301 | 跳转页不存在或已删除 | 200 |
| 4302 | 无权操作该跳转页（只能操作自己创建的） | 200 |

> 本组接口均需登录（未登录返回 `1002`）；列表类接口使用统一分页参数 `page`（默认 1）、`size`（默认 10，最大 50）。

## 3. 登录与注册

复用客户端接口：

- `POST /api/v1/auth/login`：请求体 `{"username": "demo", "password": "123456"}`，返回 `access_token`
- `POST /api/v1/auth/register`：请求体 `{"username": "demo", "password": "123456", "nickname": "小明"}`

后台页面自带登录/注册表单，登录成功后令牌保存于浏览器 localStorage（Pinia），所有 mgmt 请求自动携带。

## 4. 分类

### 4.1 分类列表（商品表单下拉框使用）

`GET /mgmt/categories`

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": [
    { "id": 1, "name": "手机数码" },
    { "id": 2, "name": "电脑办公" }
  ]
}
```

### 4.2 上传配置（前端自适应文件大小限制）

`GET /mgmt/upload-config`

返回后端 `config.yaml` 中 `upload.max_size_mb` 的值，管理前端据此做上传前校验与提示文案：

```json
{
  "code": 0,
  "message": "success",
  "data": { "max_size_mb": 2 }
}
```

## 5. 商品管理

### 5.1 我的商品列表

`GET /mgmt/products?page=1&size=10`

仅返回当前登录商家创建的商品（含已下架的，便于重新上架），按创建时间倒序。

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "items": [
      {
        "id": 12,
        "category_id": 1,
        "category_name": "手机数码",
        "name": "智能手机 X1",
        "description": "<p>6.7 英寸 <strong>2K 屏</strong>，5000mAh 大电池</p>",
        "cover": "/static/images/1785722000000000000_ab12cd34.png",
        "images": [],
        "tags": [{ "name": "新品", "color": "#F56C6C" }],
        "specs": [{ "name": "颜色", "values": ["黑色", "白色"] }],
        "price": 2999,
        "stock": 100,
        "sales": 0,
        "view_count": 5,
        "status": 1,
        "created_at": "2026-08-05T22:40:00+08:00"
      }
    ],
    "total": 1,
    "page": 1,
    "size": 10,
    "has_more": false
  }
}
```

| 字段 | 说明 |
|---|---|
| category_name | 分类名（由 category_id 关联返回） |
| description | 富文本 HTML（商家后台 wangEditor 编辑） |
| cover / images | 封面图 / 详情图 URL（相对路径） |
| tags | 标签列表：`{"name", "color"}`，最多 10 个 |
| specs | 规格组列表：`{"name", "values": [...]}`，最多 10 组 |
| price | 价格（元） |
| stock | 库存 |
| sales | 销量（客户端下单功能接入后由服务端累加） |
| view_count | 浏览量（客户端每次浏览商品详情 +1） |
| status | 1 上架 / 0 下架（删除的商品同样置 0） |

### 5.2 创建商品

`POST /mgmt/products`

请求体：

```json
{
  "category_id": 1,
  "name": "智能手机 X1",
  "description": "<p>6.7 英寸 <strong>2K 屏</strong>，5000mAh 大电池</p>",
  "cover": "/static/images/1785722000000000000_ab12cd34.png",
  "images": ["/static/images/xxx.png"],
  "tags": [{ "name": "新品", "color": "#F56C6C" }],
  "specs": [{ "name": "颜色", "values": ["黑色", "白色"] }],
  "price": 2999,
  "stock": 100
}
```

| 字段 | 必填 | 规则 |
|---|---|---|
| category_id | 是 | 分类 ID（必须存在，否则返回 `4003`） |
| name | 是 | 1-128 字符 |
| description | 否 | 富文本 HTML（商家后台用 wangEditor 编辑），≤50000 字符 |
| cover | 是 | 封面图 URL，≤500 字符 |
| images | 否 | 详情图，最多 9 张，每张 ≤500 字符 |
| tags | 否 | 标签，最多 10 个，每个 `{"name": "1-20 字符", "color": "十六进制颜色值如 #409EFF"}` |
| specs | 否 | 规格组，最多 10 组，每组 `{"name": "1-32 字符", "values": ["1-32 字符", ...]}`（如 颜色→[黑色,白色]），客户端商品详情按此渲染规格选择器 |
| price | 是 | 大于 0，小于 1000000 |
| stock | 否 | 0-100000 |

创建后默认上架（`status=1`），响应为新商品对象。

### 5.3 商品详情（编辑回显）

`GET /mgmt/products/:id`

返回自己的单个商品对象；他人商品返回 `4002`，不存在返回 `4001`。**不增加浏览量**（浏览量只由客户端详情接口 6.5 累加）。

### 5.4 修改商品

`PUT /mgmt/products/:id`

请求体在 5.2 字段基础上多一个：

| 字段 | 必填 | 规则 |
|---|---|---|
| status | 是 | 1 上架 / 0 下架（后台“上架”开关走本接口） |

其余字段与创建一致（全量更新：未传 `images` 视为清空详情图）。他人商品返回 `4002`。

### 5.5 删除商品

`DELETE /mgmt/products/:id`

**物理删除**（课程演示无数据保留要求）：从商家列表与客户端列表/推荐/详情中彻底消失，与「下架」（`status=0`，仍保留在商家列表可重新上架）语义分离。响应：

```json
{ "code": 0, "message": "success", "data": null }
```

## 6. 轮播图管理

轮播图展示在客户端首页顶部（每次随机 5 张，见 `docs/api.md` 6.1）。

### 6.1 我的轮播图列表

`GET /mgmt/banners?page=1&size=10`

仅返回当前登录商家创建的轮播图（含禁用的），按创建时间倒序。

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "items": [
      {
        "id": 1,
        "title": "新品手机首发",
        "image": "/static/images/1785722000000000000_ab12cd34.png",
        "landing_page_id": 1,
        "landing_page_title": "618 大促专场",
        "status": 1,
        "created_at": "2026-08-05T22:40:00+08:00"
      }
    ],
    "total": 1,
    "page": 1,
    "size": 10,
    "has_more": false
  }
}
```

| 字段 | 说明 |
|---|---|
| title | 轮播图标题（客户端展示） |
| landing_page_id | 跳转页 ID（0 表示无跳转），客户端跳转地址为 `/p/{landing_page_id}`（HTML 页面） |
| landing_page_title | 跳转页标题（列表展示用） |
| status | 1 启用 / 0 禁用（删除的轮播图同样置 0） |

### 6.2 创建轮播图

`POST /mgmt/banners`

请求体：

```json
{
  "title": "新品手机首发",
  "image": "/static/images/1785722000000000000_ab12cd34.png",
  "landing_page_id": 1
}
```

| 字段 | 必填 | 规则 |
|---|---|---|
| title | 是 | 1-64 字符 |
| image | 是 | 图片 URL，≤500 字符 |
| landing_page_id | 否 | 跳转页 ID（0 表示无跳转），必须引用存在且启用的跳转页，否则返回 `4301` |

创建后默认启用（`status=1`）。

### 6.3 修改轮播图

`PUT /mgmt/banners/:id`

请求体在 6.2 字段基础上多一个 `status`（1 启用 / 0 禁用），全量更新。他人轮播图返回 `4102`。

### 6.4 删除轮播图

`DELETE /mgmt/banners/:id`

**物理删除**：从商家列表与客户端随机轮播中彻底消失，与「禁用」（`status=0`，仍保留在商家列表可重新启用）语义分离。

### 6.5 轮播图详情（编辑回显）

`GET /mgmt/banners/:id`

返回自己的单个轮播图对象（结构同 6.1 列表项）；他人轮播图返回 `4102`，不存在返回 `4101`。后台编辑弹窗使用本接口获取最新数据。

## 7. 上传资源管理

> 每次上传（商品图/动态图/富文本插图/头像）都会登记到资源表；只列出当前登录用户自己上传的资源。

### 7.1 我的资源列表

`GET /mgmt/resources?page=1&size=10&kind=images`

| 参数 | 说明 |
|---|---|
| kind | 可选：`images`（图片）/ `avatars`（头像），不传查全部 |

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "items": [
      {
        "id": 3,
        "kind": "images",
        "url": "/static/images/1785942729166027000_371cc2fc.png",
        "size": 33552,
        "created_at": "2026-08-05T23:12:00+08:00"
      }
    ],
    "total": 3,
    "page": 1,
    "size": 10,
    "has_more": false
  }
}
```

### 7.2 删除资源

`DELETE /mgmt/resources/:id`

**物理删除**（列表不再出现）并**同步移除磁盘文件**；引用该图片的商品/轮播图/动态会显示为破图（演示环境允许）。他人资源返回 `4202`。

## 8. 跳转页管理

> 跳转页是商家用富文本编辑器创建的自定义页面，客户端通过 `GET /p/:id` 以完整 HTML 文档访问（**需登录**，详见 8.6），轮播图的跳转即引用跳转页。页面内容为商家自己编辑的富文本 HTML，演示环境不渲染过滤，生产环境应做 XSS 清洗。

### 8.1 我的跳转页列表

`GET /mgmt/pages?page=1&size=10`

仅返回当前登录商家创建的跳转页（含已停用的，便于重新启用），按创建时间倒序。

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "items": [
      {
        "id": 1,
        "title": "618 大促专场",
        "content": "<h2>年中大促</h2><p>全场 <strong>5 折</strong> 起</p>",
        "status": 1,
        "created_at": "2026-08-05T23:40:00+08:00",
        "updated_at": "2026-08-05T23:40:00+08:00"
      }
    ],
    "total": 1,
    "page": 1,
    "size": 10,
    "has_more": false
  }
}
```

### 8.2 创建跳转页

`POST /mgmt/pages`

请求体：

```json
{
  "title": "618 大促专场",
  "content": "<h2>年中大促</h2><p>全场 <strong>5 折</strong> 起</p>"
}
```

| 字段 | 必填 | 规则 |
|---|---|---|
| title | 是 | 1-128 字符 |
| content | 是 | 富文本 HTML（后台用 wangEditor 编辑），≤100000 字符 |

创建后默认启用（`status=1`）。

### 8.3 跳转页详情（编辑回显）

`GET /mgmt/pages/:id`

返回自己的单个跳转页对象；他人跳转页返回 `4302`，不存在返回 `4301`。

### 8.4 修改跳转页

`PUT /mgmt/pages/:id`

请求体在 8.2 字段基础上多一个 `status`（1 启用 / 0 停用），全量更新。他人跳转页返回 `4302`。

### 8.5 删除跳转页

`DELETE /mgmt/pages/:id`

**物理删除**：`/p/:id` 访问返回 404，引用它的轮播图跳转随之失效；已删除跳转页从商家列表消失，与「停用」（`status=0`，仍保留可重新启用）语义分离。

### 8.6 跳转页访问

`GET /p/:id`

返回完整 HTML 文档（标题已做转义；正文为富文本原样输出，body margin/padding 为 0，并内置 wangEditor 常见组件的默认样式：标题/段落/列表/引用/代码/表格/图片/视频等）。**需登录**：页面级访问（iframe 嵌入）无法自定义请求头，客户端把 `access_token` 写入同名 cookie 即可；携带 `Authorization: Bearer` 头亦可。页面不存在或已停用返回 404 文本。后台「预览」即 el-dialog 内嵌 iframe 访问本地址（登录后自动同步 cookie）。

## 9. 后台页面说明

- 入口 `/mallmg`：登录/注册 → 商品管理（新建、编辑、预览、删除、上架/下架开关）→ 轮播图管理（新建、编辑、删除、启用开关，跳转页下拉选择）→ 跳转页管理（富文本创建自定义页面，预览/编辑/删除）→ 资源管理（查看/删除自己上传的图片与头像，可筛选类型）
- 「预览」按客户端详情页样式展示商品（封面/图集切换、彩色标签、价格/销量/浏览量、规格选择、富文本详情渲染），数据实时拉取；跳转页「预览」为 el-dialog 内嵌 iframe（同源 cookie 鉴权），页面加载时自动检查并补全/清除 access_token cookie
- 富文本编辑器（wangEditor）图片插入支持两种方式：「重新上传」（走 `POST /api/v1/upload/image`，上限随 4.2 `upload-config` 自适应，自动登记资源表）与「从资源库选择」（读取本人 images 类型资源，点选即插入）；商品封面图、详情图、轮播图图片同样支持这两种方式
- 页面无路由，当前 tab 通过地址栏参数保持：`/mallmg?tab=products`（商品管理，默认）/ `?tab=banners`（轮播图管理）/ `?tab=pages`（跳转页管理）/ `?tab=resources`（资源管理），切换菜单会自动改写地址栏，刷新后停留在原 tab
- 图片上传走客户端接口 `POST /api/v1/upload/image`（需登录态，返回相对路径 URL）
- 前端为单文件 SPA（GoTemplate 渲染 + Vue 3 + Element Plus + Pinia，UMD 本地引入），页面与前端库已 embed 进二进制，部署无需额外前端产物
- 与客户端浏览接口（`/api/v1/shop/*`）明确分离：浏览接口与 mgmt 接口均需登录（课程配套：除静态资源外全部业务接口鉴权），mgmt 接口额外校验资源归属
