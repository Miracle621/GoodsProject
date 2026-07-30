export class CategoryModel {
  name: string;
  symbol: Resource;

  constructor(name: string, symbol: Resource) {
    this.name = name;
    this.symbol = symbol;
  }
}