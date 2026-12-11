local Screen = require "widgets/screen"
local Widget = require "widgets/widget"
local TextButton = require "widgets/textbutton"
local Image = require "widgets/image"

local MACROS = {
    { name = "1. Thanh mau quai", file = "HPbar.lua" },
}

local MyMacroScreen = Class(Screen, function(self)
    Screen._ctor(self, "MyMacroScreen")

    local root = self:AddChild(Widget("root"))
    root:SetHAnchor(ANCHOR_MIDDLE)
    root:SetVAnchor(ANCHOR_MIDDLE)

    local bg = root:AddChild(Image("images/global.xml", "square.tex"))
    bg:SetSize(320, 80 + #MACROS * 45)
    bg:SetTint(0, 0, 0, 0.85)

    for i, item in ipairs(MACROS) do
        local btn = root:AddChild(TextButton())
        btn:SetText(item.name)
        btn:SetTextSize(28)
        btn:SetPosition(0, ((#MACROS + 1) / 2 - i) * 45 + 15)
        btn:SetOnClick(function()
            MW_L(_G.MW_TB .. item.file)
            TheFrontEnd:PopScreen(self)
        end)
    end

    local close_btn = root:AddChild(TextButton())
    close_btn:SetText("[ Dong Menu ]")
    close_btn:SetTextSize(24)
    close_btn:SetColour(1, 0.4, 0.4, 1)
    close_btn:SetPosition(0, -((#MACROS + 1) / 2) * 45 - 10)
    close_btn:SetOnClick(function()
        TheFrontEnd:PopScreen(self)
    end)
end)

TheFrontEnd:PushScreen(MyMacroScreen())



