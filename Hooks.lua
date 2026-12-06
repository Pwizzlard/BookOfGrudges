local _, G = ...

local function secret(...)
  for i = 1, select("#", ...) do
    if issecretvalue and issecretvalue((select(i, ...))) then return true end
  end
end

local function filter(_, _, msg, author, ...)
  if not G.books or secret(msg, author) or type(author) ~= "string" or author == "" then return false end
  local tag = G.Tag(author)
  if tag then return false, tag .. " " .. msg, author, ... end
  return false
end
local addFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
for _, e in ipairs({ "SAY", "YELL", "EMOTE", "WHISPER", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER",
  "RAID_WARNING", "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER", "CHANNEL" }) do
  addFilter("CHAT_MSG_" .. e, filter)
end

TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tip)
  if not G.books or tip ~= GameTooltip then return end
  local _, unit = tip:GetUnit()
  local name = G.UnitFullName(unit)
  local g = name and G.Worst(name)
  if not g then return end
  tip:AddLine(G.Tag(name))
  if g.text ~= "" then
    local text = g.text:gsub("%s+", " ")
    tip:AddLine(#text > 110 and text:sub(1, 110):gsub("%s+%S*$", "") .. "..." or text, .85, .6, .5, true)
  end
end)

if Menu and Menu.ModifyMenu then
  local function add(_, root, ctx)
    if not G.books or not ctx then return end
    local name = G.UnitFullName(ctx.unit)
    if not name and type(ctx.name) == "string" and not secret(ctx.name, ctx.server) then
      name = G.Short(ctx.name)
      local surname, realm = ctx.server, GetRealmName and GetRealmName() or ""
      if not name:find(" ", 1, true) and type(surname) == "string" and surname ~= "" and not surname:find("%s")
        and surname:lower() ~= realm:gsub("%s", ""):lower() then
        name = name .. " " .. surname
      end
    end
    if not name or name == G.me then return end
    root:CreateDivider()
    root:CreateButton("Add Grudge", function() G.OpenWrite(name) end)
  end
  for _, which in ipairs({ "PLAYER", "ENEMY_PLAYER", "PARTY", "RAID_PLAYER", "RAID", "FRIEND", "FRIEND_OFFLINE", "GUILD", "GUILD_OFFLINE",
    "CHAT_ROSTER", "TARGET", "FOCUS", "COMMUNITIES_GUILD_MEMBER", "COMMUNITIES_WOW_MEMBER" }) do
    Menu.ModifyMenu("MENU_UNIT_" .. which, add)
  end
end

local function lfgRow(entry)
  local id = entry.resultID
  if not G.books or not id or secret(id) then return end
  local info = C_LFGList.GetSearchResultInfo(id)
  local worst, who, leader
  local function check(name)
    local g = name and not secret(name) and type(name) == "string" and G.Worst(name)
    if g and (not worst or G.Sev(g) > G.Sev(worst)) then worst, who = g, name end
  end
  if info and not secret(info) then
    leader = not secret(info.leaderName) and info.leaderName
    check(leader)
    local n = info.numMembers
    if C_LFGList.GetSearchResultPlayerInfo and not secret(n) and type(n) == "number" then
      for i = 1, n do
        local p = C_LFGList.GetSearchResultPlayerInfo(id, i)
        if p and not secret(p) then check(p.name) end
      end
    end
  end
  local tag = entry.BookOfGrudgesTag
  if not worst then
    if tag then tag:Hide() end
    return
  end
  if not tag then
    tag = entry:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    entry.BookOfGrudgesTag = tag
  end
  tag:SetText((who ~= leader and G.Short(who) .. ": " or "") .. G.Tag(who))
  tag:Show()
  C_Timer.After(0, function()
    if entry.Name then
      tag:SetPoint("LEFT", entry.Name, "LEFT", math.min(entry.Name:GetStringWidth(), entry.Name:GetWidth()) + 6, 0)
    end
  end)
end

local function mark(entry)
  local info = entry.memberInfo
  local name = info and info.name
  local g = G.books and type(name) == "string" and not secret(name) and G.Worst(name)
  local m = entry.BookOfGrudgesMark
  if not g then
    if m then m:Hide() end
    return
  end
  if not m then
    m = entry.NameFrame:CreateTexture(nil, "OVERLAY")
    m:SetTexture("Interface/AddOns/BookOfGrudges/Media/Pip.png")
    m:SetSize(10, 10)
    m:SetVertexColor(1, .15, .1)
    entry.BookOfGrudgesMark = m
    entry:HookScript("OnEnter", function(self)
      local who = self.memberInfo and self.memberInfo.name
      local tag = type(who) == "string" and not secret(who) and G.Tag(who)
      if tag and GameTooltip:IsOwned(self) then
        GameTooltip:AddLine(tag)
        GameTooltip:Show()
      end
    end)
  end
  local label = entry.NameFrame.Name
  m:ClearAllPoints()
  m:SetPoint("LEFT", label, "LEFT", math.min(label:GetStringWidth(), 124) + 3, 0)
  m:Show()
end

local function community()
  local cf = CommunitiesFrame
  local chat, list = cf and cf.Chat, cf and cf.MemberList
  if not (chat and chat.FormatMessage and list and list.ScrollBox) then return end
  local format = chat.FormatMessage
  chat.FormatMessage = function(self, clubId, streamId, message)
    local text = format(self, clubId, streamId, message)
    local name = message and message.author and message.author.name
    local tag = G.books and type(name) == "string" and not secret(name, text) and type(text) == "string" and G.Tag(name)
    return tag and (text:gsub(": ", ": " .. tag .. " ", 1)) or text
  end
  ScrollUtil.AddInitializedFrameCallback(list.ScrollBox, function(_, entry) mark(entry) end, list, true)
  local refresh = G.OnChange
  G.OnChange = function()
    if refresh then refresh() end
    list.ScrollBox:ForEachFrame(mark)
  end
  G.GuildTab(cf)
  return true
end

local lfgDone, communityDone
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function()
  if not lfgDone and LFGBrowseSearchEntry_Update then
    hooksecurefunc("LFGBrowseSearchEntry_Update", lfgRow)
    lfgDone = true
  end
  communityDone = communityDone or community()
  if lfgDone and communityDone then loader:UnregisterAllEvents() end
end)
