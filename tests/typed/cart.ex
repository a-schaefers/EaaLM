defmodule Cart do
  def total(items) do
    items
    |> Enum.map(fn item -> item.price end)
    |> Enum.sum()
  end

  def find(id) do
    case Repo.get(id) do
      nil ->
        :error

      item ->
        {:ok, item}
    end
  end
end
