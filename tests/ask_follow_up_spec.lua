-- Run from the repository root: luajit tests/ask_follow_up_spec.lua
-- The Ask button must pass the typed question, not the viewer table.
package.path = "./AI_Dictionary.koplugin/?.lua;" .. package.path

local Widget = {}
function Widget:extend(fields) return setmetatable(fields or {}, { __index = self }) end
function Widget:new(fields)
  local obj = setmetatable(fields or {}, { __index = self })
  if obj.init then obj:init() end
  return obj
end

local shown
local UI = {}
function UI:show(widget) shown = widget end
function UI:close(widget) if shown == widget then shown = nil end end
function UI:setDirty() end
package.loaded["ui/uimanager"] = UI
package.loaded.device = {
  screen = { getWidth = function() return 600 end, getHeight = function() return 800 end, scaleBySize = function(_, value) return value end },
  hasKeys = function() return false end,
  isTouchDevice = function() return true end,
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
    "checkbutton", "buttondialog", "linewidget", "notification", "verticalspan", "titlebar" }) do
  package.loaded["ui/widget/" .. name] = Widget
end
package.loaded["ui/gesturerange"] = Widget
package.loaded["ui/widget/container/framecontainer"] = Widget
package.loaded["ui/widget/container/centercontainer"] = Widget
package.loaded["ui/widget/verticalgroup"] = Widget
package.loaded["ui/widget/button"] = Widget
package.loaded["ui/widget/buttontable"] = Widget
package.loaded["ui/widget/textboxwidget"] = Widget
package.loaded["ui/widget/scrolltextwidget"] = Widget

local InputDialog = {}
function InputDialog:new(options)
  local dialog = options
  function dialog:getInputText() return self.input end
  function dialog:onShowKeyboard() end
  return dialog
end
package.loaded["ui/widget/inputdialog"] = InputDialog

local Viewer = require("ai_viewer")
local received
local viewer = {
  onAskQuestion = function(...)
    received = { n = select("#", ...), ... }
  end,
}
Viewer.askAnotherQuestion(viewer)
assert(shown and shown.buttons, "Ask must open the question dialog")
shown.input = "Pourquoi ce mot ?"
shown.buttons[1][2].callback()
assert(received and received.n == 1, "the follow-up callback must receive only the typed question")
assert(received[1] == "Pourquoi ce mot ?", "the typed question was replaced before it reached the lookup")
assert(shown == nil, "the question dialog must close after Ask")
print("ask follow-up: typed question is passed through")
