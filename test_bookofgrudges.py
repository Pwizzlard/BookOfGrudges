import lupa, pathlib

HERE = pathlib.Path(__file__).parent
PRELUDE = r"""
unpack = unpack or table.unpack
if not bit then bit = { bxor = load("return function(a, b) return a ~ b end")() } end
date, tinsert = os.date, table.insert
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
ALL, OUTBOX, TIMERS, PRINTS, EVENTS, FILTERS, MENUS, HOOKS, TIPLINES, BUTTONS = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
SECRET, CLOCK, UNITS = {}, 1765000000, {}
local S, M = {}
local function stub(parent)
  local s = setmetatable({ _scripts = {}, _parent = parent }, M)
  ALL[#ALL + 1] = s
  return s
end
M = { __index = function(t, k) if type(k) == "string" and (k:sub(1, 1) == "_" or k:find("^BookOfGrudges")) then return nil end return S[k] or stub(t) end,
  __call = function(t) return stub(t) end }
S.GetText = function(s) return s._text or "" end
S.SetText = function(s, v) s._text = v end
S.Show = function(s) s._shown = true end
S.Hide = function(s)
  local was = s._shown ~= false
  s._shown = false
  if was and s._scripts.OnHide then s._scripts.OnHide(s) end
end
S.SetShown = function(s, v) s._shown = v and true or false end
S.IsShown = function(s) return s._shown ~= false end
S.GetChecked = function(s) return s._checked or false end
S.SetChecked = function(s, v) s._checked = v end
S.SetScript = function(s, k, fn) s._scripts[k] = fn end
S.IsEnabled = function(s) return s._enabled ~= false end
S.SetEnabled = function(s, v) s._enabled = v end
S.Click = function(s) if s._scripts.OnClick then s._scripts.OnClick(s) end end
S.GetStringHeight = function() return 14 end
S.GetStringWidth = function() return 50 end
S.GetWidth = function() return 100 end
S.GetHeight = function() return 100 end
S.IsVisible = function(s) return VISIBLE(s) end
S.SetAlpha = function(s, v) s._alpha = v end
S.HookScript = function(s, k, fn) local old = s._scripts[k] s._scripts[k] = function(...) if old then old(...) end return fn(...) end end
S.SetVertexOffset = function(_, i, x, y) assert(i >= 1 and i <= 4 and x == x and y == y and math.abs(x) < 1e4 and math.abs(y) < 1e4) end
UPPER_LEFT_VERTEX, LOWER_LEFT_VERTEX, UPPER_RIGHT_VERTEX, LOWER_RIGHT_VERTEX = 1, 2, 3, 4
S.GetFrameLevel = function() return 1 end
S.CreateTexture = function(s) return stub(s) end
S.CreateFontString = function(s) return stub(s) end
S.RegisterEvent = function(s, e) EVENTS[e] = EVENTS[e] or {} tinsert(EVENTS[e], s) end
S.UnregisterAllEvents = function() end
S.GetUnit = function() return UNITS.mouseover, "mouseover" end
S.AddLine = function(_, text) TIPLINES[#TIPLINES + 1] = text end
S.CreateButton = function(_, label, fn) BUTTONS[label] = fn end
function VISIBLE(s) while s do if s._shown == false then return false end s = s._parent end return true end
function FIRE(e, ...) for _, f in ipairs(EVENTS[e] or {}) do f._scripts.OnEvent(f, e, ...) end end
function RUN() local n = 0 while #TIMERS > 0 and n < 10000 do table.remove(TIMERS, 1)() n = n + 1 end end
function ANIM() local n = 0 for _, s in ipairs(ALL) do if s._scripts.OnUpdate and s.dir then while VISIBLE(s) and n < 1000 do s._scripts.OnUpdate(s, .02) n = n + 1 end end end return n end
function TIPPED(text) for _, s in ipairs(ALL) do if s._scripts.OnEnter and s._scripts.OnClick and VISIBLE(s) then GameTooltip._text = nil s._scripts.OnEnter(s) if GameTooltip._text == text then return s end end end end
function CLICKALL()
  local errors, snapshot, clicked = {}, { unpack(ALL) }, 0
  for i = #snapshot, 1, -1 do
    local s = snapshot[i]
    if s._scripts.OnClick and VISIBLE(s) and s._template ~= "UIPanelCloseButton" then
      clicked = clicked + 1
      local ok, err = xpcall(s._scripts.OnClick, debug.traceback, s)
      if not ok then errors[#errors + 1] = err end
      ok, err = xpcall(ANIM, debug.traceback)
      if not ok then errors[#errors + 1] = err end
    end
  end
  return clicked, #errors, errors[1]
end
CreateFrame = function(_, name, parent, template) local f = stub(parent) f._template = template if name then _G[name] = f end return f end
CreateFont = function() return stub() end
UIParent, GameTooltip, Minimap = stub(), stub(), stub()
UISpecialFrames, StaticPopupDialogs, SlashCmdList, SOUNDKIT = {}, {}, {}, {}
StaticPopup_Show = function(_, _, _, fn) POPUP = fn end
PlaySound, YES, NO = function() end, "Yes", "No"
issecretvalue = function(v) return v == SECRET end
print = function(...) PRINTS[#PRINTS + 1] = table.concat({ ... }, " ") end
C_Timer = { After = function(_, fn) TIMERS[#TIMERS + 1] = fn end }
C_ChatInfo = { RegisterAddonMessagePrefix = function() end, InChatMessagingLockdown = function() return false end,
  SendAddonMessage = function(p, text, ch, target) OUTBOX[#OUTBOX + 1] = { p, text, ch, target } return 0 end }
Enum = { SendAddonMessageResult = { AddonMessageThrottle = 3, ChannelThrottle = 8, AddOnMessageLockdown = 11 },
  CompressionMethod = { Deflate = 0 }, TooltipDataType = { Unit = 2 } }
local function ser(v)
  if type(v) == "table" then
    local parts = {}
    for k, x in pairs(v) do parts[#parts + 1] = "[" .. ser(k) .. "]=" .. ser(x) end
    return "{" .. table.concat(parts, ",") .. "}"
  end
  return type(v) == "string" and ("%q"):format(v) or tostring(v)
end
C_EncodingUtil = { SerializeCBOR = ser, DeserializeCBOR = function(s) return assert(load("return " .. s))() end,
  CompressString = function(s) return s end, DecompressString = function(s) return s end,
  EncodeBase64 = function(s) return (s:gsub(".", function(c) return ("%02x"):format(c:byte()) end)) end,
  DecodeBase64 = function(s) return (s:gsub("..", function(h) return string.char(tonumber(h, 16)) end)) end }
GetServerTime, GetTime = function() return CLOCK end, function() return CLOCK end
IsInGuild = function() return true end
GetNormalizedRealmName, GetRealmName = function() return "" end, function() return "Forever" end
GetUnitName = function(u) if u == "player" then return PLAYER end return UNITS[u] end
UnitName = function(u)
  local n = GetUnitName(u)
  if n == SECRET or not n then return n end
  local first, surname = n:match("^(%S+) (.+)$")
  return first or n, surname
end
UnitExists = function(u) return UNITS[u] ~= nil end
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) TIP = fn end }
Menu = { ModifyMenu = function(tag, fn) MENUS[tag] = fn end }
C_LFGList = { GetSearchResultInfo = function() return { leaderName = "Leader", numMembers = 2 } end,
  GetSearchResultPlayerInfo = function(_, i) return { name = i == 1 and "Leader Person" or "Gnorbert Fizzlebang-Forever" } end }
LFGBrowseSearchEntry_Update = function() end
hooksecurefunc = function(name, fn) HOOKS[name] = fn end
ChatFrame_AddMessageEventFilter = function(e, fn) FILTERS[e] = fn end
"""


def client(name):
    L = lupa.LuaRuntime(unpack_returned_tuples=True)
    L.execute(PRELUDE)
    L.globals().PLAYER = name
    ns = L.table()
    load = L.eval("function(src, name, ns) return assert(load(src, '@' .. name))('BookOfGrudges', ns) end")
    for f in ("Core.lua", "UI.lua", "Hooks.lua"):
        load((HERE / f).read_text(encoding="utf-8"), f, ns)
    L.execute('FIRE("ADDON_LOADED", "BookOfGrudges") FIRE("PLAYER_LOGIN") RUN()')
    return L, ns


def pump(*clients):
    for _ in range(100):
        moved = False
        for L, _ in clients:
            L.execute("RUN()")
        for L, ns in clients:
            out = [list(m.values()) for m in L.globals().OUTBOX.values()]
            L.execute("OUTBOX = {}")
            for m in out:
                p, text, ch = m[:3]
                target = m[3] if len(m) > 3 else None
                for other, ons in clients:
                    if other is not L and (ch == "GUILD" or target in (ons.me, ons.me + "-Forever")):
                        other.globals().FIRE("CHAT_MSG_ADDON", p, text, ch, ns.me + "-Forever")
                        moved = True
        if not moved:
            return


def grudges(L):
    book = L.globals().BookOfGrudgesDB.books[L.globals().BookOfGrudgesChar.key]
    return {k: v for k, v in book.grudges.items()}


(A, a), (B, b) = client("Thorgrim Grudgebearer"), client("Ungrim Ironfist")
assert a.me == "Thorgrim Grudgebearer"
key = A.globals().BookOfGrudgesChar.key
assert key != B.globals().BookOfGrudgesChar.key and a.CleanKey(key.lower().replace("-", "- ")) == key
assert a.CleanKey("not a key") is None
assert A.eval("function(g) local x = g.RC4('k1', 'beard') return x ~= 'beard' and g.RC4('k1', x) == 'beard' and g.RC4('k2', x) ~= 'beard' end")(a)

bob = a.Write("Bob", "Be it written that Bob stole my beard.", 5, None)
gnorbert = a.Write("Gnorbert Fizzlebang", "Ate the last ale.", 2, True)
pump((A, a), (B, b))
assert grudges(B) == {}, "another book's messages must be ignored"

b.Open(key)
pump((A, a), (B, b))
synced = grudges(B)
assert set(synced) == {bob.id, gnorbert.id}, "joining pulls the whole book"
assert A.globals().BookOfGrudgesDB.books[key].keeper == B.globals().BookOfGrudgesDB.books[key].keeper == "Thorgrim Grudgebearer"
assert synced[gnorbert.id].legend is True and synced[bob.id].sev == 5

B.globals().CLOCK += 5
claim = synced[bob.id]
claim.claim = b.me
b.Put(claim)
pump((A, a), (B, b))
assert grudges(A)[bob.id].claim == "Ungrim Ironfist", "claim travels live"
assert any("Ungrim Ironfist claims to have settled" in p for p in A.globals().PRINTS.values())
assert not b.CanStrike(grudges(B)[bob.id]) and a.CanStrike(grudges(A)[bob.id]), "only someone else strikes a claim"
strike = grudges(A)[bob.id]
strike.done, strike.settler = A.globals().CLOCK + 10, strike.claim
a.Put(strike)
pump((A, a), (B, b))
assert grudges(B)[bob.id].done and grudges(B)[bob.id].settler == "Ungrim Ironfist", "strike credits the claimer"
assert any("Thorgrim Grudgebearer struck out the grudge against Bob, settled by Ungrim Ironfist" in p for p in B.globals().PRINTS.values())

A.globals().CLOCK += 20
a.Rename("Grudges of Clan Ironfist")
pump((A, a), (B, b))
assert b.BookName() == "Grudges of Clan Ironfist", "the keeper's book name reaches members"
b.Rename("Ungrim's Book")
B.globals().CLOCK += 100
b.Send(B.eval('{ k = "H", h = 0, name = "Forged", named = CLOCK }'), "GUILD")
pump((A, a), (B, b))
assert a.BookName() == b.BookName() == "Grudges of Clan Ironfist", "only the keeper renames the book"

a.Write("Kragg", "", 5, None)
a.Write("Kragg", "", 1, True)
assert "Legendary" in a.Tag("Kragg"), "legendary outranks severity 5"

say = A.globals().FILTERS["CHAT_MSG_SAY"]
r = say(None, "CHAT_MSG_SAY", "hello", "Gnorbert Fizzlebang-Forever")
assert r[0] is False and r[1].startswith("|cffff3333Grudged - Thorgrim Grudgebearer - Legendary|r hello"), r
assert say(None, "CHAT_MSG_SAY", "hello", "Gnorbert Otherguy") is False, "a shared first name is not a match"
assert say(None, "CHAT_MSG_SAY", "hi", "Bob-Forever") is False, "settled grudges stop tagging"
assert say(None, "CHAT_MSG_SAY", A.globals().SECRET, "Gnorbert") is False, "secret chat passes untouched"

A.globals().UNITS.mouseover = "Gnorbert Fizzlebang"
A.globals().TIP(A.globals().GameTooltip)
assert any("Grudged - Thorgrim Grudgebearer - Legendary" in t for t in A.globals().TIPLINES.values())
A.globals().UNITS.mouseover = A.globals().SECRET
A.globals().TIP(A.globals().GameTooltip)

A.globals().MENUS["MENU_UNIT_PLAYER"](None, A.eval("CreateFrame()"), A.eval('{ name = "Mork", server = "Gutsmasher" }'))
A.globals().BUTTONS["Add Grudge"]()
A.globals().UNITS.target = "Mork Gutsmasher"
assert a.UnitFullName("target") == "Mork Gutsmasher" and a.UnitFullName("player") is None

entry = A.eval("CreateFrame()")
entry.resultID = 7
A.globals().HOOKS["LFGBrowseSearchEntry_Update"](entry)
A.execute("RUN()")
assert entry.BookOfGrudgesTag.GetText(entry.BookOfGrudgesTag).startswith("Gnorbert Fizzlebang: |cffff3333Grudged - Thorgrim Grudgebearer - Legendary"), "LFG row names the grudged member"

B.globals().CLOCK += 50
b.Send(B.eval('{ k = "G", g = { { id = "bad1", who = "Evil|Tinterface", text = "x", by = "Ungrim Ironfist", sev = 99, at = 1, t = CLOCK } } }'), "GUILD")
b.Send(B.eval('{ k = "G", g = { { id = "bad2", sev = 3 } } }'), "GUILD")
pump((A, a), (B, b))
bad = grudges(A)
assert bad["bad1"].who == "Evil/Tinterface" and bad["bad1"].sev == 5 and "bad2" not in bad, "peer data is validated"
A.globals().FIRE("CHAT_MSG_ADDON", "BookOfGrudges", "%08x" % a.Hash(key) + "deadbeef0101zz", "GUILD", "Ungrim Ironfist-Forever")

for L, ns in ((A, a), (B, b)):
    L.execute("BookOfGrudgesFrame:Hide()")
    L.globals().SlashCmdList.BOOKOFGRUDGES("")
    total = 0
    for _ in range(8):
        clicked, n, err = L.eval("CLICKALL()")
        assert n == 0, err
        total += clicked
    assert total > 30, total
    L.globals().SlashCmdList.BOOKOFGRUDGES("add Mork")
    L.globals().SlashCmdList.BOOKOFGRUDGES("")

C, c = client("Kazador Thunderhorn")
shown = lambda: C.eval("BookOfGrudgesFrame:IsShown()")
C.globals().BookOfGrudgesMinimapButton._scripts.OnClick(); assert shown(), "minimap click shows the closed book"
C.globals().SlashCmdList.BOOKOFGRUDGES(""); assert shown(), "/bog opens a closed book instead of hiding it"
assert C.eval("ANIM()") > 10 and C.eval("TIPPED('Close the Book') ~= nil"), "opening plays the page turn, then shows the open book"
C.execute("TIPPED('Close the Book'):Click()")
assert C.eval("ANIM()") > 10 and C.eval("TIPPED('Open the Book') ~= nil and TIPPED('Close the Book') == nil"), "the clasp plays it backwards to the cover"
C.globals().SlashCmdList.BOOKOFGRUDGES("")
C.globals().SlashCmdList.BOOKOFGRUDGES(""); assert not shown(), "/bog hides an open book"
C.globals().SlashCmdList.BOOKOFGRUDGES("")
C.globals().SlashCmdList.BOOKOFGRUDGES("")
C.execute("BookOfGrudgesFrame:Hide()")
C.globals().SlashCmdList.BOOKOFGRUDGES("")
C.globals().SlashCmdList.BOOKOFGRUDGES(""); assert shown(), "closing with X leaves the book closed, so /bog opens it again"
C.execute("ANIM() for _, s in ipairs(ALL) do if s._template == 'UIPanelCloseButton' and VISIBLE(s) then s._scripts.OnClick(s) break end end")
assert not shown(), "the X closes the whole window"
C.globals().SlashCmdList.BOOKOFGRUDGES(""); assert shown(), "after X, one /bog brings the book back"
C.execute("""CommunitiesFrame = CreateFrame()
CommunitiesFrame.GuildInfoTab = CreateFrame()
CommunitiesFrame.Chat = { FormatMessage = function(_, _, _, m) return "[" .. m.author.name .. "]: hello" end }
ScrollUtil = { AddInitializedFrameCallback = function(_, cb) MEMBERCB = cb end }
CommunitiesFrame.GetSelectedClubId = function() return 5 end
Enum.ClubType = { Guild = 2 }
C_Club = { GetClubInfo = function() return { clubType = 2 } end }
FIRE("ADDON_LOADED", "Blizzard_Communities")""")
tab = C.globals().BookOfGrudgesGuildTab
assert tab is not None and C.eval("BookOfGrudgesGuildTab:IsShown()"), "guild tab appears on the guild page"
C.execute("BookOfGrudgesFrame:Hide()")
tab._scripts.OnClick(); assert shown(), "guild tab opens the book"
c.Write("Gnorbert Fizzlebang", "", 3, None)
line = C.eval('CommunitiesFrame.Chat:FormatMessage(1, 1, { author = { name = "Gnorbert Fizzlebang" } })')
assert line == "[Gnorbert Fizzlebang]: |cffff3333Grudged - Kazador Thunderhorn - 3|r hello", line
entry = C.eval("CreateFrame()")
entry.memberInfo = C.eval('{ name = "Gnorbert Fizzlebang" }')
C.globals().MEMBERCB(None, entry)
assert entry.BookOfGrudgesMark is not None and entry.BookOfGrudgesMark.IsShown(entry.BookOfGrudgesMark), "grudged member gets a mark"
entry.memberInfo = C.eval('{ name = "Friendly Fellow" }')
C.globals().MEMBERCB(None, entry)
assert not entry.BookOfGrudgesMark.IsShown(entry.BookOfGrudgesMark), "mark clears when the row is reused"
print("ok")
