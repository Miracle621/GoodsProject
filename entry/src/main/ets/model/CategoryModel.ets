export class CategoryModel {
  id: number = 0
  name: string = ''
  symbol: Resource

  constructor(id: number, name: string, symbol: Resource) {
    this.id = id
    this.name = name
    this.symbol = symbol
  }
}