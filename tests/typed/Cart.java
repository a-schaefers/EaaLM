public class Cart {
    public List<String> names(List<Item> items) {
        return items.stream()
                .filter(item -> item.price > 0)
                .map(item -> {
                    String name = item.name;
                    return name;
                })
                .toList();
    }
}
