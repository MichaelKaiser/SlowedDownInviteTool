# Phase 10: Advanced Localization - STATUS

**Start Date:** 2026-11-29  
**Status:** 🔄 IN PROGRESS  
**Est. Completion:** 2026-11-29  

---

## 📋 Objectives

Phase 10 completes comprehensive multi-language support for the addon across all UI components and configuration options. This includes:

1. **Context-Aware Translations** - Support for language-specific formatting, pluralization
2. **UI Module Localization** - Audit all 12 UI modules for hardcoded strings
3. **Configuration Strings** - Complete AceConfig localization (Phase 9 UI strings)
4. **Extended Translation Sets** - Additional strings for error handling, tooltips, help text
5. **Dynamic Formatting** - Number formatting (German: 1.000, English: 1,000)
6. **Pluralization Support** - Proper German/English plural forms

---

## 🎯 Requirements

### Localization Keys to Add (Estimated 80+ strings)

#### UI Components (12 modules)
- MainWindow: minimize, close button hints, window state
- TableContainer: "Member Count" (singular/plural)
- CategoryRow: expand/collapse hints, member count formatting
- CharacterRow: zone display, status badges, tooltip hints
- Dropdown: "Select character", "No guild members online", empty selection
- Checkbox: tooltip hints (checked/unchecked/locked states)
- ImportDialog: input hints, validation messages, success/error feedback
- FeedbackDisplay: toast notification messages (success, error, warning)
- TextInput: placeholder text, helper text, character count
- Styles: (documentation only, no UI strings)
- MinimapButton: button tooltip (already exists, verify)
- WindowManager: state names, debug messages

#### Configuration UI (Phase 9)
- All 12 configuration options (category headers, descriptions, tooltips)
- Validation error messages for config values
- Help text for each setting

#### Error Handling
- Comprehensive error messages in English and German
- Validation failure descriptions
- Network/guild API error messages

#### Number & Date Formatting
- German: "1.000" (thousands separator is dot)
- English: "1,000" (thousands separator is comma)
- Member count display: "3 Mitglieder" vs "3 Members"

#### Pluralization
- German: Singular "1 Charakter" / Plural "2 Charaktere"
- English: Singular "1 character" / Plural "2 characters"

---

## 📊 Expected Deliverables

### Code Changes
1. **src/locales/locale.lua** (Enhanced, ~100 LOC)
   - Add helper functions for formatting
   - Add pluralization support
   - Add number/currency formatting
   - Cache active locale for performance

2. **src/locales/deDE.lua** (Expanded, ~200 LOC)
   - 80+ additional translation keys
   - Pluralization rule implementation
   - Context-specific strings

3. **src/locales/enUS.lua** (Expanded, ~200 LOC)
   - 80+ additional translation keys matching deDE
   - English pluralization rules
   - Context-specific strings

4. **src/utils/localization_helper.lua** (NEW, ~150 LOC)
   - Pluralization function
   - Number formatting functions
   - String interpolation utilities
   - Locale detection helpers

5. **UI Module Audits** (12 files, 10-20 LOC each)
   - Replace hardcoded strings with L[] calls
   - Add localization imports where missing
   - Verify all tooltips use L[]
   - Document any context-specific strings

### Test Suite
- **tests/test_phase10_localization.lua** (NEW, ~400 LOC)
  - 50+ unit tests covering:
    - Locale detection
    - Number formatting (DE/EN)
    - Pluralization rules
    - String interpolation
    - Missing key handling
    - All 80+ new keys present in both locales
    - UI integration tests

### Documentation
- **doc/PHASE_10_STATUS.md** - This file
- **doc/PHASE_10_COMPLETE.md** - Final implementation details
- **doc/PHASE_10_SUMMARY.md** - Feature summary and stats
- **doc/PHASE_10_REPORT.md** - Technical report with examples

---

## 🔧 Implementation Plan

### Step 1: Enhance Localization Framework (60 LOC)
- Add helper functions to locale.lua
- Implement pluralization support
- Add number formatting functions

### Step 2: Expand Localization Keys (400 LOC)
- Add 80+ new keys to deDE.lua
- Add 80+ new keys to enUS.lua
- Ensure parity between both languages

### Step 3: Create Localization Helper (150 LOC)
- Build localization_helper.lua module
- Implement German/English-specific formatting
- Add caching and performance optimizations

### Step 4: Audit UI Modules (120 LOC)
- Review all 12 UI modules
- Replace hardcoded strings with L[] calls
- Add missing imports

### Step 5: Create Test Suite (400 LOC)
- Build comprehensive test suite
- Test all formatting functions
- Verify all keys exist in both locales
- Test UI module integration

### Step 6: Git Commit & Documentation
- Create commit with all changes
- Write completion documentation
- Update STATUS.md

---

## 📈 Quality Metrics

### Test Coverage
- **Target:** 50+ unit tests
- **Focus:** Localization functions, formatting, pluralization
- **Pass Rate Target:** 100%

### Code Quality
- All strings should use L[] format
- All locales should have matching keys
- Helper functions well-documented

### Performance
- Locale detected once at startup
- Formatting functions use caching
- No string concatenation in render loops

---

## ✅ Verification Checklist

Before considering Phase 10 complete:

- [ ] All 80+ new strings added to deDE.lua
- [ ] All 80+ new strings added to enUS.lua
- [ ] Parity verified (all keys in both files)
- [ ] 50+ unit tests created and passing
- [ ] All 12 UI modules reviewed for hardcoded strings
- [ ] Number formatting works (1.000 for DE, 1,000 for EN)
- [ ] Pluralization rules implemented and tested
- [ ] Localization helper module functional
- [ ] No hardcoded strings remain in UI code
- [ ] All tooltips use L[] format
- [ ] Configuration UI strings localized
- [ ] Git commit created successfully
- [ ] Documentation complete

---

## 🎯 Success Criteria

✅ **Phase 10 is complete when:**

1. All UI modules use L[] for text display
2. 80+ new localization keys exist in both deDE.lua and enUS.lua
3. Number/date formatting works correctly for both languages
4. Pluralization rules implemented and tested
5. 50+ unit tests all passing
6. Zero hardcoded strings in production code
7. All tooltips and error messages localized
8. Configuration UI fully localized
9. Git commit made with descriptive message
10. Complete documentation created

---

## 📊 Token Budget

**Phase 10 Estimated Budget:** ~10,000 tokens

- Framework enhancement: 2,000 tokens
- Localization expansion: 2,500 tokens
- Helper module creation: 1,500 tokens
- UI module audits: 1,000 tokens
- Test suite: 2,000 tokens
- Documentation: 1,000 tokens

**Current Project Total:** ~161,500 / 200,000 tokens used (80.75%)  
**Remaining for Phases 11-18:** ~38,500 tokens

---

## 📝 Notes

- Phase 10 is primarily about expanding existing localization, not adding new features
- Expect moderate token usage due to testing requirements
- Performance is critical - avoid expensive operations during formatting
- Pluralization is complex in German (3 forms possible)
- Number formatting must respect locale conventions

---

**Last Updated:** 2026-11-29  
**Next Phase:** Phase 11 - Design Polishing
