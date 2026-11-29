-- SlowedDownInviteTool - Import Dialog Component
-- Dialog for importing JSON event data from WoWGroupPlanner

local addonName, addon = ...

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
    
    -- Dialog frame (modal)
    self.frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    self.frame:SetSize(600, 500)
    self.frame:SetPoint("CENTER", parent, "CENTER", 0, 0)
    self.frame:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 2,
        insets = { left = 2, right = 2, top = 2, bottom = 2 }
    })
    self.frame:SetBackdropColor(0.08, 0.08, 0.1, 0.95)
    self.frame:SetBackdropBorderColor(0.3, 0.3, 0.35, 1.0)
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
    local titleBar = self.frame:CreateFontString(nil, "OVERLAY")
    titleBar:SetFont("Fonts/FRIZQT__.TTF", 14, "OUTLINE")
    titleBar:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 10, -10)
    titleBar:SetText("JSON Import - WoWGroupPlanner")
    titleBar:SetTextColor(0.9, 0.9, 0.95, 1.0)
    
    self.titleBar = titleBar
end

function ImportDialog:CreateInstructions()
    local instructions = self.frame:CreateFontString(nil, "OVERLAY")
    instructions:SetFont("Fonts/FRIZQT__.TTF", 11, "OUTLINE")
    instructions:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 10, -35)
    instructions:SetWidth(580)
    instructions:SetJustifyH("LEFT")
    instructions:SetNonSpaceWrap(true)
    instructions:SetText("Paste JSON export from WoWGroupPlanner. Ctrl+V or right-click to paste.")
    instructions:SetTextColor(0.7, 0.7, 0.75, 0.9)
    
    self.instructions = instructions
end

function ImportDialog:CreateTextInput()
    local TextInputField = addon.TextInputField
    
    self.textInput = TextInputField:new(self.frame, 580, 250)
    self.textInput.frame:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 10, -60)
    self.textInput:SetFocus()
    
    -- Setup paste callback
    self.textInput.onTextChanged = function(text)
        self:OnTextChanged(text)
    end
end

function ImportDialog:CreateErrorDisplay()
    -- Error frame (scrollable list)
    self.errorFrame = CreateFrame("Frame", nil, self.frame, "BackdropTemplate")
    self.errorFrame:SetSize(580, 90)
    self.errorFrame:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 10, -320)
    self.errorFrame:SetBackdrop({
        bgFile = "Interface/Tooltips/UI-Tooltip-Background",
        edgeFile = "Interface/Tooltips/UI-Tooltip-Border",
        tile = true,
        tileSize = 16,
        edgeSize = 1,
        insets = { left = 1, right = 1, top = 1, bottom = 1 }
    })
    self.errorFrame:SetBackdropColor(0.1, 0.05, 0.05, 0.6)
    self.errorFrame:SetBackdropBorderColor(0.5, 0.2, 0.2, 0.6)
    self.errorFrame:Hide()
    
    -- Error text
    self.errorText = self.errorFrame:CreateFontString(nil, "OVERLAY")
    self.errorText:SetFont("Fonts/FRIZQT__.TTF", 10, "OUTLINE")
    self.errorText:SetPoint("TOPLEFT", self.errorFrame, "TOPLEFT", 5, -5)
    self.errorText:SetWidth(570)
    self.errorText:SetJustifyH("LEFT")
    self.errorText:SetNonSpaceWrap(true)
    self.errorText:SetText("")
    self.errorText:SetTextColor(1.0, 0.3, 0.3, 1.0)
end

function ImportDialog:CreateButtons()
    local buttonY = -430
    
    -- Import button
    self.importBtn = CreateFrame("Button", nil, self.frame, "GameMenuButtonTemplate")
    self.importBtn:SetSize(120, 30)
    self.importBtn:SetPoint("BOTTOMLEFT", self.frame, "BOTTOMLEFT", 10, 10)
    self.importBtn:SetText("Importieren")
    self.importBtn:SetScript("OnClick", function()
        self:OnImportClick()
    end)
    
    -- Cancel button
    self.cancelBtn = CreateFrame("Button", nil, self.frame, "GameMenuButtonTemplate")
    self.cancelBtn:SetSize(120, 30)
    self.cancelBtn:SetPoint("BOTTOMRIGHT", self.frame, "BOTTOMRIGHT", -10, 10)
    self.cancelBtn:SetText("Abbrechen")
    self.cancelBtn:SetScript("OnClick", function()
        self:OnCancelClick()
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
        self:ShowError("JSON-String ist leer. Bitte JSON einfügen.")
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
    local parser = addon.JsonParser
    local validator = addon.Validator
    
    if not parser or not validator then
        self:ShowError("JSON Parser oder Validator nicht verfügbar")
        return false
    end
    
    -- Parse JSON
    local success, data = parser:Parse(text)
    
    if not success then
        self:ShowError("JSON Parsing Error: Ungültiges JSON-Format\n\n" .. tostring(data))
        addon.log.error("ImportDialog: JSON parse error: %s", tostring(data))
        return false
    end
    
    if not data then
        self:ShowError("JSON Parsing Error: Keine Daten geparst")
        return false
    end
    
    -- Validate against schema
    local eventValidator = addon.EventDataValidator:new()
    local isValid, errors = eventValidator:Validate(data)
    
    if not isValid then
        local errorList = ""
        
        if errors and #errors > 0 then
            for i, err in ipairs(errors) do
                errorList = errorList .. string.format("%d. %s\n", i, err)
                if i >= 5 then
                    errorList = errorList .. "... (" .. (#errors - 5) .. " weitere Fehler)"
                    break
                end
            end
        else
            errorList = "Validierung fehlgeschlagen"
        end
        
        self:ShowError("Validierungs-Fehler:\n\n" .. errorList)
        addon.log.error("ImportDialog: Validation failed: %s", table.concat(errors, ", "))
        return false
    end
    
    addon.log.debug("ImportDialog: JSON validated successfully")
    
    return true, data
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
