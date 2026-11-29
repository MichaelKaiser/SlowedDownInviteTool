-- SlowedDownInviteTool - Phase 7 Unit Tests
-- Testing: TextInputField, ImportDialog, ImportManager

local framework = require("tests.test_framework")
local helpers = require("tests.ui_config_helpers")

local TestRunner = framework.TestRunner
local AssertEqual = framework.AssertEqual
local AssertNil = framework.AssertNil
local AssertNotNil = framework.AssertNotNil
local AssertTrue = framework.AssertTrue
local AssertFalse = framework.AssertFalse

helpers.InstallWoWMocks()
local addon = helpers.Load(
    "src.utils.json",
    "src.utils.validator",
    "src.ui.text_input",
    "src.ui.import_dialog",
    "src.core.import_manager"
)

local TextInputField = addon.TextInputField
local ImportDialog = addon.ImportDialog
local ImportManager = addon.ImportManager

-- ============================================================================
-- Test data
-- ============================================================================

local function Member(overrides)
    local member = {
        char = '"Thrall"',
        discordName = '"Alice"',
        discordId = '"123456789012345678"',
        class = '"Shaman"',
        spec = '"Enhancement"',
        role = '"DD"',
        status = '"active"',
        note = '"Bring flasks"',
    }
    for key, value in pairs(overrides or {}) do
        member[key] = value
    end
    
    return string.format(
        '{"char":%s,"discord":{"name":%s,"id":%s},"class":%s,"spec":%s,"role":%s,"status":%s,"note":%s}',
        member.char, member.discordName, member.discordId, member.class,
        member.spec, member.role, member.status, member.note
    )
end

local function Export(members, event)
    event = event or '{"name":"Molten Core Night","instance":"Molten Core"}'
    return string.format('{"event":%s,"members":[%s]}', event, table.concat(members or {}, ","))
end

-- Mirrors the WoWGroupPlanner export format, including null char/note/class/spec values.
local function FullExport()
    return Export({
        Member(),
        Member({ char = "null", discordName = '"Bob"', discordId = '"223456789012345678"',
                 class = '"Warrior"', spec = '"Protection"', role = '"Tank"', status = '"bank"', note = "null" }),
        Member({ char = '"Healz"', discordName = '"Cara"', discordId = '"323456789012345678"',
                 class = "null", spec = "null", role = '"Heal"', status = '"late"', note = "null" }),
    })
end

local function NewDialog()
    return ImportDialog:new(CreateFrame("Frame"))
end

local function NewContainer()
    local container = { members = {}, clearCount = 0 }
    function container:Clear()
        self.members = {}
        self.clearCount = self.clearCount + 1
    end
    function container:AddMember(member)
        table.insert(self.members, member)
        return true
    end
    function container:GetMemberCount()
        return #self.members
    end
    return container
end

local function NewManager(container)
    local manager = ImportManager:new()
    manager.memberSelection = { ClearAllSelections = function() end }
    manager:SetTableContainer(container or NewContainer())
    return manager
end

local function ValidationErrors(data)
    return NewDialog():ValidateImportData(data)
end

local function ParsedExport()
    local ok, data = NewDialog():ValidateAndParseJSON(FullExport())
    AssertTrue(ok)
    return data
end

-- ============================================================================
-- TextInputField
-- ============================================================================

TestRunner:Describe("TextInputField", function(it)
    it("creates a frame and an edit box", function()
        local field = TextInputField:new(CreateFrame("Frame"), 400, 200)
        AssertNotNil(field.frame)
        AssertNotNil(field.editBox)
        AssertEqual(field.width, 400)
        AssertEqual(field.height, 200)
    end)
    
    it("degrades gracefully without a parent", function()
        local field = TextInputField:new(nil)
        AssertNil(field.frame)
        AssertEqual(field:GetText(), "")
        AssertFalse(field:SetText("x"))
        AssertFalse(field:SelectAll())
    end)
    
    it("sets, appends, gets and clears text", function()
        local field = TextInputField:new(CreateFrame("Frame"))
        AssertTrue(field:IsEmpty())
        
        field:SetText("Hello")
        AssertEqual(field:GetText(), "Hello")
        AssertFalse(field:IsEmpty())
        
        field:AppendText(" World")
        AssertEqual(field:GetText(), "Hello World")
        AssertEqual(field:GetLength(), 11)
        
        field:Clear()
        AssertEqual(field:GetText(), "")
        AssertTrue(field:IsEmpty())
    end)
    
    it("treats nil text as empty", function()
        local field = TextInputField:new(CreateFrame("Frame"))
        field:SetText("abc")
        field:SetText(nil)
        AssertEqual(field:GetText(), "")
    end)
    
    it("notifies onTextChanged with the current text", function()
        local field = TextInputField:new(CreateFrame("Frame"))
        local received
        field.onTextChanged = function(text) received = text end
        
        field:SetText("pasted")
        field.editBox.scripts.OnTextChanged()
        AssertEqual(received, "pasted")
    end)
    
    it("clears the text on Escape", function()
        local field = TextInputField:new(CreateFrame("Frame"))
        field:SetText("abc")
        field.editBox.scripts.OnEscapePressed()
        AssertEqual(field:GetText(), "")
    end)
    
    it("resizes frame, edit box and scroll frame together", function()
        local field = TextInputField:new(CreateFrame("Frame"), 400, 200)
        field:SetSize(500, 300)
        AssertEqual(field.frame:GetWidth(), 500)
        AssertEqual(field.editBox:GetWidth(), 490)
        AssertEqual(field.scrollBar:GetHeight(), 290)
    end)
    
    it("shows and hides its frame", function()
        local field = TextInputField:new(CreateFrame("Frame"))
        field:Hide()
        AssertFalse(field:IsVisible())
        field:Show()
        AssertTrue(field:IsVisible())
    end)
    
    it("releases its widgets on Destroy", function()
        local field = TextInputField:new(CreateFrame("Frame"))
        field:Destroy()
        AssertNil(field.frame)
        AssertNil(field.editBox)
    end)
end)

-- ============================================================================
-- ImportDialog - lifecycle
-- ============================================================================

TestRunner:Describe("ImportDialog lifecycle", function(it)
    it("starts closed with a hidden error display", function()
        local dialog = NewDialog()
        AssertNotNil(dialog.frame)
        AssertFalse(dialog:IsOpen())
        AssertFalse(dialog.frame:IsVisible())
        AssertFalse(dialog.errorFrame:IsVisible())
    end)
    
    it("opens, closes and toggles", function()
        local dialog = NewDialog()
        
        AssertTrue(dialog:Open())
        AssertTrue(dialog:IsOpen())
        AssertTrue(dialog.frame:IsVisible())
        
        dialog:Close()
        AssertFalse(dialog:IsOpen())
        AssertFalse(dialog.frame:IsVisible())
        
        dialog:Toggle()
        AssertTrue(dialog:IsOpen())
        dialog:Toggle()
        AssertFalse(dialog:IsOpen())
    end)
    
    it("clears old text and errors when opened", function()
        local dialog = NewDialog()
        dialog.textInput:SetText("old")
        dialog:ShowError("old error")
        
        dialog:Open()
        AssertTrue(dialog.textInput:IsEmpty())
        AssertFalse(dialog.errorFrame:IsVisible())
    end)
    
    it("shows and hides errors", function()
        local dialog = NewDialog()
        
        AssertTrue(dialog:ShowError("Test error"))
        AssertTrue(dialog.errorFrame:IsVisible())
        AssertEqual(dialog.errorText:GetText(), "Test error")
        
        dialog:HideErrors()
        AssertFalse(dialog.errorFrame:IsVisible())
        AssertEqual(dialog.errorText:GetText(), "")
    end)
    
    it("hides errors as soon as new text arrives", function()
        local dialog = NewDialog()
        dialog:ShowError("Test error")
        dialog.textInput:SetText("{")
        dialog.textInput.editBox.scripts.OnTextChanged()
        AssertFalse(dialog.errorFrame:IsVisible())
    end)
    
    it("is inert without a parent", function()
        local dialog = ImportDialog:new(nil)
        AssertFalse(dialog:Open())
        AssertFalse(dialog:Close())
    end)
    
    it("uses localized captions", function()
        local dialog = NewDialog()
        AssertEqual(dialog.importBtn:GetText(), addon.L_enUS.BUTTON_IMPORT)
        AssertEqual(dialog.cancelBtn:GetText(), addon.L_enUS.BUTTON_CANCEL)
        AssertEqual(dialog.titleBar:GetText(), addon.L_enUS.IMPORT_DIALOG_TITLE)
    end)
end)

-- ============================================================================
-- ImportDialog - JSON parsing and validation (real JSON decoder and validator)
-- ============================================================================

TestRunner:Describe("ImportDialog JSON validation", function(it)
    it("accepts a full export including null char/note/class/spec", function()
        local dialog = NewDialog()
        local ok, data = dialog:ValidateAndParseJSON(FullExport())
        
        AssertTrue(ok, dialog.errorText:GetText())
        AssertEqual(data.event.name, "Molten Core Night")
        AssertEqual(data.event.instance, "Molten Core")
        AssertEqual(#data.members, 3)
        AssertEqual(data.members[1].char, "Thrall")
        AssertNil(data.members[2].char)
        AssertNil(data.members[2].note)
        AssertEqual(data.members[2].role, "Tank")
        AssertEqual(data.members[3].status, "late")
        AssertFalse(dialog.errorFrame:IsVisible())
    end)
    
    it("accepts an event without members", function()
        local ok = NewDialog():ValidateAndParseJSON(Export({}))
        AssertTrue(ok)
    end)
    
    it("rejects malformed JSON with a parse error", function()
        local dialog = NewDialog()
        local ok = dialog:ValidateAndParseJSON('{"event": ')
        
        AssertFalse(ok)
        AssertTrue(dialog.errorFrame:IsVisible())
        AssertTrue(dialog.errorText:GetText():find(addon.L_enUS.IMPORT_INVALID_JSON, 1, true) ~= nil)
    end)
    
    it("rejects a payload without event or members", function()
        local errors = ValidationErrors({ members = {} })
        AssertEqual(errors[1], addon.L_enUS.VALIDATION_MISSING_EVENT)
        
        errors = ValidationErrors({ event = { name = "A", instance = "B" } })
        AssertEqual(errors[1], addon.L_enUS.VALIDATION_MISSING_MEMBERS)
        
        errors = ValidationErrors("text")
        AssertEqual(errors[1], addon.L_enUS.VALIDATION_MISSING_EVENT)
    end)
    
    it("requires event name and instance", function()
        local errors = ValidationErrors({ event = { name = "A" }, members = {} })
        AssertEqual(#errors, 1)
        AssertTrue(errors[1]:find("instance", 1, true) ~= nil)
        
        errors = ValidationErrors({ event = { instance = "B" }, members = {} })
        AssertEqual(#errors, 1)
        AssertTrue(errors[1]:find("name", 1, true) ~= nil)
    end)
    
    it("rejects roles other than Tank, Heal and DD", function()
        AssertFalse((NewDialog():ValidateAndParseJSON(Export({ Member({ role = '"Mage"' }) }))))
        AssertFalse((NewDialog():ValidateAndParseJSON(Export({ Member({ role = '""' }) }))))
        
        for _, role in ipairs({ "Tank", "Heal", "DD" }) do
            AssertTrue(NewDialog():ValidateAndParseJSON(Export({ Member({ role = '"' .. role .. '"' }) })), role)
        end
    end)
    
    it("rejects statuses other than active, bank and late", function()
        AssertFalse((NewDialog():ValidateAndParseJSON(Export({ Member({ status = '"declined"' }) }))))
        
        for _, status in ipairs({ "active", "bank", "late" }) do
            AssertTrue(NewDialog():ValidateAndParseJSON(Export({ Member({ status = '"' .. status .. '"' }) })), status)
        end
    end)
    
    it("requires the discord object and a long enough discord id", function()
        local errors = ValidationErrors({
            event = { name = "A", instance = "B" },
            members = { { role = "DD", status = "active" } },
        })
        AssertTrue(#errors >= 1)
        AssertTrue(errors[1]:find("discord", 1, true) ~= nil)
        
        local dialog = NewDialog()
        AssertFalse((dialog:ValidateAndParseJSON(Export({ Member({ discordId = '"123"' }) }))))
    end)
    
    it("reports the member index with each member error", function()
        local errors = ValidationErrors({
            event = { name = "A", instance = "B" },
            members = {
                { discord = { name = "Ok", id = "123456789012345678" }, role = "DD", status = "active" },
                { discord = { name = "Bad", id = "123456789012345678" }, role = "Nope", status = "active" },
            },
        })
        AssertEqual(#errors, 1)
        AssertTrue(errors[1]:find("Member 2", 1, true) ~= nil)
    end)
    
    it("accepts a full 40 player raid", function()
        local members = {}
        for i = 1, 40 do
            members[i] = Member()
        end
        AssertTrue(NewDialog():ValidateAndParseJSON(Export(members)))
    end)
    
    it("lists at most five errors and counts the rest", function()
        local members = {}
        for i = 1, 8 do
            members[i] = Member({ role = '"Nope"' })
        end
        
        local dialog = NewDialog()
        AssertFalse((dialog:ValidateAndParseJSON(Export(members))))
        
        local text = dialog.errorText:GetText()
        AssertTrue(text:find("5. ", 1, true) ~= nil)
        AssertTrue(text:find("6. ", 1, true) == nil)
        AssertTrue(text:find(string.format(addon.L_enUS.IMPORT_MORE_ERRORS, 3), 1, true) ~= nil)
    end)
    
    it("reports missing parser or validator", function()
        local dialog = NewDialog()
        local json = addon.JSON
        addon.JSON = nil
        local ok = dialog:ValidateAndParseJSON(FullExport())
        addon.JSON = json
        
        AssertFalse(ok)
        AssertEqual(dialog.errorText:GetText(), addon.L_enUS.IMPORT_UNAVAILABLE)
    end)
    
    it("localizes dialog errors", function()
        local dialog = NewDialog()
        helpers.SetLocale("deDE")
        dialog.textInput:SetText("")
        dialog:OnImportClick()
        helpers.SetLocale("enUS")
        
        AssertEqual(dialog.errorText:GetText(), addon.L_deDE.IMPORT_EMPTY)
    end)
end)

-- ============================================================================
-- ImportDialog - buttons
-- ============================================================================

TestRunner:Describe("ImportDialog buttons", function(it)
    it("shows an error and keeps the dialog open for empty input", function()
        local dialog = NewDialog()
        local called = false
        dialog.onImportSuccess = function() called = true end
        dialog:Open()
        
        dialog.importBtn:Click("LeftButton")
        AssertFalse(called)
        AssertTrue(dialog:IsOpen())
        AssertEqual(dialog.errorText:GetText(), addon.L_enUS.IMPORT_EMPTY)
    end)
    
    it("keeps the dialog open and the callback silent for invalid JSON", function()
        local dialog = NewDialog()
        local called = false
        dialog.onImportSuccess = function() called = true end
        dialog:Open()
        dialog.textInput:SetText("not json")
        
        dialog:OnImportClick()
        AssertFalse(called)
        AssertTrue(dialog:IsOpen())
        AssertTrue(dialog.errorFrame:IsVisible())
        AssertNil(dialog:GetImportedData())
    end)
    
    it("hands valid data to the success callback and closes", function()
        local dialog = NewDialog()
        local received
        dialog.onImportSuccess = function(data) received = data end
        dialog:Open()
        dialog.textInput:SetText(FullExport())
        
        dialog.importBtn:Click("LeftButton")
        AssertNotNil(received)
        AssertEqual(#received.members, 3)
        AssertEqual(dialog:GetImportedData(), received)
        AssertFalse(dialog:IsOpen())
        
        dialog:ClearImportedData()
        AssertNil(dialog:GetImportedData())
    end)
    
    it("cancel closes the dialog and calls the cancel callback", function()
        local dialog = NewDialog()
        local cancelled = false
        dialog.onImportCancel = function() cancelled = true end
        dialog:Open()
        
        dialog.cancelBtn:Click("LeftButton")
        AssertTrue(cancelled)
        AssertFalse(dialog:IsOpen())
    end)
end)

-- ============================================================================
-- ImportManager
-- ============================================================================

TestRunner:Describe("ImportManager", function(it)
    it("starts without imported data", function()
        local manager = ImportManager:new()
        AssertNil(manager.lastImportedData)
        AssertNil(manager:GetLastEventName())
        AssertNil(manager:GetLastEventInstance())
        AssertNil(manager:GetLastImportedData())
        AssertEqual(manager:GetLoadedMemberCount(), 0)
    end)
    
    it("rejects invalid dialogs and containers", function()
        local manager = ImportManager:new()
        AssertFalse(manager:SetImportDialog(nil))
        AssertFalse(manager:SetTableContainer(nil))
        AssertFalse(manager:OpenImportDialog())
        AssertFalse(manager:CloseImportDialog())
        AssertFalse(manager:IsImportDialogOpen())
    end)
    
    it("opens and closes the registered dialog", function()
        local manager = ImportManager:new()
        AssertTrue(manager:SetImportDialog(NewDialog()))
        
        AssertFalse(manager:IsImportDialogOpen())
        AssertTrue(manager:OpenImportDialog())
        AssertTrue(manager:IsImportDialogOpen())
        AssertTrue(manager:CloseImportDialog())
        AssertFalse(manager:IsImportDialogOpen())
    end)
    
    it("loads an imported event into the table container", function()
        local container = NewContainer()
        local manager = NewManager(container)
        local completed
        manager.onImportComplete = function(name, instance, count) completed = { name, instance, count } end
        
        local ok, data = NewDialog():ValidateAndParseJSON(FullExport())
        AssertTrue(ok)
        AssertTrue(manager:OnImportSuccess(data))
        
        AssertEqual(manager:GetLastEventName(), "Molten Core Night")
        AssertEqual(manager:GetLastEventInstance(), "Molten Core")
        AssertEqual(manager:GetLastImportedData(), data)
        AssertEqual(manager:GetLoadedMemberCount(), 3)
        AssertEqual(container.members[2].discord.name, "Bob")
        AssertEqual(completed[1], "Molten Core Night")
        AssertEqual(completed[3], 3)
    end)
    
    it("replaces the previous table content on a new import", function()
        local container = NewContainer()
        local manager = NewManager(container)
        local data = ParsedExport()
        
        manager:OnImportSuccess(data)
        manager:OnImportSuccess(data)
        AssertEqual(container.clearCount, 2)
        AssertEqual(manager:GetLoadedMemberCount(), 3)
    end)
    
    it("skips members without role or status", function()
        local container = NewContainer()
        local manager = NewManager(container)
        
        local ok = manager:OnImportSuccess({
            event = { name = "A", instance = "B" },
            members = {
                { discord = { name = "NoRole" }, status = "active" },
                { discord = { name = "Fine" }, role = "DD", status = "active" },
            },
        })
        AssertTrue(ok)
        AssertEqual(manager:GetLoadedMemberCount(), 1)
        AssertEqual(container.members[1].discord.name, "Fine")
    end)
    
    it("reports an error when no member can be loaded", function()
        local manager = NewManager()
        local errorMessage
        manager.onImportError = function(message) errorMessage = message end
        
        local ok = manager:OnImportSuccess({
            event = { name = "A", instance = "B" },
            members = { { discord = { name = "NoRole" } } },
        })
        AssertFalse(ok)
        AssertNotNil(errorMessage)
    end)
    
    it("accepts an event without members", function()
        local container = NewContainer()
        local manager = NewManager(container)
        
        AssertTrue(manager:OnImportSuccess({ event = { name = "A", instance = "B" }, members = {} }))
        AssertEqual(manager:GetLastEventName(), "A")
        AssertEqual(container.clearCount, 1)
    end)
    
    it("needs a table container and data", function()
        local manager = ImportManager:new()
        AssertFalse(manager:OnImportSuccess(nil))
        AssertFalse(manager:OnImportSuccess({ event = { name = "A", instance = "B" }, members = { {} } }))
    end)
    
    it("identifies members by character or discord name", function()
        local manager = ImportManager:new()
        AssertEqual(manager:_GetMemberIdentifier({ char = "Thrall", discord = { name = "Alice" } }), "Thrall")
        AssertEqual(manager:_GetMemberIdentifier({ discord = { name = "Alice" } }), "Alice")
        AssertEqual(manager:_GetMemberIdentifier({}), "Unknown")
        AssertEqual(manager:_GetMemberIdentifier(nil), "Unknown")
    end)
    
    it("summarizes its status", function()
        local manager = NewManager()
        local summary = manager:GetStatusSummary()
        AssertNil(summary.lastEventName)
        AssertEqual(summary.loadedMembers, 0)
        AssertFalse(summary.dialogOpen)
        
        manager:OnImportSuccess(ParsedExport())
        summary = manager:GetStatusSummary()
        AssertEqual(summary.lastEventName, "Molten Core Night")
        AssertEqual(summary.loadedMembers, 3)
    end)
    
    it("resets state and clears the container", function()
        local container = NewContainer()
        local manager = NewManager(container)
        manager:OnImportSuccess(ParsedExport())
        
        manager:Reset()
        AssertNil(manager.lastImportedData)
        AssertNil(manager.lastEventName)
        AssertNil(manager.lastEventInstance)
        AssertEqual(container:GetMemberCount(), 0)
    end)
end)

-- ============================================================================
-- End-to-end: pasted JSON -> dialog -> manager -> table
-- ============================================================================

TestRunner:Describe("Import workflow", function(it)
    it("imports pasted JSON through dialog and manager", function()
        local container = NewContainer()
        local manager = NewManager(container)
        local dialog = NewDialog()
        manager:SetImportDialog(dialog)
        
        manager:OpenImportDialog()
        dialog.textInput:SetText(FullExport())
        dialog.importBtn:Click("LeftButton")
        
        AssertFalse(manager:IsImportDialogOpen())
        AssertEqual(manager:GetLastEventName(), "Molten Core Night")
        AssertEqual(manager:GetLoadedMemberCount(), 3)
        AssertNil(container.members[2].char)
    end)
    
    it("leaves the table untouched when the JSON is invalid", function()
        local container = NewContainer()
        local manager = NewManager(container)
        local dialog = NewDialog()
        manager:SetImportDialog(dialog)
        
        manager:OpenImportDialog()
        dialog.textInput:SetText(Export({ Member({ role = '"Bard"' }) }))
        dialog:OnImportClick()
        
        AssertTrue(manager:IsImportDialogOpen())
        AssertEqual(container.clearCount, 0)
        AssertNil(manager:GetLastEventName())
    end)
end)

TestRunner:Run()
