namespace shop {

class Cart {
public:
    void add(int price);
    int total() const;

private:
    std::vector<int> prices;
};

int Cart::total() const
{
    int sum = 0;
    for (int price : prices) {
        sum += price;
    }
    std::cout << "total: " << sum
              << std::endl;
    return sum;
}

}
