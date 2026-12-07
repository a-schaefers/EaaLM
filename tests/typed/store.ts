interface Item {
  name: string;
  price?: number;
}

export class Store {
  constructor(
    private items: Item[],
  ) {}

  cheap(limit: number): Item[] {
    return this.items.filter((item) => {
      if (!item.price) {
        return false;
      }
      return item.price < limit;
    });
  }
}
