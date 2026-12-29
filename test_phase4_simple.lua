#!/usr/bin/env lua
-- SlowedDownInviteTool - Simplified Phase 4 Test

-- Setup global namespace
_G.SlowedDownInviteTool = {
    core = {},
    ui = {},
    utils = {},
    log = {
        debug = function(msg, ...) end,
        info = function(msg, ...) end,
        warn = function(msg, ...) end,
        error = function(msg, ...) end,
    }
}

local addon = _G.SlowedDownInviteTool

-- Mock WoW API
_G.CreateFrame = function(frameType, name, parent, template)
    local frame = {
        children = {},
        width = 100,
        height = 100,
        x = 0,
        y = 0,
        shown = true,
    }
    
    function frame:SetSize(w, h)
        self.width = w
        self.height = h
    end
    
    function frame:SetWidth(w)
        self.width = w
    end
    
    function frame:SetHeight(h)
        self.height = h
    end
    
    function frame:GetWidth()
        return self.width
    end
    
    function frame:GetHeight()
        return self.height
    end
    
    function frame:SetPoint(point, relativeTo, relativePoint, x, y)
        self.point = point
        self.x = x or 0
        self.y = y or 0
    end
    
    function frame:EnableMouse(enabled)
        self.mouseEnabled = enabled
    end
    
    function frame:SetScript(scriptType, fn)
        self[scriptType] = fn
    end
    
    function frame:SetBackdrop(backdrop)
        self.backdrop = backdrop
    end
    
    function frame:SetBackdropColor(r, g, b, a)
        self.backdropColor = {r, g, b, a}
    end
    
    function frame:SetBackdropBorderColor(r, g, b, a)
        self.backdropBorderColor = {r, g, b, a}
    end
    
    function frame:CreateFontString(name, layer, template)
        local fontString = {
            text = "",
            r = 1,
            g = 1,
            b = 1,
            a = 1,
            shown = true,
        }
        
        function fontString:SetPoint(point, relativeTo, relativePoint, x, y)
        end
        
        function fontString:SetWidth(w)
            self.width = w
        end
        
        function fontString:SetJustifyH(align)
            self.justifyH = align
        end
        
        function fontString:SetText(text)
            self.text = text or ""
        end
        
        function fontString:GetText()
            return self.text
        end
        
        function fontString:SetTextColor(r, g, b, a)
            self.r = r
            self.g = g
            self.b = b
            self.a = a or 1
        end
        
        function fontString:Show()
            self.shown = true
        end
        
        function fontString:Hide()
            self.shown = false
        end
        
        function fontString:IsShown()
            return self.shown
        end
        
        return fontString
    end
    
    function frame:Show()
        self.shown = true
    end
    
    function frame:Hide()
        self.shown = false
    end
    
    function frame:IsShown()
        return self.shown
    end
    
    return frame
end

-- Load styles module with addon parameter
print("Loading styles...")
local styleModule = loadfile("src/ui/styles.lua")
styleModule("SlowedDownInviteTool", addon)

-- Load category row
print("Loading category_row...")
local catRowModule = loadfile("src/modules/invite/category_row.lua")
catRowModule("SlowedDownInviteTool", addon)

-- Load character row
print("Loading character_row...")
local charRowModule = loadfile("src/modules/invite/character_row.lua")
charRowModule("SlowedDownInviteTool", addon)

-- Load table container
print("Loading table_container...")
local tableContainerModule = loadfile("src/modules/invite/table_container.lua")
tableContainerModule("SlowedDownInviteTool", addon)

print("\n" .. string.rep("=", 70))
print("PHASE 4 TABLE SYSTEM - BASIC LOAD TEST")
print(string.rep("=", 70) .. "\n")

-- Basic tests
local tests = {
    function()
        assert(addon.Styles ~= nil, "Styles should be loaded")
        assert(addon.Styles.Colors ~= nil, "Colors should exist")
        assert(addon.Styles.Dimensions ~= nil, "Dimensions should exist")
        print("✓ Styles module loaded correctly")
    end,
    
    function()
        assert(addon.CategoryRow ~= nil, "CategoryRow should be loaded")
        local parent = CreateFrame("Frame")
        local catRow = addon.CategoryRow:new(parent, "Angemeldet", "Tank")
        assert(catRow ~= nil, "CategoryRow instance created")
        assert(catRow.categoryName == "Angemeldet", "Category name set")
        print("✓ CategoryRow component works")
    end,
    
    function()
        assert(addon.CharacterRow ~= nil, "CharacterRow should be loaded")
        local parent = CreateFrame("Frame")
        local memberData = {
            char = "TestChar",
            discord = { name = "TestDiscord" },
            class = "Warrior",
            role = "Tank",
            status = "active"
        }
        local charRow = addon.CharacterRow:new(parent, memberData)
        assert(charRow ~= nil, "CharacterRow instance created")
        assert(charRow:GetDisplayName() == "TestChar", "Display name from char")
        print("✓ CharacterRow component works")
    end,
    
    function()
        assert(addon.TableContainer ~= nil, "TableContainer should be loaded")
        local parent = CreateFrame("Frame")
        local container = addon.TableContainer:new(parent)
        assert(container ~= nil, "TableContainer instance created")
        container:InitializeDefaultCategories()
        assert(container.categories["Angemeldet"] ~= nil, "Default categories created")
        print("✓ TableContainer component works")
    end,
    
    function()
        local parent = CreateFrame("Frame")
        local container = addon.TableContainer:new(parent)
        container:InitializeDefaultCategories()
        
        local member = {
            char = "Warrior1",
            discord = { name = "Discord" },
            class = "Warrior",
            role = "Tank",
            status = "active"
        }
        
        local success = container:AddMember(member)
        assert(success == true, "Member should be added")
        assert(container:GetMemberCount() >= 1, "Member count should be >= 1")
        print("✓ Member addition works")
    end,
    
    function()
        local parent = CreateFrame("Frame")
        local memberData = {
            char = nil,
            discord = { name = "OnlyDiscord" },
            class = "Mage"
        }
        
        local charRow = addon.CharacterRow:new(parent, memberData)
        assert(charRow:GetDisplayName() == "OnlyDiscord", "Discord name used when char is null")
        print("✓ Discord name fallback works")
    end,
    
    function()
        local parent = CreateFrame("Frame")
        local memberData = { char = "Test", class = "Warrior", role = "Tank" }
        local charRow = addon.CharacterRow:new(parent, memberData)
        
        assert(charRow.isChecked == true, "Checkbox checked by default")
        charRow:ToggleChecked()
        assert(charRow.isChecked == false, "Checkbox toggled")
        print("✓ Checkbox toggling works")
    end,
    
    function()
        local parent = CreateFrame("Frame")
        local container = addon.TableContainer:new(parent)
        
        assert(container:GetCategoryForStatus("active") == "Angemeldet", "Status mapping correct")
        assert(container:GetCategoryForStatus("bank") == "Bank", "Status mapping correct")
        assert(container:GetCategoryForStatus("late") == "Später", "Status mapping correct")
        print("✓ Status to category mapping works")
    end,
    
    function()
        local parent = CreateFrame("Frame")
        local container = addon.TableContainer:new(parent)
        
        assert(container:GetRoleDisplayName("Tank") == "Tank", "Role mapping correct")
        assert(container:GetRoleDisplayName("Heal") == "Heiler", "Role mapping correct")
        assert(container:GetRoleDisplayName("DPS") == "DD", "Role mapping correct")
        print("✓ Role name mapping works")
    end,
}

local passed = 0
local failed = 0

for i, test in ipairs(tests) do
    local success, err = pcall(test)
    if success then
        passed = passed + 1
    else
        failed = failed + 1
        print("✗ Test " .. i .. " failed: " .. tostring(err))
    end
end

print("\n" .. string.rep("=", 70))
print(string.format("Results: %d passed, %d failed out of %d tests", 
    passed, failed, passed + failed))
print(string.rep("=", 70) .. "\n")

os.exit(failed == 0 and 0 or 1)
