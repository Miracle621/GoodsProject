export class GoodsModel {
  id: string;
  name: string;
  price: number;
  image: string;
  desc: string

  constructor(id: string, name: string, price: number, image: string, desc: string) {
    this.id = id
    this.name = name
    this.price = price
    this.image = image
    this.desc = desc
  }
}