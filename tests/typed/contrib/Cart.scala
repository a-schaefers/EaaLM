package shop

object Cart:
  private val limit = 1000

  def total(items: List[Item]): Either[CartError, Int] =
    val sum = items.map(i => i.price * i.count).sum
    if items.isEmpty then Left(CartError.Empty)
    else if sum > limit then
      println("Too much")
      Left(CartError.TooMuch(sum))
    else Right(sum)

  def names(items: List[Item]): List[String] =
    items
      .filter(_.count > 0)
      .map: item =>
        item.name.trim
      .sorted

  def pairs(xs: List[Int], ys: List[Int]): List[(Int, Int)] =
    for
      x <- xs
      y <- ys
      if x < y
    yield (x, y)

  def describe(result: Either[CartError, Int]): String =
    result match
      case Right(sum) =>
        s"Total: $sum"
      case Left(CartError.Empty) =>
        "Nothing here"

  given Ordering[Item] with
    def compare(a: Item, b: Item): Int =
      a.price - b.price
end Cart
