module Cart
  ( Cart,
    total,
    report,
  )
where

import Data.List (sortOn)
import qualified Data.Map.Strict as Map

-- | What each thing costs, and how many of it there are.
type Cart = Map.Map String (Int, Int)

data Size = Small | Large deriving (Eq, Show)

class Priced a where
  price :: a -> Int
  price _ = 0

instance Priced Size where
  price Small = 1
  price Large = 2

total :: Cart -> Int
total cart =
  sum [each * count | (each, count) <- Map.elems cart]

add :: String -> Int -> Cart -> Cart
add name each cart =
  case Map.lookup name cart of
    Nothing -> Map.insert name (each, 1) cart
    Just (_, count) ->
      Map.insert name (each, count + 1) cart

pairs :: [Int] -> [Int] -> [(Int, Int)]
pairs xs ys = do
  x <- xs
  y <- ys
  if x < y
    then pure (x, y)
    else []

report :: Cart -> IO ()
report cart = do
  let cheap = sortOn snd (Map.toList cart)
  mapM_ (putStrLn . fst) cheap
  case cheap of
    [] -> putStrLn "Nothing here"
    _ -> do
      putStrLn "--"
      print (total cart)
