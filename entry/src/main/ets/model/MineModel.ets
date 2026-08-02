export class MineListModel {
  id: string;
  icon: Resource;
  text: string;
  routerPath?: string; // 点击该项要跳转的二级页面组件名

  constructor
  (
    id: string,
    icon: Resource,
    text: string,
    routerPath?: string
  ) {
    this.id = id
    this.icon = icon
    this.text = text
    this.routerPath = routerPath
  }
}

export class SettingListModel {
  id: string;
  text: string;
  routerPath?: string;

  constructor(id: string, text: string, routerPath?: string) {
    this.id = id
    this.text = text
    this.routerPath = routerPath
  }
}

export class AboutModel {
  icon?: Resource;
  text: string;
  version_N: string

  constructor
  (
    text: string,
    version_N: string,
    icon: Resource = $r('app.media.startIcon')
  ) {
    this.text = text
    this.version_N = version_N
    this.icon = icon
  }
}