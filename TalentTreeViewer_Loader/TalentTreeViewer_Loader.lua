local name, ns = ...;
local displayName = 'Talent Tree Viewer';

local gameType = (C_AddOns.GetAddOnMetadata(name, "X-GameType") or GetGameType()):lower();
local gameFamily = (C_AddOns.GetAddOnMetadata(name, "X-GameFamily") or GetGameFamily()):lower();
local is4E = gameType == "camelot";
local isRetail = gameType == "standard";

if gameFamily ~= "mainline" then
    print(displayName, 'only works in Retail and WoW Forever');

    return;
end

--- @class TalentViewerLoader
local TVLoader = {};
_G.TalentViewerLoader = TVLoader;

local LibDBIcon = LibStub('LibDBIcon-1.0');
local L = ns.L;
local lodAddonName = isRetail and 'TalentTreeViewer_TWW' or 'TalentTreeViewer_4E';

local frame = CreateFrame('Frame');
frame:HookScript('OnEvent', function(_, event, ...) TVLoader[event](TVLoader, event, ...); end);
frame:RegisterEvent('ADDON_LOADED');

function TVLoader:ADDON_LOADED(_, addonName)
    if addonName == name then
        self:OnInitialize();
        if (C_AddOns.IsAddOnLoaded('BlizzMove')) then self:RegisterToBlizzMove(); end
    end
    if addonName == 'Blizzard_PlayerSpells' then
        self:AddButtonToBlizzardTalentFrame();
        self:HookIntoBlizzardImport();
    end
end

function TVLoader:OnInitialize()
    local defaults = {
        ldbOptions = { hide = false },
        ignoreRestrictions = false,
    };

    TalentTreeViewerDB = TalentTreeViewerDB or {};
    self.db = TalentTreeViewerDB;

    for key, value in pairs(defaults) do
        if self.db[key] == nil then
            self.db[key] = value;
        end
    end

    local dataObject = LibStub('LibDataBroker-1.1'):NewDataObject(
        displayName,
        {
            type = 'launcher',
            text = displayName,
            icon = 'interface/icons/inv_inscription_talenttome01.blp',
            OnClick = function()
                if IsShiftKeyDown() then
                    self.db.ldbOptions.hide = true;
                    LibDBIcon:Hide(displayName);
                    print(L['Minimap button hidden. Use |cffeda55f/tv reset|r to restore.']);

                    return;
                end
                self:ToggleTalentView();
            end,
            OnTooltipShow = function(tooltip)
                tooltip:AddLine(displayName);
                tooltip:AddLine(L['|cffeda55fClick|r to view the talents for any spec.']);
                tooltip:AddLine(L['|cffeda55fShift-Click|r to hide this button. (|cffeda55f/tv reset|r to restore)']);
            end,
        }
    );
    LibDBIcon:Register(displayName, dataObject, self.db.ldbOptions);
    LibDBIcon:AddButtonToCompartment(displayName);

    SLASH_TALENT_VIEWER1 = '/tv';
    SLASH_TALENT_VIEWER2 = '/talentviewer';
    SLASH_TALENT_VIEWER3 = '/talenttreeviewer';
    SlashCmdList['TALENT_VIEWER'] = function(message)
        if message == 'reset' then
            wipe(self.db.ldbOptions);
            self.db.ldbOptions.hide = false;
            self.db.lastSelected = nil;

            LibDBIcon:Hide(displayName);
            LibDBIcon:Show(displayName);

            return;
        end
        self:ToggleTalentView();
    end
end

function TVLoader:AddButtonToBlizzardTalentFrame()
    local button = CreateFrame('Button', nil, PlayerSpellsFrame, 'UIPanelButtonTemplate');
    PlayerSpellsFrame.TalentTreeViewer_OpenViewerButton = button;
    button:SetText('Talent Viewer');
    button:SetSize(100, 22);
    button:SetPoint('TOPRIGHT', PlayerSpellsFrame, 'TOPRIGHT', -44, 0);
    button:SetScript('OnClick', function()
        self:ToggleTalentView();
    end);
    button:SetFrameStrata('HIGH');
end

function TVLoader:HookIntoBlizzardImport()
    StaticPopupDialogs["TalentViewerDefaultImportFailedDialog"] = {
        text = LOADOUT_ERROR_WRONG_SPEC .. "\n\n" .. L["Would you like to open the build in Talent Viewer instead?"],
        button1 = OKAY,
        button2 = CLOSE,
        OnAccept = function(dialog)
            ClassTalentLoadoutImportDialog:OnCancel();
            self:GetTalentViewer():ImportLoadout(self.importString);
            dialog:Hide();
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    };

    local lastError;
    local talentsTab = PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame;
    hooksecurefunc(talentsTab, 'ImportLoadout', function(_, str)
        if lastError == LOADOUT_ERROR_WRONG_SPEC then
            StaticPopup_Hide('LOADOUT_IMPORT_ERROR_DIALOG');

            self:ShowImportFailedDialog(str);
        end
        lastError = nil;
    end);
    hooksecurefunc(talentsTab, 'ShowImportError', function(_, error)
        lastError = error;
    end);
end

function TVLoader:ShowImportFailedDialog(importString)
    self.importString = importString;
    StaticPopup_Show('TalentViewerDefaultImportFailedDialog');
end

function TVLoader:ToggleTalentView()
    self:GetTalentViewer():ToggleTalentView();
end

function TVLoader:LoadTalentViewer()
    -- force enable, in case someone disabled the lod addon
    C_AddOns.EnableAddOn(lodAddonName, UnitGUID('player'));
    C_AddOns.LoadAddOn(lodAddonName);
end

function TVLoader:GetLodAddonName()
    return lodAddonName;
end

--- @return TalentViewerTWW
function TVLoader:GetTalentViewer()
    self:LoadTalentViewer();

    return _G.TalentViewer;
end

function TVLoader:RegisterToBlizzMove()
    if not BlizzMoveAPI then return; end
    BlizzMoveAPI:RegisterAddOnFrames({
        [lodAddonName] = {
            ['TalentViewer_DF'] = {
                SubFrames = isRetail and {
                    ['TalentViewer_DF.Talents.ButtonsParent'] = {},
                } or nil,
            },
        },
    });
end
