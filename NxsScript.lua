-- NxsScript | Brainrot Laboratory
-- INSERT (ou botao N no mobile) abre/fecha. tudo configuravel pelo painel.
-- ban risk: roda em conta alt.

local Players = game:GetService("Players")
local RS      = game:GetService("RunService")
local UIS     = game:GetService("UserInputService")
local VU      = game:GetService("VirtualUser")
local WS      = game:GetService("Workspace")
local TS      = game:GetService("TweenService")
local HS      = game:GetService("HttpService")
local lp      = Players.LocalPlayer
local cam     = WS.CurrentCamera
local PARENT  = (gethui and gethui()) or game:GetService("CoreGui")

-- defaults (tudo editavel na aba CONFIG, nao precisa mexer aqui)
local CFG = {
    RarityKey = "Rarity",
    Rarities  = {"Any","Common","Rare","Epic","Legendary","Mythic","Brainrot God","Secret"},
    Kw = {
        Buy  = {"buy","comprar","purchase"},
        Gift = {"gift","presente","claim","collect","coletar"},
        Duel = {"duel","duelo","challenge","desafiar"},
    },
}
local S = {
    AutoBuy=false, AutoGift=false, AutoDuel=false, Cam=false,
    Rarity="Any", Name="",
    Follow=false, FollowName="", FollowDist=4,
    Fly=false, FlySpeed=60, InfJump=false, Noclip=false,
    AntiAFK=true, AntiRag=true,
}
local SAVE_KEYS = {"Rarity","Name","FollowName","FollowDist","FlySpeed","AntiAFK","AntiRag"}
local FILE = "NxsScript.json"

local alive = true
local statusLbl
local refs = {}
local function status(t) if statusLbl then statusLbl.Text=" "..t end end
local function refreshAll() for _,f in ipairs(refs) do f() end end

-- ===== helpers =====
local function hrp() local c=lp.Character return c and c:FindFirstChild("HumanoidRootPart") end
local function hum() local c=lp.Character return c and c:FindFirstChildOfClass("Humanoid") end
local function low(s) return tostring(s):lower() end
local function has(s,list) s=low(s) for _,k in ipairs(list) do if s:find(k,1,true) then return true end end return false end
local function snap(t) local a={} for k in pairs(t) do a[#a+1]=k end return a end
local function parse(s)
    local t={}
    for w in tostring(s):gmatch("[^,]+") do
        w=w:gsub("^%s+",""):gsub("%s+$","")
        if w~="" then t[#t+1]=w end
    end
    return t
end
local function loop(key,delay,fn)
    task.spawn(function()
        while alive do if S[key] then pcall(fn) end task.wait(delay) end
    end)
end

-- ===== config save/load =====
local function save()
    if not writefile then return end
    local d={S={},Kw=CFG.Kw,Rarities=CFG.Rarities,RarityKey=CFG.RarityKey}
    for _,k in ipairs(SAVE_KEYS) do d.S[k]=S[k] end
    pcall(function() writefile(FILE,HS:JSONEncode(d)) end)
end
local function loadCfg()
    if not (isfile and readfile and isfile(FILE)) then return end
    pcall(function()
        local d=HS:JSONDecode(readfile(FILE))
        for _,k in ipairs(SAVE_KEYS) do if d.S and d.S[k]~=nil then S[k]=d.S[k] end end
        if d.Kw then for k,v in pairs(d.Kw) do if CFG.Kw[k] then CFG.Kw[k]=v end end end
        if d.Rarities then CFG.Rarities=d.Rarities end
        if d.RarityKey then CFG.RarityKey=d.RarityKey end
    end)
end

-- ===== prompt registry =====
local prompts={Buy={},Gift={},Duel={}}
local hooked=setmetatable({},{__mode="k"})
local function classify(p)
    if not (p and p:IsA("ProximityPrompt")) then return end
    local txt=p.ActionText.." "..p.ObjectText.." "..p.Name
    for kind,list in pairs(CFG.Kw) do
        if has(txt,list) then
            prompts[kind][p]=true
            if not hooked[p] then
                hooked[p]=true
                p.AncestryChanged:Connect(function(_,par)
                    if not par then for _,t in pairs(prompts) do t[p]=nil end end
                end)
            end
            return
        end
    end
end
local function rescan()
    for _,t in pairs(prompts) do table.clear(t) end
    for _,d in ipairs(WS:GetDescendants()) do if d:IsA("ProximityPrompt") then classify(d) end end
end
WS.DescendantAdded:Connect(function(d) if d:IsA("ProximityPrompt") then task.delay(.3,classify,d) end end)

local function pos(p)
    local a=p.Parent
    if a and a:IsA("BasePart") then return a.Position end
    if a and a:IsA("Attachment") then return a.WorldPosition end
    local m=p:FindFirstAncestorOfClass("Model")
    return m and m:GetPivot().Position
end

-- ===== brainrot filter =====
local function rarityDirect(m)
    local a=m:GetAttribute(CFG.RarityKey) if a~=nil then return tostring(a) end
    local v=m:FindFirstChild(CFG.RarityKey,true)
    if v and v:IsA("ValueBase") then return tostring(v.Value) end
end
local function rarityOf(m)
    local r=rarityDirect(m) if r then return r end
    for _,d in ipairs(m:GetDescendants()) do
        if d:IsA("TextLabel") then
            for _,x in ipairs(CFG.Rarities) do
                if x~="Any" and low(d.Text)==low(x) then return x end
            end
        end
    end
end
local function wanted(p)
    local m=p:FindFirstAncestorOfClass("Model")
    if not m or m==lp.Character or Players:GetPlayerFromCharacter(m) then return false end
    if S.Name~="" and not low(m.Name):find(low(S.Name),1,true) then return false end
    if S.Rarity~="Any" then
        local r=rarityOf(m)
        if not r or low(r)~=low(S.Rarity) then return false end
    end
    return true,m
end
local function nearestBuy()
    local r=hrp() if not r then return end
    local bp,bm,bd
    for _,p in ipairs(snap(prompts.Buy)) do
        if p.Parent and p.Enabled then
            local ok,m=wanted(p)
            local pp=ok and pos(p)
            if pp then
                local d=(pp-r.Position).Magnitude
                if not bd or d<bd then bp,bm,bd=p,m,d end
            end
        end
    end
    return bp,bm
end

-- ===== use prompt (tp -> fire -> volta) =====
local busy=false
local function use(p)
    while busy do task.wait() end
    busy=true
    pcall(function()
        local r=hrp() local pp=pos(p)
        if not (r and pp and p.Parent) then return end
        local home=r.CFrame
        if (r.Position-pp).Magnitude > p.MaxActivationDistance*0.8 then
            r.CFrame=CFrame.new(pp+Vector3.new(0,3,0)) task.wait(.15)
        end
        local h=p.HoldDuration p.HoldDuration=0
        if fireproximityprompt then fireproximityprompt(p)
        else p:InputHoldBegin() task.wait() p:InputHoldEnd() end
        p.HoldDuration=h
        task.wait(.1)
        r.CFrame=home
    end)
    busy=false
end

-- ===== auto features =====
loop("AutoBuy",0.4,function() local p=nearestBuy() if p then use(p) end end)
loop("AutoGift",1,function()
    for _,p in ipairs(snap(prompts.Gift)) do if S.AutoGift and p.Parent and p.Enabled then use(p) end end
end)
loop("AutoDuel",1,function()
    for _,p in ipairs(snap(prompts.Duel)) do if S.AutoDuel and p.Parent and p.Enabled then use(p) end end
end)
loop("Cam",0.1,function()
    local _,m=nearestBuy()
    local part=m and (m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart",true))
    if part then cam.CameraSubject=part end
end)

-- ===== teleport / follow =====
local function findPlayer(n)
    n=low(n) if n=="" then return end
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=lp and (low(p.Name):find(n,1,true) or low(p.DisplayName):find(n,1,true)) then return p end
    end
end
local function tpPlayer()
    local t=findPlayer(S.FollowName)
    local tr=t and t.Character and t.Character:FindFirstChild("HumanoidRootPart")
    local r=hrp()
    if tr and r then r.CFrame=tr.CFrame*CFrame.new(0,0,S.FollowDist) else status("player nao achado") end
end
local function tpBrainrot()
    local p=nearestBuy() local pp=p and pos(p) local r=hrp()
    if pp and r then r.CFrame=CFrame.new(pp+Vector3.new(0,3,0)) else status("nenhum brainrot com esse filtro") end
end
loop("Follow",0.05,function()
    local t=findPlayer(S.FollowName)
    local tr=t and t.Character and t.Character:FindFirstChild("HumanoidRootPart")
    local r=hrp()
    if tr and r and (tr.Position-r.Position).Magnitude > S.FollowDist+2 then
        r.CFrame=tr.CFrame*CFrame.new(0,0,S.FollowDist) -- colado atras
    end
end)

-- ===== fly =====
local bv,bg
local function flyOff()
    if bv then bv:Destroy() bv=nil end
    if bg then bg:Destroy() bg=nil end
    local h=hum() if h then h.PlatformStand=false end
end
local function flyOn()
    flyOff()
    local r,h=hrp(),hum() if not (r and h) then return end
    bv=Instance.new("BodyVelocity") bv.MaxForce=Vector3.one*9e9 bv.Velocity=Vector3.zero bv.Parent=r
    bg=Instance.new("BodyGyro") bg.MaxTorque=Vector3.one*9e9 bg.P=9e4 bg.Parent=r
    h.PlatformStand=true
end
RS.RenderStepped:Connect(function()
    if not (S.Fly and bv and bv.Parent) then return end
    local cf,d=cam.CFrame,Vector3.zero
    if UIS:IsKeyDown(Enum.KeyCode.W) then d+=cf.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.S) then d-=cf.LookVector end
    if UIS:IsKeyDown(Enum.KeyCode.D) then d+=cf.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.A) then d-=cf.RightVector end
    if UIS:IsKeyDown(Enum.KeyCode.Space) then d+=Vector3.yAxis end
    if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then d-=Vector3.yAxis end
    bv.Velocity = d.Magnitude>0 and d.Unit*S.FlySpeed or Vector3.zero
    bg.CFrame=cf
end)
lp.CharacterAdded:Connect(function() task.wait(1) if S.Fly then flyOn() end end)

-- ===== noclip / infjump =====
RS.Stepped:Connect(function()
    if not S.Noclip then return end
    local c=lp.Character if not c then return end
    for _,d in ipairs(c:GetDescendants()) do if d:IsA("BasePart") then d.CanCollide=false end end
end)
UIS.JumpRequest:Connect(function()
    if S.InfJump then local h=hum() if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
end)

-- ===== anti afk / anti ragdoll =====
lp.Idled:Connect(function()
    if S.AntiAFK then VU:CaptureController() VU:ClickButton2(Vector2.new()) end
end)
loop("AntiRag",0.1,function()
    local c,h=lp.Character,hum() if not (c and h) then return end
    h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll,false)
    h:SetStateEnabled(Enum.HumanoidStateType.FallingDown,false)
    local st=h:GetState()
    if st==Enum.HumanoidStateType.Ragdoll or st==Enum.HumanoidStateType.FallingDown then
        h:ChangeState(Enum.HumanoidStateType.GettingUp)
    end
    if h.PlatformStand and not S.Fly then h.PlatformStand=false end
    for _,d in ipairs(c:GetDescendants()) do
        if d:IsA("BallSocketConstraint") then d:Destroy()
        elseif d:IsA("Motor6D") then d.Enabled=true end
    end
end)

-- ===== aprender config pelo jogo (sem editar codigo) =====
local function nearestPromptAny(maxd)
    local r=hrp() if not r then return end
    local bp,bd
    for _,d in ipairs(WS:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            local pp=pos(d)
            if pp then
                local dd=(pp-r.Position).Magnitude
                if dd<=maxd and (not bd or dd<bd) then bp,bd=d,dd end
            end
        end
    end
    return bp
end
local function learn(kind)
    local p=nearestPromptAny(25)
    if not p then status("chega perto do prompt (25 studs)") return end
    local t=low(p.ActionText) if t=="" then t=low(p.Name) end
    if not table.find(CFG.Kw[kind],t) then table.insert(CFG.Kw[kind],t) end
    rescan() refreshAll() save()
    status(kind..": +'"..t.."'")
end
local function learnKey()
    local p=nearestPromptAny(25) local m=p and p:FindFirstAncestorOfClass("Model")
    if not m then status("chega perto de um brainrot") return end
    local names={"rarit","raridade","tier","rank","grade"}
    for k in pairs(m:GetAttributes()) do
        if has(k,names) then CFG.RarityKey=k refreshAll() save() status("chave: "..k) return end
    end
    for _,d in ipairs(m:GetDescendants()) do
        if d:IsA("ValueBase") and has(d.Name,names) then
            CFG.RarityKey=d.Name refreshAll() save() status("chave: "..d.Name) return
        end
    end
    status("sem chave, usando texto da tela")
end
local function detectRarities()
    local n=0
    for _,p in ipairs(snap(prompts.Buy)) do
        local m=p:FindFirstAncestorOfClass("Model") local r=m and rarityDirect(m)
        if r and not table.find(CFG.Rarities,r) then table.insert(CFG.Rarities,r) n+=1 end
    end
    refreshAll() save() status(n.." raridades novas")
end
local function dump()
    local r=hrp() if not r then return end
    local list={}
    for _,d in ipairs(WS:GetDescendants()) do
        if d:IsA("ProximityPrompt") then
            local pp=pos(d) if pp then list[#list+1]={d,(pp-r.Position).Magnitude} end
        end
    end
    table.sort(list,function(a,b) return a[2]<b[2] end)
    for i=1,math.min(5,#list) do
        local p=list[i][1] local m=p:FindFirstAncestorOfClass("Model")
        print(("[Nxs] %s | action='%s' object='%s' | model=%s | %.1f studs")
            :format(p:GetFullName(),p.ActionText,p.ObjectText,m and m.Name or "-",list[i][2]))
        if m then for k,v in pairs(m:GetAttributes()) do print("   attr",k,v) end end
    end
    status("dump no F9")
end

-- ===== UI =====
local ACC,OFF,BG,BAR = Color3.fromRGB(150,90,255),Color3.fromRGB(38,38,52),Color3.fromRGB(18,18,24),Color3.fromRGB(28,28,38)
local WHITE=Color3.new(1,1,1)
local function new(cls,props,parent)
    local i=Instance.new(cls) for k,v in pairs(props) do i[k]=v end i.Parent=parent return i
end
local function corner(o,r) new("UICorner",{CornerRadius=UDim.new(0,r or 6)},o) end

local gui
local function buildUI()
    gui=new("ScreenGui",{Name="NxsScript",ResetOnSpawn=false},PARENT)
    local main=new("Frame",{Size=UDim2.fromOffset(320,410),Position=UDim2.fromOffset(60,80),BackgroundColor3=BG,BorderSizePixel=0},gui)
    corner(main,8)
    local title=new("TextLabel",{Size=UDim2.new(1,0,0,30),BackgroundColor3=BAR,BorderSizePixel=0,
        Text="  NxsScript  ·  Brainrot Laboratory",TextColor3=WHITE,Font=Enum.Font.GothamBold,
        TextSize=13,TextXAlignment=Enum.TextXAlignment.Left},main)
    corner(title,8)
    statusLbl=new("TextLabel",{Position=UDim2.new(0,0,1,-18),Size=UDim2.new(1,0,0,18),BackgroundTransparency=1,
        Text=" pronto",TextColor3=Color3.fromRGB(160,160,185),Font=Enum.Font.Gotham,TextSize=11,
        TextXAlignment=Enum.TextXAlignment.Left},main)

    do -- drag
        local dragging,start,orig
        title.InputBegan:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
                dragging,start,orig=true,i.Position,main.Position
            end
        end)
        UIS.InputChanged:Connect(function(i)
            if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then
                local d=i.Position-start
                main.Position=UDim2.new(orig.X.Scale,orig.X.Offset+d.X,orig.Y.Scale,orig.Y.Offset+d.Y)
            end
        end)
        UIS.InputEnded:Connect(function(i)
            if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then dragging=false end
        end)
    end
    UIS.InputBegan:Connect(function(i,gp)
        if not gp and i.KeyCode==Enum.KeyCode.Insert then main.Visible=not main.Visible end
    end)
    local fb=new("TextButton",{Position=UDim2.fromOffset(10,200),Size=UDim2.fromOffset(34,34),BackgroundColor3=ACC,
        Text="N",TextColor3=WHITE,Font=Enum.Font.GothamBlack,TextSize=16,BorderSizePixel=0},gui)
    corner(fb,17)
    fb.MouseButton1Click:Connect(function() main.Visible=not main.Visible end)

    local tabBar=new("Frame",{Position=UDim2.fromOffset(0,32),Size=UDim2.new(1,0,0,26),BackgroundTransparency=1},main)
    new("UIListLayout",{FillDirection=Enum.FillDirection.Horizontal},tabBar)
    local pages,tabBtns={},{}
    local function tab(name)
        local b=new("TextButton",{Size=UDim2.new(0.2,0,1,0),BackgroundColor3=OFF,BorderSizePixel=0,Text=name,
            TextColor3=WHITE,Font=Enum.Font.GothamBold,TextSize=10},tabBar)
        local pg=new("ScrollingFrame",{Position=UDim2.fromOffset(0,60),Size=UDim2.new(1,0,1,-80),BackgroundTransparency=1,
            BorderSizePixel=0,ScrollBarThickness=3,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,Visible=false},main)
        new("UIListLayout",{Padding=UDim.new(0,4),HorizontalAlignment=Enum.HorizontalAlignment.Center},pg)
        new("UIPadding",{PaddingTop=UDim.new(0,6)},pg)
        pages[#pages+1]=pg tabBtns[#tabBtns+1]=b
        b.MouseButton1Click:Connect(function()
            for i,p in ipairs(pages) do p.Visible=(p==pg) tabBtns[i].BackgroundColor3=(p==pg) and ACC or OFF end
        end)
        if #pages==1 then pg.Visible=true b.BackgroundColor3=ACC end
        return pg
    end
    local function base(pg,text)
        local b=new("TextButton",{Size=UDim2.new(1,-14,0,28),BackgroundColor3=OFF,BorderSizePixel=0,Text=text,
            TextColor3=WHITE,Font=Enum.Font.Gotham,TextSize=12,AutoButtonColor=false},pg)
        corner(b) return b
    end
    local function toggle(pg,text,key,cb)
        local b=base(pg,text)
        local function paint() b.BackgroundColor3=S[key] and ACC or OFF end
        b.MouseButton1Click:Connect(function() S[key]=not S[key] paint() save() if cb then task.spawn(cb,S[key]) end end)
        paint()
    end
    local function button(pg,text,fn) base(pg,text).MouseButton1Click:Connect(function() task.spawn(fn) end) end
    local function field(pg,label,get,set)
        local row=new("Frame",{Size=UDim2.new(1,-14,0,28),BackgroundColor3=OFF,BorderSizePixel=0},pg)
        corner(row)
        new("TextLabel",{Size=UDim2.new(0.42,0,1,0),BackgroundTransparency=1,Text=" "..label,TextColor3=WHITE,
            Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd},row)
        local t=new("TextBox",{Position=UDim2.new(0.42,0,0,3),Size=UDim2.new(0.58,-4,1,-6),BackgroundColor3=BAR,BorderSizePixel=0,
            Text=get(),TextColor3=WHITE,Font=Enum.Font.Gotham,TextSize=11,ClearTextOnFocus=false,TextTruncate=Enum.TextTruncate.AtEnd},row)
        corner(t,4)
        t.FocusLost:Connect(function() set(t.Text) t.Text=get() save() end)
        refs[#refs+1]=function() t.Text=get() end
    end
    local function strField(pg,label,key) field(pg,label,function() return tostring(S[key]) end,function(v) S[key]=v end) end
    local function numField(pg,label,key) field(pg,label,function() return tostring(S[key]) end,function(v) S[key]=tonumber(v) or S[key] end) end
    local function cycle(pg,label,key,getList)
        local b=base(pg,label..": "..tostring(S[key]))
        b.MouseButton1Click:Connect(function()
            local l=getList() local idx=table.find(l,S[key]) or 0
            S[key]=l[idx%#l+1] b.Text=label..": "..S[key] save()
        end)
        refs[#refs+1]=function() b.Text=label..": "..tostring(S[key]) end
    end

    local A=tab("AUTO") local T=tab("TP") local P=tab("PLAYER") local C=tab("CONFIG") local M=tab("MISC")

    toggle(A,"Auto Buy","AutoBuy")
    cycle(A,"Raridade","Rarity",function() return CFG.Rarities end)
    strField(A,"Nome Brainrot","Name")
    toggle(A,"Camera no Brainrot","Cam",function(on) if not on then local h=hum() if h then cam.CameraSubject=h end end end)
    toggle(A,"Auto Coletar Presente","AutoGift")
    toggle(A,"Auto Duel","AutoDuel")

    button(T,"TP -> Brainrot alvo",tpBrainrot)
    strField(T,"Nome do player","FollowName")
    button(T,"TP -> Player",tpPlayer)
    toggle(T,"Auto TP colado no Player","Follow")
    numField(T,"Distancia","FollowDist")

    toggle(P,"Fly (WASD / Space / Ctrl)","Fly",function(on) if on then flyOn() else flyOff() end end)
    numField(P,"Fly speed","FlySpeed")
    toggle(P,"Infinite Jump","InfJump")
    toggle(P,"Noclip","Noclip")

    for _,kind in ipairs({"Buy","Gift","Duel"}) do
        field(C,"Palavras "..kind,
            function() return table.concat(CFG.Kw[kind],", ") end,
            function(v) local l=parse(v) for i,w in ipairs(l) do l[i]=low(w) end CFG.Kw[kind]=l rescan() end)
    end
    field(C,"Chave raridade",function() return CFG.RarityKey end
