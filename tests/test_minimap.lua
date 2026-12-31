local function near(got, want)
  assert(math.abs(got - want) < 0.001, "expected " .. want .. ", got " .. got)
end

test("places the button on the circle at the saved angle", function()
  local x, y = NS.MinimapButton.Offset(0, 80)
  near(x, 80); near(y, 0)
  x, y = NS.MinimapButton.Offset(90, 80)
  near(x, 0); near(y, 80)
end)

test("works out the angle from the cursor", function()
  near(NS.MinimapButton.Angle(0, 10), 90)
  near(NS.MinimapButton.Angle(-10, 0), 180)
end)
