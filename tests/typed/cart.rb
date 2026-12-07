class Cart
  def total(items)
    items.each do |item|
      next if item.free?
      puts item
    end
    report(
      kind: :total,
      count: items.size
    )
  end

  def query
    <<~SQL
      select name
      from items
    SQL
  end
end
