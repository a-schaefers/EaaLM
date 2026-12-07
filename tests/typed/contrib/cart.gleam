//// A shopping cart.

import gleam/int
import gleam/io
import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/result

const limit = 1000

/// One line of the cart.
pub type Item {
  Item(name: String, price: Int, count: Int)
  Gift(
    name: String,
    from: Option(String),
    message_for_the_person_who_gets_it: String,
  )
}

pub type CartError {
  Empty
  TooMuch(total: Int)
}

@external(erlang, "shop_ffi", "now")
fn now() -> Int

fn price(item: Item) -> Int {
  case item {
    Item(price:, count:, ..) -> price * count
    Gift(..) -> 0
  }
}

pub fn total(items: List(Item)) -> Result(Int, CartError) {
  use first <- result.try(list.first(items) |> result.replace_error(Empty))
  io.println("First: " <> first.name)
  let sum =
    items
    |> list.map(price)
    |> list.fold(from: 0, with: int.add)
  case sum {
    sum if sum > limit -> Error(TooMuch(sum))
    _ -> {
      let when = now()
      io.println("At " <> int.to_string(when))
      Ok(sum)
    }
  }
}

pub fn report(items: List(Item)) -> Nil {
  list.each(items, fn(item) {
    let from = case item {
      Gift(from: Some(name), ..) -> Some(name)
      _ -> None
    }
    io.println(item.name <> option.unwrap(from, ""))
  })
}
