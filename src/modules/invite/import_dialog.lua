-- SlowedDownInviteTool - Import Dialog Component
-- Dialog for importing JSON event data from WoWGroupPlanner

local addonName, addon = ...

local MAX_DISPLAYED_ERRORS = 5

local DIALOG_WIDTH = 600
local DIALOG_HEIGHT = 440
local PADDING = 12
local HEADER_HEIGHT = 28
local BUTTON_WIDTH = 110
local BUTTON_HEIGHT = 26
local ERROR_HEIGHT = 64
local CONTENT_WIDTH = DIALOG_WIDTH - PADDING * 2

-- ============================================================================
-- Import Dialog Class
-- ============================================================================

local ImportDialog = {}
ImportDialog.__index = ImportDialog

function ImportDialog:new(parent)
    local self = setmetatable({}, ImportDialog)
    
    if not parent then
        addon.log.warn("ImportDialog: No parent provided")
        return self
    end
    
    self.parent = parent
    self.isOpen = false
    
    -- Dialog frame (modal), flat EllesmereUI-style panel
    self.frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    self.frame:SetFrameStrata("DIALOG")
    self.frame:SetSize(DIALOG_WIDTH, DIALOG_HEIGHT)
    self.frame:SetPoint("CENTER", parent, "CENTER", 0, 0)
    self.frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    self.frame:SetBackdropColor(0.08, 0.08, 0.1, 0.98)
    self.frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 0.8)
    self.frame:EnableMouse(true)
    self.frame:SetMovable(true)
    self.frame:SetResizable(false)
    self.frame:Hide()
    
    -- Title bar
    self:CreateTitleBar()
    
    -- Instructions
    self:CreateInstructions()
    
    -- Text input
    self:CreateTextInput()
    
    -- Error display
    self:CreateErrorDisplay()
    
    -- Buttons
    self:CreateButtons()
    
    -- Data
    self.importedData = nil
    self.validationErrors = {}
    
    -- Callbacks
    self.onImportSuccess = nil
    self.onImportCancel = nil
    
    addon.log.debug("ImportDialog created")
    
    return self
end

-- ============================================================================
-- UI Creation
-- ============================================================================

function ImportDialog:CreateTitleBar()
    local header = CreateFrame("Frame", nil, self.frame, "BackdropTemplate")
    header:SetHeight(HEADER_HEIGHT)
    header:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", self.frame, "TOPRIGHT", -1, -1)
    header:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    header:SetBackdropColor(0.15, 0.15, 0.18, 1.0)
    self.header = header
    
    local titleBar = header:CreateFontString(nil, "OVERLAY", "SDIT_FontNormal")
    titleBar:SetPoint("LEFT", header, "LEFT", PADDING - 1, 0)
    titleBar:SetText(addon.L.IMPORT_DIALOG_TITLE)
    titleBar:SetTextColor(0.95, 0.95, 1.0, 1.0)
    
    self.titleBar = titleBar
end

function ImportDialog:CreateInstructions()
    local instructions = self.frame:CreateFontString(nil, "OVERLAY", "SDIT_FontSmall")
    instructions:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PADDING, -(HEADER_HEIGHT + 10))
    instructions:SetWidth(CONTENT_WIDTH)
    instructions:SetJustifyH("LEFT")
    instructions:SetNonSpaceWrap(true)
    instructions:SetText(addon.L.IMPORT_DIALOG_DESC)
    instructions:SetTextColor(0.7, 0.7, 0.75, 1.0)
    
    self.instructions = instructions
end

function ImportDialog:CreateTextInput()
    local TextInputField = addon.TextInputField
    
    -- The input fills the space between the instructions and the error area / button row.
    local top = HEADER_HEIGHT + 10 + 22
    local bottom = PADDING + BUTTON_HEIGHT + 8 + ERROR_HEIGHT + 8
    
    self.textInput = TextInputField:new(self.frame, CONTENT_WIDTH, DIALOG_HEIGHT - top - bottom)
    self.textInput.frame:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PADDING, -top)
    self.textInput:SetFocus()
    
    -- Setup paste callback
    self.textInput.onTextChanged = function(text)
        self:OnTextChanged(text)
    end
end

function ImportDialog:CreateErrorDisplay()
    -- Error frame sits between the text input and the button row
    self.errorFrame = CreateFrame("Frame", nil, self.frame, "BackdropTemplate")
    self.errorFrame:SetSize(CONTENT_WIDTH, ERROR_HEIGHT)
    self.errorFrame:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", PADDING, PADDING + BUTTON_HEIGHT + 8)
    self.errorFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    self.errorFrame:SetBackdropColor(0.15, 0.06, 0.06, 0.9)
    self.errorFrame:SetBackdropBorderColor(0.6, 0.2, 0.2, 0.8)
    self.errorFrame:Hide()
    
    -- Error text
    self.errorText = self.errorFrame:CreateFontString(nil, "OVERLAY", "SDIT_FontSmall")
    self.errorText:SetPoint("TOPLEFT", self.errorFrame, "TOPLEFT", 6, -5)
    self.errorText:SetWidth(CONTENT_WIDTH - 12)
    self.errorText:SetJustifyH("LEFT")
    self.errorText:SetNonSpaceWrap(true)
    self.errorText:SetText("")
    self.errorText:SetTextColor(1.0, 0.4, 0.4, 1.0)
end

function ImportDialog:CreateButtons()
    local Styles = addon.Styles
    
    -- Cancel button (left)
    self.cancelBtn = Styles.CreateFlatButton(self.frame, nil, BUTTON_WIDTH, BUTTON_HEIGHT, addon.L.BUTTON_CANCEL)
    self.cancelBtn:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", PADDING, PADDING)
    self.cancelBtn:SetScript("OnClick", function()
        self:OnCancelClick()
    end)
    
    -- Import button (right)
    self.importBtn = Styles.CreateFlatButton(self.frame, nil, BUTTON_WIDTH, BUTTON_HEIGHT, addon.L.BUTTON_IMPORT)
    self.importBtn:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -PADDING, PADDING)
    self.importBtn:SetScript("OnClick", function()
        self:OnImportClick()
    end)
end

-- ============================================================================
-- Event Handlers
-- ============================================================================

function ImportDialog:OnTextChanged(text)
    -- Clear error display on new input
    if text and text ~= "" then
        self:HideErrors()
    end
end

function ImportDialog:OnImportClick()
    local text = self.textInput:GetText()
    
    if not text or text == "" then
        self:ShowError(addon.L.IMPORT_EMPTY)
        addon.log.warn("ImportDialog: Empty JSON string")
        return
    end
    
    -- Parse JSON
    local success, data = self:ValidateAndParseJSON(text)
    
    if not success then
        addon.log.warn("ImportDialog: JSON validation failed")
        return
    end
    
    -- Store imported data
    self.importedData = data
    
    addon.log.debug("ImportDialog: JSON imported successfully")
    
    -- Call success callback
    if self.onImportSuccess then
        self.onImportSuccess(data)
    end
    
    -- Close dialog
    self:Close()
end

function ImportDialog:OnCancelClick()
    self:Close()
    
    if self.onImportCancel then
        self.onImportCancel()
    end
end

-- ============================================================================
-- JSON Validation & Parsing
-- ============================================================================

function ImportDialog:ValidateAndParseJSON(text)
    local L = addon.L
    local json = addon.JSON
    local validatorClass = addon.Validator
    local wowValidators = addon.WoWValidators
    
    if not json or not validatorClass or not wowValidators then
        self:ShowError(L.IMPORT_UNAVAILABLE)
        return false
    end
    
    local data, parseError = json:Decode(text)
    
    if data == nil then
        self:ShowError(L.IMPORT_INVALID_JSON .. "\n\n" .. string.format(L.ERROR_PARSE_JSON, tostring(parseError)))
        addon.log.error("ImportDialog: JSON parse error: %s", tostring(parseError))
        return false
    end
    
    local errors = self:ValidateImportData(data)
    
    if #errors > 0 then
        local errorList = {}
        
        for i, err in ipairs(errors) do
            if i > MAX_DISPLAYED_ERRORS then
                table.insert(errorList, string.format(L.IMPORT_MORE_ERRORS, #errors - MAX_DISPLAYED_ERRORS))
                break
            end
            table.insert(errorList, string.format("%d. %s", i, err))
        end
        
        self:ShowError(L.IMPORT_VALIDATION_FAILED .. "\n\n" .. table.concat(errorList, "\n"))
        addon.log.error("ImportDialog: Validation failed: %s", table.concat(errors, ", "))
        return false
    end
    
    addon.log.debug("ImportDialog: JSON validated successfully")
    
    return true, data
end

-- Returns a list of error messages (empty when the payload is valid).
-- JSON null values are absent after decoding, so optional "char"/"note" fields just validate as missing.
function ImportDialog:ValidateImportData(data)
    local L = addon.L
    local errors = {}
    
    if type(data) ~= "table" or type(data.event) ~= "table" then
        table.insert(errors, L.VALIDATION_MISSING_EVENT)
        return errors
    end
    
    if type(data.members) ~= "table" then
        table.insert(errors, L.VALIDATION_MISSING_MEMBERS)
        return errors
    end
    
    local eventValidator = addon.Validator:new()
    addon.WoWValidators:ValidateEventObject({
        name = data.event.name,
        instance = data.event.instance,
        members = data.members,
    }, eventValidator)
    
    for _, err in ipairs(eventValidator:GetErrors()) do
        table.insert(errors, err)
    end
    
    for index, member in ipairs(data.members) do
        local memberValidator = addon.Validator:new()
        addon.WoWValidators:ValidateMemberObject(member, memberValidator)
        
        for _, err in ipairs(memberValidator:GetErrors()) do
            table.insert(errors, string.format(L.IMPORT_MEMBER_ERROR, index, err))
        end
    end
    
    return errors
end

-- ============================================================================
-- Error Display
-- ============================================================================

function ImportDialog:ShowError(message)
    if not self.errorText then return false end
    
    self.errorText:SetText(message)
    self.errorFrame:Show()
    
    addon.log.debug("ImportDialog: Error displayed: %s", message)
    
    return true
end

function ImportDialog:HideErrors()
    if self.errorFrame then
        self.errorFrame:Hide()
    end
    if self.errorText then
        self.errorText:SetText("")
    end
end

-- ============================================================================
-- Dialog Management
-- ============================================================================

function ImportDialog:Open()
    if not self.frame then return false end
    
    self.frame:Show()
    self.isOpen = true
    
    -- Clear and focus
    self.textInput:Clear()
    self.textInput:SetFocus()
    self:HideErrors()
    
    addon.log.debug("ImportDialog opened")
    
    return true
end

function ImportDialog:Close()
    if not self.frame then return false end
    
    self.frame:Hide()
    self.isOpen = false
    self.textInput:Clear()
    self:HideErrors()
    
    addon.log.debug("ImportDialog closed")
    
    return true
end

function ImportDialog:IsOpen()
    return self.isOpen
end

function ImportDialog:Toggle()
    if self:IsOpen() then
        self:Close()
    else
        self:Open()
    end
end

-- ============================================================================
-- Data Access
-- ============================================================================

function ImportDialog:GetImportedData()
    return self.importedData
end

function ImportDialog:ClearImportedData()
    self.importedData = nil
    self.validationErrors = {}
end

-- ============================================================================
-- Cleanup
-- ============================================================================

function ImportDialog:Destroy()
    if self.textInput then
        self.textInput:Destroy()
        self.textInput = nil
    end
    
    if self.frame then
        self.frame:Hide()
        self.frame = nil
    end
    
    addon.log.debug("ImportDialog destroyed")
end

-- ============================================================================
-- Export
-- ============================================================================

addon.ImportDialog = ImportDialog
addon.ui.ImportDialog = ImportDialog

addon.log.debug("Import dialog component loaded")

return ImportDialog
