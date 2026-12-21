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
        Duel
