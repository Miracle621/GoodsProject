export class MineListModel {
  id: string;
  icon: Resource;
  text: string;

  constructor(id: string, icon: Resource, text: string) {
    this.id = id
    this.icon = icon
    this.text = text
  }
}

export class SettingListModel {
  id: string;
  text: string;

  constructor(id: string, text: string) {
    this.id = id
    this.text = text
  }
}

export class AboutModel {
  icon?: Resource = $r('app.media.startIcon');
  text: string;
  version_N: string

  constructor( text: string, version_N: string,icon?: Resource,) {
    this.icon = icon
    this.text = text
    this.version_N = version_N
  }
}