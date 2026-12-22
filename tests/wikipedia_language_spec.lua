-- Run from the repository root: luajit tests/wikipedia_language_spec.lua
package.path = "./AI_Dictionary.koplugin/?.lua;" .. package.path

package.loaded["socket.http"] = {}
package.loaded["ssl.https"] = {}
package.loaded["ffi/blitbuffer"] = {
  COLOR_DARK_GRAY = 1,
  COLOR_WHITE = 0,
  TYPE_BBRGB32 = 1,
  new = function() return { fill = function() end, paintRect = function() end, free = function() end } end,
}
package.loaded.device = {
  screen = {
    getWidth = function() return 600 end,
    getHeight = function() return 800 end,
  },
}
package.loaded.json = { decode = function(body)
  if type(body) == "string" and body:find('"missing":true', 1, true) then
    return { query = { pages = { { missing = true, title = "Absent" } } } }
  end
  if type(body) == "string" and body:find("Château de Vincennes", 1, true) then
    return { query = { pages = { { title = "Château de Vincennes" } } } }
  end
  return {}
end }
package.loaded["ui/renderimage"] = {}
package.loaded["socket.url"] = { escape = function(value) return value end }
package.loaded.constants = { network = { request_timeout_seconds = 10 } }

local language = "French"
package.loaded.configuration_manager = {
  get_output_language = function() return language end,
}
package.loaded.gettext = setmetatable({ current_lang = "C" }, {
  __call = function(_, value) return value end,
})

local WikipediaImage = require("wikipedia_image")

local url = WikipediaImage.thumbnail_api_url("Château de Vincennes")
assert(url:find("https://fr.wikipedia.org/", 1, true), url)
assert(WikipediaImage.prompt_suffix():find("fr", 1, true), WikipediaImage.prompt_suffix())

language = "English"
url = WikipediaImage.thumbnail_api_url("Tower of London")
assert(url:find("https://en.wikipedia.org/", 1, true), url)

package.loaded.gettext.current_lang = "fr"
language = "English"
url = WikipediaImage.thumbnail_api_url("Château de Vincennes")
assert(url:find("https://fr.wikipedia.org/", 1, true), url)
assert(WikipediaImage.prompt_suffix():find("Wikipédia en fr", 1, true), WikipediaImage.prompt_suffix())
assert(WikipediaImage.prompt_suffix():find("le texte sélectionné", 1, true), WikipediaImage.prompt_suffix())
assert(WikipediaImage.prompt_suffix_for_link():find("article sur Wikipédia en fr", 1, true), WikipediaImage.prompt_suffix_for_link())
assert(not WikipediaImage.prompt_suffix_for_link():find("image d'en-tête", 1, true))
assert(WikipediaImage.article_api_url("Château de Vincennes"):find("https://fr.wikipedia.org/", 1, true))
assert(WikipediaImage.parse_article_response('{"query":{"pages":[{"title":"Château de Vincennes"}]}}') == "Château de Vincennes")
assert(WikipediaImage.parse_article_response('{"query":{"pages":[{"missing":true,"title":"Absent"}]}}') == nil)

print("wikipedia_language_spec: plugin and output language select the Wikipedia edition")

