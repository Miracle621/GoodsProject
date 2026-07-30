export class SwiperModel {
  id: string;
  image: Resource;
  alt: string

  constructor(id: string, image: Resource, alt: string) {
    this.id = id
    this.image = image
    this.alt = alt
  }
}