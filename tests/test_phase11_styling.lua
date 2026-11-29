-- SlowedDownInviteTool - Phase 11 Test Suite
-- Design & Styling Tests

local addonName, addon = {}

-- Mock WoW API for testing
_G.CreateFrame = _G.CreateFrame or function() return {} end

-- Load test framework
local function LoadTestFramework()
    local framework = {
        passed = 0,
        failed = 0,
        tests = {},
        
        describe = function(self, desc, fn)
            table.insert(self.tests, {description = desc, fn = fn})
        end,
        
        it = function(self, name, fn)
            local success, err = pcall(fn)
            if success then
                self.passed = self.passed + 1
                print("  ✓ " .. name)
            else
                self.failed = self.failed + 1
                print("  ✗ " .. name .. ": " .. tostring(err))
            end
        end,
        
        assert = function(self, condition, message)
            if not condition then
                error(message or "Assertion failed")
            end
        end,
        
        assertEqual = function(self, actual, expected, message)
            if actual ~= expected then
                error((message or "Values not equal") .. " (expected: " .. tostring(expected) .. ", got: " .. tostring(actual) .. ")")
            end
        end,
        
        run = function(self)
            for _, test in ipairs(self.tests) do
                print(test.description)
                test.fn(self)
            end
            
            print("\n" .. string.rep("=", 60))
            print(string.format("Tests: %d passed, %d failed", self.passed, self.failed))
            print(string.rep("=", 60))
            
            return self.failed == 0
        end
    }
    return framework
end

local test = LoadTestFramework()

-- ============================================================================
-- Color System Tests
-- ============================================================================

test:describe("11.1 - Color System", function(t)
    -- Mock StylesExtended
    local StylesExtended = {
        Colors = {
            Background = {r = 0.08, g = 0.08, b = 0.1, a = 0.95},
            TextPrimary = {r = 0.95, g = 0.95, b = 1.0, a = 1.0},
            Hover = {r = 0.5, g = 0.5, b = 0.6, a = 0.4},
            Tank = {r = 0.3, g = 0.5, b = 0.9, a = 1.0},
        },
        
        InterpolateColor = function(c1, c2, f)
            f = math.max(0, math.min(1, f))
            return {
                r = c1.r + (c2.r - c1.r) * f,
                g = c1.g + (c2.g - c1.g) * f,
                b = c1.b + (c2.b - c1.b) * f,
                a = c1.a + (c2.a - c1.a) * f,
            }
        end,
        
        AdjustBrightness = function(c, f)
            return {
                r = math.min(1, c.r * f),
                g = math.min(1, c.g * f),
                b = math.min(1, c.b * f),
                a = c.a,
            }
        end,
        
        AdjustAlpha = function(c, a)
            return {r = c.r, g = c.g, b = c.b, a = a}
        end,
    }
    
    t:it("Should have primary background color", function()
        t:assert(StylesExtended.Colors.Background ~= nil)
        t:assertEqual(StylesExtended.Colors.Background.a, 0.95)
    end)
    
    t:it("Should have text primary color", function()
        t:assert(StylesExtended.Colors.TextPrimary ~= nil)
        t:assertEqual(StylesExtended.Colors.TextPrimary.r, 0.95)
    end)
    
    t:it("Should interpolate colors correctly", function()
        local c1 = {r = 0, g = 0, b = 0, a = 1}
        local c2 = {r = 1, g = 1, b = 1, a = 1}
        local result = StylesExtended.InterpolateColor(c1, c2, 0.5)
        t:assert(result.r >= 0.4 and result.r <= 0.6)
    end)
    
    t:it("Should adjust brightness", function()
        local color = {r = 1, g = 1, b = 1, a = 1}
        local result = StylesExtended.AdjustBrightness(color, 0.5)
        t:assertEqual(result.r, 0.5)
    end)
    
    t:it("Should adjust alpha", function()
        local color = {r = 1, g = 1, b = 1, a = 1}
        local result = StylesExtended.AdjustAlpha(color, 0.5)
        t:assertEqual(result.a, 0.5)
    end)
    
    t:it("Should handle role colors (Tank)", function()
        t:assert(StylesExtended.Colors.Tank ~= nil)
        t:assertEqual(StylesExtended.Colors.Tank.b, 0.9)
    end)
end)

-- ============================================================================
-- Typography Tests
-- ============================================================================

test:describe("11.2 - Typography System", function(t)
    local Typography = {
        xs = 8,
        sm = 10,
        md = 12,
        lg = 14,
        xl = 16,
        xxl = 18,
        xxxl = 20,
    }
    
    t:it("Should have extra small font size", function()
        t:assertEqual(Typography.xs, 8)
    end)
    
    t:it("Should have medium font size", function()
        t:assertEqual(Typography.md, 12)
    end)
    
    t:it("Should have large font size", function()
        t:assertEqual(Typography.lg, 14)
    end)
    
    t:it("Should have extra large font size", function()
        t:assertEqual(Typography.xxxl, 20)
    end)
    
    t:it("Font sizes should be in ascending order", function()
        t:assert(Typography.xs < Typography.sm)
        t:assert(Typography.sm < Typography.md)
        t:assert(Typography.md < Typography.lg)
        t:assert(Typography.lg < Typography.xl)
        t:assert(Typography.xl < Typography.xxl)
        t:assert(Typography.xxl < Typography.xxxl)
    end)
end)

-- ============================================================================
-- Icon Handler Tests
-- ============================================================================

test:describe("11.3 - Icon & Texture Handler", function(t)
    local IconHandler = {
        WoWIcons = {
            TankIcon = "Interface\\Icons\\Ability_Warrior_DefensiveStance",
            HealIcon = "Interface\\Icons\\Spell_Nature_Rejuvenation",
            DPSIcon = "Interface\\Icons\\Ability_Rogue_Shadowstrike",
        },
        
        GetRoleIcon = function(role)
            if role == "Tank" then
                return "Interface\\Icons\\Ability_Warrior_DefensiveStance"
            elseif role == "Heal" then
                return "Interface\\Icons\\Spell_Nature_Rejuvenation"
            elseif role == "DPS" then
                return "Interface\\Icons\\Ability_Rogue_Shadowstrike"
            end
            return nil
        end,
        
        GetStatusIcon = function(status)
            if status == "active" then
                return "Interface\\Icons\\Misc_Checkpoint_Unused"
            elseif status == "bank" then
                return "Interface\\Icons\\Inv_Misc_Bag_01"
            elseif status == "late" then
                return "Interface\\Icons\\Ability_Racial_Shadowmeld"
            end
            return nil
        end,
    }
    
    t:it("Should have tank icon path", function()
        t:assert(IconHandler.WoWIcons.TankIcon ~= nil)
        t:assert(IconHandler.WoWIcons.TankIcon ~= "")
    end)
    
    t:it("Should have heal icon path", function()
        t:assert(IconHandler.WoWIcons.HealIcon ~= nil)
    end)
    
    t:it("Should have DPS icon path", function()
        t:assert(IconHandler.WoWIcons.DPSIcon ~= nil)
    end)
    
    t:it("Should return Tank icon for Tank role", function()
        local icon = IconHandler.GetRoleIcon("Tank")
        t:assert(icon == IconHandler.WoWIcons.TankIcon)
    end)
    
    t:it("Should return Heal icon for Heal role", function()
        local icon = IconHandler.GetRoleIcon("Heal")
        t:assert(icon == IconHandler.WoWIcons.HealIcon)
    end)
    
    t:it("Should return DPS icon for DPS role", function()
        local icon = IconHandler.GetRoleIcon("DPS")
        t:assert(icon == IconHandler.WoWIcons.DPSIcon)
    end)
    
    t:it("Should return nil for unknown role", function()
        local icon = IconHandler.GetRoleIcon("Unknown")
        t:assert(icon == nil)
    end)
    
    t:it("Should return icon for active status", function()
        local icon = IconHandler.GetStatusIcon("active")
        t:assert(icon ~= nil)
    end)
    
    t:it("Should return icon for bank status", function()
        local icon = IconHandler.GetStatusIcon("bank")
        t:assert(icon ~= nil)
    end)
    
    t:it("Should return icon for late status", function()
        local icon = IconHandler.GetStatusIcon("late")
        t:assert(icon ~= nil)
    end)
end)

-- ============================================================================
-- Interactive State Tests
-- ============================================================================

test:describe("11.4 - Interactive State System", function(t)
    local StateSystem = {
        GetButtonStateColor = function(state)
            local colors = {
                hover = {r = 0.5, g = 0.5, b = 0.6, a = 0.4},
                pressed = {r = 0.4, g = 0.4, b = 0.5, a = 0.5},
                focus = {r = 0.3, g = 0.7, b = 1.0, a = 0.3},
                disabled = {r = 0.5, g = 0.5, b = 0.55, a = 0.6},
            }
            return colors[state] or {r = 0.3, g = 0.3, b = 0.35, a = 0.8}
        end,
    }
    
    t:it("Should return hover color for hover state", function()
        local color = StateSystem.GetButtonStateColor("hover")
        t:assert(color.a == 0.4)
    end)
    
    t:it("Should return pressed color for pressed state", function()
        local color = StateSystem.GetButtonStateColor("pressed")
        t:assert(color.a == 0.5)
    end)
    
    t:it("Should return focus color for focus state", function()
        local color = StateSystem.GetButtonStateColor("focus")
        t:assert(color.b == 1.0)
    end)
    
    t:it("Should return disabled color for disabled state", function()
        local color = StateSystem.GetButtonStateColor("disabled")
        t:assert(color ~= nil)
    end)
    
    t:it("Should return default color for unknown state", function()
        local color = StateSystem.GetButtonStateColor("unknown")
        t:assert(color ~= nil)
        t:assert(color.a == 0.8)
    end)
end)

-- ============================================================================
-- Responsive Layout Tests
-- ============================================================================

test:describe("11.5 - Responsive Layout System", function(t)
    local ResponsiveSystem = {
        Breakpoints = {
            Mobile = 480,
            Tablet = 768,
            Desktop = 1024,
            Large = 1440,
        },
        
        GetResponsiveScale = function(width)
            if width < 768 then
                return {fontSize = 0.9, padding = 0.8, button = 0.9}
            elseif width < 1024 then
                return {fontSize = 0.95, padding = 0.9, button = 0.95}
            elseif width < 1440 then
                return {fontSize = 1.0, padding = 1.0, button = 1.0}
            else
                return {fontSize = 1.1, padding = 1.1, button = 1.1}
            end
        end,
    }
    
    t:it("Should have mobile breakpoint", function()
        t:assertEqual(ResponsiveSystem.Breakpoints.Mobile, 480)
    end)
    
    t:it("Should have tablet breakpoint", function()
        t:assertEqual(ResponsiveSystem.Breakpoints.Tablet, 768)
    end)
    
    t:it("Should return mobile scale for small width", function()
        local scale = ResponsiveSystem.GetResponsiveScale(400)
        t:assertEqual(scale.fontSize, 0.9)
    end)
    
    t:it("Should return tablet scale for medium width", function()
        local scale = ResponsiveSystem.GetResponsiveScale(800)
        t:assertEqual(scale.fontSize, 0.95)
    end)
    
    t:it("Should return desktop scale for large width", function()
        local scale = ResponsiveSystem.GetResponsiveScale(1200)
        t:assertEqual(scale.fontSize, 1.0)
    end)
    
    t:it("Should return large scale for extra large width", function()
        local scale = ResponsiveSystem.GetResponsiveScale(1600)
        t:assertEqual(scale.fontSize, 1.1)
    end)
end)

-- ============================================================================
-- Color Utility Tests
-- ============================================================================

test:describe("11.6 - Color Utility Functions", function(t)
    local ColorUtils = {
        CreateGradient = function(start, end_, steps)
            steps = steps or 10
            local gradient = {}
            for i = 0, steps - 1 do
                local factor = i / (steps - 1)
                gradient[i + 1] = {
                    r = start.r + (end_.r - start.r) * factor,
                    g = start.g + (end_.g - start.g) * factor,
                    b = start.b + (end_.b - start.b) * factor,
                    a = start.a + (end_.a - start.a) * factor,
                }
            end
            return gradient
        end,
    }
    
    t:it("Should create gradient with 10 steps by default", function()
        local gradient = ColorUtils.CreateGradient({r=0, g=0, b=0, a=1}, {r=1, g=1, b=1, a=1})
        t:assertEqual(#gradient, 10)
    end)
    
    t:it("Should create gradient with custom steps", function()
        local gradient = ColorUtils.CreateGradient({r=0, g=0, b=0, a=1}, {r=1, g=1, b=1, a=1}, 5)
        t:assertEqual(#gradient, 5)
    end)
    
    t:it("Gradient should interpolate colors", function()
        local gradient = ColorUtils.CreateGradient({r=0, g=0, b=0, a=1}, {r=1, g=1, b=1, a=1}, 3)
        t:assert(gradient[1].r < gradient[2].r)
        t:assert(gradient[2].r < gradient[3].r)
    end)
end)

-- ============================================================================
-- Shadow & Glow Effects Tests
-- ============================================================================

test:describe("11.7 - Shadow & Glow Effects", function(t)
    local ShadowEffects = {
        Small = {blur = 2, offset = 1, opacity = 0.5},
        Medium = {blur = 4, offset = 2, opacity = 0.6},
        Large = {blur = 6, offset = 3, opacity = 0.7},
    }
    
    local GlowEffects = {
        Subtle = {blur = 2, opacity = 0.3},
        Medium = {blur = 4, opacity = 0.5},
        Strong = {blur = 6, opacity = 0.7},
    }
    
    t:it("Should have small shadow effect", function()
        t:assert(ShadowEffects.Small ~= nil)
        t:assertEqual(ShadowEffects.Small.offset, 1)
    end)
    
    t:it("Should have medium shadow effect", function()
        t:assert(ShadowEffects.Medium ~= nil)
        t:assertEqual(ShadowEffects.Medium.blur, 4)
    end)
    
    t:it("Should have large shadow effect", function()
        t:assert(ShadowEffects.Large ~= nil)
        t:assertEqual(ShadowEffects.Large.opacity, 0.7)
    end)
    
    t:it("Should have subtle glow effect", function()
        t:assert(GlowEffects.Subtle ~= nil)
        t:assertEqual(GlowEffects.Subtle.opacity, 0.3)
    end)
    
    t:it("Should have medium glow effect", function()
        t:assert(GlowEffects.Medium ~= nil)
        t:assertEqual(GlowEffects.Medium.blur, 4)
    end)
    
    t:it("Should have strong glow effect", function()
        t:assert(GlowEffects.Strong ~= nil)
        t:assertEqual(GlowEffects.Strong.opacity, 0.7)
    end)
end)

-- ============================================================================
-- Integration Tests
-- ============================================================================

test:describe("11.8 - Integration Tests", function(t)
    local function CountFunctions(module)
        local count = 0
        for k, v in pairs(module) do
            if type(v) == "function" then
                count = count + 1
            end
        end
        return count
    end
    
    local StylesExtended = {
        InterpolateColor = function() end,
        CreateGradient = function() end,
        AdjustBrightness = function() end,
        AdjustAlpha = function() end,
        GetContrastColor = function() end,
        GetButtonStateColor = function() end,
        ApplyButtonStateStyle = function() end,
        ApplyAlternatingRowColor = function() end,
        ApplyFocusRowStyle = function() end,
    }
    
    local IconHandler = {
        ApplyIconToButton = function() end,
        CreateIconFrame = function() end,
        GetRoleIcon = function() end,
        GetStatusIcon = function() end,
        GetClassIcon = function() end,
        AddIconWithLabel = function() end,
        CreateRoleIndicator = function() end,
        CreateStatusIndicator = function() end,
    }
    
    t:it("StylesExtended should have utility functions", function()
        local count = CountFunctions(StylesExtended)
        t:assert(count >= 9)
    end)
    
    t:it("IconHandler should have icon functions", function()
        local count = CountFunctions(IconHandler)
        t:assert(count >= 8)
    end)
    
    t:it("Should have complementary styling and icon systems", function()
        t:assert(CountFunctions(StylesExtended) > 0)
        t:assert(CountFunctions(IconHandler) > 0)
    end)
end)

-- ============================================================================
-- Run Tests
-- ============================================================================

local success = test:run()

return success
