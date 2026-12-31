-- SlowedDownInviteTool - Package integrity tests
-- Everything the TOC, the library XML files and the code reference must exist in the addon folder.

local framework = require("tests.test_framework")
local TestRunner = framework.TestRunner
local Assert = framework.Assert
local AssertEqual = framework.AssertEqual

local ADDON_NAME = "SlowedDownInviteTool"

local function readFile(path)
    local file = io.open(path, "rb")
    if not file then
        return nil
    end
    local content = file:read("*a")
    file:close()
    return content
end

local function normalize(path)
    return (path:gsub("\\", "/"))
end

local function dirname(path)
    return path:match("^(.*)/[^/]*$") or "."
end

-- Collects every file referenced by an XML file (Script/Include), recursively.
local function collectXmlFiles(xmlPath, files)
    files = files or {}
    local content = readFile(xmlPath)
    Assert(content, "missing XML file: " .. xmlPath)
    content = content:gsub("<!%-%-.-%-%->", "")

    for reference in content:gmatch('file="([^"]+)"') do
        local path = dirname(xmlPath) .. "/" .. normalize(reference)
        table.insert(files, path)
        if path:match("%.xml$") then
            collectXmlFiles(path, files)
        end
    end
    return files
end

local function readTocEntries()
    local toc = readFile(ADDON_NAME .. ".toc")
    Assert(toc, "TOC file not found")

    local entries, metadata = {}, {}
    for line in toc:gmatch("[^\r\n]+") do
        local key, value = line:match("^##%s*([%w%-]+):%s*(.-)%s*$")
        if key then
            metadata[key] = value
        elseif not line:match("^#") and line:match("%S") then
            table.insert(entries, normalize((line:gsub("%s+$", ""))))
        end
    end
    return entries, metadata
end

TestRunner:Describe("Package - TOC and libraries", function(it)
    it("lists only files that exist", function()
        local entries = readTocEntries()
        Assert(#entries > 0, "TOC has no entries")
        for _, entry in ipairs(entries) do
            Assert(readFile(entry), "TOC entry not found: " .. entry)
        end
    end)

    it("ships every file referenced by the library XML", function()
        local files = collectXmlFiles("libs/embeds.xml")
        Assert(#files > 0, "embeds.xml references nothing")
        for _, path in ipairs(files) do
            Assert(readFile(path), "library file not found: " .. path)
        end
    end)

    it("bundles the libraries the addon resolves through LibStub", function()
        local required = {
            "libs/LibStub/LibStub.lua",
            "libs/CallbackHandler-1.0/CallbackHandler-1.0.lua",
            "libs/LibDataBroker-1.1/LibDataBroker-1.1.lua",
            "libs/LibDBIcon-1.0/LibDBIcon-1.0.lua",
            "libs/LibSharedMedia-3.0/LibSharedMedia-3.0.lua",
            "libs/AceGUI-3.0/AceGUI-3.0.lua",
            "libs/AceConfig-3.0/AceConfigRegistry-3.0/AceConfigRegistry-3.0.lua",
            "libs/AceConfig-3.0/AceConfigDialog-3.0/AceConfigDialog-3.0.lua",
        }
        for _, path in ipairs(required) do
            Assert(readFile(path), "missing library: " .. path)
        end
    end)

    it("loads libraries before the addon code", function()
        local entries = readTocEntries()
        AssertEqual(entries[1], "libs/embeds.xml")
    end)
end)

TestRunner:Describe("Package - assets", function(it)
    local assetPrefix = "interface/addons/" .. ADDON_NAME:lower() .. "/"

    local function assetFile(texturePath)
        local normalized = normalize(texturePath)
        Assert(normalized:lower():sub(1, #assetPrefix) == assetPrefix, "texture outside the addon folder: " .. texturePath)
        return normalized:sub(#assetPrefix + 1)
    end

    local function readTga(path)
        local content = readFile(path)
        Assert(content, "texture not found: " .. path)
        Assert(#content >= 18, "texture too small: " .. path)
        local width = content:byte(13) + content:byte(14) * 256
        local height = content:byte(15) + content:byte(16) * 256
        return {
            imageType = content:byte(3),
            width = width,
            height = height,
            bits = content:byte(17),
            size = #content,
        }
    end

    local function isPowerOfTwo(n)
        while n > 1 and n % 2 == 0 do
            n = n / 2
        end
        return n == 1
    end

    it("references only textures that exist", function()
        local referenced = {}
        for _, entry in ipairs((readTocEntries())) do
            if entry:match("%.lua$") and entry:match("^src/") then
                local content = readFile(entry)
                for texture in content:gmatch('ASSET_PATH %.%. "([^"]+)"') do
                    referenced[texture] = true
                end
            end
        end

        local count = 0
        for texture in pairs(referenced) do
            count = count + 1
            Assert(readFile("assets/" .. texture), "referenced asset missing: assets/" .. texture)
        end
        Assert(count >= 4, "expected the minimap and role textures to be referenced, found " .. count)
    end)

    it("uses the bundled addon icon from the TOC", function()
        local _, metadata = readTocEntries()
        Assert(metadata.IconTexture, "TOC has no IconTexture")
        Assert(readFile(assetFile(metadata.IconTexture)), "IconTexture file missing")
    end)

    it("ships game-ready TGA textures", function()
        local textures = { "minimap_icon", "addon_icon", "role_tank", "role_heal", "role_dps",
            "alert_warning", "alert_stop", "alert_question", "alert_info", "alert_badge" }
        for _, name in ipairs(textures) do
            local tga = readTga("assets/" .. name .. ".tga")
            AssertEqual(tga.imageType, 2, name .. " must be an uncompressed true-color TGA")
            AssertEqual(tga.bits, 32, name .. " must have an alpha channel")
            AssertEqual(tga.width, tga.height, name .. " must be square")
            Assert(isPowerOfTwo(tga.width), name .. " size must be a power of two")
            Assert(tga.width <= 256, name .. " is larger than needed for an icon")
            AssertEqual(tga.size, 18 + tga.width * tga.height * 4, name .. " has an unexpected file size")
        end
    end)
end)

TestRunner:Run()
