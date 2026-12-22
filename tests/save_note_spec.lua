-- Run from the repository root: luajit tests/save_note_spec.lua
package.path = "./AI_Dictionary.koplugin/?.lua;" .. package.path

local shown = {}
package.loaded["ui/uimanager"] = { show = function(_, widget) shown[#shown + 1] = widget.text end }
package.loaded["ui/widget/notification"] = { new = function(_, options) return options end }
package.loaded.gettext = setmetatable({ current_lang = "C" }, {
  __call = function(_, text) return text end,
})

local SaveNote = require("save_note")

local anchor = SaveNote.copy_anchor({
  text = "beaver",
  pos0 = "/body/p[1]/text().0",
  pos1 = "/body/p[1]/text().6",
})
assert(anchor and anchor.pos0 == "/body/p[1]/text().0")
assert(SaveNote.note_text("\u{FFF2}beaver\u{FFF3}", "\u{FFF1}a rodent") == "beaver\n\na rodent")

local annotations = {}
local highlight = {
  saveHighlight = function(self)
    local item = {
      drawer = "lighten",
      pos0 = self.selected_text.pos0,
      pos1 = self.selected_text.pos1,
      text = self.selected_text.text,
      note = self.selected_text.note,
    }
    annotations[#annotations + 1] = item
    return #annotations
  end,
  clear = function(self) self.selected_text = nil end,
  applyHighlightChanges = function() end,
}
local plugin = { ui = { highlight = highlight, annotation = { annotations = annotations } } }

assert(SaveNote.save(plugin, anchor, "Definition: a rodent"))
assert(#annotations == 1 and annotations[1].note == "Definition: a rodent")
assert(annotations[1].pos0 == anchor.pos0 and annotations[1].pos1 == anchor.pos1)
assert(shown[#shown] == "Note saved.")

assert(SaveNote.save(plugin, anchor, "User: Why?\n\nIA: because"))
assert(#annotations == 1, "saving again must reuse the highlight on the original selection")
assert(annotations[1].note:find("Definition: a rodent", 1, true))
assert(annotations[1].note:find("User: Why?", 1, true))

local pdf_anchor = SaveNote.copy_anchor({
  text = "page",
  pos0 = { page = 3, x = 10, y = 20 },
  pos1 = { page = 3, x = 40, y = 20 },
  pboxes = { { x = 10, y = 12, w = 30, h = 10 } },
})
annotations[1] = {
  drawer = "lighten",
  pos0 = { page = 3, x = 10, y = 20 },
  pos1 = { page = 3, x = 40, y = 20 },
  note = "old",
}
assert(SaveNote.save(plugin, pdf_anchor, "saved from PDF"))
assert(#annotations == 1 and annotations[1].note == "old\n\nsaved from PDF")

print("save note: highlight note stays linked to the original selection")
