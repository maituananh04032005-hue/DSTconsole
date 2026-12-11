local Screen = require "widgets/screen"
local Widget = require "widgets/widget"
local Text = require "widgets/text"
local TextButton = require "widgets/textbutton"
local Image = require "widgets/image"

_G.MW_STATE = _G.MW_STATE or {
    active = {},
    btn_scale = 1.0,
    btn_side = "LEFT", -- LEFT hoặc RIGHT
}

-- DANH SÁCH MACRO CỦA BẠN (Thêm dòng mới tại đây)
local MACROS = {
    { id = "hp", name = "1. Thanh mau quai", file = "HPbar.lua", toggle = true },
}

-- Tạo nút nổi [ M ] trên HUD để mở nhanh menu bất cứ lúc nào
local function EnsureFloatingButton()
    if not ThePlayer or not ThePlayer.HUD or not ThePlayer.HUD.controls then return end
    local controls = ThePlayer.HUD.controls
    if controls._mw_float_btn then
        controls._mw_float_btn:Kill()
        controls._mw_float_btn = nil
    end

    local root = controls:AddChild(Widget("mw_float_root"))
    local W, H = TheSim:GetScreenSize()
    local k = controls:GetScale().x
    local w = controls:GetWorldPosition()

    local x_pos = (_G.MW_STATE.btn_side == "LEFT") and (-w.x / k + 65) or ((W - w.x) / k - 65)
    local y_pos = (H - w.y) / k - 150
    root:SetPosition(x_pos, y_pos, 0)
    root:SetScale(_G.MW_STATE.btn_scale)

    local bg = root:AddChild(Image("images/global.xml", "square.tex"))
    bg:SetSize(56, 42)
    bg:SetTint(0.15, 0.12, 0.08, 0.88)

    local border = root:AddChild(Image("images/global.xml", "square.tex"))
    border:SetSize(52, 38)
    border:SetTint(0.55, 0.42, 0.22, 0.35)

    local btn = root:AddChild(TextButton())
    btn:SetText("MENU")
    btn:SetTextSize(20)
    btn:SetColour(1, 0.85, 0.4, 1)
    btn:SetOnClick(function()
        if _G.MW_OpenMenu then _G.MW_OpenMenu() end
    end)

    controls._mw_float_btn = root
end

local MyMacroScreen = Class(Screen, function(self)
    Screen._ctor(self, "MyMacroScreen")

    local root = self:AddChild(Widget("root"))
    root:SetHAnchor(ANCHOR_MIDDLE)
    root:SetVAnchor(ANCHOR_MIDDLE)

    local row_h = 44
    local total_h = 155 + #MACROS * row_h

    -- Khung viền vàng đồng kiểu DST
    local frame = root:AddChild(Image("images/global.xml", "square.tex"))
    frame:SetSize(386, total_h + 6)
    frame:SetTint(0.55, 0.42, 0.22, 0.95)

    local bg = root:AddChild(Image("images/global.xml", "square.tex"))
    bg:SetSize(380, total_h)
    bg:SetTint(0.08, 0.07, 0.06, 0.94)

    -- Tiêu đề
    local title = root:AddChild(Text(TITLEFONT, 30, "DST CONSOLE MANAGER"))
    title:SetPosition(0, total_h / 2 - 28)
    title:SetColour(1, 0.82, 0.35, 1)

    -- Danh sách nút Macro
    for i, item in ipairs(MACROS) do
        local y = total_h / 2 - 70 - (i - 1) * row_h
        local row_bg = root:AddChild(Image("images/global.xml", "square.tex"))
        row_bg:SetSize(344, 36)
        row_bg:SetPosition(0, y)
        local is_on = _G.MW_STATE.active[item.id]
        row_bg:SetTint(is_on and 0.15 or 0.16, is_on and 0.35 or 0.15, is_on and 0.15 or 0.14, 0.9)

        local btn = root:AddChild(TextButton())
        local status_txt = is_on and " [ON]" or ""
        btn:SetText(item.name .. status_txt)
        btn:SetTextSize(24)
        btn:SetColour(is_on and 0.4 or 1, is_on and 1 or 0.95, is_on and 0.4 or 0.85, 1)
        btn:SetPosition(0, y)
        btn:SetOnClick(function()
            if item.req and not _G.MW_STATE.active[item.req] then
                btn:SetText("Can bat " .. item.req_name .. " truoc!")
                btn:SetColour(1, 0.7, 0.2, 1)
                return
            end
            if item.toggle then
                _G.MW_STATE.active[item.id] = true
            end
            MW_L(_G.MW_TB .. item.file)
            TheFrontEnd:PopScreen(self)
        end)
    end

    -- Thanh tùy chỉnh nút nổi (Cỡ nút & Vị trí góc)
    local custom_y = -total_h / 2 + 64
    local size_btn = root:AddChild(TextButton())
    local size_label = (_G.MW_STATE.btn_scale == 1.0 and "Co nut: Vua") or (_G.MW_STATE.btn_scale > 1.0 and "Co nut: To") or "Co nut: Nho"
    size_btn:SetText(size_label)
    size_btn:SetTextSize(21)
    size_btn:SetColour(0.6, 0.85, 1, 1)
    size_btn:SetPosition(-85, custom_y)
    size_btn:SetOnClick(function()
        if _G.MW_STATE.btn_scale == 1.0 then
            _G.MW_STATE.btn_scale = 1.3
        elseif _G.MW_STATE.btn_scale > 1.0 then
            _G.MW_STATE.btn_scale = 0.75
        else
            _G.MW_STATE.btn_scale = 1.0
        end
        EnsureFloatingButton()
        TheFrontEnd:PopScreen(self)
        _G.MW_OpenMenu()
    end)

    local side_btn = root:AddChild(TextButton())
    side_btn:SetText("Goc: " .. (_G.MW_STATE.btn_side == "LEFT" and "Trai" or "Phai"))
    side_btn:SetTextSize(21)
    side_btn:SetColour(0.6, 0.85, 1, 1)
    side_btn:SetPosition(85, custom_y)
    side_btn:SetOnClick(function()
        _G.MW_STATE.btn_side = (_G.MW_STATE.btn_side == "LEFT") and "RIGHT" or "LEFT"
        EnsureFloatingButton()
        TheFrontEnd:PopScreen(self)
        _G.MW_OpenMenu()
    end)

    -- Nút Đóng Menu
    local close_btn = root:AddChild(TextButton())
    close_btn:SetText("[ DONG MENU ]")
    close_btn:SetTextSize(23)
    close_btn:SetColour(1, 0.4, 0.4, 1)
    close_btn:SetPosition(0, -total_h / 2 + 24)
    close_btn:SetOnClick(function()
        TheFrontEnd:PopScreen(self)
    end)
end)

_G.MW_OpenMenu = function()
    TheFrontEnd:PushScreen(MyMacroScreen())
end

EnsureFloatingButton()
_G.MW_OpenMenu()
