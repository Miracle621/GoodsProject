# 商城 Demo 后端 API 文档

## 1. 基本信息

- Base URL：`http://<host>:8080/api/v1`
- 统一响应格式：`{"code": 0, "message": "success", "data": ...}`
  - `code`：业务错误码，`0` 表示成功（见第 2 节错误码表）
  - `message`：提示信息，可直接展示给用户
  - `data`：业务数据，成功时为对象或 `null`
- 认证方式：请求头 `Authorization: Bearer <access_token>`（登录接口返回）；页面级访问（跳转页 `/p/:id`）无法自定义请求头，可改在 cookie `access_token` 中携带（两者等价，Auth 中间件自动回退）
- **除静态资源（`/static`）外，全部业务接口（含商城浏览与跳转页）均需登录**
- 时间格式：RFC3339，如 `2026-08-03T02:33:14+08:00`
- 请求头 `X-Request-ID`（可选）：传入后响应原样回显，配合日志排查问题
- CORS 已放开（`*`），H5/小程序调试不受跨域限制

## 2. 错误码表

| code | 含义 | HTTP 状态 |
|---|---|---|
| 0 | 成功 | 200 |
| 1001 | 请求参数不合法 | 400 |
| 1002 | 未登录或登录态失效 | 401 |
| 1003 | 无权限 | 403 |
| 1004 | 资源不存在 | 404 |
| 1005 | 服务内部错误 | 500 |
| 1006 | 请求过于频繁 | 429 |
| 2001 | 用户名已注册 | 200 |
| 2002 | 用户不存在 | 200 |
| 2003 | 用户名或密码错误 | 200 |
| 2004 | 账号被锁定/禁用 | 200 |
| 2201 | 头像文件类型不支持（仅 jpg/png/webp/gif） | 200 |
| 2202 | 头像文件过大 | 200 |
| 3001 | 动态不存在或已删除 | 200 |
| 3002 | 无权操作该动态（只能操作自己的） | 200 |
| 3003 | 发布动态过于频繁 | 200 |
| 4001 | 商品不存在或已下架 | 200 |
| 4002 | 无权操作该商品（只能操作自己创建的） | 200 |
| 4003 | 分类不存在 | 200 |
| 4101 | 轮播图不存在或已删除 | 200 |
| 4102 | 无权操作该轮播图（只能操作自己创建的） | 200 |
| 4201 | 资源不存在或已删除 | 200 |
| 4202 | 无权操作该资源（只能操作自己上传的） | 200 |
| 4301 | 跳转页不存在或已删除 | 200 |
| 4302 | 无权操作该跳转页（只能操作自己创建的） | 200 |
| 4401 | 购物车项不存在 | 200 |
| 4402 | 订单不存在或已删除 | 200 |
| 4403 | 无权操作该订单（只能操作自己的） | 200 |
| 4404 | 订单状态不允许该操作 | 200 |
| 4405 | 库存不足 | 200 |
| 4501 | 收货地址不存在 | 200 |
| 4502 | 无权操作该收货地址 | 200 |
| 4601 | 会话不存在 | 200 |
| 4602 | 无权访问该会话（不是会话成员） | 200 |
| 4603 | 会话对象用户不存在 | 200 |
| 4604 | 群聊成员不能为空 | 200 |

> 纯业务错误（200x）返回 HTTP 200、以 `code` 区分；参数/鉴权类错误（100x）同时携带对应的 HTTP 状态码。

## 3. 接口列表

> 除 3.1-3.3（注册/登录/刷新令牌）外，其余接口均需携带 `Authorization: Bearer <access_token>`。
> 列表类接口使用统一分页参数：`page`（从 1 开始，默认 1）、`size`（默认 10，最大 50），响应统一为 `{items, total, page, size, has_more}`。

### 3.1 注册

`POST /auth/register`

请求体：

```json
{
  "username": "demo",
  "password": "123456",
  "nickname": "小明"
}
```

| 字段 | 必填 | 规则 |
|---|---|---|
| username | 是 | 3-32 字符，全局唯一 |
| password | 是 | 6-32 字符（bcrypt 加密存储，接口不返回） |
| nickname | 否 | ≤32 字符，省略时默认取用户名 |

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "id": 1,
    "username": "demo",
    "nickname": "小明",
    "avatar": "",
    "status": 1,
    "created_at": "2026-08-03T02:33:14+08:00"
  }
}
```

注意事项：

- 用户名重复返回 `2001`
- `status`：`1` 正常，`0` 禁用

### 3.2 登录

`POST /auth/login`

请求体：

```json
{
  "username": "demo",
  "password": "123456"
}
```

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "token_type": "Bearer",
    "expires_in": 7199,
    "user": {
      "id": 1,
      "username": "demo",
      "nickname": "小明",
      "avatar": "",
      "status": 1,
      "created_at": "2026-08-03T02:33:14+08:00"
    }
  }
}
```

注意事项：

- `access_token` 有效期默认 2 小时（`config.yaml` 中 `jwt.access_expire` 可调），`refresh_token` 有效期默认 7 天（`jwt.refresh_expire` 可调）
- **滑动续期**：`access_token` 剩余有效期不足一半时，携带它访问任意受保护接口，服务端会在响应头 `X-New-Access-Token` 返回新令牌，客户端应替换本地保存的 `access_token`；续期有绝对上限（`jwt.access_max_life`，默认 24h），达到上限后必须用 `refresh_token` 换新，防止令牌无限续期使 `refresh_token` 失去意义
- 滑动续期不吊销旧令牌：旧令牌在自身剩余有效期内仍可用（JWT 无状态特性，演示环境简化）
- `refresh_token` 不可当作 `access_token` 使用（请求头携带会返回 `1002`），只用于 3.3 刷新接口
- 用户名不存在与密码错误统一返回 `2003「用户名或密码错误」`，不暴露用户名是否已注册
- 连续失败 5 次，账号临时锁定 15 分钟，返回 `2004`

### 3.3 刷新令牌

`POST /auth/refresh`

请求体：

```json
{
  "refresh_token": "登录接口返回的 refresh_token"
}
```

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "token_type": "Bearer",
    "expires_in": 7199
  }
}
```

注意事项：

- 每次调用都会签发一个全新的 `access_token`，可用于失效后换新，也可在 `access_token` 即将过期时提前续期
- 刷新会重置滑动续期上限（新的 `access_token` 的 `max_exp` 从刷新时刻重新起算）
- `refresh_token` 不轮换、不记状态：同一令牌在有效期内可反复使用，登出拉黑仅对 `access_token` 生效（重启即失效的内存黑名单）
- 令牌过期、类型不符（传了 `access_token`）、用户已删除均返回 `1002`；账号被禁用返回 `2004`

### 3.4 用户资料

`GET /user/profile`

请求头：

```
Authorization: Bearer <access_token>
```

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "id": 1,
    "username": "demo",
    "nickname": "小明",
    "avatar": "",
    "status": 1,
    "created_at": "2026-08-03T02:33:14+08:00"
  }
}
```

### 3.5 修改资料

`PUT /user/profile`

请求体：

```json
{
  "nickname": "Alice 爱丽丝",
  "avatar": "/static/999_111.png"
}
```

| 字段 | 必填 | 规则 |
|---|---|---|
| nickname | 是 | 1-32 字符 |
| avatar | 否 | ≤500 字符；通常是头像上传接口的返回值 |

响应示例：更新后的用户对象（同 3.4）。

注意事项：

- 只传 `nickname` 时头像保持不变；传 `avatar` 时替换头像，并自动清理旧头像文件（仅本站上传的）
- 换头像的推荐流程：先调 5.1 上传头像拿到 URL，再随本接口提交

### 3.6 登出

`POST /auth/logout`

请求头：同 3.4。

响应示例：

```json
{ "code": 0, "message": "success", "data": null }
```

注意事项：

- 当前 `access_token` 加入内存黑名单，剩余有效期内立即失效（再访问返回 `1002`）
- 黑名单存于内存，服务重启后清空——演示环境特性；APP 端登出后仍应删除本地 token
- 仅拉黑 `access_token`，`refresh_token` 不受影响

## 4. 发现模块（动态，类似微博）

### 4.1 发布动态

`POST /feed/posts`

请求体：

```json
{
  "content": "今天发现了一家超好吃的甜品店 🍰",
  "images": ["https://cdn.demo.com/a.jpg", "https://cdn.demo.com/b.jpg"]
}
```

| 字段 | 必填 | 规则 |
|---|---|---|
| content | 是 | 1-500 字符 |
| images | 否 | 最多 9 张图片 URL，每张 ≤500 字符（URL 通过 5.2 图片上传接口获取） |

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "id": 1,
    "author": { "id": 1, "username": "alice", "nickname": "alice", "avatar": "" },
    "content": "今天发现了一家超好吃的甜品店 🍰",
    "images": ["https://cdn.demo.com/a.jpg", "https://cdn.demo.com/b.jpg"],
    "like_count": 0,
    "comment_count": 0,
    "liked": false,
    "created_at": "2026-08-03T02:44:18+08:00"
  }
}
```

注意事项：同一用户 10 秒内只能发布一条，超频返回 `3003`（演示防刷屏机制）。

### 4.2 修改动态

`PUT /feed/posts/:id`

请求体：

```json
{
  "content": "今天发现了一家超好吃的甜品店，更新一下地址 🍰",
  "images": ["https://cdn.demo.com/a.jpg"]
}
```

| 字段 | 必填 | 规则 |
|---|---|---|
| content | 是 | 1-500 字符 |
| images | 否 | 最多 9 张图片 URL，每张 ≤500 字符（URL 通过 5.2 图片上传接口获取） |

响应示例：修改后的动态对象（结构同 4.5 列表项）。

注意事项：

- 仅作者本人可修改，修改他人动态返回 `3002`；动态不存在或已删除返回 `3001`
- 字段全量替换：未传 `images` 视为清空图片；需保留旧图请回传原 `images`
- 修改不重置发布时间与点赞/评论数，`created_at` 保持不变

### 4.3 我的动态

`GET /feed/my-posts?page=1&size=10`

按发布时间倒序，返回当前登录用户已发布的动态列表。响应结构同 4.5 发现页列表（统一分页结构，`items` 中每项包含 `author`、`liked` 等字段）。

### 4.4 删除动态

`DELETE /feed/posts/:id`

仅作者本人可删除，删除他人动态返回 `3002`；删除后列表/详情不再可见（软删除）。

响应示例：

```json
{ "code": 0, "message": "success", "data": null }
```

### 4.5 动态列表（发现页时间线）

`GET /feed/posts?page=1&size=10`

按发布时间倒序（新帖在前），`liked` 为当前登录用户对该条的点赞状态。

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "items": [
      {
        "id": 2,
        "author": { "id": 1, "username": "alice", "nickname": "alice", "avatar": "" },
        "content": "分享一张今日穿搭",
        "images": [],
        "like_count": 0,
        "comment_count": 0,
        "liked": false,
        "created_at": "2026-08-03T02:44:29+08:00"
      }
    ],
    "total": 2,
    "page": 1,
    "size": 10,
    "has_more": false
  }
}
```

### 4.6 动态详情

`GET /feed/posts/:id`

响应结构与列表项一致（`data` 为单个动态对象）。

### 4.7 点赞 / 取消点赞

`POST /feed/posts/:id/like`

无请求体，重复调用自动切换（类似微博的双击切换逻辑，APP 端可直接把点赞按钮状态切换为返回的 `liked`）。

响应示例：

```json
{ "code": 0, "message": "success", "data": { "liked": true } }
```

### 4.8 发表评论

`POST /feed/posts/:id/comments`

请求体：

```json
{ "content": "求地址！" }
```

| 字段 | 必填 | 规则 |
|---|---|---|
| content | 是 | 1-200 字符 |

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "id": 1,
    "post_id": 1,
    "author": { "id": 2, "username": "bob", "nickname": "bob", "avatar": "" },
    "content": "求地址！",
    "created_at": "2026-08-03T02:44:29+08:00"
  }
}
```

### 4.9 评论列表

`GET /feed/posts/:id/comments?page=1&size=10`

按时间正序（最早在前），响应为统一分页结构。

### 4.10 删除评论

`DELETE /feed/posts/:id/comments/:comment_id`

仅评论作者本人可删除，删除他人评论返回 `3002`；评论不存在/已删除或与路径动态不匹配返回 `3001`；删除后列表不再可见（软删除），动态的 `comment_count` 同步减一。

响应示例：

```json
{ "code": 0, "message": "success", "data": null }
```

## 5. 文件上传

### 5.1 上传头像

`POST /user/avatar`

- 请求格式：`multipart/form-data`，文件字段名 `avatar`
- 支持格式：jpg / jpeg / png / webp / gif
- 大小限制：默认 2MB（`config.yaml` 中 `upload.max_size_mb` 可调）

curl 示例：

```bash
curl -X POST http://<host>:8080/api/v1/user/avatar \
  -H "Authorization: Bearer <access_token>" \
  -F "avatar=@/tmp/avatar.png"
```

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "id": 1,
    "username": "alice",
    "nickname": "alice",
    "avatar": "/static/1_1785696493820686000.png",
    "status": 1,
    "created_at": "2026-08-03T02:48:13+08:00"
  }
}
```

注意事项：

- 返回的 `avatar` 是**相对路径**，APP 端展示时拼接 Base URL：`http://<host>:8080 + avatar`
- 上传成功后自动删除旧头像文件（仅本站上传的），图片 URL 即时生效
- 类型不支持返回 `2201`，超过大小限制返回 `2202`（请求体由 `MaxBytesReader` 硬性截断，防止超大文件拖垮服务）
- 演示环境存储于本地 `uploads/avatars` 目录，生产环境应替换为对象存储并返回 CDN URL
- 上传成功登记资源表（类型 `avatars`）；换头像/改资料替换后，旧头像的资源登记与磁盘文件会一并失效
- `feed` 模块中作者信息（`author.avatar`）、注册/登录返回的 `user.avatar` 同样会返回该 URL，APP 端图片组件统一拼接即可

### 5.2 上传动态图片

`POST /upload/image`

- 请求格式：`multipart/form-data`，文件字段名 `file`
- 支持格式：jpg / jpeg / png / webp / gif
- 大小限制：默认 2MB（`config.yaml` 中 `upload.max_size_mb` 可调）
- 校验同头像：扩展名白名单 + magic bytes 内容校验

curl 示例：

```bash
curl -X POST http://<host>:8080/api/v1/upload/image \
  -H "Authorization: Bearer <access_token>" \
  -F "file=@/tmp/pic.png"
```

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "url": "/static/images/1785717267850848000_bfe78626.png"
  }
}
```

注意事项：

- 返回的 `url` 为相对路径，APP 端拼接 Base URL 后可直接预览
- 发布动态时把该 URL 放入 `images` 数组（最多 9 张）；服务端不做图片与动态的关联绑定
- 每次上传都会登记到资源表（商家后台「资源管理」可见，见 `docs/api-mgmt.md` 第 7 章），删除资源会连磁盘文件一并移除
- 文件存储于本地 `uploads/images` 目录

## 6. 商城客户端浏览（首页与商品）

> 本组接口面向商城 APP/H5 客户端，**需登录**（课程配套：除静态资源外全部业务接口鉴权），与商家后台接口（见 `docs/api-mgmt.md`）明确分离。
> 商品/轮播图由商家在后台（`/mallmg`）创建维护；分类由系统预置，商家不可管理。

### 6.1 首页轮播图

`GET /shop/home/banners`

无参数。从全部启用的轮播图中**每次随机取 5 张**（不足 5 张时返回全部），每张带标题。点击轮播图跳转地址为 `/p/{landing_page_id}`（跳转页为商家后台富文本创建的 HTML 页面，`landing_page_id=0` 表示无跳转）。

响应示例：

```json
{
  "code": 0,
  "message": "success",
  "data": [
    {
      "id": 1,
      "title": "新品手机首发",
      "image": "/static/images/1785722000000000000_ab12cd34.png",
      "landing_page_id": 1,
      "landing_page_title": "618 大促专场",
      "status": 1,
      "created_at": "2026-08-05T22:40:00+08:00"
    }
  ]
}
```

### 6.2 首页瀑布流（商品推荐）

`GET /shop/home/feed?page=1&size=10&seed=202608052240`

| 参数 | 必填 | 规则 |
|---|---|---|
| page / size | 否 | 统一分页参数（默认 1 / 10，size 最大 50） |
| seed | 否 | **乱序种子**，见下方说明 |

推荐列表按 `seed` 做**确定性乱序**：同一 `seed` 下商品顺序固定，滚动翻页取下一页**不会重复**已推送过的商品；换一个新的 `seed` 即整体打乱（下拉刷新换一批）。`seed` 不传时按最新上架倒序。

客户端约定：

- 首次进入首页 / 下拉刷新：生成随机 `seed`（如 `Date.now()`），请求第 1 页
- 继续上滑加载：**沿用同一个 `seed`**，page 递增
- 只有刷新（重新进入首页 / 下拉刷新）才重新生成 `seed`

响应：统一分页结构，`items` 每项为商品对象（结构同 6.4）。

### 6.3 商品分类

`GET /shop/categories`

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

### 6.4 分类页商品浏览

`GET /shop/products?category_id=1&page=1&size=10&sort=sales`

| 参数 | 必填 | 规则 |
|---|---|---|
| category_id | 否 | 按分类筛选；不传查全部 |
| sort | 否 | `newest`（默认，最新上架）/ `sales`（销量）/ `price_asc` / `price_desc` |

> 商品对象含 `tags` 字段：标签列表（`{"name": "标签名", "color": "颜色值"}`）；含 `specs` 字段：规格组列表（`{"name": "规格名", "values": ["可选值", ...]}`）；`description` 为富文本 HTML（商家后台富文本编辑器生成），客户端详情页需按 HTML 渲染。三者均由商家后台创建商品时设置。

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
        "tags": [{ "name": "新品", "color": "#409EFF" }],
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

### 6.5 商品详情（浏览量统计）

`GET /shop/products/:id`

返回单个商品对象（结构同 6.4 列表项）。**每次成功调用该接口，商品浏览量 `view_count` +1**（商品详细页流量统计，演示环境不做去重）。商品不存在或已下架返回 `4001`。

### 6.6 跳转页访问

`GET /p/:id`

返回完整 HTML 文档（标题已做转义；正文为商家富文本内容原样输出；body 无 margin/padding，并内置 wangEditor 常见组件的默认样式：标题/段落/列表/引用/代码/表格/图片/视频等）。

**需登录**：页面级访问（如 iframe 嵌入）无法自定义请求头，客户端把 `access_token` 写入同名 cookie 即可；携带 `Authorization: Bearer <token>` 头亦可（Auth 中间件自动回退）。页面不存在或已停用返回 404 文本。

> 轮播图（6.1）的 `landing_page_id` 即跳转页 ID，点击轮播图的跳转地址为 `/p/{landing_page_id}`。

## 7. 购物车、收货地址与订单

> 本组接口均需登录。下单流程：收货地址簿（7.2-7.6）→ 加购（7.7）→ 从购物车下单（7.11）→ 支付（7.12）。
> 订单状态机：**下单默认「待付款」→ 调 7.12 支付后「待发货」→ 商家后台发货后「待收货」→ 客户端确认收货后「已完成」**（演示环境支付为模拟接口，见 7.12）。

### 7.1 行政区划查询（只读）

> 数据来源：[modood/Administrative-divisions-of-China](https://github.com/modood/Administrative-divisions-of-China)（2023 年统计用区划代码），已 embed 进服务端二进制，**只读不可修改**（无写入接口）。用于收货地址表单的省市区级联选择：选省 → 按 `province_code` 取市 → 按 `city_code` 取区县，将 `name` 填入地址的 `province/city/district` 字段。

`GET /shop/regions/provinces`

省级列表（31 个）：

```json
{
  "code": 0,
  "message": "success",
  "data": [
    { "code": "11", "name": "北京市" },
    { "code": "44", "name": "广东省" }
  ]
}
```

`GET /shop/regions/cities?province_code=44`

指定省份的市级列表（广东 21 市，如 `4401 广州市`）。

`GET /shop/regions/areas?city_code=4403`

指定城市的区县级列表（深圳 9 区，如 `440303 罗湖区`）。

| 参数 | 说明 |
|---|---|
| province_code / city_code | 上一级行政区划代码；缺失或非法返回空列表 |

### 7.2 收货地址列表

`GET /shop/addresses`

返回当前用户全部收货地址（默认地址在前）。

```json
{
  "code": 0,
  "message": "success",
  "data": [
    {
      "id": 1,
      "name": "张三",
      "phone": "13800138000",
      "province": "广东省",
      "city": "深圳市",
      "district": "南山区",
      "detail": "科技园路1号",
      "is_default": 1,
      "created_at": "2026-08-07T01:30:00+08:00"
    }
  ]
}
```

### 7.3 新增收货地址

`POST /shop/addresses`

| 字段 | 必填 | 规则 |
|---|---|---|
| name | 是 | 收货人，1-64 字符 |
| phone | 是 | 手机号，5-32 字符 |
| province / city | 是 | 省 / 市，1-32 字符（可由 7.1 行政区划接口级联选择） |
| district | 否 | 区县，≤32 字符 |
| detail | 是 | 详细地址，1-255 字符 |
| is_default | 否 | 传 `1` 设为默认（同时取消其他默认） |

首个地址自动设为默认。

### 7.4 修改收货地址

`PUT /shop/addresses/:id`

请求体同 7.3（全量更新）。他人地址返回 `4502`，不存在返回 `4501`。

### 7.5 删除收货地址

`DELETE /shop/addresses/:id`

物理删除；删除默认地址后暂无默认地址。

### 7.6 设为默认地址

`POST /shop/addresses/:id/default`

将该地址设为默认，其他地址取消默认。

### 7.7 加入购物车

`POST /shop/cart`

```json
{ "product_id": 12, "spec_text": "颜色:黑色;容量:256G", "quantity": 2 }
```

| 字段 | 必填 | 规则 |
|---|---|---|
| product_id | 是 | 商品 ID（必须存在且上架，否则 `4001`） |
| spec_text | 否 | 规格选择文本，≤255 字符 |
| quantity | 否 | 数量 1-99，默认 1 |

同商品同规格自动合并数量（上限 99）。响应为新条目对象（含商品快照信息）。

### 7.8 购物车列表

`GET /shop/cart`

返回当前用户购物车全部条目（含商品名称/封面/单价/库存快照）。商品已下架或删除时 `available=false`（前端应提示移除）。

```json
{
  "code": 0,
  "message": "success",
  "data": [
    {
      "id": 1,
      "product_id": 12,
      "name": "智能手机 X1",
      "cover": "/static/images/x.png",
      "price": 2999,
      "stock": 100,
      "spec_text": "颜色:黑色;容量:256G",
      "quantity": 2,
      "available": true,
      "created_at": "2026-08-07T01:30:00+08:00"
    }
  ]
}
```

### 7.9 修改购物车数量

`PUT /shop/cart/:id`

```json
{ "quantity": 3 }
```

`quantity` 1-99。

### 7.10 删除购物车条目

`DELETE /shop/cart/:id`

物理删除。条目不存在返回 `4401`。

### 7.11 下单（默认待付款）

`POST /shop/orders`

```json
{
  "cart_item_ids": [3, 4],
  "address_id": 2
}
```

| 字段 | 必填 | 规则 |
|---|---|---|
| cart_item_ids | 是 | 勾选的购物车条目 ID，1-50 个（必须全部属于当前用户，否则 `4401`） |
| address_id | 是 | 收货地址 ID（不存在返回 `4501`） |

事务流程：校验商品上架与库存（不足返回 `4405`）→ 扣减库存、累加销量 → 快照商品名称/封面/单价写入订单明细（商品后续修改或删除不影响历史订单）→ 地址快照写入订单 → 删除已下单的购物车项。

**支付说明**：下单成功订单为「待付款」（`status=1`），需调 7.12 支付接口后进入「待发货」。响应订单对象：

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "id": 1,
    "order_no": "202608070134418610232c",
    "total_amount": 600,
    "status": 1,
    "status_text": "待付款",
    "receiver_name": "张三",
    "receiver_phone": "13800138000",
    "receiver_addr": "广东省深圳市南山区科技园路1号",
    "tracking_company": "顺丰速运",
    "tracking_no": "SF1234567890",
    "items": [
      { "product_id": 12, "user_id": 1, "name": "智能手机 X1", "cover": "/static/images/x.png", "spec_text": "颜色:黑色", "price": 2999, "quantity": 1 }
    ],
    "created_at": "2026-08-07T01:34:41+08:00"
  }
}
```

### 7.12 支付（模拟）

`POST /shop/orders/:id/pay`

无请求体。仅「待付款」订单可支付，成功后进入「待发货」（`status=2`）；其他状态返回 `4404`。演示环境为模拟支付，不接真实支付网关。

响应：支付后的订单对象。

### 7.13 我的订单列表

`GET /shop/orders?status=2&page=1&size=10`

| 参数 | 说明 |
|---|---|
| status | 可选：`1` 待付款 / `2` 待发货 / `3` 待收货 / `4` 已完成，不传或非法值查全部 |

统一分页结构，每项为订单对象（含 `items` 明细）。

### 7.14 订单详情

`GET /shop/orders/:id`

返回单个订单对象（含明细）。他人订单返回 `4403`，不存在返回 `4402`。

### 7.15 确认收货

`POST /shop/orders/:id/receipt`

待发货/待收货 → 已完成（商家在后台发货后订单进入「待收货」并写入快递单号，见 `docs/api-mgmt.md` 9.3；买家在订单详情可见 `tracking_no`/`tracking_company`）。状态不允许时返回 `4404`。

## 8. 在线聊天（WebSocket）

> 基于 WebSocket 的实时聊天：单聊（输入对方用户名创建，**同一对用户会话唯一**，重复创建返回同一会话）与群聊（群名 + 成员用户名）。文字与图片消息（图片 Content 为上传接口返回的 URL）。

### 8.1 创建会话

`POST /chat/sessions`

单聊：

```json
{ "type": 1, "username": "buyer" }
```

群聊：

```json
{ "type": 2, "name": "课程讨论组", "member_usernames": ["buyer", "seller"] }
```

| 字段 | 必填 | 规则 |
|---|---|---|
| type | 是 | `1` 单聊 / `2` 群聊 |
| user_id / username | 单聊（二选一） | 对方用户 ID（商品/订单返回的商家 ID）或用户名；用户不存在 `4603`，不能和自己聊天 `1001` |
| name | 群聊 | 群名，≤64 字符 |
| member_usernames | 群聊 | 成员用户名列表（不含创建者本人），至少 1 个，空返回 `4604` |

响应：会话对象（含成员信息）。单聊重复创建（含对方反向创建）均返回**同一会话**。

### 8.2 我的会话列表

`GET /chat/sessions`

返回我的全部会话（单聊/群聊，含成员信息），按最后一条消息时间倒序。

### 8.3 会话详情

`GET /chat/sessions/:id`

返回单个会话对象；非会话成员返回 `4602`，不存在返回 `4601`。

### 8.4 消息历史

`GET /chat/sessions/:id/messages?page=1&size=20`

统一分页结构（消息按 id **倒序**返回，前端需反转展示）。每项：`id`/`session_id`/`sender`（发送者信息）/`type`（1 文字 / 2 图片）/`content`/`created_at`。

### 8.5 用户搜索

`GET /chat/users?keyword=buy`

| 参数 | 说明 |
|---|---|
| keyword | 按用户名/昵称模糊搜索，排除自己，最多返回 20 条 |

用于创建群聊/拉人时的多选下拉数据源（输入即搜）。空关键词返回空列表。

```json
{
  "code": 0,
  "message": "success",
  "data": [
    { "id": 2, "username": "buyer", "nickname": "体验买家" }
  ]
}
```

### 8.6 群聊成员管理

`POST /chat/sessions/:id/members`（拉人）

```json
{ "usernames": ["buyer", "seller"] }
```

**任意群成员**都可拉人（重复拉已入群成员幂等跳过；用户不存在 `4603`；单聊调用返回 `1001`）。

`DELETE /chat/sessions/:id/members`（踢人）

```json
{ "usernames": ["buyer"] }
```

**仅群创建人**可踢人（非创建人返回 `4602`；不能移出创建人本人 `1001`）。被踢成员立即失去会话访问权（`4602`），不再收到该群消息。

### 8.7 WebSocket 实时收发

`GET /api/v1/chat/ws?token=<access_token>`

浏览器 WebSocket 无法自定义请求头，令牌经 **query 的 token 参数**（或 `access_token` cookie）传递。连接建立后：

- **上行**（客户端 → 服务端）：`{"session_id": 1, "type": 1, "content": "你好"}`（type 2 时 content 为图片 URL）
- **下行**（服务端 → 客户端）：
  - `{"type": "message", "data": {消息对象}}`：会话内实时消息（发送者本人也会收到回显），其他会话的消息需刷新会话列表
  - `{"type": "error", "msg": "..."}`：发送失败提示（非会话成员/会话不存在等）

同一用户重复连接时旧连接自动断开（顶替）；断线由客户端自行重连。消息服务端实时入库，可通过 8.4 拉取历史。

## 9. 参数校验

参数缺失或非法统一返回 `1001`，`message` 带字段名与原因，便于 APP 端定位：

```json
{
  "code": 1001,
  "message": "请求参数不合法: Username 取值过小或长度不足"
}
```

## 10. APP 端对接建议

1. 登录成功后保存 `access_token` 与 `refresh_token`，所有受保护接口统一携带 `Authorization: Bearer <token>`
2. 每次请求检查响应头 `X-New-Access-Token`：存在则替换本地保存的 `access_token`（滑动续期）
3. 收到 `1002`（HTTP 401）视为 `access_token` 失效：先携带 `refresh_token` 调 `POST /auth/refresh` 换新令牌；刷新失败（`1002`/`2004`）才清除本地 token 并跳转登录页
4. 业务错误以响应体 `code` 为准判断，HTTP 状态码仅作辅助（100x 与 4xx/5xx 对应）
5. 商城首页：先调 6.1 取轮播图（每次随机 5 张），再调 6.2 取瀑布流推荐（`seed` 约定见 6.2）
6. 商品浏览/详情、首页轮播图/瀑布流等商城接口均需登录（携带 `Authorization: Bearer` 头即可）；跳转页 `/p/:id` 需登录且支持 cookie 携带令牌；商家后台接口单独见 `docs/api-mgmt.md`
7. 下单流程：先维护收货地址（7.2-7.6）→ 加购（7.7）→ 购物车勾选下单（7.11）→ 调 7.12 支付进入「待发货」；商家后台发货后「待收货」，收货后调 7.15 确认收货
8. 聊天：`ws://<host>/api/v1/chat/ws?token=<access_token>` 建立连接，按 8.1 创建会话（单聊会话唯一），见第 8 章
