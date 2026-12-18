-- btnplacer.lua : nudge tool for custom HUD buttons on ThePlayer / HUD.controls.
-- Save -> mw_bp_pos + inject apply snippet into mw_macro.
-- Refresh -> reset CURRENT button to its last saved position (tracers stay).
-- Note: patched for C.hpb (2-layer HP bar root) so Rescan still detects it when running group-17 alone.

if rawget(_G, "MW_BP_SCREEN") then return end

local Screen = require "widgets/screen"
local Widget = require "widgets/widget"
local Text = require "widgets/text"
local Image = require "widgets/image"
local ImageButton = require "widgets/imagebutton"

local function _pc(f, ...)
    local ok, res = pcall(f, ...)
    return ok and res or nil
end
local TEMPLATES = _pc(function() return require "widgets/redux/templates" end)
local UICOLOURS = rawget(_G, "UICOLOURS") or {
    GOLD = {1, .8, .2, 1},
    GOLD_SELECTED = {1, .84, .3, 1},
    GOLD_UNIMPORTANT = {.8, .7, .5, 1},
    WHITE = {1, 1, 1, 1},
}
local HEADERFONT = rawget(_G, "HEADERFONT") or UIFONT
local CHATFONT = rawget(_G, "CHATFONT") or UIFONT

local STEPS = { 1, 5, 10, 25, 50 }
local POS_KEY = "mw_bp_pos"
local SCALE_KEY = "mw_bp_mult"
local NL = string.char(10)
local ORANGE = { 1, .55, .12, 1 }
local APPLY_OLD = { "mw_bp_apply", "MW_BP_APPLY_V", "MW_BP_CHATHOOK" }
local APPLY_OLD_HEAD = 'LTheSim:GetPersistentString("mw_bp_pos",function(ok,s)local t={}if ok and s then'

local APPLY_SNIPPET = 'Lrawset(_G,"MW_BP_APPLY_V",6) TheSim:GetPersistentString("mw_bp_mult",function(o0,s0)local t0={}if o0 and s0 then for l in s0:gmatch("[^\\n]+") do local k,v=l:match("^([^=]+)=([%d%.]+)$") if k then t0[k]=tonumber(v) end end end rawset(_G,"MW_BP_SCALE",t0) end) TheSim:GetPersistentString("mw_bp_pos",function(ok,s)local t={}if ok and s then for line in s:gmatch("[^\\n]+") do local k,x,y=line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$") if k then t[k]={x=tonumber(x),y=tonumber(y)} end end end rawset(_G,"MW_BP_POS",t) local function isW(v) return v and type(v.SetPosition)=="function" and type(v.GetPosition)=="function" and v.parent end local function try(label,w) local o=(rawget(_G,"MW_BP_POS") or t)[label] local sc=(rawget(_G,"MW_BP_SCALE") or {})[label] if (o or sc) and isW(w) then if sc then pcall(function() local b=w.MW_bs if not b then b=(type(w.normal_scale)=="table" and w.normal_scale[1]) or w:GetScale().x w.MW_bs=b end local v=b*sc if type(w.normal_scale)=="table" then local fr=1 if type(w.focus_scale)=="table" and w.normal_scale[1]~=0 then fr=w.focus_scale[1]/w.normal_scale[1] end w.normal_scale={v,v,v} if type(w.focus_scale)=="table" then w.focus_scale={v*fr,v*fr,v*fr} end end w:SetScale(v,v,v) end) end if o then pcall(function() w:SetPosition(o.x,o.y) end) end return true end end local function applyHUD() local P,n=ThePlayer,0 if not P then return 0 end for k,v in pairs(P) do if type(k)=="string" and k:sub(1,1)=="_" then if try(k,v) then n=n+1 end if type(v)=="table" and not isW(v) then for i,c in pairs(v) do if try(k.."["..tostring(i).."]",c) then n=n+1 end end end end end local C=P.HUD and P.HUD.controls if C then for _,k in ipairs{"MW_cb","hpb","ab","ab1","ab2","bl","bm","mm"} do if try("C."..k,C[k]) then n=n+1 end end if C.mm and try("C.mm",C.mm) then n=n+1 end local rr=C.right_root if rr and try("C.right_root.tt",rr.tt) then n=n+1 end end return n end applyHUD() local P=ThePlayer if P then P:DoTaskInTime(.4,applyHUD) P:DoTaskInTime(1.2,applyHUD) end end) --M'

local PRETTY = {
    ["_qb"] = "Quick Swap",
    ["_ar"] = "Auto-Run Hold",
    ["_rot[1]"] = "Rotate Camera <",
    ["_rot[2]"] = "Rotate Camera >",
    ["_mw[1]"] = "Transfer: Chest",
    ["_mw[2]"] = "Transfer: Cookpot",
    ["_mb"] = "Mount HP Badge",
    ["_aq"] = "Action Queue (fertilize)",
    ["_tbm"] = "Telebrella Map",
    ["_al[1]"] = "Align: Left",
    ["_al[2]"] = "Align: Right",
    ["_al[3]"] = "Align: Label",
    ["_md"] = "Beefalo Domestication",
    ["_mk"] = "Beefalo Buck Timer",
    ["C.MW_cb"] = "One-Tap Console",
    ["C.ab"] = "Spellbook / Ability",
    ["C.ab1"] = "Wanda: Heal Watch",
    ["C.ab2"] = "Wanda: Warp Watch",
    ["C.bl"] = "Blink / Staff Aim",
    ["C.bm"] = "Blink Marker",
    ["C.hpb"] = "HP Bars Root",
    ["C.right_root.tt"] = "Temperature Readout",
    ["C.mm"] = "Minimap (group)",
}

local ALWAYS_INVIS = {
    ["C.MW_cb"] = true,
    ["C.hpb"] = true,
}

local ORIG_TINT = {
    ["_al[1]"] = { 1, 1, 1, 1 }, ["_al[2]"] = { 1, 1, 1, 1 }, ["_al[3]"] = { 1, 1, 1, 1 },
}

local ALLOW_PREFIX = {
    _qb = true, _ar = true, _rot = true, _mw = true, _mb = true, _aq = true, _tbm = true, _al = true, _md = true, _mk = true,
}
local ALLOW_C = {
    MW_cb = true, ab = true, ab1 = true, ab2 = true, bl = true, bm = true,
    hpb = true, mm = true,
}

local function safe(f, ...)
    local ok, a, b, c = pcall(f, ...)
    if ok then return a, b, c end
end

local function prettyName(label)
    local p = PRETTY[label]
    if p then return p .. "  ·  " .. label end
    local base = label:match("^(_%w+)")
    if base and PRETTY[base] then return PRETTY[base] .. "  ·  " .. label end
    return label
end

local function parsePos(s)
    local t = {}
    if type(s) ~= "string" or s == "" then return t end
    for line in s:gmatch("[^\n]+") do
        local k, x, y = line:match("^([^=]+)=([%-%d%.]+),([%-%d%.]+)$")
        if k then t[k] = { x = tonumber(x), y = tonumber(y) } end
    end
    return t
end

local function loadPos(onDone)
    TheSim:GetPersistentString(POS_KEY, function(ok, s)
        local t = (ok and s) and parsePos(s) or {}
        rawset(_G, "MW_BP_POS", t)
        if onDone then onDone(t) end
    end)
    if not rawget(_G, "MW_BP_POS") then rawset(_G, "MW_BP_POS", {}) end
end

local function savePos(t)
    local lines = {}
    for k, v in pairs(t) do
        if v and v.x and v.y then
            lines[#lines + 1] = string.format("%s=%.3f,%.3f", k, v.x, v.y)
        end
    end
    table.sort(lines)
    TheSim:SetPersistentString(POS_KEY, table.concat(lines, "\n"), false)
    rawset(_G, "MW_BP_POS", t)
end

local function parseScale(s)
    local t = {}
    if type(s) ~= "string" or s == "" then return t end
    for line in s:gmatch("[^\n]+") do
        local k, v = line:match("^([^=]+)=([%d%.]+)$")
        if k and tonumber(v) then t[k] = tonumber(v) end
    end
    return t
end

local function saveScale(t)
    local lines = {}
    for k, v in pairs(t) do
        if type(v) == "number" and v > 0 then lines[#lines + 1] = string.format("%s=%.3f", k, v) end
    end
    table.sort(lines)
    TheSim:SetPersistentString(SCALE_KEY, table.concat(lines, "\n"), false)
    rawset(_G, "MW_BP_SCALE", t)
end

local function loadScale(onDone)
    TheSim:GetPersistentString(SCALE_KEY, function(ok, s)
        local t = (ok and s) and parseScale(s) or {}
        rawset(_G, "MW_BP_SCALE", t)
        if onDone then onDone(t) end
    end)
    if not rawget(_G, "MW_BP_SCALE") then rawset(_G, "MW_BP_SCALE", {}) end
end

local function scaleOf(w)
    local sc = safe(function() return w:GetScale() end)
    return sc and sc.x or nil
end

local function baseOf(label, w)
    if not w.MW_bs then
        local ns = type(w.normal_scale) == "table" and w.normal_scale[1] or nil
        w.MW_bs = ns or scaleOf(w) or 1
    end
    return w.MW_bs
end

local function setScaleOn(w, v)
    if type(w.normal_scale) == "table" then
        local fr = 1
        if type(w.focus_scale) == "table" and w.normal_scale[1] ~= 0 then fr = w.focus_scale[1] / w.normal_scale[1] end
        w.normal_scale = { v, v, v }
        if type(w.focus_scale) == "table" then w.focus_scale = { v * fr, v * fr, v * fr } end
    end
    w:SetScale(v, v, v)
end

local function applyScaleTo(label, w)
    local t = rawget(_G, "MW_BP_SCALE")
    local m = t and t[label]
    if m and w and w.SetScale then
        local base = baseOf(label, w)
        w.MW_mult = m
        return pcall(function() setScaleOn(w, base * m) end)
    end
    return false
end

local function isWidget(v)
    if v == nil then return false end
    local ok, set, get, parent = pcall(function()
        return v.SetPosition, v.GetPosition, v.parent
    end)
    if not ok or type(set) ~= "function" or type(get) ~= "function" or parent == nil then
        return false
    end
    if v.inst and v.inst.IsValid and not v.inst:IsValid() then return false end
    local p = safe(function() return v:GetPosition() end)
    return p ~= nil and p.x ~= nil and p.y ~= nil
end

local function isButtonLike(w)
    if not isWidget(w) then return false end
    if w.inner then return true end
    if w.image and w.image.SetTint then return true end
    if w.bg and w.bg.SetTint then return true end
    if w.SetString or (w.GetString and w.SetColour) then return true end
    if w.num or w.anim then return true end
    local kids = w.children
    if type(kids) == "table" then
        for c in pairs(kids) do
            if c and (c.inner or (c.image and c.image.SetTint) or c.SetTint) then return true end
        end
    end
    return false
end

local function underChatOrConsole(w)
    local guard, p = 0, w
    while p and guard < 24 do
        guard = guard + 1
        local n = tostring(p.name or ""):lower()
        if n:find("chat", 1, true) or n:find("console", 1, true) then return true end
        if n == "mwbuttonplacer" then return true end
        p = p.parent
    end
    return false
end

local function allowedLabel(label)
    if label:sub(1, 5) == "Chat." or label:sub(1, 4) == "Chat" then return true end
    if label:sub(1, 2) == "C." then
        local rest = label:sub(3)
        if ALLOW_C[rest] then return true end
        if rest == "mm" or rest == "right_root.tt" then return true end
        return false
    end
    local base = label:match("^(_%w+)") or label
    return ALLOW_PREFIX[base] == true
end

local function collect(opts)
    opts = opts or {}
    local P = rawget(_G, "ThePlayer")
    local out, seen = {}, {}
    local function add(label, v, force)
        if seen[v] or not isWidget(v) then return end
        if not force then
            if not allowedLabel(label) then return end
            if underChatOrConsole(v) then return end
            if not isButtonLike(v) and not ALWAYS_INVIS[label] then return end
        end
        seen[v] = true
        out[#out + 1] = { label = label, widget = v }
    end
    if not P then return out end
    for key, value in pairs(P) do
        if type(key) == "string" and key:sub(1, 1) == "_" then
            add(key, value)
        end
    end
    local C = P.HUD and P.HUD.controls
    if C then
        for key in pairs(ALLOW_C) do
            add("C." .. key, C[key], key == "hpb" or key == "mm")
        end
        if C.right_root then add("C.right_root.tt", C.right_root.tt) end
    end
    table.sort(out, function(a, b) return a.label < b.label end)
    return out
end

rawset(_G, "MW_ApplyPos", function(opts)
    local t = rawget(_G, "MW_BP_POS") or {}
    local n = 0
    for _, item in ipairs(collect(opts)) do
        local o = t[item.label]
        local hit = false
        if o and o.x and o.y and pcall(function() item.widget:SetPosition(o.x, o.y) end) then hit = true end
        if applyScaleTo(item.label, item.widget) then hit = true end
        if hit then n = n + 1 end
    end
    return n
end)

loadPos()
loadScale()

local BP = Class(Screen, function(self)
    Screen._ctor(self, "MWButtonPlacer")
    rawset(_G, "MW_BP_SCREEN", self)
    self.targets = collect()
    self.index = 1
    self.stepIndex = 4
    self.root = self:AddChild(Widget("root"))
    self.root:SetVAnchor(ANCHOR_MIDDLE)
    self.root:SetHAnchor(ANCHOR_MIDDLE)
    self.root:SetScaleMode(SCALEMODE_PROPORTIONAL)
    local bg = self.root:AddChild(Image("images/global.xml", "square.tex"))
    bg:ScaleToSize(590, 560)
    bg:SetTint(.055, .075, .095, .72)
    self.name = self.root:AddChild(Text(CHATFONT, 22, ""))
    self.name:SetPosition(0, 150)
    self.posText = self.root:AddChild(Text(CHATFONT, 18, ""))
    self.posText:SetPosition(0, -175)
    local function mk(x, y, w, h, lbl, fn)
        local b = self.root:AddChild(TEMPLATES and TEMPLATES.StandardButton and TEMPLATES.StandardButton(fn, lbl, {w, h}) or ImageButton("images/global.xml", "square.tex", "square.tex", "square.tex"))
        b:SetPosition(x, y)
        if b.SetOnClick then b:SetOnClick(fn) end
        return b
    end
    mk(-155, 150, 52, 44, "<", function() self:Select(-1) end)
    mk(155, 150, 52, 44, ">", function() self:Select(1) end)
    mk(-135, 85, 64, 44, "-", function() self.stepIndex = math.max(1, self.stepIndex - 1) self:Update() end)
    mk(135, 85, 64, 44, "+", function() self.stepIndex = math.min(#STEPS, self.stepIndex + 1) self:Update() end)
    mk(0, 20, 64, 54, "▲", function() self:Nudge(0, 1) end)
    mk(-72, -45, 64, 54, "◀", function() self:Nudge(-1, 0) end)
    mk(72, -45, 64, 54, "▶", function() self:Nudge(1, 0) end)
    mk(0, -110, 64, 54, "▼", function() self:Nudge(0, -1) end)
    mk(-180, -240, 120, 42, "Rescan", function() self:Rescan() end)
    mk(0, -240, 120, 42, "Save", function() self:SavePos() end)
    mk(180, -240, 120, 42, "Close", function() TheFrontEnd:PopScreen() end)
    self:Update()
end)

function BP:Current() return self.targets[self.index] end
function BP:Select(d) if #self.targets > 0 then self.index = ((self.index - 1 + d) % #self.targets) + 1 end self:Update() end
function BP:Rescan() self.targets = collect() self.index = 1 self:Update() end
function BP:Nudge(dx, dy)
    local it = self:Current() if not it then return end
    local p = it.widget:GetPosition()
    local step = STEPS[self.stepIndex]
    it.widget:SetPosition(p.x + dx * step, p.y + dy * step)
    self:Update()
end
function BP:SavePos()
    local t = rawget(_G, "MW_BP_POS") or {}
    for _, it in ipairs(self.targets) do
        local p = it.widget:GetPosition()
        if p then t[it.label] = { x = p.x, y = p.y } end
    end
    savePos(t)
    self.posText:SetString("Saved.")
end
function BP:Update()
    local it = self:Current()
    if not it then self.name:SetString("No HUD buttons found") return end
    self.name:SetString(string.format("%s (%d/%d) Step:%d", prettyName(it.label), self.index, #self.targets, STEPS[self.stepIndex]))
    local p = it.widget:GetPosition()
    if p then self.posText:SetString(string.format("Local: %.1f, %.1f", p.x, p.y)) end
end
function BP:OnDestroy()
    if rawget(_G, "MW_BP_SCREEN") == self then rawset(_G, "MW_BP_SCREEN", nil) end
    if BP._base.OnDestroy then BP._base.OnDestroy(self) end
end

TheFrontEnd:PushScreen(BP())
