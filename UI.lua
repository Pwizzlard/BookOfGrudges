local _, G = ...
local MEDIA = "Interface\\AddOns\\BookOfGrudges\\Media\\"
local W, H, LX, RX, PW, TOP, BOT, MID = 976, 599, 88, 496, 356, 60, 558, 470
local MORPH, FRIZ, NORSE = "Fonts\\MORPHEUS.TTF", "Fonts\\FRIZQT__.TTF", MEDIA .. "Norse-Bold.ttf"
local UI, tab, selected, editing, sortN, filterN, legendPage, closed = {}, 1, nil, nil, 1, 1, 1, true

local function Font(name, file, size, r, g, b, flags)
  local f = CreateFont("BookOfGrudges" .. name)
  f:SetFont(file, size, flags or "")
  f:SetTextColor(r, g, b)
  return f
end
local RED = { 58 / 255, 9 / 255, 3 / 255 }
local F = {
  title = Font("Title", NORSE, 36, unpack(RED)), plaque = Font("Plaque", NORSE, 25, unpack(RED)), row = Font("Row", NORSE, 18, unpack(RED)),
  plaqueSmall = Font("PlaqueSmall", NORSE, 21, unpack(RED)), name = Font("Name", FRIZ, 14, unpack(RED)), body = Font("Body", FRIZ, 13, .22, .13, .06),
  small = Font("Small", FRIZ, 11, .38, .24, .12), badge = Font("Badge", NORSE, 14, .93, .78, .47),
  tab = Font("Tab", MORPH, 15, 1, .93, .8), chip = Font("Chip", FRIZ, 12, 1, .9, .78), banner = Font("Banner", MORPH, 18, 1, .82, .4),
}

local SORTS = {
  { "Severity", function(a, b) if G.Sev(a) ~= G.Sev(b) then return G.Sev(a) > G.Sev(b) end return a.who:lower() < b.who:lower() end },
  { "Name", function(a, b) return a.who:lower() < b.who:lower() end },
  { "Newest", function(a, b) return a.at > b.at end },
  { "Writer", function(a, b) if a.by ~= b.by then return a.by < b.by end return G.Sev(a) > G.Sev(b) end },
}
local FILTERS = {
  { "Show: All", function() return true end }, { "Show: Open", function(g) return not g.done end },
  { "Show: Settled", function(g) return g.done end }, { "Show: Claimed", function(g) return g.claim and not g.done end },
  { "Show: Legendary", function(g) return g.legend end },
}

local function Call(method) return function(self) self[method](self) end end

local function Day(t) return (date("%d %b %Y", t):gsub("^0", "")) end

local function Text(parent, font, w, justify)
  local s = parent:CreateFontString(nil, "OVERLAY")
  s:SetFontObject(font)
  s:SetJustifyH(justify or "LEFT")
  s:SetJustifyV("TOP")
  if w then s:SetWidth(w) end
  return s
end

local function Tex(parent, file, layer)
  local t = parent:CreateTexture(nil, layer or "ARTWORK")
  t:SetTexture(MEDIA .. file .. ".png")
  return t
end

local function Chip(parent, label, w, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, 24)
  Tex(b, "Chip", "BACKGROUND"):SetAllPoints()
  b:SetNormalFontObject(F.chip)
  b:SetText(label)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  hl:SetColorTexture(1, .85, .5, .15)
  b:SetScript("OnClick", onClick)
  return b
end

local function Badge(parent, label, w)
  local b = CreateFrame("Frame", nil, parent)
  b:SetSize(w, 18)
  Tex(b, "Chip", "BACKGROUND"):SetAllPoints()
  local s = Text(b, F.badge, w, "CENTER")
  s:SetJustifyV("MIDDLE")
  s:SetPoint("CENTER", 0, -2)
  s:SetText(label)
  return b
end

local function Plaque(parent, label, small)
  local p = Tex(parent, small and "HolderSmall" or "HolderLarge")
  p:SetSize(small and 190 or PW, small and 68 or 74)
  p:SetTexCoord(0, 1, 0, (small and 183 or 214) / 256)
  local s = Text(parent, small and F.plaqueSmall or F.plaque, small and 156 or 190, "CENTER")
  s:SetJustifyV("MIDDLE")
  s:SetPoint("CENTER", p, 0, -3)
  s:SetWordWrap(false)
  s:SetText(label)
  return p, s
end

local function Pips(parent, size, onClick)
  local row = {}
  for i = 1, 5 do
    local p = CreateFrame("Button", nil, parent)
    p:SetSize(size, size)
    p.t = Tex(p, "Pip")
    p.t:SetAllPoints()
    if i > 1 then p:SetPoint("LEFT", row[i - 1], "RIGHT", 2, 0) end
    if onClick then p:SetScript("OnClick", function() onClick(i) end) else p:EnableMouse(false) end
    row[i] = p
  end
  function row.Show(shown)
    for i = 1, 5 do row[i]:SetShown(shown) end
  end
  function row.Set(n)
    for i = 1, 5 do
      if i <= n then row[i].t:SetVertexColor(RED[1], RED[2], RED[3], 1) else row[i].t:SetVertexColor(.5, .4, .28, .45) end
    end
  end
  return row
end

local function Input(parent, w, letters)
  local e = CreateFrame("EditBox", nil, parent)
  e:SetSize(w, 22)
  e:SetFontObject(F.body)
  e:SetAutoFocus(false)
  e:SetMaxLetters(letters)
  e:SetTextInsets(5, 5, 2, 2)
  local bg = e:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(.45, .28, .12, .12)
  local line = e:CreateTexture(nil, "BORDER")
  line:SetPoint("BOTTOMLEFT")
  line:SetPoint("BOTTOMRIGHT")
  line:SetHeight(1)
  line:SetColorTexture(.36, .12, .06, .8)
  e:SetScript("OnEscapePressed", Call("ClearFocus"))
  e:SetScript("OnEnterPressed", Call("ClearFocus"))
  return e
end

local scrolls = 0
local function Scroll(parent, w, h)
  scrolls = scrolls + 1
  local sf = CreateFrame("ScrollFrame", "BookOfGrudgesScroll" .. scrolls, parent, "UIPanelScrollFrameTemplate")
  sf:SetSize(w, h)
  sf.scrollBarHideable = true
  local child = CreateFrame("Frame", nil, sf)
  child:SetSize(w, 1)
  sf:SetScrollChild(child)
  function sf.Fit(height)
    child:SetHeight(math.max(1, height))
    if sf.ScrollBar then sf.ScrollBar:SetShown(height > h) end
  end
  return sf, child
end

local function List(parent, w, h, rowH, make, fill)
  local sf, child = Scroll(parent, w, h)
  local rows = {}
  function sf.Fill(items)
    for i, item in ipairs(items) do
      local r = rows[i]
      if not r then
        r = CreateFrame("Button", nil, child)
        r:SetSize(w, rowH)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * rowH)
        local hl = r:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(.55, .25, .08, .1)
        local line = r:CreateTexture(nil, "BORDER")
        r.rule = line
        line:SetPoint("BOTTOMLEFT", 4, 0)
        line:SetPoint("BOTTOMRIGHT", -4, 0)
        line:SetHeight(1)
        line:SetColorTexture(.36, .12, .06, .25)
        make(r)
        rows[i] = r
      end
      fill(r, item)
      r:Show()
    end
    for i = #items + 1, #rows do rows[i]:Hide() end
    sf.Fit(#items * rowH)
  end
  return sf
end

StaticPopupDialogs.BOOKOFGRUDGES_CONFIRM = { text = "%s", button1 = YES, button2 = NO, timeout = 0, whileDead = true, hideOnEscape = true,
  OnAccept = function(_, fn) fn() end }
local function Confirm(msg, fn) StaticPopup_Show("BOOKOFGRUDGES_CONFIRM", msg, nil, fn) end

local function Sorted(keep)
  local out = {}
  for _, g in pairs(G.Book().grudges) do
    if not g.gone and keep(g) then out[#out + 1] = g end
  end
  table.sort(out, function(a, b)
    if (a.done == nil) ~= (b.done == nil) then return a.done == nil end
    return SORTS[sortN][2](a, b)
  end)
  return out
end

local ACTIONS = {
  { "Claim", 76, function(g) return not g.done and not g.claim end, function(g) g.claim = G.me G.Put(g) end },
  { "Unclaim", 76, function(g) return not g.done and g.claim and (g.claim == G.me or G.IsKeeper()) end, function(g) g.claim = nil G.Put(g) end },
  { "Strike Out", 96, G.CanStrike, function(g)
    g.done, g.settler = GetServerTime(), g.claim
    PlaySound(SOUNDKIT.IG_QUEST_LIST_COMPLETE)
    G.Put(g)
  end },
  { "Restore", 76, function(g) return g.done and (g.settler == G.me or G.IsKeeper()) end, function(g)
    g.done, g.settler, g.claim = nil, nil, nil
    G.Put(g)
  end },
  { "Edit", 60, function(g) return not g.done and G.CanEdit(g) end, function(g) UI.Write(g) end },
  { "Delete", 66, function() return G.IsKeeper() end, function(g)
    Confirm(("Erase the grudge against %s? By tradition a grudge is struck out, not erased."):format(G.Short(g.who)), function()
      g.gone = true
      G.Put(g)
    end)
  end },
}

local function Leaf(parent, x, top)
  local h = BOT - top
  local L = CreateFrame("Frame", nil, parent)
  L:SetPoint("TOPLEFT", x, -top)
  L:SetSize(PW, h)
  local plaque
  plaque, L.who = Plaque(L)
  plaque:SetPoint("TOP")
  L.legend = Badge(L, "LEGENDARY GRUDGE", 116)
  L.legend:SetPoint("TOP", plaque, "BOTTOM", 0, 1)
  L.pips = Pips(L, 14)
  L.pips[1]:SetPoint("TOPLEFT", 8, -94)
  L.sev = Text(L, F.small)
  L.sev:SetPoint("LEFT", L.pips[5], "RIGHT", 8, 0)
  local sf, child = Scroll(L, PW - 34, h - 224)
  sf:SetPoint("TOPLEFT", 8, -118)
  L.text = Text(child, F.body, PW - 40)
  L.text:SetPoint("TOPLEFT")
  local div = Tex(L, "Divider")
  div:SetSize(PW - 20, 16)
  div:SetPoint("TOP", 0, -(h - 98))
  L.by = Text(L, F.small, PW - 16)
  L.by:SetPoint("TOPLEFT", 8, -(h - 80))
  L.status = Text(L, F.small, PW - 16)
  L.status:SetPoint("TOPLEFT", 8, -(h - 64))
  L.status:SetTextColor(unpack(RED))
  local over = CreateFrame("Frame", nil, L)
  over:SetAllPoints()
  over:SetFrameLevel(L:GetFrameLevel() + 6)
  L.slash = Tex(over, "Slash", "OVERLAY")
  L.slash:SetSize(380, 190)
  L.slash:SetPoint("CENTER", 0, 30)
  L.buttons = {}
  for i, a in ipairs(ACTIONS) do
    local b = Chip(L, a[1], a[2], function() a[4](L.g) end)
    b:SetFrameLevel(over:GetFrameLevel() + 1)
    L.buttons[i] = b
  end
  function L.Fill(g)
    L.g = g
    L:SetShown(g ~= nil)
    if not g then return end
    L.who:SetText(G.Short(g.who):upper())
    L.legend:SetShown(g.legend == true)
    L.pips.Set(g.sev)
    L.pips.Show(not g.legend)
    L.sev:SetShown(not g.legend)
    L.sev:SetText("Severity " .. g.sev)
    L.text:SetText(g.text ~= "" and g.text or "No words were written.")
    sf.Fit(L.text:GetStringHeight() + 4)
    sf:SetVerticalScroll(0)
    L.by:SetText(("Written by %s on %s"):format(G.Short(g.by), Day(g.at)))
    L.status:SetText(g.done and ("Settled%s on %s"):format(g.settler and " by " .. G.Short(g.settler) or "", Day(g.done))
      or g.claim and ("Claimed by %s. Another member must strike it out."):format(G.Short(g.claim)) or "Unavenged")
    L.slash:SetShown(g.done ~= nil)
    local shown, width = {}, -6
    for i, a in ipairs(ACTIONS) do
      local b = L.buttons[i]
      b:SetShown(a[3](g) and true or false)
      if b:IsShown() then
        shown[#shown + 1] = b
        width = width + a[2] + 6
      end
    end
    local left = (PW - width) / 2
    for _, b in ipairs(shown) do
      b:SetPoint("BOTTOMLEFT", left, 6)
      left = left + b:GetWidth() + 6
    end
  end
  return L
end

local frame = CreateFrame("Frame", "BookOfGrudgesFrame", UIParent)
frame:SetSize(W, H)
frame:SetPoint("CENTER")
frame:SetFrameStrata("HIGH")
frame:SetToplevel(true)
frame:SetClampedToScreen(true)
frame:SetClampRectInsets(-170, 0, 0, 0)
frame:SetMovable(true)
frame:SetScript("OnHide", function()
  if not closed then PlaySound(SOUNDKIT.IG_SPELLBOOK_CLOSE) end
  closed = true
end)
frame:Hide()
tinsert(UISpecialFrames, "BookOfGrudgesFrame")

local function Drag(f)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function() frame:StartMoving() end)
  f:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
end

local function Tip(f, text)
  f:SetScript("OnEnter", function()
    GameTooltip:SetOwner(f, "ANCHOR_CURSOR")
    GameTooltip:SetText(text)
  end)
  f:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local cover = CreateFrame("Button", nil, frame)
cover:SetSize(476, 571)
cover:SetPoint("TOPLEFT", MID, -26)
Drag(cover)
Tip(cover, "Open the Book")
local front = Tex(cover, "Cover", "BACKGROUND")
front:SetAllPoints()
front:SetTexCoord(0, 853 / 1024, 0, 1)
local glow = Tex(cover, "Cover", "HIGHLIGHT")
glow:SetAllPoints()
glow:SetTexCoord(0, 853 / 1024, 0, 1)
glow:SetBlendMode("ADD")
glow:SetAlpha(.12)
cover:SetScript("OnClick", function() UI.Show(tab) end)
local function CloseButton(parent)
  local x = CreateFrame("Button", nil, parent, "UIPanelCloseButton")
  x:SetScript("OnClick", function() frame:Hide() end)
  return x
end
CloseButton(cover):SetPoint("TOPLEFT", cover, "TOPRIGHT", 0, 0)

local art = CreateFrame("Frame", nil, frame)
art:SetAllPoints()
art:SetFrameLevel(frame:GetFrameLevel() + 10)
Drag(art)
local book = Tex(art, "Book", "BACKGROUND")
book:SetAllPoints()
book:SetTexCoord(0, 1627 / 2048, 0, 999 / 1024)
local bar = Tex(art, "Book", "BORDER")
bar:SetPoint("TOPLEFT", 437 / 1627 * W, 0)
bar:SetSize(694 / 1627 * W, 56 / 999 * H)
bar:SetTexCoord(1627 / 2048, 1, 0, 34 / 1024)
local bannerText = Text(art, F.banner, 230, "CENTER")
bannerText:SetJustifyV("MIDDLE")
bannerText:SetPoint("CENTER", art, "TOPLEFT", MID, -19)
bannerText:SetWordWrap(false)
CloseButton(art):SetPoint("CENTER", art, "TOPLEFT", 946, -22)

local SPINE = MID / W * 1627 / 2048
local anim = CreateFrame("Frame", nil, frame)
anim:SetAllPoints()
anim:SetFrameLevel(frame:GetFrameLevel() + 5)
anim:Hide()
local under = Tex(anim, "Book", "BACKGROUND")
under:SetPoint("TOPLEFT", MID, 0)
under:SetSize(W - MID, H)
under:SetTexCoord(SPINE, 1627 / 2048, 0, 999 / 1024)
local lid = Tex(anim, "Cover")
lid:SetPoint("TOPLEFT", MID, -26)
lid:SetSize(476, 571)
lid:SetTexCoord(0, 853 / 1024, 0, 1)
local inner = Tex(anim, "Book")
inner:SetPoint("TOPRIGHT", anim, "TOPLEFT", MID, 0)
inner:SetSize(MID, H)
inner:SetTexCoord(0, SPINE, 0, 999 / 1024)

local function Fold(t, a, left)
  local c, k = math.abs(math.cos(a)), 1 / (1 - .2 * math.sin(a))
  local dx, dy = t:GetWidth() * (1 - c * k) * (left and 1 or -1), t:GetHeight() * (k - 1) / 2
  t:SetVertexOffset(left and UPPER_LEFT_VERTEX or UPPER_RIGHT_VERTEX, dx, dy)
  t:SetVertexOffset(left and LOWER_LEFT_VERTEX or LOWER_RIGHT_VERTEX, dx, -dy)
end

anim:SetScript("OnUpdate", function(self, e)
  self.u = math.max(0, math.min(1.3, self.u + self.dir * e / .5))
  local p = math.min(self.u, 1)
  local a = math.pi * p * p * (3 - 2 * p)
  lid:SetShown(a < math.pi / 2)
  inner:SetShown(a >= math.pi / 2)
  Fold(lid, a)
  Fold(inner, a, true)
  art:SetShown(self.u > 1)
  art:SetAlpha(math.max(0, self.u - 1) / .3)
  if self.u == 0 or self.u == 1.3 then
    self:Hide()
    UI.Show()
  end
end)
anim:SetScript("OnHide", function() art:SetAlpha(1) end)
frame:HookScript("OnHide", function() anim:Hide() end)

local function Swing(dir)
  anim.u, anim.dir = anim:IsShown() and anim.u or dir > 0 and 0 or 1.3, dir
  cover:Hide()
  anim:Show()
end

local clasp = CreateFrame("Button", nil, art)
clasp:SetSize(86, 164)
clasp:SetPoint("TOPLEFT", 888, -226)
Tip(clasp, "Close the Book")
local claspGlow = clasp:CreateTexture(nil, "HIGHLIGHT")
claspGlow:SetAllPoints()
claspGlow:SetColorTexture(1, .85, .4, .25)
clasp:SetScript("OnClick", function()
  closed = true
  PlaySound(SOUNDKIT.IG_SPELLBOOK_CLOSE)
  Swing(-1)
end)

local pages, tabs = {}, {}
local function Page(title)
  local p = CreateFrame("Frame", nil, art)
  p:SetAllPoints()
  local t = Text(p, F.title, PW)
  t:SetPoint("TOPLEFT", LX + 4, -(TOP - 4))
  t:SetText(title)
  pages[#pages + 1] = p
  return p
end

local function Refresh()
  if not frame:IsShown() then return end
  bannerText:SetText(G.BookName())
  if not closed then pages[tab].Refresh() end
end
G.OnChange = Refresh

local P1 = Page("GRUDGES")
local count = Text(P1, F.small, 200, "RIGHT")
count:SetPoint("TOPRIGHT", art, "TOPLEFT", LX + PW - 4, -(TOP + 12))
local search = Input(P1, 156, 40)
search:SetPoint("TOPLEFT", LX, -(TOP + 42))
local hint = Text(search, F.small)
hint:SetPoint("LEFT", 6, 0)
hint:SetText("Search...")
search:SetScript("OnTextChanged", function(self)
  hint:SetShown(self:GetText() == "")
  Refresh()
end)
local sortButton = Chip(P1, "", 94, function()
  sortN = sortN % #SORTS + 1
  Refresh()
end)
sortButton:SetPoint("LEFT", search, "RIGHT", 6, 0)
local filterButton = Chip(P1, "", 94, function()
  filterN = filterN % #FILTERS + 1
  Refresh()
end)
filterButton:SetPoint("LEFT", sortButton, "RIGHT", 6, 0)
local div = Tex(P1, "Divider")
div:SetSize(PW, 18)
div:SetPoint("TOPLEFT", LX, -(TOP + 70))
local form
local list = List(P1, 332, BOT - TOP - 136, 40, function(r)
  r.sel = r:CreateTexture(nil, "BACKGROUND")
  r.sel:SetAllPoints()
  r.sel:SetColorTexture(.55, .25, .08, .16)
  r.pips = Pips(r, 9)
  r.pips[1]:SetPoint("TOPLEFT", 6, -9)
  r.legend = Badge(r, "LEGEND", 54)
  r.legend:SetPoint("TOPLEFT", 4, -5)
  r.who = Text(r, F.row, 190)
  r.who:SetPoint("TOPLEFT", 64, -5)
  r.who:SetWordWrap(false)
  r.by = Text(r, F.small, 110, "RIGHT")
  r.by:SetPoint("TOPRIGHT", -6, -8)
  r.by:SetWordWrap(false)
  r.line = Text(r, F.small, 320)
  r.line:SetPoint("TOPLEFT", 8, -24)
  r.line:SetWordWrap(false)
  local over = CreateFrame("Frame", nil, r)
  over:SetAllPoints()
  over:SetFrameLevel(r:GetFrameLevel() + 2)
  r.slash = Tex(over, "Slash", "OVERLAY")
  r.slash:SetPoint("LEFT")
  r.slash:SetPoint("RIGHT")
  r.slash:SetHeight(36)
  r.head = Text(r, F.plaqueSmall, 200, "CENTER")
  r.head:SetJustifyV("MIDDLE")
  r.head:SetPoint("CENTER", 0, -3)
  r.head:SetText("SETTLED GRUDGES")
  r.rules = {}
  for i, side in ipairs({ -1, 1 }) do
    local t = r:CreateTexture(nil, "ARTWORK")
    t:SetColorTexture(RED[1], RED[2], RED[3], .8)
    t:SetHeight(2)
    t:SetPoint(side < 0 and "LEFT" or "RIGHT", 8 * side * -1, -2)
    t:SetPoint(side < 0 and "RIGHT" or "LEFT", r, "CENTER", 86 * side, -2)
    r.rules[i] = t
  end
  r:SetScript("OnClick", function()
    selected, editing = r.g.id, nil
    form:Hide()
    Refresh()
  end)
end, function(r, g)
  local head = g.header == true
  r.g = g
  r:EnableMouse(not head)
  for _, w in ipairs({ r.head, r.rules[1], r.rules[2] }) do w:SetShown(head) end
  for _, w in ipairs({ r.who, r.by, r.line, r.rule }) do w:SetShown(not head) end
  r.sel:SetShown(not head and g.id == selected)
  r.pips.Show(not head and not g.legend)
  r.legend:SetShown(not head and g.legend == true)
  r.slash:SetShown(not head and g.done ~= nil)
  if head then return end
  r.pips.Set(g.sev)
  r.who:SetText(G.Short(g.who):upper())
  r.by:SetText(g.done and "settled by " .. G.Short(g.settler or g.by) or g.claim and "claimed by " .. G.Short(g.claim) or "by " .. G.Short(g.by))
  r.line:SetText((g.text:gsub("%s+", " ")))
end)
list:SetPoint("TOPLEFT", LX + 2, -(TOP + 92))
local empty1 = Text(P1, F.body, 300, "CENTER")
empty1:SetPoint("TOP", art, "TOPLEFT", LX + PW / 2, -(TOP + 160))
local write = Chip(P1, "Write a Grudge", 150, function() UI.Write() end)
write:SetPoint("TOP", art, "TOPLEFT", LX + PW / 2, -(BOT - 34))
local leaf = Leaf(P1, RX, TOP)
local none = Text(P1, F.body, 300, "CENTER")
none:SetPoint("TOP", art, "TOPLEFT", RX + PW / 2, -(TOP + 180))
none:SetText("Choose a grudge from the list,\nor write a new one.")

form = CreateFrame("Frame", nil, P1)
form:SetPoint("TOPLEFT", RX, -TOP)
form:SetSize(PW, BOT - TOP)
form:Hide()
local formPlaque
formPlaque, form.title = Plaque(form, "")
formPlaque:SetPoint("TOP")
local function Label(text, y)
  local s = Text(form, F.small)
  s:SetPoint("TOPLEFT", 8, y)
  s:SetText(text)
  return s
end
Label("Who wronged us?", -88)
form.who = Input(form, 240, 40)
form.who:SetPoint("TOPLEFT", 8, -104)
form.who:SetScript("OnEditFocusGained", Call("HighlightText"))
form.sevLabel = Label("Severity", -138)
form.pips = Pips(form, 18, function(i)
  form.sev = i
  form.pips.Set(i)
end)
form.pips[1]:SetPoint("TOPLEFT", 8, -154)
form.legend = CreateFrame("CheckButton", nil, form, "UICheckButtonTemplate")
form.legend:SetSize(24, 24)
form.legend:SetPoint("TOPLEFT", 170, -150)
local legendLabel = Badge(form, "LEGENDARY GRUDGE", 116)
legendLabel:SetPoint("LEFT", form.legend, "RIGHT", 2, 0)
function form.UpdateSev()
  local legend = form.legend:GetChecked() and true or false
  form.sevLabel:SetShown(not legend)
  form.pips.Show(not legend)
end
form.legend:HookScript("OnClick", form.UpdateSev)
Label("What did they do?", -186)
local textScroll = Scroll(form, 322, 200)
textScroll:SetPoint("TOPLEFT", 8, -204)
local textBg = textScroll:CreateTexture(nil, "BACKGROUND")
textBg:SetAllPoints()
textBg:SetColorTexture(.45, .28, .12, .12)
form.text = CreateFrame("EditBox", nil, textScroll)
form.text:SetMultiLine(true)
form.text:SetSize(318, 200)
form.text:SetFontObject(F.body)
form.text:SetAutoFocus(false)
form.text:SetMaxLetters(1000)
form.text:SetTextInsets(4, 4, 4, 4)
textScroll:SetScrollChild(form.text)
form.text:SetScript("OnEscapePressed", Call("ClearFocus"))
if ScrollingEdit_OnTextChanged then
  form.text:SetScript("OnCursorChanged", ScrollingEdit_OnCursorChanged)
  form.text:SetScript("OnUpdate", function(self, elapsed) ScrollingEdit_OnUpdate(self, elapsed, textScroll) end)
  form.text:SetScript("OnTextChanged", function(self) ScrollingEdit_OnTextChanged(self, textScroll) end)
end
textScroll:SetScript("OnMouseDown", function() form.text:SetFocus() end)
form.err = Text(form, F.small, PW - 16)
form.err:SetPoint("TOPLEFT", 8, -412)
form.err:SetTextColor(.7, .05, .03)
local saveButton = Chip(form, "Write It Down", 130, function()
  local who = strtrim(form.who:GetText()):gsub("(%S)(%S*)", function(a, b) return a:upper() .. b end)
  if who == "" then return form.err:SetText("Name the one who wronged us.") end
  local text, legend, g = strtrim(form.text:GetText()), form.legend:GetChecked() and true or nil, editing
  if g then
    g.who, g.text, g.sev, g.legend = who, text, form.sev, legend
    G.Put(g)
  else
    g = G.Write(who, text, form.sev, legend)
  end
  editing = nil
  form:Hide()
  PlaySound(SOUNDKIT.IG_QUEST_LOG_OPEN)
  UI.Show(1, g.id)
end)
saveButton:SetPoint("BOTTOMLEFT", 60, 6)
local cancelButton = Chip(form, "Cancel", 90, function()
  editing = nil
  form:Hide()
  Refresh()
end)
cancelButton:SetPoint("LEFT", saveButton, "RIGHT", 24, 0)

function P1.Refresh()
  local book, q = G.Book(), search:GetText():lower()
  local shown = Sorted(function(g)
    return FILTERS[filterN][2](g) and (q == "" or (g.who .. "\n" .. g.text .. "\n" .. g.by):lower():find(q, 1, true))
  end)
  local open, settled = 0, 0
  for _, g in pairs(book.grudges) do
    if not g.gone then
      if g.done then settled = settled + 1 else open = open + 1 end
    end
  end
  count:SetText(("%d open, %d settled"):format(open, settled))
  sortButton:SetText("Sort: " .. SORTS[sortN][1])
  filterButton:SetText(FILTERS[filterN][1])
  local cur = selected and book.grudges[selected]
  if not cur or cur.gone then
    cur = shown[1]
    selected = cur and cur.id
  end
  empty1:SetText(#shown == 0 and (open + settled == 0 and "No grudges are written here yet." or "No grudges match.") or "")
  for i, g in ipairs(shown) do
    if g.done then
      table.insert(shown, i, { header = true })
      break
    end
  end
  list.Fill(shown)
  leaf.Fill(not form:IsShown() and cur or nil)
  none:SetShown(not form:IsShown() and not cur)
end

local P2 = Page("LEGENDARY GRUDGES")
local leftLeaf, rightLeaf = Leaf(P2, LX, TOP + 44), Leaf(P2, RX, TOP)
local empty2 = Text(P2, F.body, 300, "CENTER")
empty2:SetPoint("TOP", art, "TOPLEFT", LX + PW / 2, -(TOP + 140))
empty2:SetText("No legendary grudges are written yet.\n\nTick Legendary Grudge when you write one and it gets a page of its own here.")
local function Arrow(dir, x)
  local b = CreateFrame("Button", nil, P2)
  b:SetSize(28, 28)
  b:SetPoint("CENTER", art, "TOPLEFT", MID + x, -586)
  local name = dir < 0 and "Prev" or "Next"
  b:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. name .. "Page-Up")
  b:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. name .. "Page-Down")
  b:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. name .. "Page-Disabled")
  b:SetScript("OnClick", function()
    legendPage = legendPage + dir
    PlaySound(SOUNDKIT.IG_ABILITY_PAGE_TURN)
    Refresh()
  end)
  return b
end
local prev, nextButton = Arrow(-1, -48), Arrow(1, 48)
local pageText = Text(P2, F.tab, 60, "CENTER")
pageText:SetPoint("CENTER", art, "TOPLEFT", MID, -586)
P2:EnableMouseWheel(true)
P2:SetScript("OnMouseWheel", function(_, d)
  local b = d > 0 and prev or nextButton
  if b:IsEnabled() then b:Click() end
end)

function P2.Refresh()
  local legends = Sorted(function(g) return g.legend end)
  local pagesN = math.max(1, math.ceil(#legends / 2))
  legendPage = math.min(math.max(1, legendPage), pagesN)
  leftLeaf.Fill(legends[legendPage * 2 - 1])
  rightLeaf.Fill(legends[legendPage * 2])
  empty2:SetShown(#legends == 0)
  pageText:SetText(legendPage .. "/" .. pagesN)
  prev:SetEnabled(legendPage > 1)
  nextButton:SetEnabled(legendPage < pagesN)
end

local P3 = Page("GRUDGE SETTLERS")
local sub = Text(P3, F.small, PW - 8)
sub:SetPoint("TOPLEFT", LX + 4, -(TOP + 36))
sub:SetText("Those who avenged the wrongs written in this book.")
local settlers = List(P3, 332, BOT - TOP - 80, 30, function(r)
  r.rank = Text(r, F.plaque, 34, "RIGHT")
  r.rank:SetPoint("LEFT", 0, 0)
  r.who = Text(r, F.name, 200)
  r.who:SetPoint("LEFT", 44, 0)
  r.n = Text(r, F.small, 100, "RIGHT")
  r.n:SetPoint("RIGHT", -8, 0)
end, function(r, s)
  r.rank:SetText(s.rank .. ".")
  r.who:SetText(G.Short(s.name))
  r.n:SetText(s.n .. " settled")
end)
settlers:SetPoint("TOPLEFT", LX + 2, -(TOP + 66))
local empty3 = Text(P3, F.body, 300, "CENTER")
empty3:SetPoint("TOP", art, "TOPLEFT", LX + PW / 2, -(TOP + 160))
empty3:SetText("No grudge has been settled yet.")
local waitPlaque = Plaque(P3, "CLAIMED GRUDGES", true)
waitPlaque:SetPoint("TOP", art, "TOPLEFT", RX + PW / 2, -TOP)
local waitNote = Text(P3, F.small, PW - 16)
waitNote:SetPoint("TOPLEFT", RX + 8, -(TOP + 74))
waitNote:SetText("Grudges a member says they settled. Anyone else can open one and strike it out.")
local recent = List(P3, 332, BOT - TOP - 120, 36, function(r)
  r.who = Text(r, F.row, 200)
  r.who:SetPoint("TOPLEFT", 8, -3)
  r.who:SetWordWrap(false)
  r.by = Text(r, F.small, 320)
  r.by:SetPoint("TOPLEFT", 8, -20)
  r:SetScript("OnClick", function() UI.Show(1, r.g.id) end)
end, function(r, g)
  r.g = g
  r.who:SetText(G.Short(g.who):upper())
  r.by:SetText(("Claimed by %s, %s"):format(G.Short(g.claim), G.SevText(g)))
end)
recent:SetPoint("TOPLEFT", RX + 2, -(TOP + 104))

function P3.Refresh()
  local counts, ranks = {}, {}
  for _, g in pairs(G.Book().grudges) do
    if g.done and g.settler and not g.gone then counts[g.settler] = (counts[g.settler] or 0) + 1 end
  end
  for name, n in pairs(counts) do ranks[#ranks + 1] = { name = name, n = n } end
  table.sort(ranks, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
  for i, s in ipairs(ranks) do s.rank = i end
  settlers.Fill(ranks)
  empty3:SetShown(#ranks == 0)
  recent.Fill(Sorted(function(g) return g.claim and not g.done end))
end

local P4 = Page("BOOK KEEPING")
local info = Text(P4, F.body, PW - 16)
info:SetPoint("TOPLEFT", LX + 6, -(TOP + 46))
info:SetSpacing(4)
local nameBox = Input(P4, 250, 32)
nameBox:SetPoint("TOPLEFT", LX + 8, -(TOP + 138))
local nameLabel = Text(P4, F.small)
nameLabel:SetPoint("BOTTOMLEFT", nameBox, "TOPLEFT", 0, 3)
nameLabel:SetText("Name of the book")
local rename = Chip(P4, "Rename", 80, function()
  local name = strtrim(nameBox:GetText()):gsub("|", "/")
  nameBox:ClearFocus()
  G.Rename(name ~= "" and name or "The Book of Grudges")
end)
rename:SetPoint("LEFT", nameBox, "RIGHT", 10, 0)
nameBox:SetScript("OnEnterPressed", function() rename:Click() end)
local keyPlaque = Plaque(P4, "THE SECRET KEY", true)
keyPlaque:SetPoint("TOP", art, "TOPLEFT", LX + PW / 2, -(TOP + 172))
local keyBox, keyShown = Input(P4, 250, 40), false
keyBox:SetPoint("TOPLEFT", LX + 8, -(TOP + 252))
local function KeyText() return keyShown and BookOfGrudgesChar.key or "GRUDGE-****-****-****-****" end
keyBox:SetScript("OnTextChanged", function(self, user) if user then self:SetText(KeyText()) self:HighlightText() end end)
keyBox:SetScript("OnEditFocusGained", Call("HighlightText"))
local reveal = Chip(P4, "Show", 80, function(self)
  keyShown = not keyShown
  Refresh()
  if keyShown then
    keyBox:SetFocus()
    keyBox:HighlightText()
  end
end)
reveal:SetPoint("LEFT", keyBox, "RIGHT", 10, 0)

local joinPlaque = Plaque(P4, "JOIN A BOOK", true)
joinPlaque:SetPoint("TOP", art, "TOPLEFT", RX + PW / 2, -TOP)
local joinNote = Text(P4, F.small, PW - 16)
joinNote:SetPoint("TOPLEFT", RX + 8, -(TOP + 74))
joinNote:SetText("Paste a key from a guildmate. You leave this book: it stays saved under its key, and entering that key again brings it back.")
local joinBox = Input(P4, 250, 40)
joinBox:SetPoint("TOPLEFT", RX + 8, -(TOP + 118))
local joinErr = Text(P4, F.small, PW - 16)
joinErr:SetPoint("TOPLEFT", RX + 8, -(TOP + 148))
joinErr:SetTextColor(.7, .05, .03)
local joinButton = Chip(P4, "Join", 80, function()
  local key = G.CleanKey(joinBox:GetText())
  if not key then return joinErr:SetText("That is not a book key.") end
  if key == BookOfGrudgesChar.key then return joinErr:SetText("You already write in this book.") end
  Confirm("Leave this book and join the other one? This book stays saved under its key.", function()
    joinBox:SetText("")
    joinErr:SetText("")
    G.Open(key)
    G.Print("You joined a book. Its pages will appear shortly.")
  end)
end)
joinButton:SetPoint("LEFT", joinBox, "RIGHT", 10, 0)
local newPlaque = Plaque(P4, "A NEW BOOK", true)
newPlaque:SetPoint("TOP", art, "TOPLEFT", RX + PW / 2, -(TOP + 196))
local newNote = Text(P4, F.small, PW - 16)
newNote:SetPoint("TOPLEFT", RX + 8, -(TOP + 270))
newNote:SetText("Start a fresh book with a new key and become its keeper. This book stays saved under its key.")
local newButton = Chip(P4, "Start a New Book", 150, function()
  Confirm("Start a new book? You leave this one; it stays saved under its key.", function()
    G.Open(G.NewKey(), G.me)
    keyShown = false
  end)
end)
newButton:SetPoint("TOPLEFT", RX + 8, -(TOP + 314))

function P4.Refresh()
  local book, open, settled = G.Book(), 0, 0
  for _, g in pairs(book.grudges) do
    if not g.gone then
      if g.done then settled = settled + 1 else open = open + 1 end
    end
  end
  info:SetText(("Keeper: %s\nKept since: %s\nGrudges: %d open, %d settled"):format(book.keeper and G.Short(book.keeper) or "not yet known",
    book.made and Day(book.made) or "not yet known", open, settled) .. (G.IsKeeper() and "\n|cff3a0903You are the keeper of this book.|r" or ""))
  keyBox:SetText(KeyText())
  for _, w in ipairs({ nameBox, nameLabel, rename }) do w:SetShown(G.IsKeeper()) end
  if not nameBox:HasFocus() then nameBox:SetText(G.BookName()) end
  reveal:SetText(keyShown and "Hide" or "Show")
end

local TABS = { { "Grudges", 2 }, { "Legendary Grudges", 1 }, { "Grudge Settlers", 3 }, { "Book Keeping", 4 } }
for i, t in ipairs(TABS) do
  local b = CreateFrame("Button", nil, art)
  b:SetSize(228, 41)
  b.row = t[2] - 1
  b.bg = Tex(b, "Tabs", "BACKGROUND")
  b.bg:SetAllPoints()
  local label = Text(b, F.tab, 190, "CENTER")
  label:SetJustifyV("MIDDLE")
  label:SetPoint("CENTER", -8, 0)
  label:SetText(t[1])
  b:SetScript("OnClick", function() UI.Show(i) end)
  tabs[i] = b
end

function UI.Show(i, id)
  local swing = (i or id) and closed and (cover:IsVisible() or anim:IsVisible())
  if (i or id) and closed then
    closed = false
    PlaySound(SOUNDKIT.IG_SPELLBOOK_OPEN)
  elseif i and i ~= tab then
    PlaySound(SOUNDKIT.IG_ABILITY_PAGE_TURN)
  end
  tab = i or tab
  if id then
    selected, editing = id, nil
    form:Hide()
  end
  frame:Show()
  if swing then Swing(1) end
  if not anim:IsShown() then
    cover:SetShown(closed)
    art:SetShown(not closed)
  end
  for k, p in ipairs(pages) do p:SetShown(k == tab) end
  for k, b in ipairs(tabs) do
    local row = b.row + (k == tab and 4 or 0)
    b.bg:SetTexCoord(0, 380 / 512, row * 128 / 1024, (row * 128 + 68) / 1024)
    b:ClearAllPoints()
    b:SetPoint("TOPRIGHT", art, "TOPLEFT", k == tab and 86 or 68, -70 - (k - 1) * 65)
  end
  Refresh()
end

function UI.Write(g, name)
  UI.Show(1)
  editing = g
  form.title:SetText(g and "AMEND THE GRUDGE" or "A NEW GRUDGE")
  if not g and not name then name = G.UnitFullName("target") end
  form.who:SetText(g and g.who or name or "")
  form.sev = g and g.sev or 3
  form.pips.Set(form.sev)
  form.legend:SetChecked(g and g.legend or false)
  form.UpdateSev()
  form.text:SetText(g and g.text or "Be it written that ")
  form.err:SetText("")
  form:Show()
  Refresh()
  if form.who:GetText() == "" then return form.who:SetFocus() end
  form.text:SetFocus()
  form.text:SetCursorPosition(#form.text:GetText())
end

G.OpenWrite = function(name) UI.Write(nil, name) end

SLASH_BOOKOFGRUDGES1, SLASH_BOOKOFGRUDGES2 = "/bog", "/bookofgrudges"
function UI.Toggle()
  if not frame:IsShown() then return UI.Show() end
  if closed then return UI.Show(tab) end
  frame:Hide()
end

SlashCmdList.BOOKOFGRUDGES = function(msg)
  local name = msg:match("^%s*add%s*(.-)%s*$")
  if name then return UI.Write(nil, name ~= "" and name or nil) end
  UI.Toggle()
end

local mm = CreateFrame("Button", "BookOfGrudgesMinimapButton", Minimap)
mm:SetSize(31, 31)
mm:SetFrameStrata("MEDIUM")
mm:SetFrameLevel(8)
mm:RegisterForClicks("AnyUp")
mm:RegisterForDrag("LeftButton")
mm:SetHighlightTexture(136477)
local mmBack = mm:CreateTexture(nil, "BACKGROUND")
mmBack:SetTexture(136467)
mmBack:SetSize(24, 24)
mmBack:SetPoint("CENTER")
local mmIcon = Tex(mm, "Icon")
mmIcon:SetSize(18, 18)
mmIcon:SetPoint("CENTER")
local mmRing = mm:CreateTexture(nil, "OVERLAY")
mmRing:SetTexture(136430)
mmRing:SetSize(50, 50)
mmRing:SetPoint("TOPLEFT")
local function Place()
  local a, r = math.rad(BookOfGrudgesDB and BookOfGrudgesDB.minimap or 225), Minimap:GetWidth() / 2 + 5
  mm:ClearAllPoints()
  mm:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end
mm:SetScript("OnDragStart", function()
  mm:SetScript("OnUpdate", function()
    local mx, my = Minimap:GetCenter()
    local px, py = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    BookOfGrudgesDB.minimap = math.deg(math.atan2(py / scale - my, px / scale - mx)) % 360
    Place()
  end)
end)
mm:SetScript("OnDragStop", function() mm:SetScript("OnUpdate", nil) end)
mm:SetScript("OnClick", function() UI.Toggle() end)
mm:SetScript("OnEnter", function()
  GameTooltip:SetOwner(mm, "ANCHOR_LEFT")
  GameTooltip:SetText("Book of Grudges")
  GameTooltip:AddLine("Click to open or close the book.", 1, 1, 1)
  GameTooltip:AddLine("Drag to move this button.", 1, 1, 1)
  GameTooltip:Show()
end)
mm:SetScript("OnLeave", function() GameTooltip:Hide() end)
local placer = CreateFrame("Frame")
placer:RegisterEvent("PLAYER_LOGIN")
placer:SetScript("OnEvent", Place)

function G.GuildTab(cf)
  if not cf.GuildInfoTab then return end
  local t = CreateFrame("CheckButton", "BookOfGrudgesGuildTab", cf, "RightSideTabTemplate")
  t:SetFrameLevel(510)
  t.Icon:SetTexture(MEDIA .. "Face.png")
  t.Icon:SetTexCoord(0, 1, 0, 1)
  t.tooltip = "Book of Grudges"
  t:SetScript("OnClick", function()
    t:SetChecked(false)
    PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    UI.Toggle()
  end)
  local function Update()
    local last
    for _, key in ipairs({ "ChatTab", "RosterTab", "GuildBenefitsTab", "GuildInfoTab", "GuildPreferredPlaySettingsTab" }) do
      if cf[key] and cf[key]:IsShown() then last = cf[key] end
    end
    t:SetShown(cf.GuildInfoTab:IsShown())
    if last then
      t:ClearAllPoints()
      t:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -20)
    end
  end
  if cf.UpdateCommunitiesTabs then hooksecurefunc(cf, "UpdateCommunitiesTabs", Update) end
  cf:HookScript("OnShow", Update)
  Update()
end
