local Wd,Im=require("widgets/widget"),require("widgets/image")
local Tx=require("widgets/text")
local P=ThePlayer
local c=P.HUD.controls
if P._bhw then P._bhw:Kill() end

local W,H=TheSim:GetScreenSize()
local k=c:GetScale().x
local w=c:GetWorldPosition()
local B=300
local r=c:AddChild(Wd("bhp"))
r:SetPosition((W/2-w.x)/k,(H-w.y)/k-130,0)

local function M(a,b,R,G,Bl)
    local i=r:AddChild(Im("images/global.xml","square.tex"))
    i:SetSize(a,b)
    i:SetTint(R,G,Bl,1)
    return i
end

M(B+12,26,.55,.42,.22)
M(B+6,20,.05,.03,.03)
local tg=M(B,14,.95,.8,.15)
local fg=M(B,14,.8,.1,.1)
r:Hide()
P._bhw=r
BH={r=r,fg=fg,tg=tg,B=B,o=1,f=1}

local p=r:AddChild(Im("images/global.xml","square.tex"))
p:SetSize(130,24)
p:SetTint(.55,.42,.22,1)
p:SetPosition(0,-26,0)

local q=r:AddChild(Im("images/global.xml","square.tex"))
q:SetSize(124,18)
q:SetTint(.05,.03,.03,1)
q:SetPosition(0,-26,0)

BH.nm=r:AddChild(Tx(NUMBERFONT,30,""))
BH.nm:SetPosition(0,26,0)
BH.nu=r:AddChild(Tx(NUMBERFONT,22,""))
BH.nu:SetPosition(0,-26,0)
BH.dm=r:AddChild(Tx(NUMBERFONT,26,""))
BH.dm:SetColour(1,.5,.1,1)
BH.dm:Hide()

BH.up=function(n,a,b)
    local S=BH
    if b<=0 then S.r:Hide() S.l=nil return end
    if S.n~=n then S.n=n S.l=nil end
    local f=math.max(0,math.min(1,a/b))
    local B=S.B
    S.r:Show()
    S.fg:SetSize(math.max(1,B*f),14)
    S.fg:SetPosition(-B/2+B*f/2,0,0)
    if S.l and a<S.l then
        S.dm:SetString("-"..(S.l-a))
        S.dm:SetPosition(-B/2+B*f,34,0)
        S.dm:Show()
        S.dm.inst:DoTaskInTime(1,function() S.dm:Hide() end)
        if S.t then S.t:Cancel() end
        S.t=S.r.inst:DoTaskInTime(.7,function()
            S.o=S.f
            S.tg:SetSize(math.max(1,B*S.o),14)
            S.tg:SetPosition(-B/2+B*S.o/2,0,0)
        end)
    else
        S.o=f
    end
    S.f=f
    S.l=a
    local o=math.max(S.o,f)
    S.tg:SetSize(math.max(1,B*o),14)
    S.tg:SetPosition(-B/2+B*o/2,0,0)
    S.nm:SetString(n)
    S.nu:SetString(a.." / "..b)
end

if P._bht then P._bht:Cancel() end
local last_s=""
P._bht=P:DoPeriodicTask(0.1,function()
    local f=nil
    local ok,tags=pcall(function() return P:GetDebugString() end)
    if ok and type(tags)=="string" then f=tags:match("(BHP|[^%s%]]+)") end
    if f and f~=last_s then
        last_s=f
        local n,a,b=f:match("BHP|(.-)|(%d+)|(%d+)")
        if n and BH and BH.up then pcall(BH.up,n:gsub("_"," "),tonumber(a),tonumber(b)) end
    end
end)

local rem=[[local p=ThePlayer if p._bhp then p._bhp:Cancel() p._bhp=nil end local last,last_tar,hide_t="",nil,0 p._bhp=p:DoPeriodicTask(0.1,function() local target=nil if p.replica and p.replica.combat then target=p.replica.combat:GetTarget() end if target and target:IsValid() and target.components.health and not target.components.health:IsDead() then last_tar=target hide_t=GetTime()+4.0 end local s="BHP|0|0|0" if last_tar and last_tar:IsValid() and last_tar.components.health and not last_tar.components.health:IsDead() and GetTime()<hide_t then local h=last_tar.components.health local nm=(last_tar:GetDisplayName():gsub("|"," "):gsub("%s+","_")) s=string.format("BHP|%s|%d|%d",nm,math.floor(h.currenthealth+.5),math.floor(h.maxhealth+.5)) end if s~=last then if last~="" then p:RemoveTag(last) end last=s p:AddTag(s) end end)]]
local x,_,z=TheSim:ProjectScreenPos(TheSim:GetPosition())
TheNet:SendRemoteExecute(rem,x,z)
