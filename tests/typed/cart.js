const cart = {
  items: [],
  add(item) {
    this.items.push(item);
  },
};

export function total(items) {
  return items
    .filter((item) => {
      return item.price > 0;
    })
    .map((item) => item.price)
    .reduce((a, b) => a + b, 0);
}
