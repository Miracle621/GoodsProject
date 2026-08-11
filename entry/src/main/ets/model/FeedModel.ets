export class FeedAuthor {
  id: number;
  username: string;
  nickname: string;
  avatar: string = '';

  constructor(id: number = 0, username: string = '', nickname: string = '', avatar: string = '') {
    this.id = id
    this.username = username
    this.nickname = nickname
    this.avatar = avatar
  }
}

@ObservedV2
export class FeedPost {
  id: number;
  author: FeedAuthor;
  content: string;
  imagesUrl: string[] = [];
  imagesCount: number;
  @Trace likeCount: number;
  @Trace commentCount: number;
  createAt: string;
  @Trace isLike: boolean = false;
  @Trace liking: boolean = false; // 点赞请求在途标记，防并发 toggle

  constructor
  (
    id: number, author: FeedAuthor, content: string, imagesCount: number, likeCount: number,
    commentCount: number, isLike: boolean, createAt: string
  ) {
    this.id = id
    this.author = author
    this.content = content
    this.imagesCount = imagesCount
    this.likeCount = likeCount
    this.commentCount = commentCount
    this.createAt = createAt
    this.isLike = isLike
  }
}

export class FeedPage {
  items: FeedPost[] = []
  total: number = 0
  page: number = 1
  size: number = 10
  hasMore: boolean = false
}

export class FeedComment {
  id: number;
  postId: number;
  author: FeedAuthor;
  content: string;
  createdAt: string;

  constructor(
    id: number,
    postId: number,
    author: FeedAuthor,
    content: string,
    createdAt: string
  ) {
    this.id = id
    this.postId = postId
    this.author = author
    this.content = content
    this.createdAt = createdAt
  }
}

export class FeedCommentPage {
  items: FeedComment[] = [];
  total: number = 0;
  page: number = 1;
  hasMore: boolean = false;

  constructor(
    items: FeedComment[] = [],
    total: number = 0,
    page: number = 1,
    hasMore: boolean = false
  ) {
    this.items = items
    this.total = total
    this.page = page
    this.hasMore = hasMore
  }
}

