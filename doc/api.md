# 商城 Demo 后端 API 文档

## 1. 基本信息

- Base URL：`http://<host>:8080/api/v1`
- 统一响应格式：`{"code": 0, "message": "success", "data": ...}`
    - `code`：业务错误码，`0` 表示成功（见第 2 节错误码表）
    - `message`：提示信息，可直接展示给用户
    - `data`：业务数据，成功时为对象或 `null`
- 认证方式：请求头 `Authorization: Bearer <access_token>`（登录接口返回）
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

> 纯业务错误（200x）返回 HTTP 200、以 `code` 区分；参数/鉴权类错误（100x）同时携带对应的 HTTP 状态码。

## 3. 接口列表

> 除 3.1-3.2（注册/登录）外，其余接口均需携带 `Authorization: Bearer <access_token>`。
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

- 令牌有效期默认 2 小时（`config.yaml` 中 `jwt.access_expire` 可调）
- 用户名不存在与密码错误统一返回 `2003「用户名或密码错误」`，不暴露用户名是否已注册
- 连续失败 5 次，账号临时锁定 15 分钟，返回 `2004`

### 3.3 用户资料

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

### 3.4 修改资料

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

响应示例：更新后的用户对象（同 3.3）。

注意事项：

- 只传 `nickname` 时头像保持不变；传 `avatar` 时替换头像，并自动清理旧头像文件（仅本站上传的）
- 换头像的推荐流程：先调 5.1 上传头像拿到 URL，再随本接口提交

### 3.5 登出

`POST /auth/logout`

请求头：同 3.4。

响应示例：

```json
{ "code": 0, "message": "success", "data": null }
```

注意事项：

- 当前令牌加入内存黑名单，剩余有效期内立即失效（再访问返回 `1002`）
- 黑名单存于内存，服务重启后清空——演示环境特性；APP 端登出后仍应删除本地 token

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

### 4.2 删除动态

`DELETE /feed/posts/:id`

仅作者本人可删除，删除他人动态返回 `3002`；删除后列表/详情不再可见（软删除）。

响应示例：

```json
{ "code": 0, "message": "success", "data": null }
```

### 4.3 动态列表（发现页时间线）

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

### 4.4 动态详情

`GET /feed/posts/:id`

响应结构与列表项一致（`data` 为单个动态对象）。

### 4.5 点赞 / 取消点赞

`POST /feed/posts/:id/like`

无请求体，重复调用自动切换（类似微博的双击切换逻辑，APP 端可直接把点赞按钮状态切换为返回的 `liked`）。

响应示例：

```json
{ "code": 0, "message": "success", "data": { "liked": true } }
```

### 4.6 发表评论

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

### 4.7 评论列表

`GET /feed/posts/:id/comments?page=1&size=10`

按时间正序（最早在前），响应为统一分页结构。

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
- 发布动态时把该 URL 放入 `images` 数组（最多 9 张）；服务端不做图片与动态的关联绑定，未随动态使用的图片成为孤儿文件，由后续运维清理（演示环境简化设计）
- 文件存储于本地 `uploads/images` 目录

## 6. 参数校验

参数缺失或非法统一返回 `1001`，`message` 带字段名与原因，便于 APP 端定位：

```json
{
  "code": 1001,
  "message": "请求参数不合法: Username 取值过小或长度不足"
}
```

## 7. APP 端对接建议

1. 登录成功后保存 `access_token`，所有受保护接口统一携带 `Authorization: Bearer <token>`
2. 收到 `1002`（HTTP 401）视为登录态失效，清除本地 token 并跳转登录页
3. 业务错误以响应体 `code` 为准判断，HTTP 状态码仅作辅助（100x 与 4xx/5xx 对应）
4. 后续接口（商品、购物车、订单等）会沿用同样的 `{code, message, data}` 结构与错误码规范
