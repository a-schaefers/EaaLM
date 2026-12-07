local View = setmetatable({
  width = 80,
  height = 24,
}, Base)

function View:draw(items)
  for i, item in ipairs(items) do
    if item.visible then
      self:line(i, item.text)
    end
  end
  self:later(function()
    self:flush()
  end)
end
