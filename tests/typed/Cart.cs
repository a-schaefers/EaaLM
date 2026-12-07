public class Cart
{
    public Cart(int size)
    {
        Size = size;
    }

    public int Total(int kind)
    {
        return kind switch
        {
            0 => 1,
            _ => 2,
        };
    }
}
