--[[
    Steam Animated Avatars, adapted from Workshop item 3626277245 for the bhop UI.
    https://github.com/WilliamVenner/gmod-animated-avatars

MIT License

Copyright (c) 2025 William Venner

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

local developer = GetConVar("developer")
local enabled = GetConVar("cl_animated_avatars") or CreateClientConVar("cl_animated_avatars", "1", true, false, "Show animated Steam avatars", 0, 1)
local path = "data_static/animated_avatars/"
local profiles, materials, pending = {}, {}, {}
local converter, vmtSrc, wasmHtml
local floor, RealTime = math.floor, RealTime

concommand.Add("bhop_avatar_status", function()
    local panel = vgui.GetControlTable("BhopAnimatedAvatar") and "Bhop" or "Static"
    print("[Avatars] Enabled", enabled:GetBool(), "Panel", panel)
    print("[Avatars] VMT", file.Exists(path .. "animated_avatarimage.vmt.txt", "GAME"),
        "WASM", file.Exists(path .. "wasm_gif_to_vtf.wasm.dat", "GAME"),
        "JS", file.Exists(path .. "wasm_gif_to_vtf.js.txt", "GAME"),
        "HTML", file.Exists(path .. "wasm_gif_to_vtf.html.txt", "GAME"))
    print("[Avatars] Profiles", table.Count(profiles), "Ready", table.Count(materials), "Pending", table.Count(pending))

    local client = LocalPlayer()
    local avatar = IsValid(client) and materials[profiles[client:SteamID64()]]
    if avatar then
        print("[Avatars] Your avatar frame", avatar.frame, "of", avatar.frames, "FPS", avatar.rate)
    end
end)

-- Workshop files can become available after this UI file is included.
local function PrepareConverter()
    if wasmHtml then return true end

    vmtSrc = file.Read(path .. "animated_avatarimage.vmt.txt", "GAME")
    local wasm = file.Read(path .. "wasm_gif_to_vtf.wasm.dat", "GAME")
    local wasmJs = file.Read(path .. "wasm_gif_to_vtf.js.txt", "GAME")
    local html = file.Read(path .. "wasm_gif_to_vtf.html.txt", "GAME")
    if not (vmtSrc and wasm and wasmJs and html) then return false end

    file.CreateDir("animated_avatars")
    html = html:gsub('"%%WASM_JS%%"', function() return wasmJs end)
    wasmHtml = html:gsub("%%WASM_BASE64%%", util.Base64Encode(wasm, true))
    return true
end

local function LoadAnimation(hash, rate)
    local name = "animated_avatars/" .. hash
    if not rate then
        local vmt = file.Read(name .. ".vmt", "DATA")
        if not vmt then return false end

        rate = tonumber(vmt:match('"animatedTextureFrameRate"%s*"([^"]+)"') or "")
    end

    if not rate or rate <= 0 or not file.Exists(name .. ".vtf", "DATA") then return false end

    -- Keep the Workshop cache, but drive the frames ourselves in VGUI.
    local material = CreateMaterial("bhop_avatar_" .. hash, "UnlitGeneric", {
        ["$basetexture"] = "../data/" .. name,
        ["$frame"] = "0",
        ["$translucent"] = "1",
        ["$ignorez"] = "1",
        ["$vertexalpha"] = "1",
        ["$vertexcolor"] = "1"
    })

    if not material or material:IsError() then return false end

    local texture = material:GetTexture("$basetexture")
    if not texture or texture:IsErrorTexture() then return false end

    local frames = texture:GetNumAnimationFrames()
    if frames < 2 then return false end

    materials[hash] = {material = material, frames = frames, rate = rate}
    return true
end

local function GetConverter()
    if not IsValid(converter) then
        local queue = {}

        converter = vgui.Create("DHTML")
        converter.Paint = function() end
        converter:SetMouseInputEnabled(false)
        converter:SetKeyboardInputEnabled(false)
        converter:SetSize(1, 1)
        converter:SetPos(-2, -2)
        converter:SetHTML(wasmHtml)

        converter:AddFunction("window", "wasmGifToVtf_Ready", function()
            if not queue then return end
            local q = queue
            queue = nil
            for _, args in ipairs(q) do
                converter:QueueGifToVtf(unpack(args))
            end
        end)

        converter:AddFunction("window", "wasmGifToVtf_Callback", function(succOrErr, data, hash, steamid64)
            if not pending[hash] then return end
            pending[hash] = nil

            if isstring(succOrErr) or not isstring(data) then
                if developer:GetBool() then
                    print("[Avatars] Failed to convert GIF for", steamid64, succOrErr)
                end
                return
            end

            local avgDelay, vtfBase64 = data:match("^([^:]+):(.+)$")
            local delay = tonumber(avgDelay)
            if not delay or delay <= 0 or not vtfBase64 then return end

            local vtf = util.Base64Decode(vtfBase64)
            if not vtf or vtf:sub(1, 4) ~= "VTF\0" then return end

            local vmt = vmtSrc
                :gsub("%%BASETEXTURE%%", hash)
                :gsub("%%FRAMERATE%%", tostring(1 / delay))

            file.Write("animated_avatars/" .. hash .. ".vtf", vtf)
            file.Write("animated_avatars/" .. hash .. ".vmt", vmt)

            if not LoadAnimation(hash, 1 / delay) and developer:GetBool() then
                print("[Avatars] Failed to load material for", steamid64)
            end
        end)

        function converter:QueueGifToVtf(gifData, hash, steamid64)
            if queue then
                queue[#queue + 1] = {gifData, hash, steamid64}
            else
                self:QueueJavascript(string.format('window.wasmGifToVtf("%s", "%s", "%s")', util.Base64Encode(gifData, true), hash, steamid64))
            end
        end
    end

    return converter
end

-- Cache by SteamID and GIF URL. A player can close the scoreboard mid-download.
local function LoadGIF(url, steamid64)
    local hash = util.MD5(url)
    profiles[steamid64] = hash
    if materials[hash] or pending[hash] then return end

    if LoadAnimation(hash) or not PrepareConverter() then return end

    pending[hash] = true
    http.Fetch(url, function(data, length, headers, status)
        if status ~= 200 or not data or data:sub(1, 3) ~= "GIF" then
            pending[hash] = nil
            return
        end

        GetConverter():QueueGifToVtf(data, hash, steamid64)
    end, function()
        pending[hash] = nil
    end)
end

local function AvatarURL(body)
    local start = body:find('<div class="playerAvatar', 1, true)
    if not start then return end

    -- The optional Steam profile frame precedes the actual avatar.
    local header = body:sub(start, start + 2048)
    local frame = header:find('<div class="profile_avatar_frame"', 1, true)
    if frame then
        local _, last = header:find("</div>", frame, true)
        if not last then return end
        header = header:sub(last + 1)
    end

    -- Stop at the avatar. The name history dropdown also uses a GIF.
    local picture = header:match("^(.-)</div>")
    local image = picture and picture:match("<img%s+[^>]*>")
    if not image then return end

    local url = image:match('srcset="(https://[^"%s,]-%.gif)') or image:match('src="(https://[^"%s,]-%.gif)')
    if not url then return false end
    if url:match("^https://[%w.-]+%.steamstatic%.com/") or url:match("^https://[%w.-]+%.steamusercontent%.com/") then
        return url
    end
end

local function LoadProfile(steamid64)
    pending[steamid64] = true
    http.Fetch("https://steamcommunity.com/profiles/" .. steamid64, function(body, length, headers, status)
        pending[steamid64] = nil
        if status ~= 200 or not body then return end

        local url = AvatarURL(body)
        if url then
            LoadGIF(url, steamid64)
        else
            -- Cache a confirmed static avatar, but allow incomplete pages to retry.
            profiles[steamid64] = url
        end
    end, function()
        pending[steamid64] = nil
    end)
end

local PANEL = {}
local SetSteamID = FindMetaTable("Panel").SetSteamID

function PANEL:SetSteamID(steamid64, size)
    SetSteamID(self, steamid64, size)
    self.steamid64 = steamid64
    self.nextload = nil
    if isstring(steamid64) and #steamid64 == 17 and steamid64:match("^7656119%d+$") then
        self.nextload = 0
        self.attempts = 0
    end
end

function PANEL:Think()
    if not self.nextload or not enabled:GetBool() or RealTime() < self.nextload then return end
    if not IsValid(LocalPlayer()) then return end

    local hash = profiles[self.steamid64]
    if hash == false or materials[hash] then
        self.nextload = nil
        return
    end

    if pending[self.steamid64] or pending[hash] then return end

    -- Retry early join failures twice. All panels share the same in-flight requests.
    self.attempts = self.attempts + 1
    self.nextload = self.attempts < 3 and RealTime() + 3 or nil
    LoadProfile(self.steamid64)
end

function PANEL:Paint(w, h)
    local avatar = materials[profiles[self.steamid64]]
    if not avatar or not enabled:GetBool() then return false end

    local frame = floor(RealTime() * avatar.rate) % avatar.frames
    if avatar.frame ~= frame then
        avatar.material:SetInt("$frame", frame)
        avatar.frame = frame
    end

    surface.SetMaterial(avatar.material)
    surface.SetDrawColor(255, 255, 255, 255)
    surface.DrawTexturedRect(0, 0, w, h)
    return true
end

derma.DefineControl("BhopAnimatedAvatar", "", PANEL, "AvatarImage")
