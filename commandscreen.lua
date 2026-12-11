local Screen = require "widgets/screen"
local Widget = require "widgets/widget"
local Text = require "widgets/text"
local TextButton = require "widgets/textbutton"
local Image = require "widgets/image"

-- Khởi tạo State an toàn với strict.lua
local ST = rawget(_G, "MW_STATE")
if not ST then
    ST = {
        active = {},
        filter = "ALL",
        page = 1,
        hp_w = 180,
        pos = {}, -- Lưu tọa độ { x, y } của từng widget theo id: "hp", "minimap", "menu_btn"
    }
    rawset(_G, "MW_STATE", ST)
end

-- DANH SÁCH MACRO CỦA BẠN (Sau này thêm macro mới chỉ cần thêm 1 dòng vào đây)
local MACROS = {
    { id = "hp", num = "1", name = "Boss & Mob Health Bar (host required)", file = "HPbar.lua", place_id = "hp", place_label = "HP Bar", place_w = 192, place_h = 46 },
}

-- Hàm tạo nút vàng chuẩn phong cách DST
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

-- Áp dụng tọa độ đã lưu lên các widget thực tế trong game
local function ApplyAllPositions()
    if not ThePlayer or not ThePlayer.HUD or not ThePlayer.HUD.controls then return end
    local c = ThePlayer.HUD.controls

    -- 1. Thanh máu HP Bar
    local BH = rawget(_G, "BH")
    if BH and BH.r and BH.r:IsValid() and ST.pos.hp then
        BH.r:SetPosition(ST.pos.hp.x, ST.pos.hp.y, 0)
    end

    -- 2. Minimap (nếu mod/macro minimap đang bật)
    local mm = c._mw_minimap or rawget(_G, "MW_MINIMAP")
    if mm and mm:IsValid() and ST.pos.minimap then
        mm:SetPosition(ST.pos.minimap.x, ST.pos.minimap.y, 0)
    end

    -- 3. Nút nổi mở nhanh Menu
    if c._mw_float_btn and c._mw_float_btn:IsValid() and ST.pos.menu_btn then
        c._mw_float_btn:SetPosition(ST.pos.menu_btn.x, ST.pos.menu_btn.y, 0)
    end
end

-- Tạo nút nổi [ M ] nhỏ gọn để mở lại Menu bất cứ lúc nào mà không cần mở Console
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

    local def_x = -w.x / k + 55
    local def_y = (H - w.y) / k - 155
    local px = (ST.pos.menu_btn and ST.pos.menu_btn.x) or def_x
    local py = (ST.pos.menu_btn and ST.pos.menu_btn.y) or def_y
    ST.pos.menu_btn = { x = px, y = py }
    root:SetPosition(px, py, 0)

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

-- MÀN HÌNH BUTTON PLACER (Kéo thả vị trí từng thành phần trên màn hình)
local ButtonPlacerScreen = Class(Screen, function(self)
    Screen._ctor(self, "ButtonPlacerScreen")

    local c = ThePlayer.HUD.controls
    local W, H = TheSim:GetScreenSize()
    local k = c:GetScale().x
    local w = c:GetWorldPosition()

    -- Danh sách các khung cho phép kéo thả vị trí
    local items = {
        { id = "hp", label = "HP Bar", w = ST.hp_w + 12, h = 44, def_x = (W / 2 - w.x) / k, def_y = (H - w.y) / k - 130, col = {0.8, 0.2, 0.2} },
        { id = "minimap", label = "Minimap", w = 150, h = 150, def_x = (W - w.x) / k - 130, def_y = (H - w.y) / k - 170, col = {0.2, 0.65, 0.85} },
        { id = "menu_btn", label = "MENU Btn", w = 64, h = 38, def_x = -w.x / k + 55, def_y = (H - w.y) / k - 155, col = {0.85, 0.68, 0.25} },
    }

    local root = self:AddChild(Widget("placer_root"))
    root:SetScale(k)
    root:SetPosition(w.x, w.y, 0)

    local dragging = nil
    local drag_off_x, drag_off_y = 0, 0

    for _, it in ipairs(items) do
        local cur = ST.pos[it.id] or { x = it.def_x, y = it.def_y }
        ST.pos[it.id] = { x = cur.x, y = cur.y }

        local box = root:AddChild(Widget("drag_" .. it.id))
        box:SetPosition(cur.x, cur.y, 0)

        local border = box:AddChild(Image("images/global.xml", "square.tex"))
        border:SetSize(it.w + 4, it.h + 4)
        border:SetTint(1, 0.85, 0.35, 1)

        local fill = box:AddChild(Image("images/global.xml", "square.tex"))
        fill:SetSize(it.w, it.h)
        fill:SetTint(it.col[1], it.col[2], it.col[3], 0.72)

        local lbl = box:AddChild(Text(NUMBERFONT, 20, it.label .. "\n(Keo tha)"))
        lbl:SetColour(1, 1, 1, 1)

        -- Bắt sự kiện chạm & kéo trên màn hình cảm ứng / chuột
        fill.OnMouseButton = function(_, button, down, x, y)
            if button == MOUSEBUTTON_LEFT then
                if down then
                    dragging = { box = box, id = it.id }
                    local pos = box:GetPosition()
                    drag_off_x = pos.x - (x - w.x) / k
                    drag_off_y = pos.y - (y - w.y) / k
                else
                    dragging = nil
                end
                return true
            end
        end
    end

    self.OnUpdate = function(_, dt)
        if dragging then
            local sx, sy = TheInput:GetScreenPosition():Get()
            local nx = (sx - w.x) / k + drag_off_x
            local ny = (sy - w.y) / k + drag_off_y
            dragging.box:SetPosition(nx, ny, 0)
            ST.pos[dragging.id] = { x = nx, y = ny }
        end
    end

    -- Thanh điều khiển ở giữa dưới màn hình
    local bar = self:AddChild(Widget("placer_bar"))
    bar:SetHAnchor(ANCHOR_MIDDLE)
    bar:SetVAnchor(ANCHOR_BOTTOM)
    bar:SetPosition(0, 65, 0)

    local bar_bg = bar:AddChild(Image("images/global.xml", "square.tex"))
    bar_bg:SetSize(420, 56)
    bar_bg:SetTint(0.08, 0.06, 0.04, 0.92)

    local reset_btn = MakeGoldButton(bar, "Reset Mac Dinh", 165, 36, 19, function()
        ST.pos = {}
        TheFrontEnd:PopScreen(self)
        TheFrontEnd:PushScreen(ButtonPlacerScreen())
    end)
    reset_btn:SetPosition(-100, 0, 0)

    local save_btn = MakeGoldButton(bar, "Save & Close", 165, 36, 19, function()
        ApplyAllPositions()
        TheFrontEnd:PopScreen(self)
        rawget(_G, "MW_OpenMenu")()
    end)
    save_btn:SetPosition(100, 0, 0)
end)

-- MÀN HÌNH CHÍNH (Giao diện starvedSteve's Macro Manager)
local MacroManagerScreen = Class(Screen, function(self)
    Screen._ctor(self, "MacroManagerScreen")

    local root = self:AddChild(Widget("root"))
    root:SetHAnchor(ANCHOR_MIDDLE)
    root:SetVAnchor(ANCHOR_MIDDLE)

    local W_BOX, H_BOX = 820, 460

    -- Khung viền nâu vàng đặc trưng của DST
    local outer = root:AddChild(Image("images/global.xml", "square.tex"))
    outer:SetSize(W_BOX + 8, H_BOX + 8)
    outer:SetTint(0.45, 0.34, 0.16, 1)

    local bg = root:AddChild(Image("images/global.xml", "square.tex"))
    bg:SetSize(W_BOX, H_BOX)
    bg:SetTint(0.11, 0.09, 0.07, 0.96)

    -- Header: Tiêu đề + Đường dẫn GitHub
    local title = root:AddChild(Text(TITLEFONT, 28, "My DST Macro Manager"))
    title:SetHAlign(ANCHOR_LEFT)
    title:SetPosition(-W_BOX / 2 + 165, H_BOX / 2 - 26, 0)
    title:SetColour(0.95, 0.88, 0.72, 1)

    local sub = root:AddChild(Text(BODYTEXTFONT, 15, "https://raw.githubusercontent.com/maituananh04032005-hue/DSTconsole/main/"))
    sub:SetHAlign(ANCHOR_LEFT)
    sub:SetPosition(-W_BOX / 2 + 235, H_BOX / 2 - 48, 0)
    sub:SetColour(0.65, 0.58, 0.45, 1)

    -- Các tab lọc: All / On / Off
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

    -- Nút Close ở góc trên bên phải
    local close_top = MakeGoldButton(root, "Close", 92, 32, 20, function()
        TheFrontEnd:PopScreen(self)
    end)
    close_top:SetPosition(W_BOX / 2 - 65, H_BOX / 2 - 28, 0)

    -- Đường kẻ ngang phân cách Header
    local line_top = root:AddChild(Image("images/global.xml", "square.tex"))
    line_top:SetSize(W_BOX - 30, 2)
    line_top:SetPosition(0, H_BOX / 2 - 64, 0)
    line_top:SetTint(0.45, 0.34, 0.16, 0.8)

    -- Lọc danh sách Macro theo Tab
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

    -- Hiển thị từng dòng Macro
    for idx = start_idx, end_idx do
        local item = filtered[idx]
        local row_i = idx - start_idx + 1
        local y = H_BOX / 2 - 96 - (row_i - 1) * 48
        local is_on = ST.active[item.id] == true

        local row_bg = root:AddChild(Image("images/global.xml", "square.tex"))
        row_bg:SetSize(W_BOX - 40, 40)
        row_bg:SetPosition(0, y, 0)
        row_bg:SetTint(0.16, 0.14, 0.11, 0.85)

        -- Tên Macro bên trái
        local name_txt = root:AddChild(Text(BODYTEXTFONT, 21, item.num .. "  " .. item.name))
        name_txt:SetHAlign(ANCHOR_LEFT)
        name_txt:SetPosition(-W_BOX / 2 + 230, y, 0)
        name_txt:SetColour(0.92, 0.88, 0.80, 1)

        -- Trạng thái ở giữa (enabled / not installed)
        local st_txt = root:AddChild(Text(BODYTEXTFONT, 19, is_on and "enabled" or "not installed"))
        st_txt:SetPosition(95, y, 0)
        if is_on then
            st_txt:SetColour(0.35, 0.90, 0.45, 1)
        else
            st_txt:SetColour(0.55, 0.55, 0.58, 1)
        end

        -- Cụm 3 nút vàng: Install/Disable | Run | Del
        local act_btn = MakeGoldButton(root, is_on and "Disable" or "Install", 94, 30, 18, function()
            if is_on then
                ST.active[item.id] = false
                if item.id == "hp" and ThePlayer._bhw then
                    ThePlayer._bhw:Hide()
                end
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
            ST.active[item.id] = false
            if item.id == "hp" and ThePlayer._bhw then
                ThePlayer._bhw:Kill()
                ThePlayer._bhw = nil
            end
            TheFrontEnd:PopScreen(self)
            rawget(_G, "MW_OpenMenu")()
        end, not is_on)
        del_btn:SetPosition(365, y, 0)
    end

    -- Đường kẻ ngang phân cách Footer
    local line_bot = root:AddChild(Image("images/global.xml", "square.tex"))
    line_bot:SetSize(W_BOX - 30, 2)
    line_bot:SetPosition(0, -H_BOX / 2 + 68, 0)
    line_bot:SetTint(0.45, 0.34, 0.16, 0.8)

    -- Thanh điều khiển dưới cùng: Up | Page | Down | Button Placer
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

    -- Nút Button Placer ở góc dưới bên phải
    local placer_btn = MakeGoldButton(root, "Button Placer", 145, 32, 19, function()
        TheFrontEnd:PopScreen(self)
        TheFrontEnd:PushScreen(ButtonPlacerScreen())
    end)
    placer_btn:SetPosition(W_BOX / 2 - 95, bot_y, 0)

    local hint = root:AddChild(Text(BODYTEXTFONT, 15, "Bam Button Placer de keo tha vi tri HP Bar, Minimap va nut MENU."))
    hint:SetPosition(0, -H_BOX / 2 + 14, 0)
    hint:SetColour(0.65, 0.60, 0.50, 1)
end)

rawset(_G, "MW_OpenMenu", function()
    TheFrontEnd:PushScreen(MacroManagerScreen())
end)

EnsureFloatingButton()
rawget(_G, "MW_OpenMenu")()
