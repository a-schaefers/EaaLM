open Printf
module Names = Map.Make (String)

(* One line of the cart. *)
type item = { name : string; price : int; count : int }
type error = Empty | Too_much of int

exception Broken of string

module type PRICED = sig
  type t

  val price : t -> int
end

module Item : PRICED with type t = item = struct
  type t = item

  let price item = item.price * item.count
end

let limit = 1000

let total items =
  let sum = List.fold_left (fun acc item -> acc + Item.price item) 0 items in
  if items = [] then Error Empty
  else if sum > limit then Error (Too_much sum)
  else Ok sum

let names items =
  items
  |> List.filter (fun item -> item.count > 0)
  |> List.map (fun item -> String.trim item.name)
  |> List.sort_uniq compare

let describe = function
  | Ok sum -> sprintf "Total: %d" sum
  | Error Empty -> "Nothing here"
  | Error (Too_much sum) -> sprintf "Over by %d" (sum - limit)

let find name items =
  match List.find_opt (fun item -> item.name = name) items with
  | None -> raise Not_found
  | Some { count = 0; _ } -> raise (Broken "nothing left of it")
  | Some item -> Item.price item

let safely default f =
  try f () with
  | Not_found -> default
  | Broken _ -> default
  | Invalid_argument why when String.starts_with ~prefix:"index" why -> default

let report items =
  let sum = total items in
  for i = 1 to 3 do
    printf "%d\n" i
  done;
  print_endline (describe sum)
