local Screen = require "widgets/screen"
local Widget = require "widgets/widget"
local Text = require "widgets/text"
local TextButton = require "widgets/textbutton"
local Image = require "widgets/image"

local ST = rawget(_G, "MW_STATE")
if not ST then
    ST = {
        active = {},
        filter = "ALL",
        page = 1,
        step = 25,
        cfg = {},
    }
    rawset(_G, "MW_STATE", ST)
end

local MACROS = {
    { id = "hp", num = "1", name = "Boss & Mob Health Bar (host required)", file = "HPbar.lua" },
    { id = "rot", num = "2", name = "Camera Rotation Buttons", file = "rotation.lua" },
}

local function MakeGoldButton(parent, label, w, h, text_size, on_click, disabled)
    local holder = parent:AddChild(Widget("gold_btn"))
    local border = holder:AddChild(Image("images/global.xml", "square.tex"))
    border:SetSize(w + 4, h + 4)
    border:SetTint(disabled and 0.25 or 0.45, disabled and 0.22 or 0.35, disabled and 0.18 or 0.15, 1)

    local bg = holder:AddChild(Image("images/global.xml", "square.tex"))
    bg:SetSize(w, h)
    if disabled then
        bg:SetTint(0.22, 0.22, 0.24, 0.9)
    else
        bg:SetTint(0.92, 0.80, 0.45, 1)
    end

    local btn = holder:AddChild(TextButton())
    btn:SetText(label)
    btn:SetTextSize(text_size or 20)
    if disabled then
        btn:SetColour(0.45, 0.45, 0.48, 1)
    else
        btn:SetColour(0.12, 0.08, 0.04, 1)
        btn:SetOverColour(0.35, 0.15, 0.02, 1)
        btn:SetOnClick(on_click)
    end
    return holder
end

local function ScanHUDTargets()
    local list = {}
    if not ThePlayer or not ThePlayer.HUD or not ThePlayer.HUD.controls then return list end
    local c = ThePlayer.HUD.controls

    local BH = rawget(_G, "BH")
    if BH and BH.r and BH.r:IsValid() then
        table.insert(list, { id = "hp", label = "HP Bar", widget = BH.r, def_scale = 1.0 })
    end

    if ThePlayer._rot then
        for idx, b in ipairs(ThePlayer._rot) do
            if b and b:IsValid() then
                local id = b._rot_id or ("rot_" .. idx)
                local lbl = (id == "rot_l") and "Rotate Left" or "Rotate Right"
                table.insert(list, { id = id, label = lbl, widget = b, def_scale = 1.1 })
            end
        end
    end

    if c._mw_float_btn and c._mw_float_btn:IsValid() then
        table.insert(list, { id = "menu_btn", label = "MENU Button", widget = c._mw_float_btn, def_scale = 1.0 })
    end

    return list
end

local function ApplyWidgetConfig(item)
    if not item or not item.widget or not item.widget:IsValid() then return end
    local saved = ST.cfg[item.id]
    if not saved then
        local p = item.widget:GetPosition()
        local s = item.widget:GetScale().x
        saved = { x = math.floor(p.x + 0.5), y = math.floor(p.y + 0.5), scale = s > 0 and s or (item.def_scale or 1.0) }
        ST.cfg[item.id] = saved
    end
    item.widget:SetPosition(saved.x, saved.y, 0)
    item.widget:SetScale(saved.scale)
end

local function ApplyAllConfigs()
    local targets = ScanHUDTargets()
    for _, it in ipairs(targets) do
        ApplyWidgetConfig(it)
    end
end

local function EnsureFloatingButton()
    if not ThePlayer or not ThePlayer.HUD or not ThePlayer.HUD.controls then return end
    local c = ThePlayer.HUD.controls
    if c._mw_float_btn then
        c._mw_float_btn:Kill()
        c._mw_float_btn = nil
    end

    local root = c:AddChild(Widget("mw_float_root"))
    local W, H = TheSim:GetScreenSize()
    local k = c:GetScale().x
    local w = c:GetWorldPosition()

    local saved = ST.cfg.menu_btn
    if saved then
        root:SetPosition(saved.x, saved.y, 0)
        root:SetScale(saved.scale)
    else
        root:SetPosition(-w.x / k + 55, (H - w.y) / k - 155, 0)
    end

    local border = root:AddChild(Image("images/global.xml", "square.tex"))
    border:SetSize(54, 34)
    border:SetTint(0.55, 0.42, 0.22, 0.95)

    local bg = root:AddChild(Image("images/global.xml", "square.tex"))
    bg:SetSize(50, 30)
    bg:SetTint(0.12, 0.10, 0.08, 0.9)

    local btn = root:AddChild(TextButton())
    btn:SetText("MENU")
    btn:SetTextSize(18)
    btn:SetColour(0.95, 0.82, 0.45, 1)
    btn:SetOnClick(function()
        local open_fn = rawget(_G, "MW_OpenMenu")
        if open_fn then open_fn() end
    end)

    c._mw_float_btn = root
end

local ButtonPlacerScreen = Class(Screen, function(self)
    Screen._ctor(self, "ButtonPlacerScreen")

    local targets = ScanHUDTargets()
    local sel_idx = 1
    local backup_cfg = {}
    for _, it in ipairs(targets) do
        ApplyWidgetConfig(it)
        local c = ST.cfg[it.id]
        backup_cfg[it.id] = { x = c.x, y = c.y, scale = c.scale }
        if it.id == "hp" and it.widget then it.widget:Show() end
    end

    local root = self:AddChild(Widget("placer_root"))
    root:SetHAnchor(ANCHOR_MIDDLE)
    root:SetVAnchor(ANCHOR_MIDDLE)

    local W_P, H_P = 460, 340

    local bg = root:AddChild(Image("images/global.xml", "square.tex"))
    bg:SetSize(W_P, H_P)
    bg:SetTint(0.06, 0.06, 0.06, 0.72)

    local top_bar = root:AddChild(Image("images/global.xml", "square.tex"))
    top_bar:SetSize(W_P, 34)
    top_bar:SetPosition(0, H_P / 2 - 17, 0)
    top_bar:SetTint(0.05, 0.05, 0.05, 0.9)

    local header = root:AddChild(Text(TITLEFONT, 20, "BUTTON PLACER - DRAG HERE"))
    header:SetPosition(0, H_P / 2 - 17, 0)
    header:SetColour(0.95, 0.92, 0.85, 1)

    local cur_lbl = root:AddChild(Text(BODYTEXTFONT, 19, "No HUD buttons found"))
    cur_lbl:SetPosition(0, H_P / 2 - 54, 0)
    cur_lbl:SetColour(1, 0.9, 0.65, 1)

    local step_lbl = root:AddChild(Text(BODYTEXTFONT, 18, "Step: " .. ST.step .. " px"))
    step_lbl:SetPosition(0, H_P / 2 - 92, 0)
    step_lbl:SetColour(0.9, 0.9, 0.9, 1)

    local track = root:AddChild(Image("images/global.xml", "square.tex"))
    track:SetSize(4, 150)
    track:SetPosition(175, -10, 0)
    track:SetTint(0.15, 0.15, 0.15, 0.9)

    local size_txt = root:AddChild(Text(BODYTEXTFONT, 15, "S\nI\nZ\nE"))
    size_txt:SetPosition(150, -10, 0)
    size_txt:SetColour(0.85, 0.85, 0.85, 1)

    local knob = root:AddChild(Image("images/global.xml", "square.tex"))
    knob:SetSize(22, 4)
    knob:SetPosition(175, -10, 0)
    knob:SetTint(1, 0.9, 0.6, 1)

    local scale_btn_holder = root:AddChild(Widget("scale_val"))
    scale_btn_holder:SetPosition(175, -102, 0)
    local scale_bg = scale_btn_holder:AddChild(Image("images/global.xml", "square.tex"))
    scale_bg:SetSize(46, 22)
    scale_bg:SetTint(0.92, 0.80, 0.45, 1)
    local scale_btn = scale_btn_holder:AddChild(TextButton())
    scale_btn:SetText("1.0x")
    scale_btn:SetTextSize(15)
    scale_btn:SetColour(0.1, 0.08, 0.04, 1)

    local function RefreshUI()
        step_lbl:SetString("Step: " .. ST.step .. " px")
        if #targets == 0 then
            cur_lbl:SetString("No HUD buttons found")
            scale_btn:SetText("1.0x")
            knob:SetPosition(175, -10, 0)
            return
        end
        if sel_idx > #targets then sel_idx = 1 end
        if sel_idx < 1 then sel_idx = #targets end
        local it = targets[sel_idx]
        local c = ST.cfg[it.id]
        cur_lbl:SetString(it.label .. " (" .. sel_idx .. "/" .. #targets .. ")")
        scale_btn:SetText(string.format("%.1fx", c.scale))
        local ratio = math.max(0, math.min(1, (c.scale - 0.5) / 1.3))
        knob:SetPosition(175, -75 + ratio * 130, 0)
    end

    local function Nudge(dx, dy)
        if #targets == 0 then return end
        local it = targets[sel_idx]
        local c = ST.cfg[it.id]
        c.x = c.x + dx * ST.step
        c.y = c.y + dy * ST.step
        ApplyWidgetConfig(it)
    end

    local prev_btn = MakeGoldButton(root, "<", 34, 26, 18, function()
        sel_idx = sel_idx - 1
        RefreshUI()
    end)
    prev_btn:SetPosition(-135, H_P / 2 - 54, 0)

    local next_btn = MakeGoldButton(root, ">", 34, 26, 18, function()
        sel_idx = sel_idx + 1
        RefreshUI()
    end)
    next_btn:SetPosition(135, H_P / 2 - 54, 0)

    local step_m = MakeGoldButton(root, "-", 38, 24, 18, function()
        local steps = { 5, 10, 25, 50, 100 }
        for i, v in ipairs(steps) do
            if v == ST.step and i > 1 then ST.step = steps[i - 1] break end
        end
        RefreshUI()
    end)
    step_m:SetPosition(-115, H_P / 2 - 92, 0)

    local step_p = MakeGoldButton(root, "+", 38, 24, 18, function()
        local steps = { 5, 10, 25, 50, 100 }
        for i, v in ipairs(steps) do
            if v == ST.step and i < #steps then ST.step = steps[i + 1] break end
        end
        RefreshUI()
    end)
    step_p:SetPosition(115, H_P / 2 - 92, 0)

    local up_b = MakeGoldButton(root, "^", 46, 30, 18, function() Nudge(0, 1) end)
    up_b:SetPosition(0, 28, 0)

    local dn_b = MakeGoldButton(root, "v", 46, 30, 18, function() Nudge(0, -1) end)
    dn_b:SetPosition(0, -56, 0)

    local lt_b = MakeGoldButton(root, "<", 46, 30, 18, function() Nudge(-1, 0) end)
    lt_b:SetPosition(-58, -14, 0)

    local rt_b = MakeGoldButton(root, ">", 46, 30, 18, function() Nudge(1, 0) end)
    rt_b:SetPosition(58, -14, 0)

    scale_btn:SetOnClick(function()
        if #targets == 0 then return end
        local it = targets[sel_idx]
        local c = ST.cfg[it.id]
        c.scale = c.scale + 0.1
        if c.scale > 1.8 then c.scale = 0.6 end
        ApplyWidgetConfig(it)
        RefreshUI()
    end)

    local dragging = false
    local last_mx, last_my = 0, 0
    bg.OnMouseButton = function(_, button, down, x, y)
        if button == MOUSEBUTTON_LEFT then
            dragging = down
            last_mx, last_my = x, y
            return true
        end
    end
    self.OnUpdate = function(_, dt)
        if dragging and #targets > 0 then
            local sx, sy = TheInput:GetScreenPosition():Get()
            local dx, dy = sx - last_mx, sy - last_my
            if dx ~= 0 or dy ~= 0 then
                local k = ThePlayer.HUD.controls:GetScale().x
                local it = targets[sel_idx]
                local c = ST.cfg[it.id]
                c.x = c.x + dx / k
                c.y = c.y + dy / k
                ApplyWidgetConfig(it)
                last_mx, last_my = sx, sy
            end
        end
    end

    local sub_hint = root:AddChild(Text(BODYTEXTFONT, 14, "Run button commands first, then Rescan."))
    sub_hint:SetPosition(0, -125, 0)
    sub_hint:SetColour(0.75, 0.72, 0.65, 1)

    local r1_y = -H_P / 2 - 22
    local r2_y = -H_P / 2 - 58

    local reset_btn = MakeGoldButton(root, "Reset", 95, 28, 17, function()
        ST.cfg = {}
        EnsureFloatingButton()
        targets = ScanHUDTargets()
        for _, it in ipairs(targets) do
            local W, H = TheSim:GetScreenSize()
            local k = ThePlayer.HUD.controls:GetScale().x
            local w = ThePlayer.HUD.controls:GetWorldPosition()
            if it.id == "hp" then
                ST.cfg.hp = { x = (W / 2 - w.x) / k, y = (H - w.y) / k - 130, scale = 1.0 }
            elseif it.id == "rot_l" then
                ST.cfg.rot_l = { x = (W - 0.2519 * H - w.x) / k, y = (0.0963 * H - w.y) / k, scale = 1.1 }
            elseif it.id == "rot_r" then
                ST.cfg.rot_r = { x = (W - 0.1454 * H - w.x) / k, y = (0.0963 * H - w.y) / k, scale = 1.1 }
            end
            ApplyWidgetConfig(it)
        end
        RefreshUI()
    end)
    reset_btn:SetPosition(-135, r1_y, 0)

    local save_btn = MakeGoldButton(root, "Save", 95, 28, 17, function()
        ApplyAllConfigs()
        TheFrontEnd:PopScreen(self)
        rawget(_G, "MW_OpenMenu")()
    end)
    save_btn:SetPosition(0, r1_y, 0)

    local close_btn = MakeGoldButton(root, "Close", 95, 28, 17, function()
        for id, old in pairs(backup_cfg) do
            ST.cfg[id] = { x = old.x, y = old.y, scale = old.scale }
        end
        ApplyAllConfigs()
        TheFrontEnd:PopScreen(self)
        rawget(_G, "MW_OpenMenu")()
    end)
    close_btn:SetPosition(135, r1_y, 0)

    local rescan_btn = MakeGoldButton(root, "Rescan", 105, 28, 17, function()
        targets = ScanHUDTargets()
        for _, it in ipairs(targets) do ApplyWidgetConfig(it) end
        RefreshUI()
    end)
    rescan_btn:SetPosition(70, r2_y, 0)

    local apply_btn = MakeGoldButton(root, "Apply all", 105, 28, 17, function()
        ApplyAllConfigs()
    end)
    apply_btn:SetPosition(0, r2_y - 34, 0)

    RefreshUI()
end)

local function DisableMacro(id)
    ST.active[id] = false
    if id == "hp" and ThePlayer._bhw then
        ThePlayer._bhw:Hide()
    elseif id == "rot" then
        if ThePlayer._rt then ThePlayer._rt:Cancel() ThePlayer._rt = nil end
        for _, v in ipairs(ThePlayer._rot or {}) do
            if v and v:IsValid() then v:Kill() end
        end
        ThePlayer._rot = {}
    end
end

local MacroManagerScreen = Class(Screen, function(self)
    Screen._ctor(self, "MacroManagerScreen")

    local root = self:AddChild(Widget("root"))
    root:SetHAnchor(ANCHOR_MIDDLE)
    root:SetVAnchor(ANCHOR_MIDDLE)

    local W_BOX, H_BOX = 820, 460

    local outer = root:AddChild(Image("images/global.xml", "square.tex"))
    outer:SetSize(W_BOX + 8, H_BOX + 8)
    outer:SetTint(0.45, 0.34, 0.16, 1)

    local bg = root:AddChild(Image("images/global.xml", "square.tex"))
    bg:SetSize(W_BOX, H_BOX)
    bg:SetTint(0.11, 0.09, 0.07, 0.96)

    local title = root:AddChild(Text(TITLEFONT, 28, "My DST Macro Manager"))
    title:SetHAlign(ANCHOR_LEFT)
    title:SetPosition(-W_BOX / 2 + 165, H_BOX / 2 - 26, 0)
    title:SetColour(0.95, 0.88, 0.72, 1)

    local sub = root:AddChild(Text(BODYTEXTFONT, 15, "https://raw.githubusercontent.com/maituananh04032005-hue/DSTconsole/main/"))
    sub:SetHAlign(ANCHOR_LEFT)
    sub:SetPosition(-W_BOX / 2 + 235, H_BOX / 2 - 48, 0)
    sub:SetColour(0.65, 0.58, 0.45, 1)

    local tabs = {
        { key = "ALL", label = "All", x = -70 },
        { key = "ON", label = "On", x = -15 },
        { key = "OFF", label = "Off", x = 40 },
    }
    for _, t in ipairs(tabs) do
        local is_cur = (ST.filter == t.key)
        local tb = root:AddChild(Widget("tab_" .. t.key))
        tb:SetPosition(t.x, H_BOX / 2 - 28, 0)
        local tbg = tb:AddChild(Image("images/global.xml", "square.tex"))
        tbg:SetSize(46, 24)
        tbg:SetTint(is_cur and 0.65 or 0.25, is_cur and 0.50 or 0.20, is_cur and 0.25 or 0.14, 1)
        local tbtn = tb:AddChild(TextButton())
        tbtn:SetText(t.label)
        tbtn:SetTextSize(17)
        tbtn:SetColour(1, 0.9, 0.7, 1)
        tbtn:SetOnClick(function()
            ST.filter = t.key
            ST.page = 1
            TheFrontEnd:PopScreen(self)
            rawget(_G, "MW_OpenMenu")()
        end)
    end

    local close_top = MakeGoldButton(root, "Close", 92, 32, 20, function()
        TheFrontEnd:PopScreen(self)
    end)
    close_top:SetPosition(W_BOX / 2 - 65, H_BOX / 2 - 28, 0)

    local line_top = root:AddChild(Image("images/global.xml", "square.tex"))
    line_top:SetSize(W_BOX - 30, 2)
    line_top:SetPosition(0, H_BOX / 2 - 64, 0)
    line_top:SetTint(0.45, 0.34, 0.16, 0.8)

    local filtered = {}
    for _, m in ipairs(MACROS) do
        local is_on = ST.active[m.id] == true
        if ST.filter == "ALL" or (ST.filter == "ON" and is_on) or (ST.filter == "OFF" and not is_on) then
            table.insert(filtered, m)
        end
    end

    local per_page = 6
    local max_page = math.max(1, math.ceil(#filtered / per_page))
    if ST.page > max_page then ST.page = max_page end
    local start_idx = (ST.page - 1) * per_page + 1
    local end_idx = math.min(#filtered, start_idx + per_page - 1)

    for idx = start_idx, end_idx do
        local item = filtered[idx]
        local row_i = idx - start_idx + 1
        local y = H_BOX / 2 - 96 - (row_i - 1) * 48
        local is_on = ST.active[item.id] == true

        local row_bg = root:AddChild(Image("images/global.xml", "square.tex"))
        row_bg:SetSize(W_BOX - 40, 40)
        row_bg:SetPosition(0, y, 0)
        row_bg:SetTint(0.16, 0.14, 0.11, 0.85)

        local name_txt = root:AddChild(Text(BODYTEXTFONT, 21, item.num .. "  " .. item.name))
        name_txt:SetHAlign(ANCHOR_LEFT)
        name_txt:SetPosition(-W_BOX / 2 + 230, y, 0)
        name_txt:SetColour(0.92, 0.88, 0.80, 1)

        local st_txt = root:AddChild(Text(BODYTEXTFONT, 19, is_on and "enabled" or "not installed"))
        st_txt:SetPosition(95, y, 0)
        if is_on then
            st_txt:SetColour(0.35, 0.90, 0.45, 1)
        else
            st_txt:SetColour(0.55, 0.55, 0.58, 1)
        end

        local act_btn = MakeGoldButton(root, is_on and "Disable" or "Install", 94, 30, 18, function()
            if is_on then
                DisableMacro(item.id)
            else
                ST.active[item.id] = true
                MW_L(_G.MW_TB .. item.file)
            end
            TheFrontEnd:PopScreen(self)
            rawget(_G, "MW_OpenMenu")()
        end)
        act_btn:SetPosition(215, y, 0)

        local run_btn = MakeGoldButton(root, "Run", 62, 30, 18, function()
            ST.active[item.id] = true
            MW_L(_G.MW_TB .. item.file)
            TheFrontEnd:PopScreen(self)
        end)
        run_btn:SetPosition(300, y, 0)

        local del_btn = MakeGoldButton(root, "Del", 54, 30, 18, function()
            DisableMacro(item.id)
            if item.id == "hp" and ThePlayer._bhw then
                ThePlayer._bhw:Kill()
                ThePlayer._bhw = nil
            end
            TheFrontEnd:PopScreen(self)
            rawget(_G, "MW_OpenMenu")()
        end, not is_on)
        del_btn:SetPosition(365, y, 0)
    end

    local line_bot = root:AddChild(Image("images/global.xml", "square.tex"))
    line_bot:SetSize(W_BOX - 30, 2)
    line_bot:SetPosition(0, -H_BOX / 2 + 68, 0)
    line_bot:SetTint(0.45, 0.34, 0.16, 0.8)

    local bot_y = -H_BOX / 2 + 40

    local up_btn = MakeGoldButton(root, "Up", 90, 32, 19, function()
        if ST.page > 1 then
            ST.page = ST.page - 1
            TheFrontEnd:PopScreen(self)
            rawget(_G, "MW_OpenMenu")()
        end
    end, ST.page <= 1)
    up_btn:SetPosition(-135, bot_y, 0)

    local page_lbl = root:AddChild(Text(BODYTEXTFONT, 19, (#filtered == 0 and "0-0 of 0" or (start_idx .. "-" .. end_idx .. " of " .. #filtered))))
    page_lbl:SetPosition(0, bot_y, 0)
    page_lbl:SetColour(0.85, 0.80, 0.70, 1)

    local down_btn = MakeGoldButton(root, "Down", 90, 32, 19, function()
        if ST.page < max_page then
            ST.page = ST.page + 1
            TheFrontEnd:PopScreen(self)
            rawget(_G, "MW_OpenMenu")()
        end
    end, ST.page >= max_page)
    down_btn:SetPosition(135, bot_y, 0)

    local placer_btn = MakeGoldButton(root, "Button Placer", 145, 32, 19, function()
        TheFrontEnd:PopScreen(self)
        TheFrontEnd:PushScreen(ButtonPlacerScreen())
    end)
    placer_btn:SetPosition(W_BOX / 2 - 95, bot_y, 0)

    local hint = root:AddChild(Text(BODYTEXTFONT, 15, "Bat macro truoc (Install/Run), sau do bam Button Placer de chinh vi tri & kich thuoc."))
    hint:SetPosition(0, -H_BOX / 2 + 14, 0)
    hint:SetColour(0.65, 0.60, 0.50, 1)
end)

rawset(_G, "MW_OpenMenu", function()
    TheFrontEnd:PushScreen(MacroManagerScreen())
end)

EnsureFloatingButton()
rawget(_G, "MW_OpenMenu")()
