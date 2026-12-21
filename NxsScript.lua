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
    field(C,"Chave raridade",function() return CFG.RarityKey end,function(v) if v~="" then CFG.RarityKey=v end end)
    field(C,"Raridades",
        function() return table.concat(CFG.Rarities,", ",2) end,
        function(v) local l=parse(v) table.insert(l,1,"Any") CFG.Rarities=l end)
    button(C,"Aprender Buy (chega no prompt)",function() learn("Buy") end)
    button(C,"Aprender Gift (chega no prompt)",function() learn("Gift") end)
    button(C,"Aprender Duel (chega no prompt)",function() learn("Duel") end)
    button(C,"Aprender chave de raridade",learnKey)
    button(C,"Detectar raridades do mapa",detectRarities)
    button(C,"Re-escanear prompts",function() rescan() status("buy "..#snap(prompts.Buy).." | gift "..#snap(prompts.Gift).." | duel "..#snap(prompts.Duel)) end)
    button(C,"Dump prompts proximos (F9)",dump)

    toggle(M,"Anti AFK","AntiAFK")
    toggle(M,"Anti Ragdoll","AntiRag")
    button(M,"Fechar NxsScript",function()
        alive=false for k,v in pairs(S) do if v==true then S[k]=false end end
        flyOff() gui:Destroy()
    end)
end

-- ===== loading screen =====
local function loading()
    local g=new("ScreenGui",{Name="NxsLoading",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=999},PARENT)
    local bgf=new("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(10,10,16),BorderSizePixel=0},g)
    new("TextLabel",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.40),Size=UDim2.fromOffset(400,50),
        BackgroundTransparency=1,Text="NxsScript",TextColor3=ACC,Font=Enum.Font.GothamBlack,TextSize=42},bgf)
    new("TextLabel",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.46),Size=UDim2.fromOffset(400,20),
        BackgroundTransparency=1,Text="Brainrot Laboratory",TextColor3=Color3.fromRGB(160,160,185),Font=Enum.Font.Gotham,TextSize=14},bgf)
    local track=new("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.55),Size=UDim2.fromOffset(260,6),
        BackgroundColor3=OFF,BorderSizePixel=0},bgf)
    corner(track,3)
    local fill=new("Frame",{Size=UDim2.fromScale(0,1),BackgroundColor3=ACC,BorderSizePixel=0},track)
    corner(fill,3)
    local lbl=new("TextLabel",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.59),Size=UDim2.fromOffset(300,18),
        BackgroundTransparency=1,Text="",TextColor3=WHITE,Font=Enum.Font.Gotham,TextSize=12},bgf)

    local steps={
        {"carregando config...",loadCfg},
        {"escaneando prompts...",rescan},
        {"montando menu...",buildUI},
        {"pronto",function() end},
    }
    for i,s in ipairs(steps) do
        lbl.Text=s[1]
        TS:Create(fill,TweenInfo.new(.3),{Size=UDim2.fromScale(i/#steps,1)}):Play()
        pcall(s[2])
        task.wait(.35)
    end
    TS:Create(bgf,TweenInfo.new(.4),{BackgroundTransparency=1}):Play()
    for _,d in ipairs(bgf:GetDescendants()) do
        if d:IsA("TextLabel") then TS:Create(d,TweenInfo.new(.4),{TextTransparency=1}):Play()
        elseif d:IsA("Frame") then TS:Create(d,TweenInfo.new(.4),{BackgroundTransparency=1}):Play() end
    end
    task.wait(.45) g:Destroy()
end

loading()