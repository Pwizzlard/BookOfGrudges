local _, G = ...
local PREFIX, PART, BATCH = "BookOfGrudges", 220, 8
local ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
local E = C_EncodingUtil
local R = Enum.SendAddonMessageResult
local WAIT = { [R.AddonMessageThrottle] = true, [R.ChannelThrottle] = true, [R.AddOnMessageLockdown] = true }

local function secret(v) return issecretvalue and issecretvalue(v) end
local function now() return GetServerTime() end

function G.Print(msg, ...) print("|cffc41e3aBook of Grudges:|r " .. msg:format(...)) end
function G.Short(name) return (name:gsub("%-[^%-]*$", "")) end

local function FullName(unit)
  local ok, name = pcall(function()
    local full = GetUnitName(unit, false)
    if secret(full) or type(full) ~= "string" or full == "" then return end
    if not full:find(" ", 1, true) then
      local first, surname = UnitName(unit)
      if not secret(surname) and type(surname) == "string" and surname ~= "" and not surname:find("%s") then full = first .. " " .. surname end
    end
    return G.Short(full)
  end)
  return ok and name or nil
end

function G.UnitFullName(unit)
  local name = FullName(unit)
  return name ~= G.me and name or nil
end

function G.Hash(s)
  local h = 5381
  for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
  return h
end

function G.RC4(key, data)
  local S, j, n = {}, 0, #key
  for i = 0, 255 do S[i] = i end
  for i = 0, 255 do
    j = (j + S[i] + key:byte(i % n + 1)) % 256
    S[i], S[j] = S[j], S[i]
  end
  local i, out = 0, {}
  j = 0
  for k = 1, 768 + #data do
    i = (i + 1) % 256
    j = (j + S[i]) % 256
    S[i], S[j] = S[j], S[i]
    if k > 768 then out[k - 768] = string.char(bit.bxor(data:byte(k - 768), S[(S[i] + S[j]) % 256])) end
  end
  return table.concat(out)
end

function G.NewKey()
  local t, seed = {}, G.me .. GetTime() .. GetServerTime()
  for i = 1, 16 do
    local r = (math.random(0, 31) + G.Hash(seed .. i)) % 32 + 1
    t[i] = ALPHABET:sub(r, r)
  end
  local s = table.concat(t)
  return ("GRUDGE-%s-%s-%s-%s"):format(s:sub(1, 4), s:sub(5, 8), s:sub(9, 12), s:sub(13, 16))
end

function G.CleanKey(s)
  s = (s or ""):upper():gsub("%s", "")
  return s:match("^GRUDGE%-%w%w%w%w%-%w%w%w%w%-%w%w%w%w%-%w%w%w%w$")
end

function G.Sev(g) return g.legend and 6 or g.sev end
function G.SevText(g) return g.legend and "legendary" or "severity " .. g.sev end

function G.Book() return BookOfGrudgesDB.books[BookOfGrudgesChar.key] end
function G.IsKeeper() return G.Book().keeper == G.me end
function G.CanEdit(g) return g.by == G.me or G.IsKeeper() end
function G.CanStrike(g) return not g.done and g.claim ~= nil and g.claim ~= G.me end

local index
function G.Changed()
  index = nil
  if G.OnChange then G.OnChange() end
end

function G.Worst(name)
  if not index then
    index = {}
    for _, g in pairs(G.Book().grudges) do
      local k = G.Short(g.who):lower()
      if not g.gone and not g.done and (not index[k] or G.Sev(g) > G.Sev(index[k])) then index[k] = g end
    end
  end
  return index[G.Short(name):lower()]
end

function G.Tag(name)
  local g = G.Worst(name)
  return g and ("|cffff3333Grudged - %s - %s|r"):format(G.Short(g.by), g.legend and "Legendary" or g.sev)
end

local queue, busy = {}, false
local function pump()
  local m = queue[1]
  if not m then
    busy = false
    return
  end
  if WAIT[C_ChatInfo.SendAddonMessage(PREFIX, m[1], m[2], m[3])] then return C_Timer.After(2, pump) end
  table.remove(queue, 1)
  C_Timer.After(0.15, pump)
end

function G.Send(msg, channel, target)
  if channel == "GUILD" and not IsInGuild() then return end
  local key = BookOfGrudgesChar.key
  local nonce = ("%08x"):format(math.random(0, 2147483647))
  local data = E.EncodeBase64(G.RC4(nonce .. key, E.CompressString(E.SerializeCBOR(msg), Enum.CompressionMethod.Deflate)))
  local n = math.ceil(#data / PART)
  if n > 255 then return end
  local head = ("%08x"):format(G.Hash(key)) .. nonce
  for i = 1, n do queue[#queue + 1] = { head .. ("%02x%02x"):format(i, n) .. data:sub((i - 1) * PART + 1, i * PART), channel, target } end
  if not busy then
    busy = true
    pump()
  end
end

local function str(v, max) return type(v) == "string" and v ~= "" and #v <= max and v:gsub("|", "/") or nil end

local function valid(g)
  if type(g) ~= "table" then return end
  local c = { id = str(g.id, 24), who = str(g.who, 48), text = str(g.text, 2000) or "", by = str(g.by, 64), claim = str(g.claim, 64),
    settler = str(g.settler, 64), sev = tonumber(g.sev), at = tonumber(g.at), t = tonumber(g.t), done = tonumber(g.done),
    legend = g.legend == true or nil, gone = g.gone == true or nil }
  if c.id and c.who and c.by and c.sev and c.at and c.t then
    c.sev = math.min(5, math.max(1, math.floor(c.sev)))
    return c
  end
end

function G.Merge(list)
  local book, changes = G.Book(), {}
  for _, raw in ipairs(list) do
    local g = valid(raw)
    local cur = g and book.grudges[g.id]
    if g and (not cur or g.t > cur.t) then
      book.grudges[g.id] = g
      changes[#changes + 1] = { g, cur }
    end
  end
  if #changes > 0 then G.Changed() end
  return changes
end

function G.Put(g)
  g.t = math.max(now(), (g.t or 0) + 1)
  G.Book().grudges[g.id] = g
  G.Changed()
  G.Send({ k = "G", g = { g } }, "GUILD")
end

function G.Write(who, text, sev, legend)
  local t = now()
  local g = { id = ("%x%04x"):format(t, math.random(0, 65535)), who = who, text = text, sev = sev, legend = legend or nil, by = G.me, at = t }
  G.Put(g)
  return g
end

function G.StateHash()
  local h = 0
  for id, g in pairs(G.Book().grudges) do h = (h + G.Hash(id .. g.t)) % 4294967296 end
  return h
end

local function meta(msg)
  local book = G.Book()
  msg.keeper, msg.made, msg.name, msg.named = book.keeper, book.made, book.name, book.named
  return msg
end

function G.BookName() return G.Book().name or "The Book of Grudges" end

function G.Rename(name)
  if not G.IsKeeper() then return end
  local book = G.Book()
  book.name, book.named = name, math.max(now(), (book.named or 0) + 1)
  G.Changed()
  G.Hello()
end

function G.Hello() G.Send(meta({ k = "H", h = G.StateHash() }), "GUILD") end

local function sendIndex(target, back)
  local ix = {}
  for id, g in pairs(G.Book().grudges) do ix[id] = g.t end
  G.Send(meta({ k = "I", ix = ix, back = back }), "WHISPER", target)
end

local function announce(changes, live, sender)
  if #changes == 0 then return end
  if not live then return G.Print("%d |4entry:entries; brought up to date.", #changes) end
  for _, c in ipairs(changes) do
    local g, old, who = c[1], c[2], G.Short(c[1].who)
    if g.gone then
    elseif not old then G.Print("%s wrote a grudge against %s (%s).", G.Short(g.by), who, G.SevText(g))
    elseif g.done and not old.done then
      G.Print("%s struck out the grudge against %s, settled by %s.", G.Short(sender), who, G.Short(g.settler or "someone"))
    elseif g.claim and g.claim ~= old.claim then G.Print("%s claims to have settled the grudge against %s.", G.Short(g.claim), who) end
  end
end

function G.Handle(msg, sender, channel)
  local book = G.Book()
  if type(msg.keeper) == "string" and type(msg.made) == "number" and (not book.made or msg.made < book.made) then
    book.keeper, book.made = msg.keeper, msg.made
    G.Changed()
  end
  local name = str(msg.name, 96)
  if name and type(msg.named) == "number" and msg.named > (book.named or 0) and G.Short(sender) == book.keeper then
    book.name, book.named = name, msg.named
    G.Changed()
  end
  if msg.k == "H" then
    if msg.h ~= G.StateHash() then C_Timer.After(math.random() * 3, function() sendIndex(sender, false) end) end
  elseif msg.k == "I" and type(msg.ix) == "table" then
    local out = {}
    for id, g in pairs(book.grudges) do
      local t = tonumber(msg.ix[id])
      if not t or g.t > t then out[#out + 1] = g end
    end
    for i = 1, #out, BATCH do G.Send({ k = "G", g = { unpack(out, i, math.min(#out, i + BATCH - 1)) } }, "WHISPER", sender) end
    if not msg.back then sendIndex(sender, true) end
  elseif msg.k == "G" and type(msg.g) == "table" then
    announce(G.Merge(msg.g), channel == "GUILD", sender)
  end
end

local parts = {}
local function receive(prefix, text, channel, sender)
  if secret(prefix) or secret(text) or secret(sender) or prefix ~= PREFIX or type(text) ~= "string" then return end
  local who, key = G.Short(sender), BookOfGrudgesChar.key
  if who == G.me or text:sub(1, 8) ~= ("%08x"):format(G.Hash(key)) then return end
  local nonce, i, n = text:sub(9, 16), tonumber(text:sub(17, 18), 16), tonumber(text:sub(19, 20), 16)
  if not (i and n and i >= 1 and i <= n) then return end
  local clock = GetTime()
  for id, p in pairs(parts) do
    if clock - p.at > 60 then parts[id] = nil end
  end
  local id = who .. nonce
  local p = parts[id] or { got = 0, at = clock }
  parts[id] = p
  if p[i] then return end
  p[i], p.got = text:sub(21), p.got + 1
  if p.got < n then return end
  parts[id] = nil
  local ok, msg = pcall(function()
    return E.DeserializeCBOR(E.DecompressString(G.RC4(nonce .. key, E.DecodeBase64(table.concat(p))), Enum.CompressionMethod.Deflate))
  end)
  if ok and type(msg) == "table" then G.Handle(msg, sender, channel) end
end

function G.Open(key, keeper)
  BookOfGrudgesDB.books[key] = BookOfGrudgesDB.books[key] or { grudges = {}, keeper = keeper, made = keeper and now() }
  BookOfGrudgesChar.key = key
  G.Changed()
  G.Hello()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("CHAT_MSG_ADDON")
events:SetScript("OnEvent", function(_, event, ...)
  if event == "CHAT_MSG_ADDON" then return G.books and receive(...) end
  BookOfGrudgesDB = BookOfGrudgesDB or { books = {} }
  BookOfGrudgesChar = BookOfGrudgesChar or {}
  G.books, G.me = BookOfGrudgesDB.books, FullName("player") or UnitName("player")
  C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
  if not BookOfGrudgesChar.key then G.Open(G.NewKey(), G.me) end
  C_Timer.After(8, G.Hello)
end)
