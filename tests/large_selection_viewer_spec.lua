-- Run from the repository root: luajit tests/large_selection_viewer_spec.lua
-- Large highlights must not collapse the Explain/Simplify sheet to a tiny top strip.
package.path = "./AI_Dictionary.koplugin/?.lua;" .. package.path

local Widget = {}
function Widget:extend(fields) return setmetatable(fields or {}, { __index = self }) end
function Widget:new(fields)
  local obj = setmetatable(fields or {}, { __index = self })
  obj.key_events = {}
  if obj.init then obj:init() end
  return obj
end
function Widget:getSize()
  return self.dimen or (self[1] and self[1]:getSize()) or { w = self.width or 0, h = self.height or 0 }
end
function Widget:free() end

local Frame = Widget:extend { padding = 5, margin = 0, bordersize = 0 }
function Frame:getSize()
  local size = self[1]:getSize()
  local edges = 2 * (self.margin + self.bordersize)
  return {
    w = size.w + edges + (self.padding_left or self.padding) + (self.padding_right or self.padding),
    h = size.h + edges + (self.padding_top or self.padding) + (self.padding_bottom or self.padding),
  }
end
local Center = Widget:extend()
function Center:getSize()
  return self.dimen or { w = self.dimen and self.dimen.w or 0, h = self.dimen and self.dimen.h or 0 }
end
local Vertical = Widget:extend()
function Vertical:getSize()
  local size = { w = 0, h = 0 }
  for _, child in ipairs(self) do
    local cs = child:getSize()
    size.w, size.h = math.max(size.w, cs.w), size.h + cs.h
  end
  return size
end
local ButtonTable = Widget:extend()
function ButtonTable:init()
  self.buttons = self.buttons or {}
end
function ButtonTable:getSize() return { w = self.width, h = 34 } end
function ButtonTable:getButtonById() end
local Text = Widget:extend()
function Text:init()
  self.height = self.height or 24
  self.line_height_px = 24
end
local Scroll = Widget:extend()
function Scroll:init()
  self.height = self.height or 1
end

local screen = { w = 600, h = 800 }
function screen:getWidth() return self.w end
function screen:getHeight() return self.h end
function screen:scaleBySize(value) return value end

local clipboard = nil
local shown = {}
package.loaded["ui/uimanager"] = {
  setDirty = function() end,
  show = function(_, widget) shown[#shown + 1] = widget end,
  close = function() end,
}
package.loaded.device = {
  screen = screen,
  hasKeys = function() return false end,
  isTouchDevice = function() return false end,
  hasClipboard = function() return true end,
  input = {
    setClipboardText = function(text) clipboard = text end,
  },
}
package.loaded["ffi/blitbuffer"] = { COLOR_BLACK = 0, COLOR_WHITE = 255, COLOR_GRAY = 128, Color8 = function(n) return n end }
package.loaded["ui/font"] = { sizemap = { xx_smallinfofont = 17 }, getFace = function(_, font, size) return { orig_font = font, orig_size = size } end }
package.loaded["ui/size"] = {
  padding = { small = 3, large = 12, default = 5, buttontable = 5 },
  margin = { small = 2 }, line = { thin = 1, medium = 2, thick = 2 }, span = { vertical_default = 4 },
}
package.loaded["ui/geometry"] = Widget
package.loaded["ui/bidi"] = {}
package.loaded["ffi/util"] = { template = function(text) return text end }
package.loaded.util = {}
package.loaded.gettext = setmetatable({ current_lang = "C" }, {
  __call = function(_, text) return text end,
})
package.loaded.logger = { err = function(message) error(message) end }
for _, name in ipairs({ "container/widgetcontainer", "container/inputcontainer", "container/movablecontainer",
    "checkbutton", "inputdialog", "buttondialog", "linewidget", "notification", "verticalspan", "titlebar" }) do
  package.loaded["ui/widget/" .. name] = Widget
end
package.loaded["ui/gesturerange"] = Widget
package.loaded["ui/widget/container/framecontainer"] = Frame
package.loaded["ui/widget/container/centercontainer"] = Center
package.loaded["ui/widget/verticalgroup"] = Vertical
package.loaded["ui/widget/button"] = Widget
package.loaded["ui/widget/buttontable"] = ButtonTable
package.loaded["ui/widget/textboxwidget"] = Text
package.loaded["ui/widget/scrolltextwidget"] = Scroll
package.loaded["ui/widget/notification"] = { new = function(_, options) return options end }

local Viewer = require("ai_viewer")

local function make_viewer(bounds)
  return Viewer:new {
    title = "AI Explain",
    text = "A long explanation of the selected passage.",
    header_text = "\u{FFF2}Selected passage\u{FFF3}",
    bottom_sheet = true,
    bottom_sheet_selection_bounds = bounds,
  }
end

local small = make_viewer({ top = 90, bottom = 110 })
assert(small.bottom_sheet_position == "bottom", "small top selection should keep the sheet below the highlight")
assert(small.height < 500, "small selection should keep the compact sheet")
assert(small.scroll_text_w.height >= 200, "compact sheet must still show a readable text area")
assert(small[1].content_y and small[1].content_y > 110, "compact sheet should sit just below the highlight")

local unconstrained = make_viewer(nil)
assert(unconstrained.height == small.height or unconstrained.height > 300)

local fullscreen = make_viewer({ top = 0, bottom = 800 })
assert(fullscreen.height >= 700, "full-screen selection must open a near-fullscreen viewer, got " .. tostring(fullscreen.height))
assert(fullscreen.scroll_text_w.height >= 400, "full-screen selection left a tiny text area: " .. tostring(fullscreen.scroll_text_w.height))
assert(fullscreen[1].content_y == nil, "large selection should pin the sheet to the screen edge, not the highlight")

local downward = make_viewer({ top = 40, bottom = 760 })
assert(downward.height >= 700, "downward selection must not shrink the viewer")
assert(downward.scroll_text_w.height >= 400, "downward selection left a tiny text area")

local almost_full = make_viewer({ top = 20, bottom = 780 })
assert(almost_full.scroll_text_w.height >= 400, "near-fullscreen selection left a tiny text area")

local mid_large = make_viewer({ top = 180, bottom = 700 })
assert(mid_large.height >= 700, "a tall mid-screen selection must not collapse the sheet")

local function frame_children(viewer)
  return viewer.frame and viewer.frame[1]
end

local function assert_buttons_below_text(viewer, label)
  local children = frame_children(viewer)
  assert(children and #children >= 2, label .. " is missing the popup layout")
  local first, last = children[1], children[#children]
  assert(first and first[1] ~= viewer.button_table, label .. " still shows action buttons above the answer")
  assert(last and last[1] == viewer.button_table, label .. " must keep action buttons at the bottom")
  assert(viewer.scroll_text_w.height >= 200, label .. " left a tiny text area above the buttons")
end

assert_buttons_below_text(small, "compact sheet")
assert_buttons_below_text(fullscreen, "near-fullscreen viewer")

local top_sheet = make_viewer({ top = 690, bottom = 710 })
assert(top_sheet.bottom_sheet_position == "top", "a low highlight should place the sheet above it")
assert_buttons_below_text(top_sheet, "sheet above the highlight")

local copy_labels = {}
for _, row in ipairs(fullscreen.button_table.buttons or {}) do
  for _, button in ipairs(row) do
    copy_labels[button.text] = button
  end
end
assert(copy_labels["Copy"], "Copy button missing from the result viewer")
assert(copy_labels["✕"], "Close button missing from the result viewer")
copy_labels["Copy"].callback()
assert(clipboard == "Selected passage\n\nA long explanation of the selected passage.",
  "Copy must put the visible answer on the clipboard, got: " .. tostring(clipboard))
assert(shown[#shown] and shown[#shown].text == "Copied to clipboard.")

print("large selection viewer: readable sheet, bottom action buttons, and Copy passed")
