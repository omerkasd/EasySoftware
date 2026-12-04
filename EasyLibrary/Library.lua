local cloneref = (cloneref or clonereference or function(instance: any)
	return instance
end)
local InputService: UserInputService = cloneref(game:GetService("UserInputService"))
local TextService: TextService = cloneref(game:GetService("TextService"))
local CoreGui: CoreGui = cloneref(game:GetService("CoreGui"))
local Teams: Teams = cloneref(game:GetService("Teams"))
local Players: Players = cloneref(game:GetService("Players"))
local RunService: RunService = cloneref(game:GetService("RunService"))
local TweenService: TweenService = cloneref(game:GetService("TweenService"))

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()
local Mouse = cloneref(LocalPlayer:GetMouse())

local DrawingLib = { drawing_replaced = true, new = function(...) error("Drawing is not supported.") end }
local IsBadDrawingLib = false

if typeof(getgenv) == "function" and typeof(getgenv().Drawing) == "table" then
    DrawingLib = getgenv().Drawing
end

local setclipboard = setclipboard or nil
local getgenv = getgenv or function()
	return shared
end
local ProtectGui = protectgui or (syn and syn.protect_gui) or function() end
local GetHUI = gethui or function()
	return CoreGui
end

local assert = function(condition, errorMessage)
	if not condition then
		error(if errorMessage then errorMessage else "assert failed", 3)
	end
end

local function SafeParentUI(Instance: Instance, Parent: Instance | () -> Instance)
	local success, _error = pcall(function()
		if not Parent then
			Parent = CoreGui
		end

		local DestinationParent
		if typeof(Parent) == "function" then
			DestinationParent = Parent()
		else
			DestinationParent = Parent
		end

		Instance.Parent = DestinationParent
	end)

	if not (success and Instance.Parent) then
		Instance.Parent = LocalPlayer:WaitForChild("PlayerGui", math.huge)
	end
end

local function ParentUI(UI: Instance, SkipHiddenUI: boolean?)
	if SkipHiddenUI then
		SafeParentUI(UI, CoreGui)
		return
	end

	pcall(ProtectGui, UI)
	SafeParentUI(UI, GetHUI)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
ScreenGui.DisplayOrder = 999
ScreenGui.ResetOnSpawn = false
ParentUI(ScreenGui)

local ModalElement = Instance.new("TextButton")
ModalElement.BackgroundTransparency = 1
ModalElement.Modal = false
ModalElement.Size = UDim2.fromScale(0, 0)
ModalElement.AnchorPoint = Vector2.zero
ModalElement.Text = ""
ModalElement.ZIndex = -999
ModalElement.Parent = ScreenGui

local LibraryMainOuterFrame = nil

local Toggles = {}
local Options = {}
local Labels = {}
local Buttons = {}
local Tooltips = {}
local Dialogues = {}

-- https://github.com/deividcomsono/Obsidian/blob/main/Library.lua#L30
local BaseURL = "https://raw.githubusercontent.com/omerkasd/EasySoftware/refs/heads/main/EasyLibrary/"
local CustomImageManager = {}
local CustomImageManagerAssets = {
    Cursor = {
        RobloxId = 9619665977,
        Path = "LinoriaLib/assets/Cursor.png",
        URL = BaseURL .. "assets/Cursor.png",

        Id = nil,
    },

    DropdownArrow = {
        RobloxId = 6282522798,
        Path = "LinoriaLib/assets/DropdownArrow.png",
        URL = BaseURL .. "assets/DropdownArrow.png",

        Id = nil,
    },

    Checker = {
        RobloxId = 12977615774,
        Path = "LinoriaLib/assets/Checker.png",
        URL = BaseURL .. "assets/Checker.png",

        Id = nil,
    },

    CheckerLong = {
        RobloxId = 12978095818,
        Path = "LinoriaLib/assets/CheckerLong.png",
        URL = BaseURL .. "assets/CheckerLong.png",

        Id = nil,
    },

    SaturationMap = {
        RobloxId = 4155801252,
        Path = "LinoriaLib/assets/SaturationMap.png",
        URL = BaseURL .. "assets/SaturationMap.png",

        Id = nil,
    }
}
do
    local function RecursiveCreatePath(Path: string, IsFile: boolean?)
        if not isfolder or not makefolder then
            return
        end

        local Segments = Path:split("/")
        local TraversedPath = ""

        if IsFile then
            table.remove(Segments, #Segments)
        end

        for _, Segment in ipairs(Segments) do
            if not isfolder(TraversedPath .. Segment) then
                makefolder(TraversedPath .. Segment)
            end

            TraversedPath = TraversedPath .. Segment .. "/"
        end

        return TraversedPath
    end

    function CustomImageManager.AddAsset(AssetName: string, RobloxAssetId: number, URL: string, ForceRedownload: boolean?)
        if CustomImageManagerAssets[AssetName] ~= nil then
            error(string.format("Asset %q already exists", AssetName))
        end

        assert(typeof(RobloxAssetId) == "number", "RobloxAssetId must be a number")

        CustomImageManagerAssets[AssetName] = {
            RobloxId = RobloxAssetId,
            Path = string.format("Obsidian/custom_assets/%s", AssetName),
            URL = URL,

            Id = nil,
        }

        CustomImageManager.DownloadAsset(AssetName, ForceRedownload)
    end

    function CustomImageManager.GetAsset(AssetName: string)
        if not CustomImageManagerAssets[AssetName] then
            return nil
        end

        local AssetData = CustomImageManagerAssets[AssetName]
        if AssetData.Id then
            return AssetData.Id
        end

        local AssetID = string.format("rbxassetid://%s", AssetData.RobloxId)

        if getcustomasset then
            local Success, NewID = pcall(getcustomasset, AssetData.Path)

            if Success and NewID then
                AssetID = NewID
            end
        end

        AssetData.Id = AssetID
        return AssetID
    end

    function CustomImageManager.DownloadAsset(AssetName: string, ForceRedownload: boolean?)
        if not getcustomasset or not writefile or not isfile then
            return false, "missing functions"
        end

        local AssetData = CustomImageManagerAssets[AssetName]

        RecursiveCreatePath(AssetData.Path, true)

        if ForceRedownload ~= true and isfile(AssetData.Path) then
            return true, nil
        end

        local success, errorMessage = pcall(function()
            writefile(AssetData.Path, game:HttpGet(AssetData.URL))
        end)

        return success, errorMessage
    end

    for AssetName, _ in CustomImageManagerAssets do
        CustomImageManager.DownloadAsset(AssetName)
    end
end

local DPIScale = 1;
local Library = {
    Registry = {};
    RegistryMap = {};
    HudRegistry = {};

    -- colors and font --
    FontColor = Color3.fromRGB(200, 200, 200);
    MainColor = Color3.fromRGB(28, 28, 28);
    BackgroundColor = Color3.fromRGB(20, 20, 20);

    AccentColor = Color3.fromRGB(255, 255, 255);
    DisabledAccentColor = Color3.fromRGB(142, 142, 142);

    OutlineColor = Color3.fromRGB(50, 50, 50);
    DisabledOutlineColor = Color3.fromRGB(70, 70, 70);

    DisabledTextColor = Color3.fromRGB(142, 142, 142);

    RiskColor = Color3.fromRGB(255, 50, 50);

    Black = Color3.new(0, 0, 0);
    Font = Enum.Font.Ubuntu,
    Transparency = 0;
    FontCallbacks = {};
    DragBlockers = {};
    CornerRadius = 5;
    Corners = {};
    AnimationSpeed = 0.12;
    MenuToggleCallbacks = {};
    TooltipDelay = 0.5;   -- seconds the mouse rests on an element before its tooltip shows
    ShowTooltips = true;
    BlurEnabled = true;
    BlurSize = 12;
    Folder = "EasyLibrary";
    RememberLayout = true;
    Favorites = {};
    FavoritesOnly = false;
    Layouts = {};
    MovableGroupboxes = true;
    WarnKeybindConflicts = true;

    -- frames --
    OpenedFrames = {};
    DependencyBoxes = {};
    DependencyGroupboxes = {};

    -- signals --
    UnloadSignals = {};
    Signals = {};

    -- gui --
    ActiveTab = nil;
    TotalTabs = 0;

    ScreenGui = ScreenGui;
    KeybindFrame = nil;
    KeybindContainer = nil;
    Window = { Holder = nil; Tabs = {}; };

    -- variables --
    
    Toggled = false;
    ToggleKeybind = nil;

    IsMobile = false;
    DevicePlatform = Enum.Platform.None;

    CanDrag = true;
    CantDragForced = false;

    Unloaded = false;

    -- notification --
    Notify = nil;
    NotifySide = "Left";
    ShowCustomCursor = true;
    ShowToggleFrameInKeybinds = true;
    NotifyOnError = false; -- true = Library:Notify for SafeCallback (still warns in the developer console)

    -- addons --
    SaveManager = nil;
    ThemeManager = nil;

    -- for better usage --
    Toggles = Toggles;
    Options = Options;
    Labels = Labels;
    Buttons = Buttons;
    Dialogues = Dialogues;
    ActiveDialog = nil;

    ImageManager = CustomImageManager;
    ShowCursorBinding = string.sub(tostring({}), 10);
}

if RunService:IsStudio() then
   Library.IsMobile = InputService.TouchEnabled and not InputService.MouseEnabled 
else
    pcall(function() Library.DevicePlatform = InputService:GetPlatform() end) -- For safety so the UI library doesn't error.
    Library.IsMobile = (Library.DevicePlatform == Enum.Platform.Android or Library.DevicePlatform == Enum.Platform.IOS)
end

Library.MinSize = if Library.IsMobile then Vector2.new(550, 200) else Vector2.new(550, 300)

--// Functions \\--
local function ApplyDPIScale(Position)
    return UDim2.new(Position.X.Scale, Position.X.Offset * DPIScale, Position.Y.Scale, Position.Y.Offset * DPIScale)
end

local function ApplyTextScale(TextSize)
    return TextSize * DPIScale
end

local function GetTableSize(t)
    local n = 0
    for _, _ in pairs(t) do
        n = n + 1
    end
    return n
end

local function GetPlayers(ExcludeLocalPlayer, ReturnInstances)
    local PlayerList = Players:GetPlayers()

    if ExcludeLocalPlayer then
        local Idx = table.find(PlayerList, LocalPlayer)

        if Idx then
            table.remove(PlayerList, Idx)
        end
    end

    table.sort(PlayerList, function(Player1, Player2)
        return Player1.Name:lower() < Player2.Name:lower()
    end)

    if ReturnInstances == true then
        return PlayerList
    end

    local FixedPlayerList = {}
    for _, player in next, PlayerList do
        FixedPlayerList[#FixedPlayerList + 1] = player.Name
    end

    return FixedPlayerList
end

local function GetTeams(ReturnInstances)
    local TeamList = Teams:GetTeams()

    table.sort(TeamList, function(Team1, Team2)
        return Team1.Name:lower() < Team2.Name:lower()
    end)

    if ReturnInstances == true then
        return TeamList
    end

    local FixedTeamList = {}
    for _, team in next, TeamList do
        FixedTeamList[#FixedTeamList + 1] = team.Name
    end

    return FixedTeamList
end

local function Trim(Text: string)
    return Text:match("^%s*(.-)%s*$")
end

--// Icon Module \\--
type Icon = {
    Url: string,
    Id: number,
    IconName: string,
    ImageRectOffset: Vector2,
    ImageRectSize: Vector2,
}

type IconModule = {
    Icons: { string },
    GetAsset: (Name: string) -> Icon?,
}

local FetchIcons, Icons = pcall(function()
    return (loadstring(
        game:HttpGet("https://raw.githubusercontent.com/mstudio45/lucide-roblox-direct/refs/heads/main/source.lua")
    ) :: () -> IconModule)()
end)

function IsValidCustomIcon(Icon: string)
    return typeof(Icon) == "string"
        and (Icon:match("rbxasset") or Icon:match("roblox%.com/asset/%?id=") or Icon:match("rbxthumb://type="))
end

function Library:GetIcon(IconName: string)
    if not FetchIcons or not Icons then
        return
    end

    local Success, Icon = pcall(Icons.GetAsset, IconName)
    if not Success then
        return
    end

    return Icon
end

function Library:GetCustomIcon(IconName: string)
    if not IsValidCustomIcon(IconName) then
        return Library:GetIcon(IconName)
    else
        return {
            Url = IconName,
            ImageRectOffset = Vector2.zero,
            ImageRectSize = Vector2.zero,
            Custom = true,
        }
    end
end

function Library:SetIconModule(module: IconModule)
    FetchIcons = true
    Icons = module
end

function Library:GetBetterColor(Color: Color3, Add: number): Color3
    Add = Add * 2
    return Color3.fromRGB(
        math.clamp(Color.R * 255 + Add, 0, 255),
        math.clamp(Color.G * 255 + Add, 0, 255),
        math.clamp(Color.B * 255 + Add, 0, 255)
    )
end

--// Library Functions \\--
function Library:Validate(Table: { [string]: any }, Template: { [string]: any }): { [string]: any }
    if typeof(Table) ~= "table" then
        return Template
    end

    for k, v in pairs(Template) do
        if typeof(k) == "number" then
            continue
        end

        if typeof(v) == "table" then
            Table[k] = Library:Validate(Table[k], v)
        elseif Table[k] == nil then
            Table[k] = v
        end
    end

    return Table
end

function Library:SetDPIScale(value: number) 
    assert(type(value) == "number", "Expected type number for DPI scale but got " .. typeof(value))
    
    DPIScale = value / 100
    Library.MinSize = (if Library.IsMobile then Vector2.new(550, 200) else Vector2.new(550, 300)) * DPIScale
end

function Library:SafeCallback(Func, ...)
    -- https://github.com/deividcomsono/Obsidian/blob/main/Library.lua#L1100
    if not (Func and typeof(Func) == "function") then
        return
    end

    local Result = table.pack(xpcall(Func, function(Error)
        task.defer(error, debug.traceback(Error, 2))
        if Library.NotifyOnError then
            Library:Notify(Error)
        end

        return Error
    end, ...))

    if not Result[1] then
        return nil
    end

    return table.unpack(Result, 2, Result.n)
end

function Library:AttemptSave()
    if (not Library.SaveManager) then return end
    Library.SaveManager:Save()
end

function Library:Create(Class, Properties)
    local _Instance = Class

    if typeof(Class) == "string" then
        _Instance = Instance.new(Class)
    end

    for Property, Value in next, Properties do
        if (Property == "Size" or Property == "Position") then
            Value = ApplyDPIScale(Value)
        elseif Property == "TextSize" then
            Value = ApplyTextScale(Value)
        end

        local success, err = pcall(function()
            _Instance[Property] = Value
        end)

        if (not success) then
            warn(err)
        end
    end

    return _Instance
end

function Library:ApplyTextStroke(Inst)
    Inst.TextStrokeTransparency = 1

    return Library:Create("UIStroke", {
        Color = Color3.new(0, 0, 0);
        Thickness = 1;
        LineJoinMode = Enum.LineJoinMode.Miter;
        Parent = Inst;
    })
end

function Library:CreateLabel(Properties, IsHud)
    local _Instance = Library:Create("TextLabel", {
        BackgroundTransparency = 1;
        Font = Library.Font;
        TextColor3 = Library.FontColor;
        TextSize = 16;
        TextStrokeTransparency = 0;
    })

    Library:ApplyTextStroke(_Instance)

    Library:AddToRegistry(_Instance, {
        TextColor3 = "FontColor";
        Font = "Font";
    }, IsHud)

    return Library:Create(_Instance, Properties)
end

--// Font & transparency helpers \\--
function Library:RegisterFont(Instance)
    local Data = Library.RegistryMap[Instance]

    if Data then
        Data.Properties.Font = "Font"
    else
        Library:AddToRegistry(Instance, { Font = "Font"; })
    end

    Instance.Font = Library.Font
    return Instance
end

function Library:RegisterTransparency(Instance)
    local Data = Library.RegistryMap[Instance]
    local Getter = function() return Library.Transparency end

    if Data then
        Data.Properties.BackgroundTransparency = Getter
    else
        Library:AddToRegistry(Instance, { BackgroundTransparency = Getter; })
    end

    Instance.BackgroundTransparency = Library.Transparency
    return Instance
end

-- Rounded corners. Legacy BorderSizePixel borders do not follow a UICorner, so a
-- frame that gets a corner has its border turned off and a UIStroke put on instead.
function Library:RegisterCorner(Instance, Multiplier)
    Multiplier = tonumber(Multiplier) or 1

    local Corner = Library:Create("UICorner", {
        CornerRadius = UDim.new(0, math.floor(Library.CornerRadius * Multiplier));
        Parent = Instance;
    })

    table.insert(Library.Corners, { Corner = Corner, Multiplier = Multiplier })
    return Corner
end

function Library:RegisterStroke(Instance, ColorIdx, Thickness)
    Instance.BorderSizePixel = 0

    local Stroke = Library:Create("UIStroke", {
        Color = Library[ColorIdx] or Color3.new(0, 0, 0);
        Thickness = Thickness or 1;
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border;
        Parent = Instance;
    })

    Library:AddToRegistry(Stroke, { Color = ColorIdx; })
    return Stroke
end

-- Tween a property change. Library.AnimationSpeed = 0 makes everything instant again.
local TweenInfos = {} -- one TweenInfo per duration instead of one per call

function Library:Animate(Instance, Properties, Multiplier)
    local Time = Library.AnimationSpeed * (tonumber(Multiplier) or 1)

    if Time <= 0 then
        for Property, Value in next, Properties do
            Instance[Property] = Value
        end

        return
    end

    local Ok = pcall(function()
        local Info = TweenInfos[Time]
        if not Info then
            Info = TweenInfo.new(Time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            TweenInfos[Time] = Info
        end

        TweenService:Create(Instance, Info, Properties):Play()
    end)

    if not Ok then
        for Property, Value in next, Properties do
            Instance[Property] = Value
        end
    end
end

--// Favourites \\--
local FavoritesLoaded = false

function Library:LoadFavorites()
    if FavoritesLoaded then return end
    FavoritesLoaded = true

    if not (isfile and readfile) then return end

    local Path = Library.Folder .. "/window.json"
    if not isfile(Path) then return end

    local Ok, Data = pcall(function()
        return cloneref(game:GetService("HttpService")):JSONDecode(readfile(Path))
    end)

    if Ok and typeof(Data) == "table" then
        if typeof(Data.Favorites) == "table" then
            Library.Favorites = Data.Favorites
        end

        if typeof(Data.Layouts) == "table" then
            Library.Layouts = Data.Layouts
        end
    end
end

function Library:FavoriteKey(Element)
    if typeof(Element) ~= "table" then return nil end
    return Element.Index or Element.Text
end

function Library:IsFavorite(Element)
    local Key = Library:FavoriteKey(Element)
    return Key ~= nil and Library.Favorites[Key] == true
end

-- Gives an element a right-click favourite toggle and the accent marker that
-- shows in the groupbox gutter next to it.
function Library:MakeFavoritable(Element)
    local Holder = Element and Element.Holder
    if not Holder then return end

    Library:LoadFavorites()

    local Marker = Library:Create("Frame", {
        BackgroundColor3 = Library.AccentColor;
        BorderSizePixel = 0;
        Position = UDim2.new(0, -3, 0, 1);
        Size = UDim2.new(0, 2, 1, -2);
        Visible = false;
        ZIndex = 20;
        Parent = Holder;
    })

    Library:AddToRegistry(Marker, { BackgroundColor3 = "AccentColor"; })
    Library:RegisterCorner(Marker, 0.2)

    Element.FavoriteMarker = Marker

    function Element:SetFavorite(State, SkipSave)
        Element.Favorite = State and true or false
        Marker.Visible = Element.Favorite

        local Key = Library:FavoriteKey(Element)

        if Key ~= nil then
            Library.Favorites[Key] = Element.Favorite or nil
        end

        if Library.ReapplySearch then
            Library.ReapplySearch()
        end

        if not SkipSave then
            Library:SaveWindowLayout()
        end
    end

    function Element:ToggleFavorite()
        Element:SetFavorite(not Element.Favorite)
    end

    Holder.InputBegan:Connect(function(Input)
        if Input.UserInputType ~= Enum.UserInputType.MouseButton2 then return end
        if Library:MouseIsOverOpenedFrame() then return end

        Element:ToggleFavorite()
    end)

    if Library:IsFavorite(Element) then
        Element:SetFavorite(true, true)
    end
end

function Library:SetFavoritesOnly(State)
    Library.FavoritesOnly = State and true or false

    if Library.ReapplySearch then
        Library.ReapplySearch()
    end
end

--// Moving groupboxes between the two columns \\--

-- Both columns of a tab (or of a sub tab) live under the same parent, so the
-- sibling column can always be found from the one a box is already in.
local function GetSidePair(Frame)
    local Parent = Frame and Frame.Parent
    if not Parent then return nil, nil end

    local Sides = {}

    for _, Child in next, Parent:GetChildren() do
        if Child:IsA("ScrollingFrame") then
            table.insert(Sides, Child)
        end
    end

    if #Sides < 2 then return Frame, nil end

    table.sort(Sides, function(A, B)
        if A.Position.X.Scale ~= B.Position.X.Scale then
            return A.Position.X.Scale < B.Position.X.Scale
        end

        return A.Position.X.Offset < B.Position.X.Offset
    end)

    return Sides[1], Sides[2]
end

local function BoxesIn(Side)
    local Boxes = {}

    for _, Child in next, Side:GetChildren() do
        if Child:IsA("Frame") then
            table.insert(Boxes, Child)
        end
    end

    table.sort(Boxes, function(A, B)
        return A.LayoutOrder < B.LayoutOrder
    end)

    return Boxes
end

local function Renumber(Side)
    for Order, Box in ipairs(BoxesIn(Side)) do
        Box.LayoutOrder = Order
    end
end

-- Where in a column the box would land, given the pointer's Y position.
local function DropIndex(Side, Dragged, MouseY)
    local Index = 1

    for _, Box in ipairs(BoxesIn(Side)) do
        if Box ~= Dragged then
            if MouseY > Box.AbsolutePosition.Y + (Box.AbsoluteSize.Y / 2) then
                Index = Index + 1
            end
        end
    end

    return Index
end

function Library:SaveGroupboxLayout(Key, Side, Order)
    if not Key then return end

    Library.Layouts[Key] = { Side = Side, Order = Order }
    Library:SaveWindowLayout()
end

--// Window layout \\--
local HttpService = cloneref(game:GetService("HttpService"))

-- Text that sits on an accent-coloured background: dark on light accents
-- (like the white default), white on dark ones.
function Library:GetAccentTextColor()
    local Accent = Library.AccentColor
    local Light = 0.299 * Accent.R + 0.587 * Accent.G + 0.114 * Accent.B

    return Light > 0.7 and Color3.fromRGB(18, 18, 18) or Color3.new(1, 1, 1)
end

--// Title font: window, key and loading titles can have their own font \\--
-- Library.TitleFont is an Enum.Font, a Font (FontFace), or nil for the menu font.
Library.TitleFont = nil
local TitleLabels = {}

local function PaintTitle(Label)
    local Data = Library.RegistryMap[Label]
    local Face = Library.TitleFont

    -- the registry would put the menu font back on every theme change
    if Data then Data.Properties.Font = Face == nil and "Font" or nil end

    if Face == nil then
        Label.Font = Library.Font
    elseif typeof(Face) == "EnumItem" then
        Label.Font = Face
    else
        Label.FontFace = Face
    end
end

function Library:ApplyTitleFont(Label)
    table.insert(TitleLabels, Label)
    PaintTitle(Label)
    return Label
end

function Library:SetTitleFont(Face)
    Library.TitleFont = Face

    for Index = #TitleLabels, 1, -1 do
        local Label = TitleLabels[Index]

        if Label.Parent then
            PaintTitle(Label)
        else
            table.remove(TitleLabels, Index)
        end
    end
end

-- Custom .ttf fonts (executor only). Downloads once into <Folder>/fonts and
-- returns a Font for FontFace, or nil if the executor can't do it.
Library.CustomFonts = {}

function Library:LoadCustomFont(Name, Url)
    if Library.CustomFonts[Name] then return Library.CustomFonts[Name] end
    if not (writefile and readfile and isfile and makefolder and isfolder and getcustomasset) then return nil end

    local Ok, Result = pcall(function()
        local Root = Library.Folder or "EasyLibrary"
        local Dir = Root .. "/fonts"

        if not isfolder(Root) then makefolder(Root) end
        if not isfolder(Dir) then makefolder(Dir) end

        local FontPath = Dir .. "/" .. Name .. ".ttf"

        if not isfile(FontPath) then
            local Data = game:HttpGet(Url)

            -- a 404 page is not a font
            assert(typeof(Data) == "string" and #Data > 1024, "download failed")
            writefile(FontPath, Data)
        end

        local FamilyPath = Dir .. "/" .. Name .. ".json"
        writefile(FamilyPath, HttpService:JSONEncode({
            name = Name,
            faces = { { name = "Regular", weight = 400, style = "normal", assetId = getcustomasset(FontPath) } },
        }))

        return Font.new(getcustomasset(FamilyPath), Enum.FontWeight.Regular, Enum.FontStyle.Normal)
    end)

    if not Ok then
        warn("[EasyLibrary] custom font " .. tostring(Name) .. ": " .. tostring(Result))
        return nil
    end

    Library.CustomFonts[Name] = Result
    return Result
end

--// Repo assets: icons and fonts live in EasyLibrary/assets on GitHub \\--
Library.AssetBase = "https://raw.githubusercontent.com/omerkasd/EasySoftware/main/EasyLibrary/assets/"
Library.AssetVersion = 2   -- bump when the art in assets/ is redrawn

-- A font file you put in assets/fonts, e.g. Library:LoadAssetFont("WAM", "wam.ttf")
function Library:LoadAssetFont(Name, FileName)
    return Library:LoadCustomFont(Name, Library.AssetBase .. "fonts/" .. FileName)
end

--// Icons: assets/icons/<name>.png, downloaded once into <Folder>/icons \\--
-- Library.Icons[name] = "rbxassetid://..." overrides one with your own image.
Library.Icons = {}
local IconPending = {}

-- Yields while it downloads. Returns a content id, or nil when it can't.
-- Also takes a full id/url or a bare asset number.
function Library:GetIcon(Name)
    if typeof(Name) ~= "string" or Name == "" then return nil end
    if string.find(Name, "://", 1, true) then return Name end
    if string.match(Name, "^%d+$") then return "rbxassetid://" .. Name end

    local Cached = Library.Icons[Name]
    if Cached ~= nil then return Cached or nil end

    -- someone else is already fetching it
    if IconPending[Name] then
        while IconPending[Name] do task.wait() end
        return Library.Icons[Name] or nil
    end

    if not (writefile and isfile and makefolder and isfolder and getcustomasset) then
        Library.Icons[Name] = false
        return nil
    end

    IconPending[Name] = true

    local Ok, Result = pcall(function()
        local Root = Library.Folder or "EasyLibrary"
        local Dir = Root .. "/icons"

        if not isfolder(Root) then makefolder(Root) end
        if not isfolder(Dir) then makefolder(Dir) end

        -- the version keeps redrawn icons from being shadowed by old copies
        Dir = Dir .. "/v" .. tostring(Library.AssetVersion)
        if not isfolder(Dir) then makefolder(Dir) end

        local Path = Dir .. "/" .. Name .. ".png"

        if not isfile(Path) then
            local Data = game:HttpGet(Library.AssetBase .. "icons/" .. Name .. ".png")
            assert(typeof(Data) == "string" and string.sub(Data, 2, 4) == "PNG", "not found")
            writefile(Path, Data)
        end

        return getcustomasset(Path)
    end)

    IconPending[Name] = nil
    Library.Icons[Name] = Ok and Result or false

    if not Ok then
        warn("[EasyLibrary] icon " .. Name .. ": " .. tostring(Result))
        return nil
    end

    return Result
end

-- Never yields: the image fills in once the icon is ready. OnLoaded runs
-- only if it loaded, so text fallbacks can be cleared there.
function Library:SetIcon(Image, Name, OnLoaded)
    if not Name then
        Image.Image = ""
        return
    end

    task.spawn(function()
        local Id = Library:GetIcon(Name)

        if Id and Image.Parent then
            Image.Image = Id
            if OnLoaded then OnLoaded(Id) end
        end
    end)
end

-- A themed ImageLabel; ColorKey is a theme colour name (FontColor by default).
function Library:CreateIcon(Name, Props, ColorKey)
    local Image = Library:Create("ImageLabel", {
        BackgroundTransparency = 1;
        Image = "";
        ImageColor3 = Library[ColorKey or "FontColor"];
        ScaleType = Enum.ScaleType.Fit;
        Size = UDim2.fromOffset(16, 16);
    })

    Library:AddToRegistry(Image, { ImageColor3 = ColorKey or "FontColor"; })
    Library:Create(Image, Props or {})
    Library:SetIcon(Image, Name)

    return Image
end

-- Swaps the "-"/"+" of a collapsible header for a turning chevron.
function Library:AddCollapseChevron(Label, IsCollapsed)
    local Chevron = Library:CreateIcon(nil, {
        Name = "Chevron";
        AnchorPoint = Vector2.new(0.5, 0.5);
        ImageTransparency = 0.2;
        Position = UDim2.fromScale(0.5, 0.5);
        Size = UDim2.fromOffset(12, 12);
        ZIndex = Label.ZIndex;
        Parent = Label;
    })

    Library:SetIcon(Chevron, "chevron-down", function()
        Label:SetAttribute("IconLoaded", true)
        Label.Text = ""
        Chevron.Rotation = IsCollapsed() and -90 or 0
    end)

    return Chevron
end

-- Fetch a few in the background so they're ready before they're shown.
function Library:PreloadIcons(Names)
    for _, Name in next, Names do
        task.spawn(function() Library:GetIcon(Name) end)
    end
end

function Library:SetFolder(Folder)
    Library.Folder = tostring(Folder)

    if isfolder and makefolder and not isfolder(Library.Folder) then
        pcall(makefolder, Library.Folder)
    end
end

local function LayoutPath()
    return Library.Folder .. "/window.json"
end

function Library:SaveWindowLayout()
    local Frame = Library.WindowFrame
    if not Frame or not (writefile and isfolder and makefolder) then return end

    if not isfolder(Library.Folder) then
        local Made = pcall(makefolder, Library.Folder)
        if not Made then return end
    end

    local Data = {
        PosX = Frame.Position.X.Offset,
        PosY = Frame.Position.Y.Offset,
        PosXScale = Frame.Position.X.Scale,
        PosYScale = Frame.Position.Y.Scale,
        SizeX = Frame.Size.X.Offset,
        SizeY = Frame.Size.Y.Offset,
        Favorites = Library.Favorites,
        Layouts = Library.Layouts,
    }

    pcall(function()
        writefile(LayoutPath(), HttpService:JSONEncode(Data))
    end)
end

function Library:LoadWindowLayout()
    local Frame = Library.WindowFrame
    if not Frame or not (isfile and readfile) then return false end
    if not isfile(LayoutPath()) then return false end

    local Ok, Data = pcall(function()
        return HttpService:JSONDecode(readfile(LayoutPath()))
    end)

    if not Ok or typeof(Data) ~= "table" then return false end

    if typeof(Data.Favorites) == "table" then
        Library.Favorites = Data.Favorites
    end
    if not (tonumber(Data.SizeX) and tonumber(Data.SizeY)) then return false end

    -- keep it on screen and no smaller than the library allows
    local Viewport = Library.ScreenGui.AbsoluteSize
    local SizeX = math.clamp(Data.SizeX, Library.MinSize.X, math.max(Viewport.X, Library.MinSize.X))
    local SizeY = math.clamp(Data.SizeY, Library.MinSize.Y, math.max(Viewport.Y, Library.MinSize.Y))

    Frame.Size = UDim2.new(0, SizeX, 0, SizeY)
    Frame.Position = UDim2.new(
        tonumber(Data.PosXScale) or 0, math.clamp(Data.PosX or 0, -SizeX + 40, math.max(Viewport.X - 40, 0)),
        tonumber(Data.PosYScale) or 0, math.clamp(Data.PosY or 0, 0, math.max(Viewport.Y - 40, 0))
    )

    return true
end

function Library:ForgetWindowLayout()
    if delfile and isfile and isfile(LayoutPath()) then
        pcall(delfile, LayoutPath())
    end
end

--// Background blur while the menu is open.
local Lighting = cloneref(game:GetService("Lighting"))
local BlurEffect

function Library:SetBlur(Enabled)
    if Library.Unloaded then return end

    if not Library.BlurEnabled then
        Enabled = false
    end

    if not BlurEffect then
        if not Enabled then return end

        local Ok = pcall(function()
            BlurEffect = Instance.new("BlurEffect")
            BlurEffect.Name = "EasyLibraryBlur"
            BlurEffect.Size = 0
            BlurEffect.Parent = Lighting
        end)

        if not Ok then
            BlurEffect = nil
            return
        end
    end

    Library:Animate(BlurEffect, { Size = Enabled and Library.BlurSize or 0 }, 2)
end

function Library:SetBlurEnabled(Enabled)
    Library.BlurEnabled = Enabled and true or false
    Library:SetBlur(Library.BlurEnabled and Library.Toggled)
end

--// Keybind conflicts \\--
local function SameModifiers(A, B)
    A, B = A or {}, B or {}
    if #A ~= #B then return false end

    for _, Value in next, A do
        if not table.find(B, Value) then return false end
    end

    return true
end

-- Returns the indexes of every other key picker bound to the same key.
function Library:GetKeybindConflicts(Picker)
    local Conflicts = {}

    if not Picker or typeof(Picker.Value) ~= "string" then return Conflicts end
    if Picker.Value == "None" or Picker.Value == "Unknown" then return Conflicts end

    for Index, Option in next, Library.Options do
        if Option == Picker then continue end
        if typeof(Option) ~= "table" or Option.Type ~= "KeyPicker" then continue end
        if Option.Value ~= Picker.Value then continue end
        if not SameModifiers(Option.Modifiers, Picker.Modifiers) then continue end

        table.insert(Conflicts, Option.Text or Index)
    end

    return Conflicts
end

function Library:WarnKeybindConflict(Picker)
    if not Library.WarnKeybindConflicts then return end

    local Conflicts = Library:GetKeybindConflicts(Picker)
    if #Conflicts == 0 then return end

    Library:Notify({
        Title = "Keybind conflict",
        Description = string.format(
            "%s is already bound to %s",
            tostring(Picker.DisplayValue or Picker.Value),
            table.concat(Conflicts, ", ")
        ),
        Time = 6,
    })
end

function Library:SetAnimationSpeed(Value)
    Library.AnimationSpeed = math.max(tonumber(Value) or 0, 0)
end

-- 0 gives the old square look back.
function Library:SetCornerRadius(Value)
    Library.CornerRadius = math.max(tonumber(Value) or 0, 0)

    for _, Entry in next, Library.Corners do
        Entry.Corner.CornerRadius = UDim.new(0, math.floor(Library.CornerRadius * Entry.Multiplier))
    end
end

function Library:SetFont(Font)
    if typeof(Font) == "string" then
        Font = Enum.Font[Font]
    end

    if typeof(Font) ~= "EnumItem" then return end

    Library.Font = Font
    Library:UpdateColorsUsingRegistry()

    for _, Callback in next, Library.FontCallbacks do
        Library:SafeCallback(Callback)
    end
end

function Library:SetTransparency(Value)
    Library.Transparency = math.clamp(tonumber(Value) or 0, 0, 1)
    Library:UpdateColorsUsingRegistry()
end

function Library:MakeDraggable(Instance, Cutoff, IsMainWindow)
    Instance.Active = true

    if Library.IsMobile == false then
        Instance.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                if IsMainWindow == true and Library.CantDragForced == true then
                    return
                end
           
                for _, Blocker in next, Library.DragBlockers do
                    if Blocker.Visible and Library:MouseIsOverFrame(Blocker) then
                        return
                    end
                end

                local ObjPos = Vector2.new(
                    Mouse.X - Instance.AbsolutePosition.X,
                    Mouse.Y - Instance.AbsolutePosition.Y
                )

                if ObjPos.Y > (Cutoff or 40) then
                    return
                end

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                    Instance.Position = UDim2.new(
                        0,
                        Mouse.X - ObjPos.X + (Instance.Size.X.Offset * Instance.AnchorPoint.X),
                        0,
                        Mouse.Y - ObjPos.Y + (Instance.Size.Y.Offset * Instance.AnchorPoint.Y)
                    )

                    RunService.RenderStepped:Wait()
                end
            end
        end)
    else
        local Dragging, DraggingInput, DraggingStart, StartPosition

        InputService.TouchStarted:Connect(function(Input)
            if IsMainWindow == true and Library.CantDragForced == true then
                Dragging = false
                return
            end

            for _, Blocker in next, Library.DragBlockers do
                if Blocker.Visible and Library:MouseIsOverFrame(Blocker, Input) then
                    Dragging = false
                    return
                end
            end

            if not Dragging and Library:MouseIsOverFrame(Instance, Input) and (IsMainWindow == true and (Library.CanDrag == true and Library.Window.Holder.Visible == true) or true) then
                DraggingInput = Input
                DraggingStart = Input.Position
                StartPosition = Instance.Position

                local OffsetPos = Input.Position - DraggingStart
                if OffsetPos.Y > (Cutoff or 40) then
                    Dragging = false
                    return
                end

                Dragging = true
            end
        end)
        InputService.TouchMoved:Connect(function(Input)
            if IsMainWindow == true and Library.CantDragForced == true then
                Dragging = false
                return
            end

            if Input == DraggingInput and Dragging and (IsMainWindow == true and (Library.CanDrag == true and Library.Window.Holder.Visible == true) or true) then
                local OffsetPos = Input.Position - DraggingStart

                Instance.Position = UDim2.new(
                    StartPosition.X.Scale,
                    StartPosition.X.Offset + OffsetPos.X,
                    StartPosition.Y.Scale,
                    StartPosition.Y.Offset + OffsetPos.Y
                )
            end
        end)
        InputService.TouchEnded:Connect(function(Input)
            if Input == DraggingInput then 
                Dragging = false
            end
        end)
    end
end

function Library:MakeDraggableUsingParent(Instance, Parent, Cutoff, IsMainWindow)
    Instance.Active = true

    if Library.IsMobile == false then
        Instance.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                if IsMainWindow == true and Library.CantDragForced == true then
                    return
                end
  
                local ObjPos = Vector2.new(
                    Mouse.X - Parent.AbsolutePosition.X,
                    Mouse.Y - Parent.AbsolutePosition.Y
                )

                if ObjPos.Y > (Cutoff or 40) then
                    return
                end

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) do
                    Parent.Position = UDim2.new(
                        0,
                        Mouse.X - ObjPos.X + (Parent.Size.X.Offset * Parent.AnchorPoint.X),
                        0,
                        Mouse.Y - ObjPos.Y + (Parent.Size.Y.Offset * Parent.AnchorPoint.Y)
                    )

                    RunService.RenderStepped:Wait()
                end
            end
        end)
    else  
        Library:MakeDraggable(Parent, Cutoff, IsMainWindow)
    end
end

function Library:MakeResizable(Instance, MinSize)
    if Library.IsMobile then
        return
    end

    Instance.Active = true
    
    local ResizerImage_Size = 25 * DPIScale
    local ResizerImage_HoverTransparency = 0.5

    local Resizer = Library:Create("Frame", {
        SizeConstraint = Enum.SizeConstraint.RelativeXX;
        BackgroundColor3 = Color3.new(0, 0, 0);
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Size = UDim2.new(0, 30, 0, 30);
        Position = UDim2.new(1, -30, 1, -30);
        Visible = true;
        ClipsDescendants = true;
        ZIndex = 1;
        Parent = Instance;--Library.ScreenGui;
    })

    local ResizerImage = Library:Create("ImageButton", {
        BackgroundColor3 = Library.AccentColor;
        BackgroundTransparency = 1;
        BorderSizePixel = 0;
        Size = UDim2.new(2, 0, 2, 0);
        Position = UDim2.new(1, -30, 1, -30);
        ZIndex = 2;
        Parent = Resizer;
    })

    local ResizerImageUICorner = Library:Create("UICorner", {
        CornerRadius = UDim.new(0.5, 0);
        Parent = ResizerImage;
    })

    Library:AddToRegistry(ResizerImage, { BackgroundColor3 = "AccentColor"; })

    Resizer.Size = UDim2.fromOffset(ResizerImage_Size, ResizerImage_Size)
    Resizer.Position = UDim2.new(1, -ResizerImage_Size, 1, -ResizerImage_Size)
    MinSize = MinSize or Library.MinSize

    local OffsetPos
    Resizer.Parent = Instance

    local function FinishResize(Transparency)
        ResizerImage.Position = UDim2.new()
        ResizerImage.Size = UDim2.new(2, 0, 2, 0)
        ResizerImage.Parent = Resizer
        ResizerImage.BackgroundTransparency = Transparency
        ResizerImageUICorner.Parent = ResizerImage
        OffsetPos = nil
    end

    ResizerImage.MouseButton1Down:Connect(function()
        if not OffsetPos then
            OffsetPos = Vector2.new(Mouse.X - (Instance.AbsolutePosition.X + Instance.AbsoluteSize.X), Mouse.Y - (Instance.AbsolutePosition.Y + Instance.AbsoluteSize.Y))

            ResizerImage.BackgroundTransparency = 1
            ResizerImage.Size = UDim2.fromOffset(Library.ScreenGui.AbsoluteSize.X, Library.ScreenGui.AbsoluteSize.Y)
            ResizerImage.Position = UDim2.new()
            ResizerImageUICorner.Parent = nil
            ResizerImage.Parent = Library.ScreenGui
        end
    end)

    ResizerImage.MouseMoved:Connect(function()
        if OffsetPos then		
            local MousePos = Vector2.new(Mouse.X - OffsetPos.X, Mouse.Y - OffsetPos.Y)
            local FinalSize = Vector2.new(math.clamp(MousePos.X - Instance.AbsolutePosition.X, MinSize.X, math.huge), math.clamp(MousePos.Y - Instance.AbsolutePosition.Y, MinSize.Y, math.huge))
            Instance.Size = UDim2.fromOffset(FinalSize.X, FinalSize.Y)
        end
    end)

    ResizerImage.MouseEnter:Connect(function()
        FinishResize(ResizerImage_HoverTransparency)
    end)

    ResizerImage.MouseLeave:Connect(function()
        FinishResize(1)
    end)

    ResizerImage.MouseButton1Up:Connect(function()
        FinishResize(ResizerImage_HoverTransparency)
    end)
end

--// Tooltips: one shared frame for the whole menu, shown after a short rest \\--
-- Library.TooltipDelay: seconds the mouse has to rest on an element; 0 shows it at once.
local SharedTip = nil
local TipOwner = nil
local TipToken = 0
local TipFollow = nil
local TipW, TipH = 0, 0
local TIP_MAX_WIDTH = 260

local function BuildSharedTip()
    if SharedTip and SharedTip.Frame.Parent then return SharedTip end

    local Frame = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderSizePixel = 0;
        Visible = false;
        ZIndex = 200;
        Parent = Library.ScreenGui;
    })

    Library:AddToRegistry(Frame, { BackgroundColor3 = "MainColor"; })
    local Stroke = Library:RegisterStroke(Frame, "OutlineColor")
    Library:RegisterCorner(Frame, 0.6)

    -- thin accent line down the left, same as the rest of the menu
    local Accent = Library:Create("Frame", {
        BackgroundColor3 = Library.AccentColor;
        BorderSizePixel = 0;
        Position = UDim2.fromOffset(5, 5);
        Size = UDim2.new(0, 2, 1, -10);
        ZIndex = 201;
        Parent = Frame;
    })

    Library:AddToRegistry(Accent, { BackgroundColor3 = "AccentColor"; })
    Library:Create("UICorner", { CornerRadius = UDim.new(1, 0); Parent = Accent; })

    local Label = Library:CreateLabel({
        Position = UDim2.fromOffset(12, 5);
        RichText = true;
        TextSize = 13;
        TextWrapped = true;
        TextXAlignment = Enum.TextXAlignment.Left;
        TextYAlignment = Enum.TextYAlignment.Top;
        ZIndex = 201;
        Parent = Frame;
    })

    SharedTip = { Frame = Frame, Label = Label, Stroke = Stroke, Accent = Accent }
    return SharedTip
end

local function PlaceTip()
    if not SharedTip then return end

    local Screen = Library.ScreenGui.AbsoluteSize
    local X, Y = Mouse.X + 14, Mouse.Y + 16

    -- flip to the other side of the cursor near the screen edge
    if X + TipW > Screen.X - 4 then X = Mouse.X - TipW - 8 end
    if Y + TipH > Screen.Y - 4 then Y = Mouse.Y - TipH - 8 end

    SharedTip.Frame.Position = UDim2.fromOffset(math.max(X, 4), math.max(Y, 4))
end

local function HideTip(Owner)
    if Owner ~= nil and TipOwner ~= Owner then return end

    TipOwner = nil
    TipToken = TipToken + 1

    if TipFollow then
        TipFollow:Disconnect()
        TipFollow = nil
    end

    if SharedTip then
        SharedTip.Frame.Visible = false
    end
end

local function ShowTip(Owner, Text)
    HideTip()

    TipOwner = Owner
    local Token = TipToken

    local function Reveal()
        if Token ~= TipToken or TipOwner ~= Owner then return end
        if not Library.ShowTooltips or Library.Unloaded then return end

        local Tip = BuildSharedTip()
        local W, H = Library:GetTextBounds(Text, Library.Font, 13 * DPIScale, Vector2.new(TIP_MAX_WIDTH, 10000))
        W, H = math.ceil(W) + 2, math.ceil(H)

        Tip.Label.Text = Text
        Tip.Label.Size = UDim2.fromOffset(W, H)
        TipW, TipH = W + 20, H + 10
        Tip.Frame.Size = UDim2.fromOffset(TipW, TipH)

        -- fade in
        Tip.Frame.BackgroundTransparency = 1
        Tip.Label.TextTransparency = 1
        Tip.Stroke.Transparency = 1
        Tip.Accent.BackgroundTransparency = 1

        PlaceTip()
        Tip.Frame.Visible = true

        Library:Animate(Tip.Frame, { BackgroundTransparency = 0 })
        Library:Animate(Tip.Label, { TextTransparency = 0 })
        Library:Animate(Tip.Stroke, { Transparency = 0 })
        Library:Animate(Tip.Accent, { BackgroundTransparency = 0 })

        -- only follows the mouse while it is actually showing
        TipFollow = RunService.RenderStepped:Connect(PlaceTip)
    end

    local Delay = math.max(tonumber(Library.TooltipDelay) or 0, 0)

    if Delay <= 0 then
        Reveal()
    else
        task.delay(Delay, Reveal)
    end
end

function Library:SetTooltipDelay(Seconds)
    Library.TooltipDelay = math.max(tonumber(Seconds) or 0, 0)
end

function Library:SetTooltipsEnabled(Enabled)
    Library.ShowTooltips = Enabled ~= false

    if not Library.ShowTooltips then
        HideTip()
    end
end

function Library:AddToolTip(InfoStr, DisabledInfoStr, HoverInstance)
    InfoStr = typeof(InfoStr) == "string" and InfoStr or nil
    DisabledInfoStr = typeof(DisabledInfoStr) == "string" and DisabledInfoStr or nil

    local TooltipTable = {
        Tooltip = BuildSharedTip().Frame; -- shared by every element
        Disabled = false;

        Signals = {};
    }

    local function GiveSignal(Connection)
        local ConnectionType = typeof(Connection)
        if Connection and (ConnectionType == "RBXScriptConnection" or ConnectionType == "RBXScriptSignal") then
            table.insert(TooltipTable.Signals, Connection)
        end

        return Connection
    end

    local function CurrentText()
        if TooltipTable.Disabled then return DisabledInfoStr end
        return InfoStr
    end

    GiveSignal(HoverInstance.MouseEnter:Connect(function()
        if Library:MouseIsOverOpenedFrame() then return end

        local Text = CurrentText()
        if Text == nil or Text == "" then return end

        ShowTip(TooltipTable, Text)
    end))

    GiveSignal(HoverInstance.MouseLeave:Connect(function()
        HideTip(TooltipTable)
    end))

    -- clicking means the user knows what it does; get out of the way
    GiveSignal(HoverInstance.InputBegan:Connect(function(Input)
        if Input.UserInputType == Enum.UserInputType.MouseButton1
            or Input.UserInputType == Enum.UserInputType.MouseButton2 then
            HideTip(TooltipTable)
        end
    end))

    if LibraryMainOuterFrame then
        GiveSignal(LibraryMainOuterFrame:GetPropertyChangedSignal("Visible"):Connect(function()
            if LibraryMainOuterFrame.Visible == false then
                HideTip()
            end
        end))
    end

    -- change the text later; nil leaves that one as it is
    function TooltipTable:SetText(Text, DisabledText)
        if typeof(Text) == "string" then InfoStr = Text end
        if typeof(DisabledText) == "string" then DisabledInfoStr = DisabledText end

        if TipOwner == TooltipTable then
            ShowTip(TooltipTable, CurrentText() or "")
        end
    end

    function TooltipTable:Destroy()
        for Idx = #TooltipTable.Signals, 1, -1 do
            local Connection = table.remove(TooltipTable.Signals, Idx)
            if Connection and Connection.Connected then
                Connection:Disconnect()
            end
        end

        HideTip(TooltipTable)
    end

    table.insert(Tooltips, TooltipTable)
    return TooltipTable
end

function Library:MouseIsOverFrame(Frame, Input)
    local Pos = Mouse
    if Library.IsMobile and Input then 
        Pos = Input.Position
    end

    local AbsPos, AbsSize = Frame.AbsolutePosition, Frame.AbsoluteSize
    if Pos.X >= AbsPos.X and Pos.X <= AbsPos.X + AbsSize.X
        and Pos.Y >= AbsPos.Y and Pos.Y <= AbsPos.Y + AbsSize.Y then

        return true
    end

    return false
end

function Library:IsFrameInsideDialog(Frame)
    if not Library.ActiveDialog then return false end

    local Pos = Frame.AbsolutePosition
    local AbsPos, AbsSize = Library.ActiveDialog.Container.AbsolutePosition, Library.ActiveDialog.Container.AbsoluteSize
   
    if Pos.X >= AbsPos.X and Pos.X <= AbsPos.X + AbsSize.X
        and Pos.Y >= AbsPos.Y and Pos.Y <= AbsPos.Y + AbsSize.Y then

        return true
    end

    return false
end

function Library:MouseIsOverOpenedFrame(Input)
    -- Inside active dialog
    if Library.ActiveDialog then
        if Library:MouseIsOverFrame(Library.ActiveDialog.Container, Input) then
            return false
        end

        return true
    end

    -- Inside opened frames
    for Frame, _ in next, Library.OpenedFrames do
        if Library:MouseIsOverFrame(Frame, Input) then
            return true
        end
    end

    return false
end

function Library:OnHighlight(HighlightInstance, Instance, Properties, PropertiesDefault, condition)
    -- MouseMoved fires every frame, so only act when the state actually flips,
    -- otherwise the tween would restart forever and never land
    local Highlighted = nil

    local function Apply(Set, State)
        if Highlighted == State then return end
        Highlighted = State

        local Reg = Library.RegistryMap[Instance]
        local Goals = {}

        for Property, ColorIdx in next, Set do
            Goals[Property] = Library[ColorIdx] or ColorIdx

            if Reg and Reg.Properties[Property] then
                Reg.Properties[Property] = ColorIdx
            end
        end

        Library:Animate(Instance, Goals)
    end

    local function undoHighlight()
        Apply(PropertiesDefault, false)
    end

    local function doHighlight()
        if condition and not condition() then
            undoHighlight()
            return
        end

        if Library.ActiveDialog and not Library:IsFrameInsideDialog(Instance) then
            undoHighlight()
            return
        end

        Apply(Properties, true)
    end

    HighlightInstance.MouseEnter:Connect(doHighlight)
    HighlightInstance.MouseMoved:Connect(doHighlight)
    HighlightInstance.MouseLeave:Connect(undoHighlight)
end

function Library:UpdateDependencyBoxes()
    for _, Depbox in next, Library.DependencyBoxes do
        Depbox:Update()
    end
end

function Library:UpdateDependencyGroupboxes()
    for _, Depbox in next, Library.DependencyGroupboxes do
        Depbox:Update()
    end
end

function Library:MapValue(Value, MinA, MaxA, MinB, MaxB)
    return (1 - ((Value - MinA) / (MaxA - MinA))) * MinB + ((Value - MinA) / (MaxA - MinA)) * MaxB
end

function Library:GetTextBounds(Text, Font, Size, Resolution)
    -- Ignores rich text formatting --
    if typeof(Resolution) == "number" then
        Resolution = Vector2.new(Resolution, 10000)
    end

    local Bounds = TextService:GetTextSize(Text:gsub("<%/?[%w:]+[^>]*>", ""), Size, Font, Resolution or Vector2.new(1920, 1080))
    return Bounds.X, Bounds.Y
end

function Library:GetDarkerColor(Color)
    local H, S, V = Color3.toHSV(Color)
    return Color3.fromHSV(H, S, V / 1.5)
end
Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)

function Library:AddToRegistry(Instance, Properties, IsHud)
    local Idx = #Library.Registry + 1
    local Data = {
        Instance = Instance;
        Properties = Properties;
        Idx = Idx;
    }

    table.insert(Library.Registry, Data)
    Library.RegistryMap[Instance] = Data

    if IsHud then
        table.insert(Library.HudRegistry, Data)
    end
end

function Library:RemoveFromRegistry(Instance)
    local Data = Library.RegistryMap[Instance]

    if Data then
        for Idx = #Library.Registry, 1, -1 do
            if Library.Registry[Idx] == Data then
                table.remove(Library.Registry, Idx)
            end
        end

        for Idx = #Library.HudRegistry, 1, -1 do
            if Library.HudRegistry[Idx] == Data then
                table.remove(Library.HudRegistry, Idx)
            end
        end

        Library.RegistryMap[Instance] = nil
    end
end

function Library:UpdateColorsUsingRegistry()
    -- TODO: Could have an "active" list of objects
    -- where the active list only contains Visible objects.

    -- IMPL: Could setup .Changed events on the AddToRegistry function
    -- that listens for the "Visible" propert being changed.
    -- Visible: true => Add to active list, and call UpdateColors function
    -- Visible: false => Remove from active list.

    -- The above would be especially efficient for a rainbow menu color or live color-changing.

    for Idx, Object in next, Library.Registry do
        for Property, ColorIdx in next, Object.Properties do
            if typeof(ColorIdx) == "string" then
                Object.Instance[Property] = Library[ColorIdx]
            elseif typeof(ColorIdx) == "function" then
                Object.Instance[Property] = ColorIdx()
            end
        end
    end
end

function Library:GiveSignal(Connection: RBXScriptConnection | RBXScriptSignal) -- Only used for signals not attached to library instances, as those should be cleaned up on object destruction by Roblox
    local ConnectionType = typeof(Connection)
    if Connection and (ConnectionType == "RBXScriptConnection" or ConnectionType == "RBXScriptSignal") then
        table.insert(Library.Signals, Connection)
    end

    return Connection
end

function Library:Unload()
    for Idx = #Library.Signals, 1, -1 do
        local Connection = table.remove(Library.Signals, Idx)
        if Connection and Connection.Connected then
            Connection:Disconnect()
        end
    end

    for _, UnloadCallback in Library.UnloadSignals do
        Library:SafeCallback(UnloadCallback)
    end

    for _, Tooltip in Tooltips do
        Library:SafeCallback(Tooltip.Destroy, Tooltip)
    end

    table.clear(Library.DragBlockers)
    table.clear(Library.FontCallbacks)
    table.clear(Library.Corners)

    if BlurEffect then
        BlurEffect:Destroy()
        BlurEffect = nil
    end
    Library.SearchBox = nil

    Library.Unloaded = true
    ScreenGui:Destroy()

    getgenv().Linoria = nil
end

function Library:OnUnload(Callback)
    table.insert(Library.UnloadSignals, Callback)
end

Library:GiveSignal(ScreenGui.DescendantRemoving:Connect(function(Instance)
    if Library.Unloaded then
        return
    end

    if Library.RegistryMap[Instance] then
        Library:RemoveFromRegistry(Instance)
    end
end))

--// Templates \\--
local Templates = { -- TO-DO: do it for missing elements.
    --// Window \\--
    Window = {
        Title = "No Title",
        AutoShow = false,
        Position = UDim2.fromOffset(175, 50),
        Size = UDim2.fromOffset(0, 0),
        AnchorPoint = Vector2.zero,
        TabPadding = 1,
        MenuFadeTime = 0.2,
        NotifySide = "Left",
        ShowCustomCursor = true,
        UnlockMouseWhileOpen = true,
        Center = false,
        Resizable = false,
        Searchable = true,
        QuickBar = true,
        Blur = true,
        RememberLayout = true
    },

    --// Elements \\--
    Video = {
        Video = "",
        Looped = false,
        Playing = false,
        Volume = 1,
        Height = 200,
        Visible = true,
    },
    UIPassthrough = {
        Instance = nil,
        Height = 24,
        Visible = true,
    }
}

--// Addons \\--
local BaseAddons = {}
do
    local BaseAddonsFuncs = {}

        function BaseAddonsFuncs:AddKeyPicker(Idx, Info)
        local ParentObj = self
        local ToggleLabel = self.TextLabel
        --local Container = self.Container;

        assert(Info.Default, string.format("AddKeyPicker (IDX: %s): Missing default value.", tostring(Idx)))

        local KeyPicker = {
            Value = nil; -- Key
            Modifiers = {}; -- Modifiers
            DisplayValue = nil; -- Picker Text

            Toggled = false;
            Mode = Info.Mode or "Toggle"; -- Always, Toggle, Hold, Press
            Type = "KeyPicker";
            Callback = Info.Callback or function(Value) end;
            ChangedCallback = Info.ChangedCallback or function(New) end;
            SyncToggleState = Info.SyncToggleState or false;
        }

        if KeyPicker.Mode == "Press" then
            assert(ParentObj.Type == "Label", "KeyPicker with the mode \"Press\" can be only applied on Labels.")
            
            KeyPicker.SyncToggleState = false
            Info.Modes = { "Press" }
            Info.Mode = "Press"
        end

        if KeyPicker.SyncToggleState then
            Info.Modes = { "Toggle", "Hold" }

            if not table.find(Info.Modes, Info.Mode) then
                Info.Mode = "Toggle"
            end
        end

        local Picking = false

        -- Special Keys
        local SpecialKeys = {
            ["MB1"] = Enum.UserInputType.MouseButton1,
            ["MB2"] = Enum.UserInputType.MouseButton2,
            ["MB3"] = Enum.UserInputType.MouseButton3
        }

        local SpecialKeysInput = {
            [Enum.UserInputType.MouseButton1] = "MB1",
            [Enum.UserInputType.MouseButton2] = "MB2",
            [Enum.UserInputType.MouseButton3] = "MB3"
        }

        -- Modifiers
        local Modifiers = {
            ["LAlt"] = Enum.KeyCode.LeftAlt,
            ["RAlt"] = Enum.KeyCode.RightAlt,

            ["LCtrl"] = Enum.KeyCode.LeftControl,
            ["RCtrl"] = Enum.KeyCode.RightControl,

            ["LShift"] = Enum.KeyCode.LeftShift,
            ["RShift"] = Enum.KeyCode.RightShift,

            ["Tab"] = Enum.KeyCode.Tab,
            ["CapsLock"] = Enum.KeyCode.CapsLock
        }

        local ModifiersInput = {
            [Enum.KeyCode.LeftAlt] = "LAlt",
            [Enum.KeyCode.RightAlt] = "RAlt",

            [Enum.KeyCode.LeftControl] = "LCtrl",
            [Enum.KeyCode.RightControl] = "RCtrl",

            [Enum.KeyCode.LeftShift] = "LShift",
            [Enum.KeyCode.RightShift] = "RShift",

            [Enum.KeyCode.Tab] = "Tab",
            [Enum.KeyCode.CapsLock] = "CapsLock"
        }

        local IsModifierInput = function(Input)
            return Input.UserInputType == Enum.UserInputType.Keyboard and ModifiersInput[Input.KeyCode] ~= nil
        end

        local GetActiveModifiers = function()
            local ActiveModifiers = {}

            for Name, Input in Modifiers do
                if table.find(ActiveModifiers, Name) then continue end
                if not InputService:IsKeyDown(Input) then continue end

                table.insert(ActiveModifiers, Name)
            end

            return ActiveModifiers
        end

        local AreModifiersHeld = function(Required)
            if not (typeof(Required) == "table" and GetTableSize(Required) > 0) then 
                return true
            end

            local ActiveModifiers = GetActiveModifiers()
            local Holding = true

            for _, Name in Required do
                if table.find(ActiveModifiers, Name) then continue end

                Holding = false
                break
            end

            return Holding
        end

        local IsInputDown = function(Input)
            if not Input then 
                return false
            end

            if SpecialKeysInput[Input.UserInputType] ~= nil then
                return InputService:IsMouseButtonPressed(Input.UserInputType) and not InputService:GetFocusedTextBox()
            elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                return InputService:IsKeyDown(Input.KeyCode) and not InputService:GetFocusedTextBox()
            else
                return false
            end
        end

        local ConvertToInputModifiers = function(CurrentModifiers)
            local InputModifiers = {}

            for _, name in CurrentModifiers do
                table.insert(InputModifiers, Modifiers[name])
            end

            return InputModifiers
        end

        local VerifyModifiers = function(CurrentModifiers)
            if typeof(CurrentModifiers) ~= "table" then
                return {}
            end

            local ValidModifiers = {}

            for _, name in CurrentModifiers do
                if not Modifiers[name] then continue end

                table.insert(ValidModifiers, name)
            end

            return ValidModifiers
        end

        local PickOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 28, 0, 15);
            ZIndex = 6;
            Parent = ToggleLabel;
        })

        local PickInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 7;
            Parent = PickOuter;
        })

        Library:AddToRegistry(PickInner, {
            BackgroundColor3 = "BackgroundColor";
            BorderColor3 = "OutlineColor";
        })

        Library:RegisterStroke(PickInner, "OutlineColor")
        Library:RegisterCorner(PickInner, 0.6)
        Library:RegisterCorner(PickOuter, 0.6)

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = 13;
            Text = Info.Default;
            TextWrapped = true;
            ZIndex = 8;
            Parent = PickInner;
        })

        -- Keybinds Text
        local KeybindsToggle = {}
        do
            local KeybindsToggleContainer = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 0, 18);
                Visible = false;
                ZIndex = 110;
                Parent = Library.KeybindContainer;
            })

            local KeybindsToggleOuter = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(0, 13, 0, 13);
                Position = UDim2.new(0, 0, 0, 6);
                Visible = true;
                ZIndex = 110;
                Parent = KeybindsToggleContainer;
            })

            Library:AddToRegistry(KeybindsToggleOuter, {
                BorderColor3 = "Black";
            })

            KeybindsToggleOuter.BorderSizePixel = 0
            Library:RegisterCorner(KeybindsToggleOuter, 0.6)

            local KeybindsToggleInner = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 111;
                Parent = KeybindsToggleOuter;
            })

            Library:AddToRegistry(KeybindsToggleInner, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })

            Library:RegisterStroke(KeybindsToggleInner, "OutlineColor")
            Library:RegisterCorner(KeybindsToggleInner, 0.6)

            local KeybindsToggleLabel = Library:CreateLabel({
                BackgroundTransparency = 1;
                Size = UDim2.new(0, 216, 1, 0);
                Position = UDim2.new(1, 6, 0, -1);
                TextSize = 14;
                Text = "";
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 111;
                Parent = KeybindsToggleInner;
            })

            Library:Create("UIListLayout", {
                Padding = UDim.new(0, 4);
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Right;
                VerticalAlignment = Enum.VerticalAlignment.Center;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = KeybindsToggleLabel;
            })

            local KeybindsToggleRegion = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(0, 170, 1, 0);
                ZIndex = 113;
                Parent = KeybindsToggleOuter;
            })

            Library:OnHighlight(KeybindsToggleRegion, KeybindsToggleOuter,
                { BorderColor3 = "AccentColor" },
                { BorderColor3 = "Black" },
                function()
                    return true
                end
            )

            function KeybindsToggle:Display(State)
                KeybindsToggleInner.BackgroundColor3 = State and Library.AccentColor or Library.MainColor
                KeybindsToggleInner.BorderColor3 = State and Library.AccentColorDark or Library.OutlineColor
                KeybindsToggleLabel.TextColor3 = State and Library.AccentColor or Library.FontColor

                Library.RegistryMap[KeybindsToggleInner].Properties.BackgroundColor3 = State and "AccentColor" or "MainColor"
                Library.RegistryMap[KeybindsToggleInner].Properties.BorderColor3 = State and "AccentColorDark" or "OutlineColor"
                Library.RegistryMap[KeybindsToggleLabel].Properties.TextColor3 = State and "AccentColor" or "FontColor"
            end

            function KeybindsToggle:SetText(Text)
                KeybindsToggleLabel.Text = Text
            end

            function KeybindsToggle:SetVisibility(bool)
                KeybindsToggleContainer.Visible = bool
            end

            function KeybindsToggle:SetNormal(bool)
                KeybindsToggle.Normal = bool

                KeybindsToggleOuter.BackgroundTransparency = if KeybindsToggle.Normal then 1 else 0

                KeybindsToggleInner.BackgroundTransparency = if KeybindsToggle.Normal then 1 else 0
                KeybindsToggleInner.BorderSizePixel = if KeybindsToggle.Normal then 0 else 1

                KeybindsToggleLabel.Position = if KeybindsToggle.Normal then UDim2.new(1, -13, 0, -1) else UDim2.new(1, 6, 0, -1)
            end

            KeyPicker.DoClick = function(...) end --// make luau lsp shut up
            Library:GiveSignal(KeybindsToggleRegion.InputBegan:Connect(function(Input)
                if Library.Unloaded then
                    return
                end

                if KeybindsToggle.Normal then return end
                                        
                if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                    KeyPicker.Toggled = not KeyPicker.Toggled
                    KeyPicker:DoClick()
                end
            end))

            KeybindsToggle.Loaded = true
        end

        local ModeSelectOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            BackgroundTransparency = 1;
            Size = UDim2.new(0, 80, 0, 0);
            Visible = false;
            ZIndex = 14;
            Parent = ScreenGui;
        })

        local function UpdateMenuOuterPos()
            ModeSelectOuter.Position = UDim2.fromOffset(ToggleLabel.AbsolutePosition.X + ToggleLabel.AbsoluteSize.X + 4, ToggleLabel.AbsolutePosition.Y)
        end

        UpdateMenuOuterPos()
        ToggleLabel:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdateMenuOuterPos)

        local ModeSelectInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 0, 3);
            ZIndex = 15;
            Parent = ModeSelectOuter;
        })

        Library:AddToRegistry(ModeSelectInner, {
            BackgroundColor3 = "BackgroundColor";
            BorderColor3 = "OutlineColor";
        })

        Library:RegisterStroke(ModeSelectInner, "OutlineColor")
        Library:RegisterCorner(ModeSelectInner, 0.6)
        Library:RegisterCorner(ModeSelectOuter, 0.6)

        Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ModeSelectInner;
        })

        local Modes = Info.Modes or { "Always", "Toggle", "Hold" }
        local ModeButtons = {}
        local UnbindButton = {}

        for Idx, Mode in next, Modes do
            local ModeButton = {}

            local Label = Library:CreateLabel({
                Active = false;
                Size = UDim2.new(1, 0, 0, 15);
                TextSize = 13;
                Text = Mode;
                ZIndex = 16;
                Parent = ModeSelectInner;
            })
            ModeSelectInner.Size = ModeSelectInner.Size + UDim2.new(0, 0, 0, 15)
            ModeSelectOuter.Size = ModeSelectOuter.Size + UDim2.new(0, 0, 0, 18)

            function ModeButton:Select()
                for _, Button in next, ModeButtons do
                    Button:Deselect()
                end

                KeyPicker.Mode = Mode

                Label.TextColor3 = Library.AccentColor
                Library.RegistryMap[Label].Properties.TextColor3 = "AccentColor"

                ModeSelectOuter.Visible = false
            end

            function ModeButton:Deselect()
                KeyPicker.Mode = nil

                Label.TextColor3 = Library.FontColor
                Library.RegistryMap[Label].Properties.TextColor3 = "FontColor"
            end

            Label.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    ModeButton:Select()
                end
            end)

            if Mode == KeyPicker.Mode then
                ModeButton:Select()
            end

            ModeButtons[Mode] = ModeButton
        end

        -- Create Unbind button --
        do
            local UnbindInner = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Position = UDim2.new(0, 0, 0, ModeSelectInner.Size.Y.Offset + 3);
                Size = UDim2.new(1, 0, 0, 18);
                ZIndex = 15;
                Parent = ModeSelectOuter;
            })

            ModeSelectOuter.Size = ModeSelectOuter.Size + UDim2.new(0, 0, 0, 18)

            Library:AddToRegistry(UnbindInner, {
                BackgroundColor3 = "BackgroundColor";
                BorderColor3 = "OutlineColor";
            })

            Library:RegisterStroke(UnbindInner, "OutlineColor")
            Library:RegisterCorner(UnbindInner, 0.6)

            local UnbindLabel = Library:CreateLabel({
                Active = false;
                Size = UDim2.new(1, 0, 0, 15);
                TextSize = 13;
                Text = "Unbind Key";
                ZIndex = 16;
                Parent = UnbindInner;
            })

            KeyPicker.SetValue = function(...) end --// make luau lsp shut up
            function UnbindButton:UnbindKey()
                KeyPicker:SetValue({ nil, KeyPicker.Mode, {} })
                ModeSelectOuter.Visible = false
            end

            UnbindLabel.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    UnbindButton:UnbindKey()
                end
            end)
        end

        function KeyPicker:Display(Text)
            DisplayLabel.Text = Text or KeyPicker.DisplayValue

            PickOuter.Size = UDim2.new(0, 999999, 0, 18)
            RunService.RenderStepped:Wait()
            PickOuter.Size = UDim2.new(0, math.max(28, DisplayLabel.TextBounds.X + 8), 0, 18)
        end

        function KeyPicker:Update()
            if Info.NoUI then
                return
            end

            local State = KeyPicker:GetState()
            local ShowToggle = Library.ShowToggleFrameInKeybinds and KeyPicker.Mode == "Toggle"

            if KeyPicker.SyncToggleState and ParentObj.Value ~= State then
                ParentObj:SetValue(State)
            end

            if KeybindsToggle.Loaded then
                KeybindsToggle:SetNormal(not ShowToggle)

                KeybindsToggle:SetVisibility(true)
                KeybindsToggle:SetText(string.format("[%s] %s (%s)", tostring(KeyPicker.DisplayValue), Info.Text, KeyPicker.Mode))
                KeybindsToggle:Display(State)
            end

            local YSize = 0
            local XSize = 0

            for _, Frame in next, Library.KeybindContainer:GetChildren() do
                if Frame:IsA("Frame") and Frame.Visible then
                    YSize = YSize + 18
                    local Label = Frame:FindFirstChild("TextLabel", true)
                    if not Label then continue end
                    
                    local LabelSize = Label.TextBounds.X + 20
                    if (LabelSize > XSize) then
                        XSize = LabelSize
                    end
                end
            end

            Library.KeybindFrame.Size = UDim2.new(0, math.max(XSize + 10, 220), 0, (YSize + 23 + 6) * DPIScale)
            UpdateMenuOuterPos()
        end

        function KeyPicker:GetState()
            if KeyPicker.Mode == "Always" then
                return true
            
            elseif KeyPicker.Mode == "Hold" then
                local Key = KeyPicker.Value
                if Key == "None" then
                    return false
                end

                if not AreModifiersHeld(KeyPicker.Modifiers) then
                    return false
                end

                if SpecialKeys[Key] ~= nil then
                    return InputService:IsMouseButtonPressed(SpecialKeys[Key]) and not InputService:GetFocusedTextBox()
                else
                    return InputService:IsKeyDown(Enum.KeyCode[Key]) and not InputService:GetFocusedTextBox()
                end

            else
                return KeyPicker.Toggled
            end
        end

        function KeyPicker:SetValue(Data, SkipCallback)
            local Key, Mode, Modifiers = Data[1], Data[2], Data[3]

            local IsKeyValid, UserInputType = pcall(function()
                if Key == "None" then
                    Key = nil
                    return nil
                end
                
                if SpecialKeys[Key] == nil then 
                    return Enum.KeyCode[Key]
                end

                return SpecialKeys[Key]
            end)

            if Key == nil then
                KeyPicker.Value = "None"
            elseif IsKeyValid then
                KeyPicker.Value = Key
            else
                KeyPicker.Value = "Unknown"
            end

            KeyPicker.Modifiers = VerifyModifiers(if typeof(Modifiers) == "table" then Modifiers else KeyPicker.Modifiers)
            KeyPicker.DisplayValue = if GetTableSize(KeyPicker.Modifiers) > 0 then (table.concat(KeyPicker.Modifiers, " + ") .. " + " .. KeyPicker.Value) else KeyPicker.Value

            DisplayLabel.Text = KeyPicker.DisplayValue

            if Mode ~= nil and ModeButtons[Mode] ~= nil then 
                ModeButtons[Mode]:Select()
            end

            KeyPicker:Display()
            KeyPicker:Update()

            if SkipCallback == true then return end
            local NewModifiers = ConvertToInputModifiers(KeyPicker.Modifiers)
            Library:SafeCallback(KeyPicker.ChangedCallback, UserInputType, NewModifiers)
            Library:SafeCallback(KeyPicker.Changed, UserInputType, NewModifiers)
        end

        function KeyPicker:OnClick(Callback)
            KeyPicker.Clicked = Callback
        end

        function KeyPicker:OnChanged(Callback)
            KeyPicker.Changed = Callback
            -- Callback(KeyPicker.Value)
        end

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, KeyPicker)
        end

        function KeyPicker:DoClick()
            if KeyPicker.Mode == "Press" then
                if KeyPicker.Toggled and Info.WaitForCallback == true then
                    return
                end

                KeyPicker.Toggled = true
            end

            Library:SafeCallback(KeyPicker.Callback, KeyPicker.Toggled)
            Library:SafeCallback(KeyPicker.Clicked, KeyPicker.Toggled)

            if KeyPicker.Mode == "Press" then
                KeyPicker.Toggled = false
            end
        end

        function KeyPicker:SetModePickerVisibility(bool)
            ModeSelectOuter.Visible = bool
        end

        function KeyPicker:GetModePickerVisibility()
            return ModeSelectOuter.Visible
        end

        PickOuter.InputBegan:Connect(function(PickerInput)
            if PickerInput.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame() then
                Picking = true

                KeyPicker:Display("...")

                -- Wait for an non modifier key --
                local Input
                local ActiveModifiers = {}

                local GetInput = function()
                    Input = InputService.InputBegan:Wait()
                    if InputService:GetFocusedTextBox() then
                        return true
                    end

                    return false
                end

                repeat
                    task.wait()

                    -- Wait for any input --
                    KeyPicker:Display("...")

                    if GetInput() then
                        Picking = false
                        KeyPicker:Update()
                        return
                    end

                    -- Escape --
                    if Input.KeyCode == Enum.KeyCode.Escape then
                        break
                    end

                    -- Handle modifier keys --
                    if IsModifierInput(Input) then
                        local StopLoop = false

                        repeat
                            task.wait()
                            if InputService:IsKeyDown(Input.KeyCode) then
                                task.wait(0.075)

                                if InputService:IsKeyDown(Input.KeyCode) then
                                    -- Add modifier to the key list --
                                    if not table.find(ActiveModifiers, ModifiersInput[Input.KeyCode]) then
                                        ActiveModifiers[#ActiveModifiers + 1] = ModifiersInput[Input.KeyCode]
                                        KeyPicker:Display(table.concat(ActiveModifiers, " + ") .. " + ...")
                                    end

                                    -- Wait for another input --
                                    if GetInput() then
                                        StopLoop = true
                                        break -- Invalid Input
                                    end

                                    -- Escape --
                                    if Input.KeyCode == Enum.KeyCode.Escape then
                                        break
                                    end

                                    -- Stop loop if its a normal key --
                                    if not IsModifierInput(Input) then
                                        break
                                    end
                                else
                                    if not table.find(ActiveModifiers, ModifiersInput[Input.KeyCode]) then
                                        break -- Modifier is meant to be used as a normal key --
                                    end
                                end
                            end
                        until false

                        if StopLoop then
                            Picking = false
                            KeyPicker:Update()
                            return
                        end
                    end

                    break -- Input found, end loop
                until false

                local Key = "Unknown"
                if SpecialKeysInput[Input.UserInputType] ~= nil then
                    Key = SpecialKeysInput[Input.UserInputType]
                elseif Input.UserInputType == Enum.UserInputType.Keyboard then
                    Key = Input.KeyCode == Enum.KeyCode.Escape and "None" or Input.KeyCode.Name
                end

                ActiveModifiers = if Input.KeyCode == Enum.KeyCode.Escape or Key == "Unknown" then {} else ActiveModifiers

                KeyPicker.Toggled = false
                KeyPicker:SetValue({ Key, KeyPicker.Mode, ActiveModifiers })

                -- only warn when the user picked the key themselves, not on
                -- defaults or when a config is loaded
                Library:WarnKeybindConflict(KeyPicker)

                -- RunService.RenderStepped:Wait()
                repeat task.wait() until not IsInputDown(Input) or InputService:GetFocusedTextBox()
                Picking = false

            elseif PickerInput.UserInputType == Enum.UserInputType.MouseButton2 and not Library:MouseIsOverOpenedFrame() then
                local visible = KeyPicker:GetModePickerVisibility()
                
                if visible == false then
                    for _, option in next, Options do
                        if option.Type == "KeyPicker" then
                            option:SetModePickerVisibility(false)
                        end
                    end
                end

                KeyPicker:SetModePickerVisibility(not visible)
            end
        end)

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if Library.Unloaded then
                return
            end

            if KeyPicker.Value == "Unknown" then return end
        
            if (not Picking) and (not InputService:GetFocusedTextBox()) then
                local Key = KeyPicker.Value
                local HoldingModifiers = AreModifiersHeld(KeyPicker.Modifiers)
                local HoldingKey = false

                if HoldingModifiers then
                    if Input.UserInputType == Enum.UserInputType.Keyboard then
                        if Input.KeyCode.Name == Key then
                            HoldingKey = true
                        end
                    elseif SpecialKeysInput[Input.UserInputType] == Key then
                        HoldingKey = true
                    end
                end

                if KeyPicker.Mode == "Toggle" then
                    if HoldingKey then
                        KeyPicker.Toggled = not KeyPicker.Toggled
                        KeyPicker:DoClick()
                    end
                elseif KeyPicker.Mode == "Press" then
                    if HoldingKey then
                        KeyPicker:DoClick()
                    end
                end

                KeyPicker:Update()
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                local AbsPos, AbsSize = ModeSelectOuter.AbsolutePosition, ModeSelectOuter.AbsoluteSize

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    KeyPicker:SetModePickerVisibility(false)
                end
            end
        end))

        Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
            if Library.Unloaded then
                return
            end

            if (not Picking) then
                KeyPicker:Update()
            end
        end))
        
        KeyPicker:SetValue({ Info.Default, Info.Mode or "Toggle", Info.DefaultModifiers }, true)
        KeyPicker.DisplayFrame = PickOuter

        KeyPicker.Default = KeyPicker.Value
        KeyPicker.DefaultModifiers = table.clone(KeyPicker.Modifiers or {})

        Options[Idx] = KeyPicker

        return self
    end

    function BaseAddonsFuncs:AddColorPicker(Idx, Info)
        local ParentObj = self
        local ToggleLabel = self.TextLabel
        --local Container = self.Container;

        assert(Info.Default, string.format("AddColorPicker (IDX: %s): Missing default value.", tostring(Idx)))

        local ColorPicker = {
            Value = Info.Default;

            Transparency = Info.Transparency or 0;
            Type = "ColorPicker";
            Title = typeof(Info.Title) == "string" and Info.Title or "Color picker",
            Callback = Info.Callback or function(Color) end;
            Changed = nil,
        }

        local PreviousValues = {
            Value = nil,
            Transparency = nil
        }

        local function RunCallback()
            local NewValue = ColorPicker.Value
            local NewTransparency = ColorPicker.Transparency

            if NewValue == PreviousValues.Value and NewTransparency == PreviousValues.Transparency then
                return
            end

            PreviousValues.Value = ColorPicker.Value
            PreviousValues.Transparency = ColorPicker.Transparency

            Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value, ColorPicker.Transparency)
            Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value, ColorPicker.Transparency)
        end

        function ColorPicker:SetHSVFromRGB(Color)
            local H, S, V = Color:ToHSV()

            ColorPicker.Hue = H
            ColorPicker.Sat = S
            ColorPicker.Vib = V
        end

        ColorPicker:SetHSVFromRGB(ColorPicker.Value)

        local DisplayFrame = Library:Create("Frame", {
            BackgroundColor3 = ColorPicker.Value;
            BorderColor3 = Library:GetDarkerColor(ColorPicker.Value);
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(0, 28, 0, 15);
            ZIndex = 6;
            Parent = ToggleLabel;
        })

        -- Transparency image taken from https://github.com/matas3535/SplixPrivateDrawingLibrary/blob/main/Library.lua cus i'm lazy
        -- local CheckerFrame = 
        Library:Create("ImageLabel", {
            BorderSizePixel = 0;
            Size = UDim2.new(0, 27, 0, 13);
            ZIndex = 5;
            Image = CustomImageManager.GetAsset("Checker");
            Visible = not not Info.Transparency;
            Parent = DisplayFrame;
        })

        -- 1/16/23
        -- Rewrote this to be placed inside the Library ScreenGui
        -- There was some issue which caused RelativeOffset to be way off
        -- Thus the color picker would never show

        local PickerFrameOuter = Library:Create("Frame", {
            Name = "Color";
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, DisplayFrame.AbsolutePosition.Y + 18),
            Size = UDim2.fromOffset(230, Info.Transparency and 271 or 253);
            Visible = false;
            ZIndex = 15;
            Parent = ScreenGui,
        })

        DisplayFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
            PickerFrameOuter.Position = UDim2.fromOffset(DisplayFrame.AbsolutePosition.X, DisplayFrame.AbsolutePosition.Y + 18)
        end)

        local PickerFrameInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 16;
            Parent = PickerFrameOuter;
        })

        local Highlight = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 0, 2);
            ZIndex = 17;
            Parent = PickerFrameInner;
        })

        local SatVibMapOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 4, 0, 25);
            Size = UDim2.new(0, 200, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        })

        local SatVibMapInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = SatVibMapOuter;
        })

        local SatVibMap = Library:Create("ImageLabel", {
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Image = CustomImageManager.GetAsset("SaturationMap");
            Parent = SatVibMapInner;
        })

        local CursorOuter = Library:Create("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5);
            Size = UDim2.new(0, 6, 0, 6);
            BackgroundTransparency = 1;
            Image = CustomImageManager.GetAsset("Cursor");
            ImageColor3 = Color3.new(0, 0, 0);
            ZIndex = 19;
            Parent = SatVibMap;
        })

        -- local CursorInner = 
        Library:Create("ImageLabel", {
            Size = UDim2.new(0, CursorOuter.Size.X.Offset - 2, 0, CursorOuter.Size.Y.Offset - 2);
            Position = UDim2.new(0, 1, 0, 1);
            BackgroundTransparency = 1;
            Image = CustomImageManager.GetAsset("Cursor");
            ZIndex = 20;
            Parent = CursorOuter;
        })

        local HueSelectorOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0, 208, 0, 25);
            Size = UDim2.new(0, 15, 0, 200);
            ZIndex = 17;
            Parent = PickerFrameInner;
        })

        local HueSelectorInner = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18;
            Parent = HueSelectorOuter;
        })

        local HueCursor = Library:Create("Frame", { 
            BackgroundColor3 = Color3.new(1, 1, 1);
            AnchorPoint = Vector2.new(0, 0.5);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, 0, 0, 1);
            ZIndex = 18;
            Parent = HueSelectorInner;
        })

        local HueBoxOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.fromOffset(4, 228),
            Size = UDim2.new(0.5, -6, 0, 20),
            ZIndex = 18,
            Parent = PickerFrameInner;
        })

        local HueBoxInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 18,
            Parent = HueBoxOuter;
        })

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = HueBoxInner;
        })

        local HueBox = Library:Create("TextBox", {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            Font = Library.Font;
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
            PlaceholderText = "Hex color",
            Text = "#FFFFFF",
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 20,
            Parent = HueBoxInner;
        })

        Library:ApplyTextStroke(HueBox)

        local RgbBoxBase = Library:Create(HueBoxOuter:Clone(), {
            Position = UDim2.new(0.5, 2, 0, 228),
            Size = UDim2.new(0.5, -6, 0, 20),
            Parent = PickerFrameInner
        })

        local RgbBox = Library:Create(RgbBoxBase.Frame:FindFirstChild("TextBox"), {
            Text = "255, 255, 255",
            PlaceholderText = "RGB color",
            TextColor3 = Library.FontColor
        })

        local TransparencyBoxOuter, TransparencyBoxInner, TransparencyCursor
        
        if Info.Transparency then 
            TransparencyBoxOuter = Library:Create("Frame", {
                BorderColor3 = Color3.new(0, 0, 0);
                Position = UDim2.fromOffset(4, 251);
                Size = UDim2.new(1, -8, 0, 15);
                ZIndex = 19;
                Parent = PickerFrameInner;
            })

            TransparencyBoxInner = Library:Create("Frame", {
                BackgroundColor3 = ColorPicker.Value;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 19;
                Parent = TransparencyBoxOuter;
            })

            Library:AddToRegistry(TransparencyBoxInner, { BorderColor3 = "OutlineColor" })

            Library:RegisterStroke(TransparencyBoxInner, "OutlineColor")
            Library:RegisterCorner(TransparencyBoxInner, 0.5)
            TransparencyBoxInner.ClipsDescendants = true
            Library:RegisterCorner(TransparencyBoxOuter, 0.5)

            Library:Create("ImageLabel", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 1, 0);
                Image = CustomImageManager.GetAsset("CheckerLong");
                ZIndex = 20;
                Parent = TransparencyBoxInner;
            })

            TransparencyCursor = Library:Create("Frame", { 
                BackgroundColor3 = Color3.new(1, 1, 1);
                AnchorPoint = Vector2.new(0.5, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(0, 1, 1, 0);
                ZIndex = 21;
                Parent = TransparencyBoxInner;
            })
        end

        -- local DisplayLabel = 
        Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 14);
            Position = UDim2.fromOffset(5, 5);
            TextXAlignment = Enum.TextXAlignment.Left;
            TextSize = 14;
            Text = ColorPicker.Title,--Info.Default;
            TextWrapped = false;
            ZIndex = 16;
            Parent = PickerFrameInner;
        })

        local ContextMenu = {}
        do
            ContextMenu.Options = {}
            ContextMenu.Container = Library:Create("Frame", {
                BorderColor3 = Color3.new(),
                ZIndex = 14,

                Visible = false,
                Parent = ScreenGui
            })

            ContextMenu.Inner = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.fromScale(1, 1);
                ZIndex = 15;
                Parent = ContextMenu.Container;
            })

            Library:Create("UIListLayout", {
                Name = "Layout",
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = ContextMenu.Inner;
            })

            Library:Create("UIPadding", {
                Name = "Padding",
                PaddingLeft = UDim.new(0, 4),
                Parent = ContextMenu.Inner,
            })

            local function updateMenuPosition()
                ContextMenu.Container.Position = UDim2.fromOffset(
                    (DisplayFrame.AbsolutePosition.X + DisplayFrame.AbsoluteSize.X) + 4,
                    DisplayFrame.AbsolutePosition.Y + 1
                )
            end

            local function updateMenuSize()
                local menuWidth = 60
                for i, label in next, ContextMenu.Inner:GetChildren() do
                    if label:IsA("TextLabel") then
                        menuWidth = math.max(menuWidth, label.TextBounds.X)
                    end
                end

                ContextMenu.Container.Size = UDim2.fromOffset(
                    menuWidth + 8,
                    ContextMenu.Inner.Layout.AbsoluteContentSize.Y + 4
                )
            end

            DisplayFrame:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateMenuPosition)
            ContextMenu.Inner.Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateMenuSize)

            task.spawn(updateMenuPosition)
            task.spawn(updateMenuSize)

            Library:AddToRegistry(ContextMenu.Inner, {
                BackgroundColor3 = "BackgroundColor";
                BorderColor3 = "OutlineColor";
            })

            function ContextMenu:Show()
                if Library.IsMobile then
                    Library.CanDrag = false
                end

                self.Container.Visible = true
            end

            function ContextMenu:Hide()
                if Library.IsMobile then
                    Library.CanDrag = true
                end
                
                self.Container.Visible = false
            end

            function ContextMenu:AddOption(Str, Callback)
                if typeof(Callback) ~= "function" then
                    Callback = function() end
                end

                local Button = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, 0, 0, 15);
                    TextSize = 13;
                    Text = Str;
                    ZIndex = 16;
                    Parent = self.Inner;
                    TextXAlignment = Enum.TextXAlignment.Left,
                })

                Library:OnHighlight(Button, Button, 
                    { TextColor3 = "AccentColor" },
                    { TextColor3 = "FontColor" }
                )

                Button.InputBegan:Connect(function(Input)
                    if Input.UserInputType ~= Enum.UserInputType.MouseButton1 or Input.UserInputType ~= Enum.UserInputType.Touch then
                        return
                    end

                    Callback()
                end)
            end

            ContextMenu:AddOption("Copy color", function()
                Library.ColorClipboard = ColorPicker.Value
                Library:Notify("Copied color!", 2)
            end)

            ColorPicker.SetValueRGB = function(...) end --// make luau lsp shut up
            ContextMenu:AddOption("Paste color", function()
                if not Library.ColorClipboard then
                    Library:Notify("You have not copied a color!", 2)
                    return
                end

                ColorPicker:SetValueRGB(Library.ColorClipboard)
            end)

            ContextMenu:AddOption("Copy HEX", function()
                pcall(setclipboard, ColorPicker.Value:ToHex())
                Library:Notify("Copied hex code to clipboard!", 2)
            end)

            ContextMenu:AddOption("Copy RGB", function()
                pcall(setclipboard, table.concat({ math.floor(ColorPicker.Value.R * 255), math.floor(ColorPicker.Value.G * 255), math.floor(ColorPicker.Value.B * 255) }, ", "))
                Library:Notify("Copied RGB values to clipboard!", 2)
            end)
        end
        ColorPicker.ContextMenu = ContextMenu

        Library:AddToRegistry(PickerFrameInner, { BackgroundColor3 = "BackgroundColor"; BorderColor3 = "OutlineColor"; })

        Library:RegisterStroke(PickerFrameInner, "OutlineColor")
        Library:RegisterCorner(PickerFrameInner, 0.6)
        Library:RegisterCorner(PickerFrameOuter, 0.6)
        Library:AddToRegistry(Highlight, { BackgroundColor3 = "AccentColor"; })
        Library:AddToRegistry(SatVibMapInner, { BackgroundColor3 = "BackgroundColor"; BorderColor3 = "OutlineColor"; })

        Library:RegisterStroke(SatVibMapInner, "OutlineColor")
        Library:RegisterCorner(SatVibMapInner, 0.5)
        SatVibMapInner.ClipsDescendants = true
        Library:RegisterCorner(SatVibMapOuter, 0.5)

        Library:AddToRegistry(HueBoxInner, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })

        Library:RegisterStroke(HueBoxInner, "OutlineColor")
        Library:RegisterCorner(HueBoxInner, 0.5)
        HueBoxInner.ClipsDescendants = true
        Library:RegisterCorner(HueBoxOuter, 0.5)
        Library:AddToRegistry(RgbBoxBase.Frame, { BackgroundColor3 = "MainColor"; BorderColor3 = "OutlineColor"; })
        Library:AddToRegistry(RgbBox, { TextColor3 = "FontColor", })
        Library:AddToRegistry(HueBox, { TextColor3 = "FontColor", Font = "Font", })

        local SequenceTable = {}

        for Hue = 0, 1, 0.1 do
            table.insert(SequenceTable, ColorSequenceKeypoint.new(Hue, Color3.fromHSV(Hue, 1, 1)))
        end

        -- local HueSelectorGradient =
        Library:Create("UIGradient", {
            Color = ColorSequence.new(SequenceTable);
            Rotation = 90;
            Parent = HueSelectorInner;
        })

        function ColorPicker:Display()
            ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib)
            SatVibMap.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1)

            Library:Create(DisplayFrame, {
                BackgroundColor3 = ColorPicker.Value;
                BackgroundTransparency = ColorPicker.Transparency;
                BorderColor3 = Library:GetDarkerColor(ColorPicker.Value);
            })

            if TransparencyBoxInner then
                TransparencyBoxInner.BackgroundColor3 = ColorPicker.Value
                TransparencyCursor.Position = UDim2.new(1 - ColorPicker.Transparency, 0, 0, 0)
            end

            CursorOuter.Position = UDim2.new(ColorPicker.Sat, 0, 1 - ColorPicker.Vib, 0)
            HueCursor.Position = UDim2.new(0, 0, ColorPicker.Hue, 0)

            HueBox.Text = "#" .. ColorPicker.Value:ToHex()
            RgbBox.Text = table.concat({ math.floor(ColorPicker.Value.R * 255), math.floor(ColorPicker.Value.G * 255), math.floor(ColorPicker.Value.B * 255) }, ", ")
        end

        function ColorPicker:OnChanged(Func)
            ColorPicker.Changed = Func
        end

        if ParentObj.Addons then
            table.insert(ParentObj.Addons, ColorPicker)
        end

        function ColorPicker:Show()
            for Frame, Val in next, Library.OpenedFrames do
                if Frame.Name == "Color" then
                    Frame.Visible = false
                    Library.OpenedFrames[Frame] = nil
                end
            end

            PickerFrameOuter.Visible = true
            Library.OpenedFrames[PickerFrameOuter] = true
        end

        function ColorPicker:Hide()
            PickerFrameOuter.Visible = false
            Library.OpenedFrames[PickerFrameOuter] = nil
        end

        function ColorPicker:SetValue(HSV, Transparency)
            if typeof(HSV) == "Color3" then
                ColorPicker:SetValueRGB(HSV, Transparency)
                return
            end

            local Color = Color3.fromHSV(HSV[1], HSV[2], HSV[3])

            ColorPicker.Transparency = Transparency or 0
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Display()

            RunCallback()
        end

        function ColorPicker:SetValueRGB(Color, Transparency)
            ColorPicker.Transparency = Transparency or 0
            ColorPicker:SetHSVFromRGB(Color)
            ColorPicker:Display()

            RunCallback()
        end

        HueBox.FocusLost:Connect(function(enter)
            if enter then
                local success, result = pcall(Color3.fromHex, HueBox.Text)
                if success and typeof(result) == "Color3" then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(result)
                end
            end

            ColorPicker:Display()
        end)

        RgbBox.FocusLost:Connect(function(enter)
            if enter then
                local r, g, b = RgbBox.Text:match("(%d+),%s*(%d+),%s*(%d+)")
                if r and g and b then
                    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color3.toHSV(Color3.fromRGB(r, g, b))
                end
            end

            ColorPicker:Display()
        end)

        SatVibMap.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do
                    local MinX = SatVibMap.AbsolutePosition.X
                    local MaxX = MinX + SatVibMap.AbsoluteSize.X
                    local MouseX = math.clamp(Mouse.X, MinX, MaxX)

                    local MinY = SatVibMap.AbsolutePosition.Y
                    local MaxY = MinY + SatVibMap.AbsoluteSize.Y
                    local MouseY = math.clamp(Mouse.Y, MinY, MaxY)

                    ColorPicker.Sat = (MouseX - MinX) / (MaxX - MinX)
                    ColorPicker.Vib = 1 - ((MouseY - MinY) / (MaxY - MinY))
                    ColorPicker:Display()

                    RunCallback()

                    RunService.RenderStepped:Wait()
                end

                Library:AttemptSave()
            end
        end)

        HueSelectorInner.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do
                    local MinY = HueSelectorInner.AbsolutePosition.Y
                    local MaxY = MinY + HueSelectorInner.AbsoluteSize.Y
                    local MouseY = math.clamp(Mouse.Y, MinY, MaxY)

                    ColorPicker.Hue = ((MouseY - MinY) / (MaxY - MinY))
                    ColorPicker:Display()

                    RunCallback()

                    RunService.RenderStepped:Wait()
                end

                Library:AttemptSave()
            end
        end)

        DisplayFrame.InputBegan:Connect(function(Input)
            if Library:MouseIsOverOpenedFrame(Input) then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                if PickerFrameOuter.Visible then
                    ColorPicker:Hide()
                else
                    ContextMenu:Hide()
                    ColorPicker:Show()
                end
            elseif Input.UserInputType == Enum.UserInputType.MouseButton2 then
                ContextMenu:Show()
                ColorPicker:Hide()
            end
        end)

        if TransparencyBoxInner then
            TransparencyBoxInner.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                    while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do
                        local MinX = TransparencyBoxInner.AbsolutePosition.X
                        local MaxX = MinX + TransparencyBoxInner.AbsoluteSize.X
                        local MouseX = math.clamp(Mouse.X, MinX, MaxX)

                        ColorPicker.Transparency = 1 - ((MouseX - MinX) / (MaxX - MinX))
                        ColorPicker:Display()

                        RunCallback()

                        RunService.RenderStepped:Wait()
                    end

                    Library:AttemptSave()
                end
            end)
        end

        Library:GiveSignal(InputService.InputBegan:Connect(function(Input)
            if Library.Unloaded then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                local AbsPos, AbsSize = PickerFrameOuter.AbsolutePosition, PickerFrameOuter.AbsoluteSize

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - 20 - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    ColorPicker:Hide()
                end

                if not Library:MouseIsOverFrame(ContextMenu.Container) then
                    ContextMenu:Hide()
                end
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton2 and ContextMenu.Container.Visible then
                if not Library:MouseIsOverFrame(ContextMenu.Container) and not Library:MouseIsOverFrame(DisplayFrame) then
                    ContextMenu:Hide()
                end
            end
        end))

        ColorPicker:Display()
        ColorPicker.DisplayFrame = DisplayFrame

        ColorPicker.Default = ColorPicker.Value

        Options[Idx] = ColorPicker

        return self
    end

    function BaseAddonsFuncs:AddDropdown(Idx, Info)
        Info.ReturnInstanceInstead = if typeof(Info.ReturnInstanceInstead) == "boolean" then Info.ReturnInstanceInstead else false

        if Info.SpecialType == "Player" then
            Info.ExcludeLocalPlayer = if typeof(Info.ExcludeLocalPlayer) == "boolean" then Info.ExcludeLocalPlayer else false

            Info.Values = GetPlayers(Info.ExcludeLocalPlayer, Info.ReturnInstanceInstead)
            Info.AllowNull = true
        elseif Info.SpecialType == "Team" then
            Info.Values = GetTeams(Info.ReturnInstanceInstead)
            Info.AllowNull = true
        end

        assert(Info.Values, string.format("AddDropdown (IDX: %s): Missing dropdown value list.", tostring(Idx)))
        if not (Info.AllowNull or Info.Default) then
            Info.Default = 1
            warn(string.format("AddDropdown (IDX: %s): Missing default value, selected the first index instead. Pass `AllowNull` as true if this was intentional.", tostring(Idx)))
        end

        Info.Searchable = if typeof(Info.Searchable) == "boolean" then Info.Searchable else false
        Info.FormatDisplayValue = if typeof(Info.FormatDisplayValue) == "function" then Info.FormatDisplayValue else nil
        Info.FormatListValue = if typeof(Info.FormatListValue) == "function" then Info.FormatListValue else nil

        local Dropdown = {
            Values = Info.Values;
            Value = Info.Multi and {};
            DisabledValues = Info.DisabledValues or {};

            Multi = Info.Multi;
            Type = "Dropdown";
            SpecialType = Info.SpecialType; -- can be either "Player" or "Team"
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            Callback = Info.Callback or function(Value) end;
            Changed = Info.Changed or function(Value) end;

            OriginalText = Info.Text; Text = Info.Text;
            ExcludeLocalPlayer = Info.ExcludeLocalPlayer;
            ReturnInstanceInstead = Info.ReturnInstanceInstead;
        }

        local Tooltip

        local ParentObj = self
        local ToggleLabel = self.TextLabel
        local Container = self.Container

        local RelativeOffset = 0

        for _, Element in next, Container:GetChildren() do
            if not Element:IsA("UIListLayout") then
                RelativeOffset = RelativeOffset + Element.Size.Y.Offset
            end
        end

        local DropdownOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 60, 0, 18);
            Visible = Dropdown.Visible;
            ZIndex = 6;
            Parent = ToggleLabel;
        })

        Library:AddToRegistry(DropdownOuter, {
            BorderColor3 = "Black";
        })

        DropdownOuter.BorderSizePixel = 0
        Library:RegisterCorner(DropdownOuter, 0.6)

        local DropdownInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DropdownOuter;
        })

        Library:AddToRegistry(DropdownInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:RegisterStroke(DropdownInner, "OutlineColor")
        Library:RegisterCorner(DropdownInner, 0.6)

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = DropdownInner;
        })

        local DropdownInnerSearch
        if Info.Searchable then
            DropdownInnerSearch = Library:Create("TextBox", {
                BackgroundTransparency = 1;
                Visible = false;

                Position = UDim2.new(0, 5, 0, 0);
                Size = UDim2.new(0.9, -5, 1, 0);

                Font = Library.Font;
                PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
                PlaceholderText = "Search...";

                Text = "";
                TextColor3 = Library.FontColor;
                TextSize = 14;
                TextStrokeTransparency = 0;
                TextXAlignment = Enum.TextXAlignment.Left;

                ClearTextOnFocus = false;

                ZIndex = 7;
                Parent = DropdownOuter;
            })

            Library:ApplyTextStroke(DropdownInnerSearch)

            Library:AddToRegistry(DropdownInnerSearch, {
                TextColor3 = "FontColor";
                Font = "Font";
            })
        end

        local DropdownArrow = Library:Create("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5);
            BackgroundTransparency = 1;
            Position = UDim2.new(1, -16, 0.5, 0);
            Size = UDim2.new(0, 12, 0, 12);
            Image = CustomImageManager.GetAsset("DropdownArrow");
            ZIndex = 8;
            Parent = DropdownInner;
        })

        local ItemList = Library:CreateLabel({
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            TextSize = 14;
            Text = "--";
            TextXAlignment = Enum.TextXAlignment.Left;
            TextWrapped = false;
            TextTruncate = Enum.TextTruncate.AtEnd;
            RichText = true;
            ZIndex = 7;
            Parent = DropdownInner;
        })

        Library:OnHighlight(DropdownOuter, DropdownOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                return not Dropdown.Disabled
            end
        )

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, DropdownOuter)
            Tooltip.Disabled = Dropdown.Disabled
            Dropdown.TooltipTable = Tooltip -- :SetText() to change it later
        end

        local MAX_DROPDOWN_ITEMS = if typeof(Info.MaxVisibleDropdownItems) == "number" then math.clamp(Info.MaxVisibleDropdownItems, 4, 16) else 8

        local ListOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            ZIndex = 20;
            Visible = false;
            Parent = ScreenGui;
        })

        local OpenedXSizeForList = 0

        local function RecalculateListPosition()
            ListOuter.Position = UDim2.fromOffset(DropdownOuter.AbsolutePosition.X, DropdownOuter.AbsolutePosition.Y + DropdownOuter.Size.Y.Offset + 1)
        end

        local function RecalculateListSize(YSize)
            local Y = YSize or math.clamp(GetTableSize(Dropdown.Values) * (20 * DPIScale), 0, MAX_DROPDOWN_ITEMS * (20 * DPIScale)) + 1
            ListOuter.Size = UDim2.fromOffset(ListOuter.Visible and OpenedXSizeForList or DropdownOuter.AbsoluteSize.X + 0.5, Y)
        end

        RecalculateListPosition()
        RecalculateListSize()

        DropdownOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(RecalculateListPosition)
        DropdownOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(RecalculateListSize)

        local ListInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListOuter;
        })

        Library:AddToRegistry(ListInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:RegisterStroke(ListInner, "OutlineColor")
        Library:RegisterCorner(ListInner, 0.6)
        Library:RegisterCorner(ListOuter, 0.6)

        local Scrolling = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            CanvasSize = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListInner;

            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",

            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Library.AccentColor,
        })

        Library:AddToRegistry(Scrolling, {
            ScrollBarImageColor3 = "AccentColor"
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 0);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Scrolling;
        })

        function Dropdown:UpdateColors()
            ItemList.TextColor3 = Dropdown.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
            DropdownArrow.ImageColor3 = Dropdown.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
        end

        function Dropdown:GenerateDisplayText(SelectedValue)
            local Str = ""

            if Info.Multi and typeof(SelectedValue) == "table" then
                for Idx, Value in next, Dropdown.Values do
                    if SelectedValue[Value] then
                        Str = Str .. tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(Value) or Value) .. ", "
                    end
                end

                Str = Str:sub(1, #Str - 2)
                Str = (Str == "" and "--" or Str)
            else
                if not SelectedValue then
                    return "--"
                end

                Str = tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(SelectedValue) or SelectedValue)
            end

            return Str
        end

        function Dropdown:Display()
            local Str = Dropdown:GenerateDisplayText(Dropdown.Value)
            ItemList.Text = Str

            local X = ListOuter.Visible and OpenedXSizeForList or Library:GetTextBounds(ItemList.Text, Library.Font, ItemList.TextSize, Vector2.new(ToggleLabel.AbsoluteSize.X, math.huge)) + 26
            DropdownOuter.Size = UDim2.new(0, X, 0, 18)
        end

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local T = {}

                for Value, Bool in next, Dropdown.Value do
                    table.insert(T, Value)
                end

                return T
            else
                return Dropdown.Value and 1 or 0
            end
        end

        function Dropdown:BuildDropdownList()
            local Values = Dropdown.Values
            local DisabledValues = Dropdown.DisabledValues
            local Buttons = {}

            for _, Element in next, Scrolling:GetChildren() do
                if not Element:IsA("UIListLayout") then
                    Element:Destroy()
                end
            end

            local Count = 0
            OpenedXSizeForList = DropdownOuter.AbsoluteSize.X + 0.5

            for Idx, Value in next, Values do
                local StringValue = tostring(Info.FormatListValue and Info.FormatListValue(Value) or Value)
                if Info.Searchable and not string.lower(StringValue):match(string.lower(DropdownInnerSearch.Text)) then
                    continue
                end

                local IsDisabled = table.find(DisabledValues, StringValue)
                local Table = {}

                Count = Count + 1

                local Button = Library:Create("TextButton", {
                    AutoButtonColor = false,
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Library.OutlineColor;
                    BorderMode = Enum.BorderMode.Middle;
                    Size = UDim2.new(1, -1, 0, 20);
                    Text = "";
                    ZIndex = 23;
                    Parent = Scrolling;
                })

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = "MainColor";
                    BorderColor3 = "OutlineColor";
                })

                Library:RegisterStroke(Button, "OutlineColor")
                Library:RegisterCorner(Button, 0.6)

                local ButtonLabel = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, -6, 1, 0);
                    Position = UDim2.new(0, 6, 0, 0);
                    TextSize = 14;
                    Text = Info.FormatDisplayValue and tostring(Info.FormatDisplayValue(StringValue)) or StringValue;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    RichText = true;
                    ZIndex = 25;
                    Parent = Button;
                })

                Library:OnHighlight(Button, Button,
                    { BorderColor3 = IsDisabled and "DisabledAccentColor" or "AccentColor", ZIndex = 24 },
                    { BorderColor3 = "OutlineColor", ZIndex = 23 }
                )

                local Selected

                if Info.Multi then
                    Selected = Dropdown.Value[Value]
                else
                    Selected = Dropdown.Value == Value
                end

                function Table:UpdateButton()
                    if Info.Multi then
                        Selected = Dropdown.Value[Value]
                    else
                        Selected = Dropdown.Value == Value
                    end

                    ButtonLabel.TextColor3 = Selected and Library.AccentColor or (IsDisabled and Library.DisabledAccentColor or Library.FontColor)
                    Library.RegistryMap[ButtonLabel].Properties.TextColor3 = Selected and "AccentColor" or (IsDisabled and "DisabledAccentColor" or "FontColor")
                end

                if not IsDisabled then
                    Button.MouseButton1Click:Connect(function(Input)
                        local Try = not Selected

                        if Dropdown:GetActiveValues() == 1 and (not Try) and (not Info.AllowNull) then
                        else
                            if Info.Multi then
                                Selected = Try

                                if Selected then
                                    Dropdown.Value[Value] = true
                                else
                                    Dropdown.Value[Value] = nil
                                end
                            else
                                Selected = Try

                                if Selected then
                                    Dropdown.Value = Value
                                else
                                    Dropdown.Value = nil
                                end

                                for _, OtherButton in next, Buttons do
                                    OtherButton:UpdateButton()
                                end
                            end

                            Table:UpdateButton()
                            Dropdown:Display()
                            
                            Library:UpdateDependencyBoxes()
                            Library:UpdateDependencyGroupboxes()
                            Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                            Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

                            Library:AttemptSave()
                        end
                    end)
                end

                Table:UpdateButton()
                Dropdown:Display()

                local Str = Dropdown:GenerateDisplayText(Value)
                local X = Library:GetTextBounds(Str, Library.Font, ItemList.TextSize, Vector2.new(ToggleLabel.AbsoluteSize.X, math.huge)) + 26
                if X > OpenedXSizeForList then
                    OpenedXSizeForList = X
                end

                Buttons[Button] = Table
            end
            
            Scrolling.CanvasSize = UDim2.fromOffset(0, (Count * (20 * DPIScale)) + 1)

            -- Workaround for silly roblox bug - not sure why it happens but sometimes the dropdown list will be empty
            -- ... and for some reason refreshing the Visible property fixes the issue??????? thanks roblox!
            Scrolling.Visible = false
            Scrolling.Visible = true

            local Y = math.clamp(Count * (20 * DPIScale), 0, MAX_DROPDOWN_ITEMS * (20 * DPIScale)) + 1
            RecalculateListSize(Y)
        end

        function Dropdown:SetValues(NewValues)
            if NewValues then
                Dropdown.Values = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddValues(NewValues)
            if typeof(NewValues) == "table" then
                for _, val in pairs(NewValues) do
                    table.insert(Dropdown.Values, val)
                end
            elseif typeof(NewValues) == "string" then
                table.insert(Dropdown.Values, NewValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetDisabledValues(NewValues)
            if NewValues then
                Dropdown.DisabledValues = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddDisabledValues(DisabledValues)
            if typeof(DisabledValues) == "table" then
                for _, val in pairs(DisabledValues) do
                    table.insert(Dropdown.DisabledValues, val)
                end
            elseif typeof(DisabledValues) == "string" then
                table.insert(Dropdown.DisabledValues, DisabledValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        Dropdown.Holder = DropdownOuter
        Library:MakeFavoritable(Dropdown)

        function Dropdown:SetVisible(Visibility)
            Dropdown.Visible = Visibility

            DropdownOuter.Visible = Dropdown.Visible
            if not Dropdown.Visible then 
                Dropdown:CloseDropdown()
            end
        end

        function Dropdown:SetDisabled(Disabled)
            Dropdown.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            if Disabled then
                Dropdown:CloseDropdown()
            end

            Dropdown:Display()
            Dropdown:UpdateColors()
        end

        function Dropdown:OpenDropdown()
            if Dropdown.Disabled then
                return
            end

            if Library.IsMobile then
                Library.CanDrag = false
            end

            if Info.Searchable then
                ItemList.Visible = false
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = true
            end
            
            ListOuter.Visible = true
            Library.OpenedFrames[ListOuter] = true
            DropdownArrow.Rotation = 180

            Dropdown:Display()
            RecalculateListSize()
        end

        function Dropdown:CloseDropdown()
            if Library.IsMobile then         
                Library.CanDrag = true
            end

            if Info.Searchable then
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = false
                ItemList.Visible = true
            end
        
            ListOuter.Visible = false
            Library.OpenedFrames[ListOuter] = nil
            DropdownArrow.Rotation = 0

            Dropdown:Display()
            RecalculateListSize()
        end

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func

            -- if Dropdown.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Dropdown.Value);
        end

        function Dropdown:SetValue(Value)
            if Dropdown.Multi then
                local Table = {}

                for Val, Active in pairs(Value or {}) do
                    if typeof(Active) ~= "boolean" then
                        Table[Active] = true
                    elseif Active and table.find(Dropdown.Values, Val) then
                        Table[Val] = true
                    end
                end

                Dropdown.Value = Table
            else
                if table.find(Dropdown.Values, Value) then
                    Dropdown.Value = Value
                elseif not Value then
                    Dropdown.Value = nil
                end
            end

            Dropdown:BuildDropdownList()

            if not Dropdown.Disabled then
                Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
            end
        end

        function Dropdown:SetText(...)
            -- This is an Compat dropdown for Toggles, it doesn't have an TextLabel --
            return
        end

        DropdownOuter.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then

                if ListOuter.Visible then
                    Dropdown:CloseDropdown()
                else
                    Dropdown:OpenDropdown()
                end
            end
        end)

        if Info.Searchable then
            DropdownInnerSearch:GetPropertyChangedSignal("Text"):Connect(function()
                Dropdown:BuildDropdownList()
            end)
        end

        InputService.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                local AbsPos, AbsSize = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - (20 * DPIScale) - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    Dropdown:CloseDropdown()
                end
            end
        end)

        Dropdown:BuildDropdownList()
        Dropdown:Display()

        local Defaults = {}

        if typeof(Info.Default) == "string" then
            local DefaultIdx = table.find(Dropdown.Values, Info.Default)
            if DefaultIdx then
                table.insert(Defaults, DefaultIdx)
            end

        elseif typeof(Info.Default) == "table" then
            for _, Value in next, Info.Default do
                local DefaultIdx = table.find(Dropdown.Values, Value)
                if DefaultIdx then
                    table.insert(Defaults, DefaultIdx)
                end
            end

        elseif typeof(Info.Default) == "number" and Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index]
                end

                if (not Info.Multi) then break end
            end

            Dropdown:BuildDropdownList()
            Dropdown:Display()
        end

        task.delay(0.1, Dropdown.UpdateColors, Dropdown)

        Dropdown.DisplayFrame = DropdownOuter
        if ParentObj.Addons then
            table.insert(ParentObj.Addons, Dropdown)
        end

        Dropdown.Default = Defaults
        Dropdown.DefaultValues = Dropdown.Values

        Dropdown.Index = Idx
        Options[Idx] = Dropdown

        return self
    end

    BaseAddons.__index = BaseAddonsFuncs
    BaseAddons.__namecall = function(Table, Key, ...)
        return BaseAddonsFuncs[Key](...)
    end
end

--// Groupbox Addons \\--
local BaseGroupbox = {}
do
    local BaseGroupboxFuncs = {}

    function BaseGroupboxFuncs:AddBlank(Size, Visible)
        local Groupbox = self
        local Container = Groupbox.Container

        return Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, Size);
            Visible = if typeof(Visible) == "boolean" then Visible else true;
            ZIndex = 1;
            Parent = Container;
        })
    end

    function BaseGroupboxFuncs:AddDivider(...)
        local Params = select(1, ...)
        local Text
        local MarginTop = 4
        local MarginBottom = 6

        if typeof(Params) == "table" then
            Text = Params.Text
            MarginTop = Params.MarginTop or Params.Margin or 4
            MarginBottom = Params.MarginBottom or Params.Margin or 6
        elseif typeof(Params) == "string" then
            Text = Params
        end

        local Groupbox = self
        local Container = self.Container

        Groupbox:AddBlank(MarginTop)

        --// thin 1px rule; the old 5px bordered frame looked like an empty slider
        local function Line(Props)
            local L = Library:Create("Frame", {
                BackgroundColor3 = Library.OutlineColor;
                BorderSizePixel = 0;
                ZIndex = 5;
            })
            for K, V in pairs(Props) do L[K] = V end
            Library:AddToRegistry(L, { BackgroundColor3 = "OutlineColor"; })
            return L
        end

        local DividerOuter
        if Text then
            DividerOuter = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, -4, 0, 14);
                ZIndex = 5;
                Parent = Container;
            })

            Library:CreateLabel({
                BackgroundTransparency = 1;
                Position = UDim2.fromScale(0.5, 0.5);
                AnchorPoint = Vector2.new(0.5, 0.5);
                Size = UDim2.fromScale(1, 1);
                Text = Text;
                TextSize = 13;
                TextTransparency = 0.45;
                TextXAlignment = Enum.TextXAlignment.Center;
                ZIndex = 6;
                Parent = DividerOuter;
                RichText = true;
            })

            local X = select(1, Library:GetTextBounds(Text, Library.Font, 13 * DPIScale))
            local SizeX = math.floor(X / 2) + (8 * DPIScale)

            Line({ AnchorPoint = Vector2.new(0, 0.5); Position = UDim2.fromScale(0, 0.5); Size = UDim2.new(0.5, -SizeX, 0, 1); Parent = DividerOuter; })
            Line({ AnchorPoint = Vector2.new(1, 0.5); Position = UDim2.fromScale(1, 0.5); Size = UDim2.new(0.5, -SizeX, 0, 1); Parent = DividerOuter; })
        else
            DividerOuter = Line({ Size = UDim2.new(1, -4, 0, 1); Parent = Container; })
        end

        Groupbox:AddBlank(MarginBottom)
        Groupbox:Resize()

        table.insert(Groupbox.Elements, {
            Holder = DividerOuter,
            Type = "Divider",
        })
    end

    function BaseGroupboxFuncs:AddLabel(...)
        local Data = {}

        if select(2, ...) ~= nil and typeof(select(2, ...)) == "table" then
            if select(1, ...) ~= nil then
                assert(typeof(select(1, ...)) == "string", "Expected string for Idx, got " .. typeof(select(1, ...)))
            end
            
            local Params = select(2, ...)

            Data.Text = Params.Text or ""
            Data.DoesWrap = Params.DoesWrap or false
            Data.Idx = select(1, ...)
        else
            Data.Text = select(1, ...) or ""
            Data.DoesWrap = select(2, ...) or false
            Data.Idx = select(3, ...) or nil
        end

        Data.OriginalText = Data.Text
        
        local Label = {
            Type = "Label"
        }

        -- local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local TextLabel = Library:CreateLabel({
            Size = UDim2.new(1, -4, 0, 15);
            TextSize = 14;
            Text = Data.Text;
            TextWrapped = Data.DoesWrap or false,
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
            RichText = true;
        })

        if Data.DoesWrap then
            local Y = select(2, Library:GetTextBounds(Data.Text, Library.Font, 14 * DPIScale, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
            TextLabel.Size = UDim2.new(1, -4, 0, Y)
        else
            Library:Create("UIListLayout", {
                Padding = UDim.new(0, 4 * DPIScale);
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Right;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TextLabel;
            })
        end

        Label.TextLabel = TextLabel
        Label.Container = Container

        function Label:SetText(Text)
            TextLabel.Text = Text

            if Data.DoesWrap then
                local Y = select(2, Library:GetTextBounds(Text, Library.Font, 14 * DPIScale, Vector2.new(TextLabel.AbsoluteSize.X, math.huge)))
                TextLabel.Size = UDim2.new(1, -4, 0, Y)
            end

            Groupbox:Resize()
        end

        if (not Data.DoesWrap) then
            setmetatable(Label, BaseAddons)
        end

        -- Blank = 
        Groupbox:AddBlank(5)
        Groupbox:Resize()

        table.insert(Groupbox.Elements, Label)
        
        if Data.Idx then
            -- Options[Data.Idx] = Label;
            Labels[Data.Idx] = Label
        else
            table.insert(Labels, Label)
        end

        return Label
    end
    
    function BaseGroupboxFuncs:AddButton(...)
        local Button = typeof(select(1, ...)) == "table" and select(1, ...) or {
            Text = select(1, ...),
            Func = select(2, ...)
        }
        Button.OriginalText = Button.Text
        Button.Func = Button.Func or Button.Callback
        assert(typeof(Button.Func) == "function", "AddButton: `Func` callback is missing.")

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container
        local IsVisible = if typeof(Button.Visible) == "boolean" then Button.Visible else true

        local function CreateBaseButton(Button)
            local Outer = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0);
                BorderColor3 = Color3.new(0, 0, 0);
                Size = UDim2.new(1, -4, 0, 20);
                Visible = IsVisible;
                ZIndex = 5;
            })

            local Inner = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 1, 0);
                ZIndex = 6;
                Parent = Outer;
            })

            local Label = Library:CreateLabel({
                Size = UDim2.new(1, 0, 1, 0);
                TextSize = 14;
                Text = Button.Text;
                ZIndex = 6;
                Parent = Inner;
                RichText = true;
            })

            Library:Create("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
                });
                Rotation = 90;
                Parent = Inner;
            })

            Library:AddToRegistry(Outer, {
                BorderColor3 = "Black";
            })

            Library:AddToRegistry(Inner, {
                BackgroundColor3 = "MainColor";
                BorderColor3 = "OutlineColor";
            })

            Library:OnHighlight(Outer, Outer,
                { BorderColor3 = "AccentColor" },
                { BorderColor3 = "Black" }
            )

            return Outer, Inner, Label
        end

        local function InitEvents(Button)
            local function WaitForEvent(event, timeout, validator)
                local bindable = Instance.new("BindableEvent")
                local connection = event:Once(function(...)

                    if typeof(validator) == "function" and validator(...) then
                        bindable:Fire(true)
                    else
                        bindable:Fire(false)
                    end
                end)
                task.delay(timeout, function()
                    connection:disconnect()
                    bindable:Fire(false)
                end)
                return bindable.Event:Wait()
            end

            local function ValidateClick(Input)
                if Library:MouseIsOverOpenedFrame(Input) then
                    return false
                end

                if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                    return true
                elseif Input.UserInputType == Enum.UserInputType.Touch then
                    return true
                else
                    return false
                end
            end

            Button.Outer.InputBegan:Connect(function(Input)
                if Button.Disabled then
                    return
                end

                if not ValidateClick(Input) then return end
                if Button.Locked then return end

                if Button.DoubleClick then
                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = "AccentColor" })

                    Button.Label.TextColor3 = Library.AccentColor
                    Button.Label.Text = "Are you sure?"
                    Button.Locked = true

                    local clicked = WaitForEvent(Button.Outer.InputBegan, 0.5, ValidateClick)

                    Library:RemoveFromRegistry(Button.Label)
                    Library:AddToRegistry(Button.Label, { TextColor3 = "FontColor" })

                    Button.Label.TextColor3 = Library.FontColor
                    Button.Label.Text = Button.Text
                    task.defer(rawset, Button, "Locked", false)

                    if clicked then
                        Library:SafeCallback(Button.Func)
                    end

                    return
                end

                Library:SafeCallback(Button.Func)
            end)
        end

        Button.Outer, Button.Inner, Button.Label = CreateBaseButton(Button)
        Button.Outer.Parent = Container

        InitEvents(Button)

        function Button:AddButton(...)
            local SubButton = typeof(select(1, ...)) == "table" and select(1, ...) or {
                Text = select(1, ...),
                Func = select(2, ...)
            }
            SubButton.OriginalText = SubButton.Text
            SubButton.Func = SubButton.Func or SubButton.Callback
            assert(typeof(SubButton.Func) == "function", "AddButton: `Func` callback is missing.")

            self.Outer.Size = UDim2.new(0.5, -2, 0, 20 * DPIScale)

            SubButton.Outer, SubButton.Inner, SubButton.Label = CreateBaseButton(SubButton)

            SubButton.Outer.Position = UDim2.new(1, 3, 0, 0)
            SubButton.Outer.Size = UDim2.new(1, -3, 0, self.Outer.AbsoluteSize.Y)
            SubButton.Outer.Parent = self.Outer

            function SubButton:UpdateColors()
                SubButton.Label.TextColor3 = SubButton.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
            end

            function SubButton:AddToolTip(tooltip, disabledTooltip)
                if typeof(tooltip) == "string" or typeof(disabledTooltip) == "string" then
                    if SubButton.TooltipTable then
                        SubButton.TooltipTable:Destroy()
                    end
                
                    SubButton.TooltipTable = Library:AddToolTip(tooltip, disabledTooltip, self.Outer)
                    SubButton.TooltipTable.Disabled = SubButton.Disabled
                end

                return SubButton
            end

            function SubButton:SetDisabled(Disabled)
                SubButton.Disabled = Disabled

                if SubButton.TooltipTable then
                    SubButton.TooltipTable.Disabled = Disabled
                end

                SubButton:UpdateColors()
            end

            function SubButton:SetText(Text)
                if typeof(Text) == "string" then
                    SubButton.Text = Text
                    SubButton.Label.Text = SubButton.Text
                end
            end

            if typeof(SubButton.Tooltip) == "string" or typeof(SubButton.DisabledTooltip) == "string" then
                SubButton.TooltipTable = SubButton:AddToolTip(SubButton.Tooltip, SubButton.DisabledTooltip, SubButton.Outer)
                SubButton.TooltipTable.Disabled = SubButton.Disabled
            end

            task.delay(0.1, SubButton.UpdateColors, SubButton)
            InitEvents(SubButton)

            table.insert(Buttons, SubButton)
            return SubButton
        end

        function Button:UpdateColors()
            Button.Label.TextColor3 = Button.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
        end

        function Button:AddToolTip(tooltip, disabledTooltip)
            if typeof(tooltip) == "string" or typeof(disabledTooltip) == "string" then
                if Button.TooltipTable then
                    Button.TooltipTable:Destroy()
                end

                Button.TooltipTable = Library:AddToolTip(tooltip, disabledTooltip, self.Outer)
                Button.TooltipTable.Disabled = Button.Disabled
            end

            return Button
        end

        if typeof(Button.Tooltip) == "string" or typeof(Button.DisabledTooltip) == "string" then
            Button.TooltipTable = Button:AddToolTip(Button.Tooltip, Button.DisabledTooltip, Button.Outer)
            Button.TooltipTable.Disabled = Button.Disabled
        end

        Button.Holder = Button.Outer
        Library:MakeFavoritable(Button)

        function Button:SetVisible(Visibility)
            IsVisible = Visibility

            Button.Outer.Visible = IsVisible
            if Blank then Blank.Visible = IsVisible end

            Groupbox:Resize()
        end

        function Button:SetText(Text)
            if typeof(Text) == "string" then
                Button.Text = Text
                Button.Label.Text = Button.Text
            end
        end

        function Button:SetDisabled(Disabled)
            Button.Disabled = Disabled

            if Button.TooltipTable then
                Button.TooltipTable.Disabled = Disabled
            end

            Button:UpdateColors()
        end

        task.delay(0.1, Button.UpdateColors, Button)
        Blank = Groupbox:AddBlank(5, IsVisible)
        Groupbox:Resize()

        table.insert(Groupbox.Elements, Button)
        table.insert(Buttons, Button)

        return Button
    end

    function BaseGroupboxFuncs:AddInput(Idx, Info)
        assert(Info.Text, string.format("AddInput (IDX: %s): Missing `Text` string.", tostring(Idx)))

        Info.ClearTextOnFocus = if typeof(Info.ClearTextOnFocus) == "boolean" then Info.ClearTextOnFocus else true

        local Textbox = {
            Value = Info.Default or "";
            Numeric = Info.Numeric or false;
            Finished = Info.Finished or false;
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            AllowEmpty = if typeof(Info.AllowEmpty) == "boolean" then Info.AllowEmpty else true;
            EmptyReset = if typeof(Info.EmptyReset) == "string" then Info.EmptyReset else "---";
            Type = "Input";

            Callback = Info.Callback or function(Value) end;
        }

        local Groupbox = self
        local Container = Groupbox.Container
        local Blank

        local InputLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 0, 15);
            TextSize = 14;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 5;
            Parent = Container;
        })

        Groupbox:AddBlank(1)

        local TextBoxOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 20);
            ZIndex = 5;
            Parent = Container;
        })

        local TextBoxInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = TextBoxOuter;
        })

        Library:AddToRegistry(TextBoxInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:RegisterStroke(TextBoxInner, "OutlineColor")
        Library:RegisterCorner(TextBoxInner, 0.6)
        Library:RegisterCorner(TextBoxOuter, 0.6)

        Library:OnHighlight(TextBoxOuter, TextBoxOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" }
        )

        local TooltipTable
        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            TooltipTable = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, TextBoxOuter)
            TooltipTable.Disabled = Textbox.Disabled
            Textbox.TooltipTable = TooltipTable -- :SetText() to change it later
        end

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = TextBoxInner;
        })

        local TextBoxContainer = Library:Create("Frame", {
            BackgroundTransparency = 1;
            ClipsDescendants = true;

            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);

            ZIndex = 7;
            Parent = TextBoxInner;
        })

        local Box = Library:Create("TextBox", {
            BackgroundTransparency = 1;

            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.fromScale(5, 1),

            Font = Library.Font;
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
            PlaceholderText = Info.Placeholder or "";

            Text = Info.Default or (if Textbox.AllowEmpty == false then Textbox.EmptyReset else "---");
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;

            TextEditable = not Textbox.Disabled;
            ClearTextOnFocus = not Textbox.Disabled and Info.ClearTextOnFocus;

            ZIndex = 7;
            Parent = TextBoxContainer;
        })

        Library:ApplyTextStroke(Box)

        Library:AddToRegistry(Box, {
            TextColor3 = "FontColor";
            Font = "Font";
        })

        function Textbox:OnChanged(Func)
            Textbox.Changed = Func

            -- if Textbox.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Textbox.Value);
        end

        function Textbox:UpdateColors()
            Box.TextColor3 = Textbox.Disabled and Library.DisabledAccentColor or Library.FontColor

            Library.RegistryMap[Box].Properties.TextColor3 = Textbox.Disabled and "DisabledAccentColor" or "FontColor"
        end

        function Textbox:Display()
            TextBoxOuter.Visible = Textbox.Visible
            InputLabel.Visible = Textbox.Visible
            if Blank then Blank.Visible = Textbox.Visible end

            Groupbox:Resize()
        end

        function Textbox:SetValue(Text)
            if not Textbox.AllowEmpty and Trim(Text) == "" then
                Text = Textbox.EmptyReset
            end

            if Info.MaxLength and #Text > Info.MaxLength then
                Text = Text:sub(1, Info.MaxLength)
            end

            if Textbox.Numeric then
                if #tostring(Text) > 0 and not tonumber(Text) then
                    Text = Textbox.Value
                end
            end

            Textbox.Value = Text
            Box.Text = Text

            if not Textbox.Disabled then
                Library:SafeCallback(Textbox.Callback, Textbox.Value)
                Library:SafeCallback(Textbox.Changed, Textbox.Value)
            end
        end

        Textbox.Holder = TextBoxOuter
        Library:MakeFavoritable(Textbox)

        function Textbox:SetVisible(Visibility)
            Textbox.Visible = Visibility

            Textbox:Display()
        end

        function Textbox:SetDisabled(Disabled)
            Textbox.Disabled = Disabled

            Box.TextEditable = not Disabled
            Box.ClearTextOnFocus = not Disabled and Info.ClearTextOnFocus

            if TooltipTable then
                TooltipTable.Disabled = Disabled
            end

            Textbox:UpdateColors()
        end

        if Textbox.Finished then
            Box.FocusLost:Connect(function(enter)
                if not enter then return end

                Textbox:SetValue(Box.Text)
                Library:AttemptSave()
            end)
        else
            Box:GetPropertyChangedSignal("Text"):Connect(function()
                Textbox:SetValue(Box.Text)
                Library:AttemptSave()
            end)
        end

        -- https://devforum.roblox.com/t/how-to-make-textboxes-follow-current-cursor-position/1368429/6
        -- thank you nicemike40 :)

        local function Update()
            local PADDING = 2
            local reveal = TextBoxContainer.AbsoluteSize.X

            if not Box:IsFocused() or Box.TextBounds.X <= reveal - 2 * PADDING then
                -- we aren't focused, or we fit so be normal
                Box.Position = UDim2.new(0, PADDING, 0, 0)
            else
                -- we are focused and don't fit, so adjust position
                local cursor = Box.CursorPosition
                if cursor ~= -1 then
                    -- calculate pixel width of text from start to cursor
                    local subtext = string.sub(Box.Text, 1, cursor-1)
                    local width = TextService:GetTextSize(subtext, Box.TextSize, Box.Font, Vector2.new(math.huge, math.huge)).X

                    -- check if we're inside the box with the cursor
                    local currentCursorPos = Box.Position.X.Offset + width

                    -- adjust if necessary
                    if currentCursorPos < PADDING then
                        Box.Position = UDim2.fromOffset(PADDING-width, 0)
                    elseif currentCursorPos > reveal - PADDING - 1 then
                        Box.Position = UDim2.fromOffset(reveal-width-PADDING-1, 0)
                    end
                end
            end
        end

        task.spawn(Update)

        Box:GetPropertyChangedSignal("Text"):Connect(Update)
        Box:GetPropertyChangedSignal("CursorPosition"):Connect(Update)
        Box.FocusLost:Connect(Update)
        Box.Focused:Connect(Update)

        Blank = Groupbox:AddBlank(5, Textbox.Visible)
        task.delay(0.1, Textbox.UpdateColors, Textbox)
        Textbox:Display()
        Groupbox:Resize()

        Textbox.Default = Textbox.Value

        table.insert(Groupbox.Elements, Textbox)
        Textbox.Index = Idx
        Options[Idx] = Textbox

        return Textbox
    end

    function BaseGroupboxFuncs:AddToggle(Idx, Info)
        assert(Info.Text, string.format("AddInput (IDX: %s): Missing `Text` string.", tostring(Idx)))

        local Toggle = {
            Value = Info.Default or false;
            Type = "Toggle";
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            Risky = if typeof(Info.Risky) == "boolean" then Info.Risky else false;
            OriginalText = Info.Text; Text = Info.Text;

            Callback = Info.Callback or function(Value) end;
            Addons = {};
        }

        local Blank
        local Tooltip
        local Groupbox = self
        local Container = Groupbox.Container

        local ToggleContainer = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, -4, 0, 13);
            Visible = Toggle.Visible;
            ZIndex = 5;
            Parent = Container;
        })

        local ToggleOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 13, 0, 13);
            Visible = Toggle.Visible;
            ZIndex = 5;
            Parent = ToggleContainer;
        })

        Library:AddToRegistry(ToggleOuter, {
            BorderColor3 = "Black";
        })

        ToggleOuter.BorderSizePixel = 0
        Library:RegisterCorner(ToggleOuter, 0.5)

        local ToggleInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = ToggleOuter;
        })

        Library:AddToRegistry(ToggleInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        local ToggleStroke = Library:RegisterStroke(ToggleInner, "OutlineColor")
        Library:RegisterCorner(ToggleInner, 0.5)

        -- a check mark inside, dark on light accents and white on dark ones
        local ToggleCheck = Library:CreateIcon("check", {
            AnchorPoint = Vector2.new(0.5, 0.5);
            ImageTransparency = 1;
            Position = UDim2.fromScale(0.5, 0.5);
            Size = UDim2.fromOffset(9, 9);
            ZIndex = 7;
            Parent = ToggleInner;
        })

        local function CheckColour() return Library:GetAccentTextColor() end
        ToggleCheck.ImageColor3 = CheckColour()
        Library.RegistryMap[ToggleCheck].Properties.ImageColor3 = CheckColour

        local ToggleLabel = Library:CreateLabel({
            Size = UDim2.new(1, -19, 0, 11); -- size of toggle box (13) + size offset of previous layout (6)
            Position = UDim2.new(0, 19, 0, 0);
            TextSize = 14;
            Text = Info.Text;
            TextXAlignment = Enum.TextXAlignment.Left;
            ZIndex = 6;
            Parent = ToggleContainer;
            RichText = true;
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 4);
            FillDirection = Enum.FillDirection.Horizontal;
            HorizontalAlignment = Enum.HorizontalAlignment.Right;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = ToggleLabel;
        })

        local ToggleRegion = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(0, 170, 1, 0);
            ZIndex = 8;
            Parent = ToggleOuter;
        })

        Library:OnHighlight(ToggleRegion, ToggleOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                if Toggle.Disabled then
                    return false
                end

                for _, Addon in next, Toggle.Addons do
                    if Library:MouseIsOverFrame(Addon.DisplayFrame) then return false end
                end
                return true
            end
        )

        function Toggle:UpdateColors()
            Toggle:Display()
        end

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, ToggleRegion)
            Tooltip.Disabled = Toggle.Disabled
            Toggle.TooltipTable = Tooltip -- :SetText() to change it later
        end

        local function SetToggleStroke(ColorIdx)
            Library:Animate(ToggleStroke, { Color = Library[ColorIdx] })

            if Library.RegistryMap[ToggleStroke] then
                Library.RegistryMap[ToggleStroke].Properties.Color = ColorIdx
            end
        end

        function Toggle:Display()
            if Toggle.Disabled then
                Library:Animate(ToggleLabel, { TextColor3 = Library.DisabledTextColor })
                Library:Animate(ToggleInner, { BackgroundColor3 = Toggle.Value and Library.DisabledAccentColor or Library.MainColor })
                Library:Animate(ToggleCheck, { ImageTransparency = Toggle.Value and 0.4 or 1 })
                SetToggleStroke("DisabledOutlineColor")

                Library.RegistryMap[ToggleInner].Properties.BackgroundColor3 = Toggle.Value and "DisabledAccentColor" or "MainColor"
                Library.RegistryMap[ToggleInner].Properties.BorderColor3 = "DisabledOutlineColor"
                Library.RegistryMap[ToggleLabel].Properties.TextColor3 = "DisabledTextColor"

                return
            end

            Library:Animate(ToggleLabel, { TextColor3 = Toggle.Risky and Library.RiskColor or Library.FontColor })
            Library:Animate(ToggleInner, { BackgroundColor3 = Toggle.Value and Library.AccentColor or Library.MainColor })
            Library:Animate(ToggleCheck, { ImageTransparency = Toggle.Value and 0 or 1 })
            SetToggleStroke(Toggle.Value and "AccentColorDark" or "OutlineColor")

            Library.RegistryMap[ToggleInner].Properties.BackgroundColor3 = Toggle.Value and "AccentColor" or "MainColor"
            Library.RegistryMap[ToggleInner].Properties.BorderColor3 = Toggle.Value and "AccentColorDark" or "OutlineColor"

            Library.RegistryMap[ToggleLabel].Properties.TextColor3 = Toggle.Risky and "RiskColor" or "FontColor"
        end

        function Toggle:OnChanged(Func)
            Toggle.Changed = Func

            -- if Toggle.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Toggle.Value);
        end

        function Toggle:SetValue(Bool)
            if Toggle.Disabled then
                return
            end

            Bool = (not not Bool)

            Toggle.Value = Bool
            Toggle:Display()

            for _, Addon in next, Toggle.Addons do
                if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                    Addon.Toggled = Bool
                    Addon:Update()
                end
            end

            if not Toggle.Disabled then
                Library:SafeCallback(Toggle.Callback, Toggle.Value)
                Library:SafeCallback(Toggle.Changed, Toggle.Value)
            end

            Library:UpdateDependencyBoxes()
            Library:UpdateDependencyGroupboxes()
        end

        Toggle.Holder = ToggleOuter
        Library:MakeFavoritable(Toggle)

        function Toggle:SetVisible(Visibility)
            Toggle.Visible = Visibility

            ToggleOuter.Visible = Toggle.Visible
            if Blank then Blank.Visible = Toggle.Visible end

            Groupbox:Resize()
        end

        function Toggle:SetDisabled(Disabled)
            Toggle.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            Toggle:Display()
        end

        function Toggle:SetText(Text)
            if typeof(Text) == "string" then
                Toggle.Text = Text
                ToggleLabel.Text = Toggle.Text
            end
        end

        ToggleRegion.InputBegan:Connect(function(Input)
            if Toggle.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                for _, Addon in next, Toggle.Addons do
                    if Library:MouseIsOverFrame(Addon.DisplayFrame) then return end
                end

                Toggle:SetValue(not Toggle.Value) -- Why was it not like this from the start?
                Library:AttemptSave()
            end
        end)

        if Toggle.Risky == true then
            Library:RemoveFromRegistry(ToggleLabel)

            ToggleLabel.TextColor3 = Library.RiskColor
            Library:AddToRegistry(ToggleLabel, { TextColor3 = "RiskColor" })
        end

        Toggle:Display()
        Blank = Groupbox:AddBlank(Info.BlankSize or 5 + 2, Toggle.Visible)
        Groupbox:Resize()

        Toggle.TextLabel = ToggleLabel
        Toggle.Container = Container
        setmetatable(Toggle, BaseAddons)

        Toggle.Default = Toggle.Value

        table.insert(Groupbox.Elements, Toggle)
        Toggle.Index = Idx
        Toggles[Idx] = Toggle

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Toggle
    end

    function BaseGroupboxFuncs:AddSlider(Idx, Info)
        assert(Info.Default,    string.format("AddSlider (IDX: %s): Missing default value.", tostring(Idx)))
        assert(Info.Text,       string.format("AddSlider (IDX: %s): Missing slider text.", tostring(Idx)))
        assert(Info.Min,        string.format("AddSlider (IDX: %s): Missing minimum value.", tostring(Idx)))
        assert(Info.Max,        string.format("AddSlider (IDX: %s): Missing maximum value.", tostring(Idx)))
        assert(Info.Rounding,   string.format("AddSlider (IDX: %s): Missing rounding value.", tostring(Idx)))

        if Info.HideMax == nil then Info.HideMax = true end -- value only; pass HideMax = false for "5/10"
        local Slider = {
            Value = Info.Default;

            Min = Info.Min;
            Max = Info.Max;
            Rounding = Info.Rounding;
            MaxSize = 232;
            Type = "Slider";
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            OriginalText = Info.Text; Text = Info.Text;

            Prefix = typeof(Info.Prefix) == "string" and Info.Prefix or "";
            Suffix = typeof(Info.Suffix) == "string" and Info.Suffix or "";

            Callback = Info.Callback or function(Value) end;
        }

        local Blanks = {}
        local SliderText = nil
        local Groupbox = self
        local Container = Groupbox.Container
        local Tooltip

        if not Info.Compact then
            SliderText = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10);
                TextSize = 14;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Bottom;
                Visible = Slider.Visible;
                ZIndex = 5;
                Parent = Container;
                RichText = true;
            })

            table.insert(Blanks, Groupbox:AddBlank(3, Slider.Visible))
        end

        local SliderOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 13);
            Visible = Slider.Visible;
            ZIndex = 5;
            Parent = Container;
        })

        SliderOuter:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            Slider.MaxSize = SliderOuter.AbsoluteSize.X - 2
        end)

        Library:AddToRegistry(SliderOuter, {
            BorderColor3 = "Black";
        })

        SliderOuter.BorderSizePixel = 0
        Library:RegisterCorner(SliderOuter, 0.5)

        local SliderInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = SliderOuter;
        })

        Library:AddToRegistry(SliderInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:RegisterStroke(SliderInner, "OutlineColor")
        Library:RegisterCorner(SliderInner, 0.5)

        local Fill = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderColor3 = Library.AccentColorDark;
            Size = UDim2.new(0, 0, 1, 0);
            ZIndex = 7;
            Parent = SliderInner;
        })

        Library:AddToRegistry(Fill, {
            BackgroundColor3 = "AccentColor";
            BorderColor3 = "AccentColorDark";
        })

        Fill.BorderSizePixel = 0
        Library:RegisterCorner(Fill, 0.5)

        local HideBorderRight = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Position = UDim2.new(1, 0, 0, 0);
            Size = UDim2.new(0, 1, 1, 0);
            ZIndex = 8;
            Parent = Fill;
        })

        Library:AddToRegistry(HideBorderRight, {
            BackgroundColor3 = "AccentColor";
        })

        local DisplayLabel = Library:CreateLabel({
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = 14;
            Text = "Infinite";
            ZIndex = 9;
            Parent = SliderInner;
            RichText = true;
        })

        -- Modern look: the value sits at the right of the title, the bar is a
        -- slim track with a knob. The full-height frame stays as the hit area.
        -- Compact sliders keep the value inside the bar, so they keep the old bar.
        local Knob = nil

        if not Info.Compact then
            SliderOuter.BackgroundTransparency = 1
            SliderInner.BackgroundTransparency = 1

            local OldStroke = SliderInner:FindFirstChildOfClass("UIStroke")
            if OldStroke then OldStroke.Enabled = false end

            local Track = Library:Create("Frame", {
                AnchorPoint = Vector2.new(0, 0.5);
                BackgroundColor3 = Library.MainColor;
                BorderSizePixel = 0;
                Position = UDim2.new(0, 0, 0.5, 0);
                Size = UDim2.new(1, 0, 0, 5);
                ZIndex = 6;
                Parent = SliderInner;
            })

            Library:AddToRegistry(Track, { BackgroundColor3 = "MainColor"; })
            Library:RegisterStroke(Track, "OutlineColor")
            Library:Create("UICorner", { CornerRadius = UDim.new(1, 0); Parent = Track; })

            Fill.Parent = Track
            -- kept in the tree (the registry drops anything taken out of it), just hidden
            HideBorderRight.Visible = false
            local FillCorner = Fill:FindFirstChildOfClass("UICorner")
            if FillCorner then FillCorner.CornerRadius = UDim.new(1, 0) end

            Knob = Library:Create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5);
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Position = UDim2.new(1, 0, 0.5, 0);
                Size = UDim2.fromOffset(9, 9);
                ZIndex = 8;
                Parent = Fill;
            })

            Library:AddToRegistry(Knob, { BackgroundColor3 = "AccentColor"; })
            Library:Create("UICorner", { CornerRadius = UDim.new(1, 0); Parent = Knob; })
            Library:Create("UIStroke", { Color = Color3.new(0, 0, 0); Transparency = 0.35; Parent = Knob; })

            if SliderText then
                DisplayLabel.Parent = SliderText
                DisplayLabel.AnchorPoint = Vector2.new(1, 0)
                DisplayLabel.Position = UDim2.new(1, -4, 0, 0)
                DisplayLabel.Size = UDim2.new(0.6, 0, 1, 0)
                DisplayLabel.TextSize = 13
                DisplayLabel.TextTransparency = 0.3
                DisplayLabel.TextXAlignment = Enum.TextXAlignment.Right
                DisplayLabel.TextYAlignment = Enum.TextYAlignment.Bottom
                DisplayLabel.ZIndex = 6
            end

            SliderInner.MouseEnter:Connect(function()
                if not Slider.Disabled then Library:Animate(Knob, { Size = UDim2.fromOffset(12, 12) }) end
            end)

            SliderInner.MouseLeave:Connect(function()
                Library:Animate(Knob, { Size = UDim2.fromOffset(9, 9) })
            end)
        else
            Library:OnHighlight(SliderOuter, SliderOuter,
                { BorderColor3 = "AccentColor" },
                { BorderColor3 = "Black" },
                function()
                    return not Slider.Disabled
                end
            )
        end

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, SliderOuter)
            Tooltip.Disabled = Slider.Disabled
            Slider.TooltipTable = Tooltip -- :SetText() to change it later
        end

        function Slider:UpdateColors()
            if SliderText then
                SliderText.TextColor3 = Slider.Disabled and Library.DisabledAccentColor or Library.FontColor
                Library.RegistryMap[SliderText].Properties.TextColor3 = Slider.Disabled and "DisabledAccentColor" or "FontColor"
            end
            DisplayLabel.TextColor3 = Slider.Disabled and Library.DisabledAccentColor or Library.FontColor
            Library.RegistryMap[DisplayLabel].Properties.TextColor3 = Slider.Disabled and "DisabledAccentColor" or "FontColor"
            if Knob then Knob.BackgroundColor3 = Slider.Disabled and Library.DisabledAccentColor or Library.AccentColor end

            HideBorderRight.BackgroundColor3 = Slider.Disabled and Library.DisabledAccentColor or Library.AccentColor

            Fill.BackgroundColor3 = Slider.Disabled and Library.DisabledAccentColor or Library.AccentColor
            Fill.BorderColor3 = Slider.Disabled and Library.DisabledOutlineColor or Library.AccentColorDark

            if Library.RegistryMap[HideBorderRight] then
                Library.RegistryMap[HideBorderRight].Properties.BackgroundColor3 = Slider.Disabled and "DisabledAccentColor" or "AccentColor"
            end

            Library.RegistryMap[Fill].Properties.BackgroundColor3 = Slider.Disabled and "DisabledAccentColor" or "AccentColor"
            Library.RegistryMap[Fill].Properties.BorderColor3 = Slider.Disabled and "DisabledOutlineColor" or "AccentColorDark"
        end
        
        function Slider:Display(Instant)
            local CustomDisplayText = nil
            if Info.FormatDisplayValue then
                CustomDisplayText = Info.FormatDisplayValue(Slider, Slider.Value)
            end

            if CustomDisplayText then
                DisplayLabel.Text = tostring(CustomDisplayText)
            else
                local FormattedValue = (Slider.Value == 0 or Slider.Value == -0) and "0" or tostring(Slider.Value)
                if Info.Compact then
                    DisplayLabel.Text = string.format("%s: %s%s%s", Slider.Text, Slider.Prefix, FormattedValue, Slider.Suffix)

                elseif Info.HideMax then
                    DisplayLabel.Text = string.format("%s%s%s", Slider.Prefix, FormattedValue, Slider.Suffix)

                else
                    DisplayLabel.Text = string.format("%s%s%s/%s%s%s", 
                        Slider.Prefix, FormattedValue, Slider.Suffix,
                        Slider.Prefix, tostring(Slider.Max), Slider.Suffix)
                end
            end

            local X = Library:MapValue(Slider.Value, Slider.Min, Slider.Max, 0, 1)
            Library:Animate(Fill, { Size = UDim2.new(X, 0, 1, 0) }, Instant and 0 or 0.5)

            -- covers the fill's right border on the old bar; the slim one has none
            HideBorderRight.Visible = Info.Compact and not (X == 1 or X == 0) or false
        end

        function Slider:OnChanged(Func)
            Slider.Changed = Func

            -- if Slider.Disabled then
            --     return;
            -- end;
            
            -- Library:SafeCallback(Func, Slider.Value);
        end

        local function Round(Value)
            if Slider.Rounding == 0 then
                return math.floor(Value)
            end

            return tonumber(string.format("%." .. Slider.Rounding .. "f", Value))
        end

        function Slider:GetValueFromXScale(X)
            return Round(Library:MapValue(X, 0, 1, Slider.Min, Slider.Max))
        end
        
        function Slider:SetMax(Value)
            assert(Value > Slider.Min, "Max value cannot be less than the current min value.")
            
            Slider.Value = math.clamp(Slider.Value, Slider.Min, Value)
            Slider.Max = Value
            Slider:Display()
        end
        
        function Slider:SetMin(Value)
            assert(Value < Slider.Max, "Min value cannot be greater than the current max value.")

            Slider.Value = math.clamp(Slider.Value, Value, Slider.Max)
            Slider.Min = Value
            Slider:Display()
        end

        function Slider:SetValue(Str)
            if Slider.Disabled then
                return
            end

            local Num = tonumber(Str)

            if (not Num) then
                return
            end

            Num = math.clamp(Num, Slider.Min, Slider.Max)

            Slider.Value = Num
            Slider:Display()

            if not Slider.Disabled then
                Library:SafeCallback(Slider.Callback, Slider.Value)
                Library:SafeCallback(Slider.Changed, Slider.Value)
            end
        end

        Slider.Holder = SliderOuter
        Library:MakeFavoritable(Slider)

        function Slider:SetVisible(Visibility)
            Slider.Visible = Visibility

            if SliderText then SliderText.Visible = Slider.Visible end
            SliderOuter.Visible = Slider.Visible

            for _, Blank in pairs(Blanks) do
                Blank.Visible = Slider.Visible
            end

            Groupbox:Resize()
        end

        function Slider:SetDisabled(Disabled)
            Slider.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            Slider:UpdateColors()
        end

        function Slider:SetText(Text)
            if typeof(Text) == "string" then
                Slider.Text = Text

                if SliderText then SliderText.Text = Slider.Text end
                Slider:Display()
            end
        end

        function Slider:SetPrefix(Prefix)
            if typeof(Prefix) == "string" then
                Slider.Prefix = Prefix
                Slider:Display()
            end
        end

        function Slider:SetSuffix(Suffix)
            if typeof(Suffix) == "string" then
                Slider.Suffix = Suffix
                Slider:Display()
            end
        end

        SliderInner.InputBegan:Connect(function(Input)
            if Slider.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                if Library.IsMobile then
                    Library.CanDrag = false
                end

                local Sides = {}
                if Library.Window then
                    Sides = Library.Window.Tabs[Library.ActiveTab]:GetSides()
                end

                for _, Side in pairs(Sides) do
                    if typeof(Side) == "Instance" then
                        if Side:IsA("ScrollingFrame") then
                            Side.ScrollingEnabled = false
                        end
                    end
                end

                local mPos = Mouse.X
                local gPos = Fill.AbsoluteSize.X
                local Diff = mPos - (Fill.AbsolutePosition.X + gPos)

                while InputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1 or Enum.UserInputType.Touch) do
                    local nMPos = Mouse.X
                    local nXOffset = math.clamp(gPos + (nMPos - mPos) + Diff, 0, Slider.MaxSize) -- what in tarnation are these variable names
                    local nXScale = Library:MapValue(nXOffset, 0, Slider.MaxSize, 0, 1)

                    local nValue = Slider:GetValueFromXScale(nXScale)
                    local OldValue = Slider.Value
                    Slider.Value = nValue

                    if nValue ~= OldValue then
                        Slider:Display(true) -- follows the mouse; no tween, and only when it moved
                        Library:SafeCallback(Slider.Callback, Slider.Value)
                        Library:SafeCallback(Slider.Changed, Slider.Value)
                    end

                    RunService.RenderStepped:Wait()
                end

                if Library.IsMobile then
                    Library.CanDrag = true
                end
                
                for _, Side in pairs(Sides) do
                    if typeof(Side) == "Instance" then
                        if Side:IsA("ScrollingFrame") then
                            Side.ScrollingEnabled = true
                        end
                    end
                end

                Library:AttemptSave()
            end
        end)

        task.delay(0.1, Slider.UpdateColors, Slider)
        Slider:Display()
        table.insert(Blanks, Groupbox:AddBlank(Info.BlankSize or 6, Slider.Visible))
        Groupbox:Resize()

        Slider.Default = Slider.Value

        table.insert(Groupbox.Elements, Slider)
        Slider.Index = Idx
        Options[Idx] = Slider

        return Slider
    end

    function BaseGroupboxFuncs:AddDropdown(Idx, Info)
        Info.ReturnInstanceInstead = if typeof(Info.ReturnInstanceInstead) == "boolean" then Info.ReturnInstanceInstead else false

        if Info.SpecialType == "Player" then
            Info.ExcludeLocalPlayer = if typeof(Info.ExcludeLocalPlayer) == "boolean" then Info.ExcludeLocalPlayer else false

            Info.Values = GetPlayers(Info.ExcludeLocalPlayer, Info.ReturnInstanceInstead)
            Info.AllowNull = true
        elseif Info.SpecialType == "Team" then
            Info.Values = GetTeams(Info.ReturnInstanceInstead)
            Info.AllowNull = true
        end

        assert(Info.Values, string.format("AddDropdown (IDX: %s): Missing dropdown value list.", tostring(Idx)))
        if not (Info.AllowNull or Info.Default) then
            Info.Default = 1
            warn(string.format("AddDropdown (IDX: %s): Missing default value, selected the first index instead. Pass `AllowNull` as true if this was intentional.", tostring(Idx)))
        end
        
        Info.Searchable = if typeof(Info.Searchable) == "boolean" then Info.Searchable else false
        Info.FormatDisplayValue = if typeof(Info.FormatDisplayValue) == "function" then Info.FormatDisplayValue else nil
        Info.FormatListValue = if typeof(Info.FormatListValue) == "function" then Info.FormatListValue else nil

        if (not Info.Text) then
            Info.Compact = true
        end

        local Dropdown = {
            Values = Info.Values;
            Value = Info.Multi and {};
            DisabledValues = Info.DisabledValues or {};

            Multi = Info.Multi;
            Type = "Dropdown";
            SpecialType = Info.SpecialType; -- can be either "Player" or "Team"
            Visible = if typeof(Info.Visible) == "boolean" then Info.Visible else true;
            Disabled = if typeof(Info.Disabled) == "boolean" then Info.Disabled else false;
            Callback = Info.Callback or function(Value) end;
            Changed = Info.Changed or function(Value) end;

            OriginalText = Info.Text; Text = Info.Text;
            ExcludeLocalPlayer = Info.ExcludeLocalPlayer;
            ReturnInstanceInstead = Info.ReturnInstanceInstead;
        }

        local DropdownLabel
        local Blank
        local CompactBlank
        local Tooltip
        local Groupbox = self
        local Container = Groupbox.Container

        local RelativeOffset = 0

        if not Info.Compact then
            DropdownLabel = Library:CreateLabel({
                Size = UDim2.new(1, 0, 0, 10);
                TextSize = 14;
                Text = Info.Text;
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Bottom;
                Visible = Dropdown.Visible;
                ZIndex = 5;
                Parent = Container;
                RichText = true;
            })

            CompactBlank = Groupbox:AddBlank(3, Dropdown.Visible)
        end

        for _, Element in next, Container:GetChildren() do
            if not Element:IsA("UIListLayout") then
                RelativeOffset = RelativeOffset + Element.Size.Y.Offset
            end
        end

        local DropdownOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(1, -4, 0, 20);
            Visible = Dropdown.Visible;
            ZIndex = 5;
            Parent = Container;
        })

        Library:AddToRegistry(DropdownOuter, {
            BorderColor3 = "Black";
        })

        DropdownOuter.BorderSizePixel = 0
        Library:RegisterCorner(DropdownOuter, 0.6)

        local DropdownInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 6;
            Parent = DropdownOuter;
        })

        Library:AddToRegistry(DropdownInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:RegisterStroke(DropdownInner, "OutlineColor")
        Library:RegisterCorner(DropdownInner, 0.6)

        Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212))
            });
            Rotation = 90;
            Parent = DropdownInner;
        })

        local DropdownInnerSearch
        if Info.Searchable then
            DropdownInnerSearch = Library:Create("TextBox", {
                BackgroundTransparency = 1;
                Visible = false;

                Position = UDim2.new(0, 5, 0, 0);
                Size = UDim2.new(0.9, -5, 1, 0);

                Font = Library.Font;
                PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
                PlaceholderText = "Search...";

                Text = "";
                TextColor3 = Library.FontColor;
                TextSize = 14;
                TextStrokeTransparency = 0;
                TextXAlignment = Enum.TextXAlignment.Left;

                ClearTextOnFocus = false;

                ZIndex = 7;
                Parent = DropdownOuter;
            })

            Library:ApplyTextStroke(DropdownInnerSearch)

            Library:AddToRegistry(DropdownInnerSearch, {
                TextColor3 = "FontColor";
                Font = "Font";
            })
        end

        local DropdownArrow = Library:Create("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5);
            BackgroundTransparency = 1;
            Position = UDim2.new(1, -16, 0.5, 0);
            Size = UDim2.new(0, 12, 0, 12);
            Image = CustomImageManager.GetAsset("DropdownArrow");
            ZIndex = 8;
            Parent = DropdownInner;
        })

        local ItemList = Library:CreateLabel({
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -5, 1, 0);
            TextSize = 14;
            Text = "--";
            TextXAlignment = Enum.TextXAlignment.Left;
            TextWrapped = false;
            TextTruncate = Enum.TextTruncate.AtEnd;
            RichText = true;
            ZIndex = 7;
            Parent = DropdownInner;
        })

        Library:OnHighlight(DropdownOuter, DropdownOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" },
            function()
                return not Dropdown.Disabled
            end
        )

        if typeof(Info.Tooltip) == "string" or typeof(Info.DisabledTooltip) == "string" then
            Tooltip = Library:AddToolTip(Info.Tooltip, Info.DisabledTooltip, DropdownOuter)
            Tooltip.Disabled = Dropdown.Disabled
            Dropdown.TooltipTable = Tooltip -- :SetText() to change it later
        end

        local MAX_DROPDOWN_ITEMS = if typeof(Info.MaxVisibleDropdownItems) == "number" then math.clamp(Info.MaxVisibleDropdownItems, 4, 16) else 8

        local ListOuter = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            ZIndex = 20;
            Visible = false;
            Parent = ScreenGui;
        })

        local function RecalculateListPosition()
            ListOuter.Position = UDim2.fromOffset(DropdownOuter.AbsolutePosition.X, DropdownOuter.AbsolutePosition.Y + DropdownOuter.Size.Y.Offset + 1)
        end

        local function RecalculateListSize(YSize)
            local Y = YSize or math.clamp(GetTableSize(Dropdown.Values) * (20 * DPIScale), 0, MAX_DROPDOWN_ITEMS * (20 * DPIScale)) + 1
            ListOuter.Size = UDim2.fromOffset(DropdownOuter.AbsoluteSize.X + 0.5, Y)
        end

        RecalculateListPosition()
        RecalculateListSize()

        DropdownOuter:GetPropertyChangedSignal("AbsolutePosition"):Connect(RecalculateListPosition)

        local ListInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListOuter;
        })

        Library:AddToRegistry(ListInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:RegisterStroke(ListInner, "OutlineColor")
        Library:RegisterCorner(ListInner, 0.6)
        Library:RegisterCorner(ListOuter, 0.6)

        local Scrolling = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            CanvasSize = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 21;
            Parent = ListInner;

            TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
            BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",

            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Library.AccentColor,
        })

        Library:AddToRegistry(Scrolling, {
            ScrollBarImageColor3 = "AccentColor"
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 0);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Scrolling;
        })

        function Dropdown:UpdateColors()
            if DropdownLabel then
                DropdownLabel.TextColor3 = Dropdown.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
            end

            ItemList.TextColor3 = Dropdown.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
            DropdownArrow.ImageColor3 = Dropdown.Disabled and Library.DisabledAccentColor or Color3.new(1, 1, 1)
        end

        function Dropdown:Display()
            local Values = Dropdown.Values
            local Str = ""

            if Info.Multi then
                for Idx, Value in next, Values do
                    if Dropdown.Value[Value] then
                        Str = Str .. tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(Value) or Value) .. ", "
                    end
                end

                Str = Str:sub(1, #Str - 2)
                ItemList.Text = (Str == "" and "--" or Str)
            else
                if not Dropdown.Value then
                    ItemList.Text = "--"
                    return
                end

                ItemList.Text = tostring(Info.FormatDisplayValue and Info.FormatDisplayValue(Dropdown.Value) or Dropdown.Value)
            end
        end

        function Dropdown:GetActiveValues()
            if Info.Multi then
                local T = {}

                for Value, Bool in next, Dropdown.Value do
                    table.insert(T, Value)
                end

                return T
            else
                return Dropdown.Value and 1 or 0
            end
        end

        function Dropdown:BuildDropdownList()
            local Values = Dropdown.Values
            local DisabledValues = Dropdown.DisabledValues
            local Buttons = {}

            for _, Element in next, Scrolling:GetChildren() do
                if not Element:IsA("UIListLayout") then
                    Element:Destroy()
                end
            end

            local Count = 0
            for Idx, Value in next, Values do
                local StringValue = tostring(Info.FormatListValue and Info.FormatListValue(Value) or Value)
                if Info.Searchable and not string.lower(StringValue):match(string.lower(DropdownInnerSearch.Text)) then
                    continue
                end

                local IsDisabled = table.find(DisabledValues, StringValue)
                local Table = {}

                Count = Count + 1

                local Button = Library:Create("TextButton", {
                    AutoButtonColor = false,
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Library.OutlineColor;
                    BorderMode = Enum.BorderMode.Middle;
                    Size = UDim2.new(1, -1, 0, 20);
                    Text = "";
                    ZIndex = 23;
                    Parent = Scrolling;
                })

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = "MainColor";
                    BorderColor3 = "OutlineColor";
                })

                Library:RegisterStroke(Button, "OutlineColor")
                Library:RegisterCorner(Button, 0.6)

                local ButtonLabel = Library:CreateLabel({
                    Active = false;
                    Size = UDim2.new(1, -6, 1, 0);
                    Position = UDim2.new(0, 6, 0, 0);
                    TextSize = 14;
                    Text = Info.FormatDisplayValue and tostring(Info.FormatDisplayValue(StringValue)) or StringValue;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    RichText = true;
                    ZIndex = 25;
                    Parent = Button;
                })

                Library:OnHighlight(Button, Button,
                    { BorderColor3 = IsDisabled and "DisabledAccentColor" or "AccentColor", ZIndex = 24 },
                    { BorderColor3 = "OutlineColor", ZIndex = 23 }
                )

                local Selected

                if Info.Multi then
                    Selected = Dropdown.Value[Value]
                else
                    Selected = Dropdown.Value == Value
                end

                function Table:UpdateButton()
                    if Info.Multi then
                        Selected = Dropdown.Value[Value]
                    else
                        Selected = Dropdown.Value == Value
                    end

                    ButtonLabel.TextColor3 = Selected and Library.AccentColor or (IsDisabled and Library.DisabledAccentColor or Library.FontColor)
                    Library.RegistryMap[ButtonLabel].Properties.TextColor3 = Selected and "AccentColor" or (IsDisabled and "DisabledAccentColor" or "FontColor")
                end

                if not IsDisabled then
                    Button.MouseButton1Click:Connect(function(Input)
                        local Try = not Selected

                        if Dropdown:GetActiveValues() == 1 and (not Try) and (not Info.AllowNull) then
                        else
                            if Info.Multi then
                                Selected = Try

                                if Selected then
                                    Dropdown.Value[Value] = true
                                else
                                    Dropdown.Value[Value] = nil
                                end
                            else
                                Selected = Try

                                if Selected then
                                    Dropdown.Value = Value
                                else
                                    Dropdown.Value = nil
                                end

                                for _, OtherButton in next, Buttons do
                                    OtherButton:UpdateButton()
                                end
                            end

                            Table:UpdateButton()
                            Dropdown:Display()
                            
                            Library:UpdateDependencyBoxes()
                            Library:UpdateDependencyGroupboxes()
                            Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                            Library:SafeCallback(Dropdown.Changed, Dropdown.Value)

                            Library:AttemptSave()
                        end
                    end)
                end

                Table:UpdateButton()
                Dropdown:Display()

                Buttons[Button] = Table
            end

            Scrolling.CanvasSize = UDim2.fromOffset(0, (Count * (20 * DPIScale)) + 1)

            -- Workaround for silly roblox bug - not sure why it happens but sometimes the dropdown list will be empty
            -- ... and for some reason refreshing the Visible property fixes the issue??????? thanks roblox!
            Scrolling.Visible = false
            Scrolling.Visible = true

            local Y = math.clamp(Count * (20 * DPIScale), 0, MAX_DROPDOWN_ITEMS * (20 * DPIScale)) + 1
            RecalculateListSize(Y)
        end

        function Dropdown:SetValues(NewValues)
            if NewValues then
                Dropdown.Values = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddValues(NewValues)
            if typeof(NewValues) == "table" then
                for _, val in pairs(NewValues) do
                    table.insert(Dropdown.Values, val)
                end
            elseif typeof(NewValues) == "string" then
                table.insert(Dropdown.Values, NewValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:SetDisabledValues(NewValues)
            if NewValues then
                Dropdown.DisabledValues = NewValues
            end

            Dropdown:BuildDropdownList()
        end

        function Dropdown:AddDisabledValues(DisabledValues)
            if typeof(DisabledValues) == "table" then
                for _, val in pairs(DisabledValues) do
                    table.insert(Dropdown.DisabledValues, val)
                end
            elseif typeof(DisabledValues) == "string" then
                table.insert(Dropdown.DisabledValues, DisabledValues)
            else
                return
            end

            Dropdown:BuildDropdownList()
        end

        Dropdown.Holder = DropdownOuter
        Library:MakeFavoritable(Dropdown)

        function Dropdown:SetVisible(Visibility)
            Dropdown.Visible = Visibility

            DropdownOuter.Visible = Dropdown.Visible
            if DropdownLabel then DropdownLabel.Visible = Dropdown.Visible end

            if Blank then Blank.Visible = Dropdown.Visible end
            if CompactBlank then CompactBlank.Visible = Dropdown.Visible end

            if not Dropdown.Visible then Dropdown:CloseDropdown() end

            Groupbox:Resize()
        end

        function Dropdown:SetDisabled(Disabled)
            Dropdown.Disabled = Disabled

            if Tooltip then
                Tooltip.Disabled = Disabled
            end

            if Disabled then
                Dropdown:CloseDropdown()
            end

            Dropdown:Display()
            Dropdown:UpdateColors()
        end

        function Dropdown:OpenDropdown()
            if Dropdown.Disabled then
                return
            end

            if Library.IsMobile then
                Library.CanDrag = false
            end

            if Info.Searchable then
                ItemList.Visible = false
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = true
            end

            ListOuter.Visible = true
            Library.OpenedFrames[ListOuter] = true
            DropdownArrow.Rotation = 180

            RecalculateListSize()
        end

        function Dropdown:CloseDropdown()
            if Library.IsMobile then            
                Library.CanDrag = true
            end

            if Info.Searchable then
                DropdownInnerSearch.Text = ""
                DropdownInnerSearch.Visible = false
                ItemList.Visible = true
            end

            ListOuter.Visible = false
            Library.OpenedFrames[ListOuter] = nil
            DropdownArrow.Rotation = 0
        end

        function Dropdown:OnChanged(Func)
            Dropdown.Changed = Func

            -- if Dropdown.Disabled then
            --     return;
            -- end;

            -- Library:SafeCallback(Func, Dropdown.Value);
        end

        function Dropdown:SetValue(Value)
            if Dropdown.Multi then
                local Table = {}

                for Val, Active in pairs(Value or {}) do
                    if typeof(Active) ~= "boolean" then
                        Table[Active] = true
                    elseif Active and table.find(Dropdown.Values, Val) then
                        Table[Val] = true
                    end
                end

                Dropdown.Value = Table
            else
                if table.find(Dropdown.Values, Value) then
                    Dropdown.Value = Value
                elseif not Value then
                    Dropdown.Value = nil
                end
            end

            Dropdown:BuildDropdownList()

            if not Dropdown.Disabled then
                Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
                Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
            end
        end

        function Dropdown:SetText(Text)
            if typeof(Text) == "string" then
                if Info.Compact then Info.Compact = false end
                Dropdown.Text = Text

                if DropdownLabel then DropdownLabel.Text = Dropdown.Text end
                Dropdown:Display()
            end
        end

        DropdownOuter.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then

                if ListOuter.Visible then
                    Dropdown:CloseDropdown()
                else
                    Dropdown:OpenDropdown()
                end
            end
        end)

        if Info.Searchable then
            DropdownInnerSearch:GetPropertyChangedSignal("Text"):Connect(function()
                Dropdown:BuildDropdownList()
            end)
        end

        InputService.InputBegan:Connect(function(Input)
            if Dropdown.Disabled then
                return
            end

            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                local AbsPos, AbsSize = ListOuter.AbsolutePosition, ListOuter.AbsoluteSize

                if Mouse.X < AbsPos.X or Mouse.X > AbsPos.X + AbsSize.X
                    or Mouse.Y < (AbsPos.Y - (20 * DPIScale) - 1) or Mouse.Y > AbsPos.Y + AbsSize.Y then

                    Dropdown:CloseDropdown()
                end
            end
        end)

        Dropdown:BuildDropdownList()
        Dropdown:Display()

        local Defaults = {}

        if typeof(Info.Default) == "string" then
            local DefaultIdx = table.find(Dropdown.Values, Info.Default)
            if DefaultIdx then
                table.insert(Defaults, DefaultIdx)
            end
        elseif typeof(Info.Default) == "table" then
            for _, Value in next, Info.Default do
                local DefaultIdx = table.find(Dropdown.Values, Value)
                if DefaultIdx then
                    table.insert(Defaults, DefaultIdx)
                end
            end
        elseif typeof(Info.Default) == "number" and Dropdown.Values[Info.Default] ~= nil then
            table.insert(Defaults, Info.Default)
        end

        if next(Defaults) then
            for i = 1, #Defaults do
                local Index = Defaults[i]
                if Info.Multi then
                    Dropdown.Value[Dropdown.Values[Index]] = true
                else
                    Dropdown.Value = Dropdown.Values[Index]
                end

                if (not Info.Multi) then break end
            end

            Dropdown:BuildDropdownList()
            Dropdown:Display()
        end

        task.delay(0.1, Dropdown.UpdateColors, Dropdown)
        Blank = Groupbox:AddBlank(Info.BlankSize or 5, Dropdown.Visible)
        Groupbox:Resize()

        Dropdown.Default = Defaults
        Dropdown.DefaultValues = Dropdown.Values

        table.insert(Groupbox.Elements, Dropdown)
        Dropdown.Index = Idx
        Options[Idx] = Dropdown

        return Dropdown
    end

    function BaseGroupboxFuncs:AddViewport(Idx, Info)
        local Dragging, Pinching = false, false
        local LastMousePos, LastPinchDist = nil, 0

        local Viewport = {
            Object = if Info.Clone then Info.Object:Clone() else Info.Object,
            Camera = if not Info.Camera then Instance.new("Camera") else Info.Camera,
            Interactive = Info.Interactive,
            AutoFocus = Info.AutoFocus,
            Height = if typeof(Info.Height) == "number" and Info.Height > 0 then Info.Height else 200,
            Visible = Info.Visible,
            Type = "Viewport",
        }

        assert(
            typeof(Viewport.Object) == "Instance" and (Viewport.Object:IsA("BasePart") or Viewport.Object:IsA("Model")),
            "Instance must be a BasePart or Model."
        )

        assert(
            typeof(Viewport.Camera) == "Instance" and Viewport.Camera:IsA("Camera"),
            "Camera must be a valid Camera instance."
        )

        local function GetModelSize(model)
            if model:IsA("BasePart") then
                return model.Size
            end

            return select(2, model:GetBoundingBox())
        end

        local function FocusCamera()
            local ModelSize = GetModelSize(Viewport.Object)
            local MaxExtent = math.max(ModelSize.X, ModelSize.Y, ModelSize.Z)
            local CameraDistance = MaxExtent * 2
            local ModelPosition = Viewport.Object:GetPivot().Position

            Viewport.Camera.CFrame =
                CFrame.new(ModelPosition + Vector3.new(0, MaxExtent / 2, CameraDistance), ModelPosition)
        end

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Viewport.Visible,
            Parent = Container,
        })

        local Box = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderSizePixel = 1,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 6,
            Parent = Holder,
        })

        Library:AddToRegistry(Box, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local ViewportFrame = Library:Create("ViewportFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Parent = Box,
            CurrentCamera = Viewport.Camera,
            Active = Viewport.Interactive,
            ZIndex = 7
        })

        ViewportFrame.MouseEnter:Connect(function()
            if not Viewport.Interactive then
                return
            end
            
            for _, Side in pairs(Library.Window.Tabs[Library.ActiveTab]:GetSides()) do
                if typeof(Side) == "Instance" then
                    if Side:IsA("ScrollingFrame") then
                        Side.ScrollingEnabled = false
                    end
                end
            end
        end)

        ViewportFrame.MouseLeave:Connect(function()
            if not Viewport.Interactive then
                return
            end

            for _, Side in pairs(Library.Window.Tabs[Library.ActiveTab]:GetSides()) do
                if typeof(Side) == "Instance" then
                    if Side:IsA("ScrollingFrame") then
                        Side.ScrollingEnabled = true
                    end
                end
            end
        end)

        ViewportFrame.InputBegan:Connect(function(input)
            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                Dragging = true
                LastMousePos = input.Position
            elseif input.UserInputType == Enum.UserInputType.Touch and not Pinching then
                Dragging = true
                LastMousePos = input.Position
            end
        end)

        Library:GiveSignal(InputService.InputEnded:Connect(function(input)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                Dragging = false
            elseif input.UserInputType == Enum.UserInputType.Touch then
                Dragging = false
            end
        end))

        Library:GiveSignal(InputService.InputChanged:Connect(function(input)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive or not Dragging or Pinching then
                return
            end

            if
                input.UserInputType == Enum.UserInputType.MouseMovement
                or input.UserInputType == Enum.UserInputType.Touch
            then
                local MouseDelta = input.Position - LastMousePos
                LastMousePos = input.Position

                local Position = Viewport.Object:GetPivot().Position
                local Camera = Viewport.Camera

                local RotationY = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), -MouseDelta.X * 0.01)
                Camera.CFrame = CFrame.new(Position) * RotationY * CFrame.new(-Position) * Camera.CFrame

                local RotationX = CFrame.fromAxisAngle(Camera.CFrame.RightVector, -MouseDelta.Y * 0.01)
                local PitchedCFrame = CFrame.new(Position) * RotationX * CFrame.new(-Position) * Camera.CFrame

                if PitchedCFrame.UpVector.Y > 0.1 then
                    Camera.CFrame = PitchedCFrame
                end
            end
        end))

        ViewportFrame.InputChanged:Connect(function(input)
            if not Viewport.Interactive then
                return
            end

            if input.UserInputType == Enum.UserInputType.MouseWheel then
                local ZoomAmount = input.Position.Z * 2
                Viewport.Camera.CFrame += Viewport.Camera.CFrame.LookVector * ZoomAmount
            end
        end)

        Library:GiveSignal(InputService.TouchPinch:Connect(function(touchPositions, scale, velocity, state)
            if Library.Unloaded then
                return
            end

            if not Viewport.Interactive or not Library:MouseIsOverFrame(ViewportFrame, touchPositions[1]) then
                return
            end

            if state == Enum.UserInputState.Begin then
                Pinching = true
                Dragging = false
                LastPinchDist = (touchPositions[1] - touchPositions[2]).Magnitude
            elseif state == Enum.UserInputState.Change then
                local currentDist = (touchPositions[1] - touchPositions[2]).Magnitude
                local delta = (currentDist - LastPinchDist) * 0.1
                LastPinchDist = currentDist
                Viewport.Camera.CFrame += Viewport.Camera.CFrame.LookVector * delta
            elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
                Pinching = false
            end
        end))

        Viewport.Object.Parent = ViewportFrame
        if Viewport.AutoFocus then
            FocusCamera()
        end

        function Viewport:SetObject(Object: Instance, Clone: boolean?)
            assert(Object, "Object cannot be nil.")

            if Clone then
                Object = Object:Clone()
            end

            if Viewport.Object then
                Viewport.Object:Destroy()
            end

            Viewport.Object = Object
            Viewport.Object.Parent = ViewportFrame

            Groupbox:Resize()
        end

        function Viewport:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")
            Viewport.Height = Height

            Holder.Size = UDim2.new(1, -4, 0, Viewport.Height)
            Groupbox:Resize()
        end

        function Viewport:Focus()
            if not Viewport.Object then
                return
            end

            FocusCamera()
        end

        function Viewport:SetCamera(Camera: Instance)
            assert(
                Camera and typeof(Camera) == "Instance" and Camera:IsA("Camera"),
                "Camera must be a valid Camera instance."
            )

            Viewport.Camera = Camera
            ViewportFrame.CurrentCamera = Camera
        end

        function Viewport:SetInteractive(Interactive: boolean)
            Viewport.Interactive = Interactive
            ViewportFrame.Active = Interactive
        end

        function Viewport:SetVisible(Visible: boolean)
            Viewport.Visible = Visible

            Holder.Visible = Viewport.Visible
            if Blank then Blank.Visible = Viewport.Visible end

            Groupbox:Resize()
        end

        Viewport:SetHeight(Viewport.Height)

        Blank = Groupbox:AddBlank(10, Viewport.Visible)
        Groupbox:Resize()

        Viewport.Holder = Holder
        Viewport.Container = Container

        table.insert(Groupbox.Elements, Viewport)
        Options[Idx] = Viewport

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Viewport
    end

    --// ESP preview: draws the real ESP on a rig; drag any piece to another side \\--
    function BaseGroupboxFuncs:AddESPPanel(Idx, Info)
        Info = Library:Validate(Info or {}, {
            Text = "ESP preview",
            Height = 340,
            Features = { "Name", "Health", "Distance", "Weapon" },
            Default = {},
            Samples = {},
            Bars = { Health = true },
            DefaultSides = { Name = "Top", Health = "Left" },
            UseLocalCharacter = true,
            BoxStyle = "Full",
            Tracer = false,
            TracerOrigin = "Bottom",
            TextSize = 12,
            Enabled = true,
            Rotation = 0,
            Zoom = 1,
            Skeleton = false,
            HeadDot = false,
            BoxFill = 0,
            Chams = { Enabled = false, Color = Color3.fromRGB(255, 70, 70), Transparency = 0.15 },
            Visible = true,
            Callback = function() end,
        })

        local Sides = { Top = true, Bottom = true, Left = true, Right = true }
        local Legacy = { TopLeft = "Top", TopRight = "Top", BottomLeft = "Bottom", BottomRight = "Bottom" }

        local Panel = {
            Value = {},
            Features = Info.Features,
            Height = Info.Height,
            Text = Info.Text,
            Visible = Info.Visible,
            Type = "ESPPanel",
            Callbacks = {},
        }

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Panel.Height),
            Visible = Panel.Visible,
            Parent = Container,
        })

        local HasTitle = typeof(Panel.Text) == "string" and Panel.Text ~= ""
        local TitleOffset = HasTitle and 20 or 0

        if HasTitle then
            Library:CreateLabel({
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 16),
                TextSize = 14,
                Text = Panel.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 6,
                Parent = Holder,
            })
        end

        --// Preview \\--
        local Preview = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Library.OutlineColor,
            ClipsDescendants = true,
            Position = UDim2.new(0, 0, 0, TitleOffset),
            Size = UDim2.new(1, 0, 1, -30 - TitleOffset),
            ZIndex = 6,
            Parent = Holder,
        })

        Library:AddToRegistry(Preview, {
            BackgroundColor3 = "BackgroundColor";
            BorderColor3 = "OutlineColor";
        })

        Library:RegisterStroke(Preview, "OutlineColor")
        Library:RegisterCorner(Preview, 0.6)

        -- a touch lighter at the top, like a lit room behind the player
        Library:Create("UIGradient", {
            Rotation = 90,
            Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150)),
            Parent = Preview,
        })

        -- the ESP box; sized from the model so it hugs it like the real thing
        local RigBox = Library:Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(60, 120),
            ZIndex = 8,
            Parent = Preview,
        })

        local CustomColours = {} -- Box, Tracer, or a feature name

        -- soft shadow under the feet so the model stands on something
        local Floor = Library:Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 0.55,
            BorderSizePixel = 0,
            Position = UDim2.new(0.5, 0, 1, 0),
            Size = UDim2.new(1.1, 0, 0, 10),
            ZIndex = 7,
            Parent = RigBox,
        })

        Library:Create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = Floor })
        Library:Create("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.5, 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = Floor,
        })

        local function BoxColour()
            return CustomColours.Box or Library.AccentColor
        end

        local BoxStroke = Library:RegisterStroke(RigBox, "AccentColor")
        Library.RegistryMap[BoxStroke].Properties.Color = BoxColour

        -- filled box: the box colour, see-through, behind the model
        local FillAlpha = 0
        RigBox.BackgroundColor3 = BoxColour()
        Library:AddToRegistry(RigBox, { BackgroundColor3 = BoxColour; })

        -- 0 turns it off, 1 is solid; 0.15 to 0.3 looks right
        function Panel:SetBoxFill(Alpha)
            FillAlpha = math.clamp(tonumber(Alpha) or 0, 0, 1)
            Library:Animate(RigBox, { BackgroundTransparency = 1 - FillAlpha })
        end

        -- the black edge under the coloured line that every ESP box has
        local BoxShadow = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 7,
            Parent = RigBox,
        })

        local ShadowStroke = Library:Create("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Color = Color3.new(0, 0, 0),
            Thickness = 3,
            Transparency = 0.15,
            Parent = BoxShadow,
        })

        -- corner style: eight short strokes instead of a full rectangle
        local Corners = {}

        local function CornerPiece(Anchor, Position, Size)
            local Piece = Library:Create("Frame", {
                AnchorPoint = Anchor,
                BackgroundColor3 = BoxColour(),
                BorderSizePixel = 0,
                Position = Position,
                Size = Size,
                Visible = false,
                ZIndex = 10,
                Parent = RigBox,
            })

            Library:AddToRegistry(Piece, { BackgroundColor3 = BoxColour; })

            Library:Create("UIStroke", {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                Color = Color3.new(0, 0, 0),
                Thickness = 1,
                Transparency = 0.15,
                Parent = Piece,
            })

            table.insert(Corners, Piece)
        end

        for _, Corner in next, {
            { Vector2.new(0, 0), UDim2.new(0, 0, 0, 0) },
            { Vector2.new(1, 0), UDim2.new(1, 0, 0, 0) },
            { Vector2.new(0, 1), UDim2.new(0, 0, 1, 0) },
            { Vector2.new(1, 1), UDim2.new(1, 0, 1, 0) },
        } do
            CornerPiece(Corner[1], Corner[2], UDim2.new(0.3, 0, 0, 1))
            CornerPiece(Corner[1], Corner[2], UDim2.new(0, 1, 0.22, 0))
        end

        function Panel:SetBoxStyle(Style)
            Style = (Style == "Corner" or Style == "None") and Style or "Full"

            BoxStroke.Enabled = Style == "Full"
            ShadowStroke.Enabled = Style == "Full"

            for _, Piece in next, Corners do
                Piece.Visible = Style == "Corner"
            end

            Panel.BoxStyle = Style
        end

        --// Tracer: a line from the edge of the screen to the box \\--
        local TracerOn, TracerOrigin = false, "Bottom"

        local Tracer = Library:Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = BoxColour(),
            BorderSizePixel = 0,
            Size = UDim2.fromOffset(0, 1),
            Visible = false,
            ZIndex = 7,
            Parent = Preview,
        })

        Library:AddToRegistry(Tracer, {
            BackgroundColor3 = function() return CustomColours.Tracer or BoxColour() end;
        })

        local function UpdateTracer()
            if not TracerOn then
                Tracer.Visible = false
                return
            end

            local PA, PS = Preview.AbsolutePosition, Preview.AbsoluteSize
            local BA, BS = RigBox.AbsolutePosition, RigBox.AbsoluteSize
            if PS.X <= 0 or BS.X <= 0 then return end

            local FromTop = TracerOrigin == "Top"
            local From = Vector2.new(PA.X + PS.X / 2, FromTop and PA.Y or PA.Y + PS.Y)
            local To = Vector2.new(BA.X + BS.X / 2, FromTop and BA.Y or BA.Y + BS.Y)

            local Delta = To - From
            local Mid = (From + To) / 2 - PA

            Tracer.Position = UDim2.fromOffset(Mid.X, Mid.Y)
            Tracer.Size = UDim2.fromOffset(math.max(Delta.Magnitude, 1), 1)
            Tracer.Rotation = math.deg(math.atan2(Delta.Y, Delta.X))
            Tracer.Visible = true
        end

        RigBox:GetPropertyChangedSignal("AbsolutePosition"):Connect(UpdateTracer)
        RigBox:GetPropertyChangedSignal("AbsoluteSize"):Connect(UpdateTracer)

        function Panel:SetTracer(Enabled, Origin)
            TracerOn = Enabled and true or false

            if Origin == "Top" or Origin == "Bottom" then
                TracerOrigin = Origin
            end

            UpdateTracer()
        end

        local Viewport = Library:Create("ViewportFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 8,
            Parent = RigBox,
        })

        local Camera = Library:Create("Camera", { FieldOfView = 40, Parent = Viewport })
        Viewport.CurrentCamera = Camera

        local WorldModel = Library:Create("WorldModel", { Parent = Viewport })
        local CurrentModel

        -- a viewport carries no light of its own; without this it renders black
        Viewport.Ambient = Color3.fromRGB(185, 185, 185)
        Viewport.LightColor = Color3.fromRGB(255, 255, 255)
        Viewport.LightDirection = Vector3.new(-0.3, -1, -0.5)

        --// Skeleton and head dot, drawn from the model's real joints \\--
        local SkeletonOn, HeadDotOn = false, false
        local Segments = {}   -- { From = Vector3, To = Vector3 } in world space
        local HeadPart = nil
        local Lines = {}

        local function SkeletonColour()
            return CustomColours.Skeleton or Color3.new(1, 1, 1)
        end

        local SkeletonLayer = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 9,
            Parent = RigBox,
        })

        local HeadDot = Library:Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Visible = false,
            ZIndex = 10,
            Parent = SkeletonLayer,
        })

        Library:Create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = HeadDot })

        local HeadDotStroke = Library:Create("UIStroke", {
            Color = SkeletonColour(),
            Thickness = 1.5,
            Parent = HeadDot,
        })

        Library:AddToRegistry(HeadDotStroke, { Color = SkeletonColour; })

        local function GetLine(Index)
            local Line = Lines[Index]
            if Line then return Line end

            Line = Library:Create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = SkeletonColour(),
                BorderSizePixel = 0,
                ZIndex = 10,
                Parent = SkeletonLayer,
            })

            Library:Create("UIStroke", {
                Color = Color3.new(0, 0, 0),
                Transparency = 0.4,
                Parent = Line,
            })

            Library:AddToRegistry(Line, { BackgroundColor3 = SkeletonColour; })

            Lines[Index] = Line
            return Line
        end

        -- world point to a pixel inside the box (the viewport fills the box)
        local function Project(World)
            local Local = Camera.CFrame:PointToObjectSpace(World)
            if Local.Z > -0.05 then return nil end

            local Size = RigBox.AbsoluteSize
            local Half = math.tan(math.rad(Camera.FieldOfView) / 2)
            local X = Local.X / (-Local.Z * Half * (Size.X / Size.Y))
            local Y = Local.Y / (-Local.Z * Half)

            return Vector2.new((X + 1) / 2 * Size.X, (1 - Y) / 2 * Size.Y)
        end

        -- turns the model's Motor6Ds into a stick figure; the clone is
        -- anchored and never moves, so this runs once per model
        local function CollectBones(Model)
            table.clear(Segments)
            HeadPart = nil
            if not Model then return end

            HeadPart = Model:FindFirstChild("Head")

            local Joints = {}   -- Part1 -> { Part0, World }
            local HasChild = {}

            for _, Motor in next, Model:GetDescendants() do
                if Motor:IsA("Motor6D") and Motor.Part0 and Motor.Part1
                    and Motor.Part0.Name ~= "HumanoidRootPart" and Motor.Part1.Name ~= "HumanoidRootPart"
                    -- body parts only: a gun held by a Motor6D is not a bone
                    and Motor.Part0.Parent == Model and Motor.Part1.Parent == Model then
                    Joints[Motor.Part1] = { Part0 = Motor.Part0, World = (Motor.Part1.CFrame * Motor.C1).Position }
                    HasChild[Motor.Part0] = true
                end
            end

            -- the built-in dummy has no joints; give it R6 ones
            if next(Joints) == nil then
                local Torso = Model:FindFirstChild("Torso")
                if not Torso then return end

                local Offsets = {
                    Head = Vector3.new(0, 1, 0),
                    LeftArm = Vector3.new(-1, 0.5, 0), RightArm = Vector3.new(1, 0.5, 0),
                    LeftLeg = Vector3.new(-0.5, -1, 0), RightLeg = Vector3.new(0.5, -1, 0),
                }

                for Name, Offset in next, Offsets do
                    local Part = Model:FindFirstChild(Name)
                    if Part then
                        Joints[Part] = { Part0 = Torso, World = Torso.CFrame:PointToWorldSpace(Offset) }
                        HasChild[Torso] = true
                    end
                end
            end

            local function Anchor(Part)
                local Joint = Joints[Part]
                return Joint and Joint.World or Part.Position
            end

            for Part1, Joint in next, Joints do
                table.insert(Segments, { From = Anchor(Joint.Part0), To = Joint.World })

                -- limbs that end the chain run on to their far end; the head
                -- gets the dot instead
                if not HasChild[Part1] and Part1 ~= HeadPart then
                    local Down = Part1.CFrame:PointToWorldSpace(Vector3.new(0, -Part1.Size.Y / 2, 0))
                    table.insert(Segments, { From = Joint.World, To = Down })
                end
            end
        end

        local function UpdateSkeleton()
            local Used = 0

            if SkeletonOn and RigBox.AbsoluteSize.Y > 0 then
                for _, Segment in next, Segments do
                    local A, B = Project(Segment.From), Project(Segment.To)

                    if A and B then
                        local Delta = B - A
                        local Mid = (A + B) / 2

                        Used = Used + 1
                        local Line = GetLine(Used)
                        Line.Position = UDim2.fromOffset(Mid.X, Mid.Y)
                        Line.Size = UDim2.fromOffset(math.max(Delta.Magnitude, 1), 1)
                        Line.Rotation = math.deg(math.atan2(Delta.Y, Delta.X))
                        Line.Visible = true
                    end
                end
            end

            for Index = Used + 1, #Lines do
                Lines[Index].Visible = false
            end

            local Shown = false

            if HeadDotOn and HeadPart and RigBox.AbsoluteSize.Y > 0 then
                local Centre = Project(HeadPart.Position)
                local Edge = Project(HeadPart.Position + Camera.CFrame.RightVector * (HeadPart.Size.X / 2))

                if Centre and Edge then
                    local Diameter = math.max((Edge - Centre).Magnitude * 2, 4)
                    HeadDot.Position = UDim2.fromOffset(Centre.X, Centre.Y)
                    HeadDot.Size = UDim2.fromOffset(Diameter, Diameter)
                    Shown = true
                end
            end

            HeadDot.Visible = Shown
        end

        function Panel:SetSkeleton(Enabled)
            SkeletonOn = Enabled and true or false
            UpdateSkeleton()
        end

        function Panel:SetHeadDot(Enabled)
            HeadDotOn = Enabled and true or false
            UpdateSkeleton()
        end

        --// Side highlights, shown while something is dragged over that side \\--
        local Bands = {}

        local function Band(Name, Anchor, Position, Size, Rotation, Near)
            local Frame = Library:Create("Frame", {
                AnchorPoint = Anchor,
                BackgroundColor3 = Library.AccentColor,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Position = Position,
                Size = Size,
                ZIndex = 9,
                Parent = RigBox,
            })

            Library:AddToRegistry(Frame, { BackgroundColor3 = "AccentColor"; })

            Library:Create("UIGradient", {
                Rotation = Rotation,
                Transparency = Near == 1
                    and NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
                    or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
                Parent = Frame,
            })

            Bands[Name] = Frame
        end

        Band("Top",    Vector2.new(0.5, 1), UDim2.new(0.5, 0, 0, -2), UDim2.new(1, 30, 0, 56), 90, 1)
        Band("Bottom", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 1, 2),  UDim2.new(1, 30, 0, 56), 90, 0)
        Band("Left",   Vector2.new(1, 0.5), UDim2.new(0, -2, 0.5, 0), UDim2.new(0, 70, 1, 30), 0, 1)
        Band("Right",  Vector2.new(0, 0.5), UDim2.new(1, 2, 0.5, 0),  UDim2.new(0, 70, 1, 30), 0, 0)

        --// Stacks: where the pieces sit on each side of the box \\--
        local Stacks = {}

        local function Stack(Name, Props, Fill, HAlign, VAlign, Padding)
            Props.BackgroundTransparency = 1
            Props.ZIndex = 11
            Props.Parent = RigBox

            local Frame = Library:Create("Frame", Props)

            Library:Create("UIListLayout", {
                Padding = UDim.new(0, Padding),
                FillDirection = Fill,
                HorizontalAlignment = HAlign,
                VerticalAlignment = VAlign,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Parent = Frame,
            })

            Stacks[Name] = Frame
        end

        Stack("Top", {
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 0, -4),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
        }, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Bottom, 1)

        Stack("Bottom", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.new(0.5, 0, 1, 4),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
        }, Enum.FillDirection.Vertical, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Top, 1)

        Stack("Left", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(0, -4, 0, 0),
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
        }, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Right, Enum.VerticalAlignment.Center, 3)

        Stack("Right", {
            AnchorPoint = Vector2.new(0, 0),
            Position = UDim2.new(1, 4, 0, 0),
            Size = UDim2.new(0, 0, 1, 0),
            AutomaticSize = Enum.AutomaticSize.X,
        }, Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Left, Enum.VerticalAlignment.Center, 3)

        --// Model and framing \\--
        local function BuildDummy()
            local Dummy = Instance.new("Model")
            Dummy.Name = "Dummy"

            local function Part(Name, SizeV, PositionV, Colour)
                local Block = Instance.new("Part")
                Block.Name = Name
                Block.Anchored = true
                Block.CanCollide = false
                Block.Material = Enum.Material.SmoothPlastic
                Block.Color = Colour or Color3.fromRGB(163, 162, 165)
                Block.Size = SizeV
                Block.CFrame = CFrame.new(PositionV)
                Block.Parent = Dummy
                return Block
            end

            local Torso = Part("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), Color3.fromRGB(13, 105, 172))
            Part("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.6, 0), Color3.fromRGB(245, 205, 48))
            Part("LeftArm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3, 0), Color3.fromRGB(245, 205, 48))
            Part("RightArm", Vector3.new(1, 2, 1), Vector3.new(1.5, 3, 0), Color3.fromRGB(245, 205, 48))
            Part("LeftLeg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), Color3.fromRGB(75, 151, 75))
            Part("RightLeg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), Color3.fromRGB(75, 151, 75))

            Dummy.PrimaryPart = Torso
            return Dummy
        end

        --// Chams: tint the model so the preview matches what the user picked \\--
        local Chams = {
            Enabled = false,
            Color = Color3.fromRGB(255, 70, 70),
            Transparency = 0.15,
        }

        local Stash = {}

        local function ApplyChams()
            if not CurrentModel then return end

            local Descendants = CurrentModel:GetDescendants()

            for _, Child in next, Descendants do
                pcall(function()
                    if Child:IsA("BasePart") then
                        if Child.Name == "HumanoidRootPart" then return end

                        if not Stash[Child] then
                            Stash[Child] = {
                                Color = Child.Color,
                                Material = Child.Material,
                                Transparency = Child.Transparency,
                                TextureID = Child:IsA("MeshPart") and Child.TextureID or nil,
                            }
                        end

                        local Saved = Stash[Child]

                        if Chams.Enabled then
                            Child.Color = Chams.Color
                            Child.Material = Enum.Material.SmoothPlastic
                            Child.Transparency = Chams.Transparency

                            if Child:IsA("MeshPart") then Child.TextureID = "" end
                        else
                            Child.Color = Saved.Color
                            Child.Material = Saved.Material
                            Child.Transparency = Saved.Transparency

                            if Child:IsA("MeshPart") and Saved.TextureID then
                                Child.TextureID = Saved.TextureID
                            end
                        end
                    elseif Child:IsA("Decal") or Child:IsA("Texture") then
                        if not Stash[Child] then Stash[Child] = { Transparency = Child.Transparency } end
                        Child.Transparency = Chams.Enabled and 1 or Stash[Child].Transparency
                    elseif Child:IsA("SpecialMesh") then
                        if not Stash[Child] then Stash[Child] = { TextureId = Child.TextureId } end
                        Child.TextureId = Chams.Enabled and "" or Stash[Child].TextureId
                    end
                end)
            end

            -- clothing and surface textures sit over the part colour, so they
            -- come off while chams are on and go back afterwards
            if Chams.Enabled then
                for _, Child in next, Descendants do
                    if Child:IsA("Clothing") or Child:IsA("ShirtGraphic") or Child:IsA("SurfaceAppearance") then
                        Stash[Child] = { Parent = Child.Parent }
                        pcall(function() Child.Parent = nil end)
                    end
                end
            else
                for Child, Saved in next, Stash do
                    if Saved.Parent and Child.Parent == nil then
                        pcall(function() Child.Parent = Saved.Parent end)
                    end
                end
            end
        end

        function Panel:SetChams(Enabled, Colour, Transparency)
            local NewEnabled = Enabled and true or false
            local NewColour = typeof(Colour) == "Color3" and Colour or Chams.Color
            local NewTransparency = tonumber(Transparency) and math.clamp(tonumber(Transparency), 0, 0.95) or Chams.Transparency

            -- every setting in a menu tends to call this; touching the model's
            -- textures when nothing changed makes the preview flicker
            if NewEnabled == Chams.Enabled and NewColour == Chams.Color and NewTransparency == Chams.Transparency then
                return
            end

            Chams.Enabled = NewEnabled
            Chams.Color = NewColour
            Chams.Transparency = NewTransparency

            ApplyChams()
        end

        local Yaw = 0
        local Zoom = 1
        local MIN_ZOOM, MAX_ZOOM = 0.45, 1.3

        -- Sizes the box to the model's proportions, then puts the camera
        -- exactly far enough away that the model fills it.
        local function Layout()
            local Area = Preview.AbsoluteSize
            if Area.X <= 0 or Area.Y <= 0 then return end

            local BoxCFrame, Size = nil, nil

            if CurrentModel then
                local Ok, A, B = pcall(function()
                    return CurrentModel:GetBoundingBox()
                end)

                if Ok and typeof(B) == "Vector3" and B.Y > 0 then
                    BoxCFrame, Size = A, B
                end
            end

            -- turning the model changes how wide it looks, so the box follows
            local Wide, Deep = 0, 0
            if Size then
                local C, S = math.abs(math.cos(Yaw)), math.abs(math.sin(Yaw))
                Wide = Size.X * C + Size.Z * S
                Deep = Size.X * S + Size.Z * C
            end

            local Aspect = Size and math.clamp(Wide / Size.Y, 0.35, 0.85) or 0.55

            -- zooming scales the box with the model, the way a nearer or
            -- farther player looks; text stays the same size like real ESP
            local H = math.floor(Area.Y * 0.66 * Zoom)
            local W = math.floor(H * Aspect)

            -- keep room either side for text on the left and right
            if W > Area.X * 0.46 * Zoom then
                W = math.floor(Area.X * 0.46 * Zoom)
            end

            RigBox.Size = UDim2.fromOffset(W, H)

            if not BoxCFrame then return end

            local Half = math.tan(math.rad(Camera.FieldOfView) / 2)
            local FitHeight = (Size.Y / 2) / Half
            local FitWidth = (Wide / 2) / (Half * (W / H))

            local Distance = math.max(FitHeight, FitWidth) * 1.04 + Deep / 2
            local Centre = BoxCFrame.Position
            local Facing = (BoxCFrame * CFrame.Angles(0, Yaw, 0)).LookVector

            Camera.CFrame = CFrame.lookAt(Centre + Facing * Distance, Centre)
            UpdateSkeleton()
        end

        local function Show(Model)
            if CurrentModel then
                CurrentModel:Destroy()
                CurrentModel = nil
                CollectBones(nil)
            end

            if typeof(Model) ~= "Instance" then return false end

            local Ok, Clone = pcall(function()
                local Archivable = Model.Archivable
                Model.Archivable = true

                local Copy = Model:Clone()
                Model.Archivable = Archivable

                return Copy
            end)

            if not Ok or not Clone then return false end

            for _, Child in next, Clone:GetDescendants() do
                if Child:IsA("BaseScript") or Child:IsA("Sound") or Child:IsA("ParticleEmitter")
                    or Child:IsA("Beam") or Child:IsA("Trail") or Child:IsA("BillboardGui") then
                    pcall(function() Child:Destroy() end)
                elseif Child:IsA("BasePart") then
                    Child.Anchored = true
                    Child.CanCollide = false
                    Child.CastShadow = false

                    if Child.Name == "HumanoidRootPart" then
                        Child.Transparency = 1
                    end
                end
            end

            if Clone:IsA("BasePart") then
                Clone.Anchored = true
                Clone.CanCollide = false
            end

            Clone.Parent = WorldModel
            CurrentModel = Clone
            CollectBones(Clone)

            Stash = {}
            if Chams.Enabled then ApplyChams() end

            Layout()
            task.defer(Layout)

            return true
        end

        function Panel:SetModel(Model)
            if Show(Model) then return true end

            Show(BuildDummy())
            return false
        end

        function Panel:UseCharacter()
            local Character = LocalPlayer and LocalPlayer.Character

            if Character and Character:FindFirstChildWhichIsA("BasePart") then
                return Panel:SetModel(Character)
            end

            Show(BuildDummy())
            return false
        end

        function Panel:ClearModel()
            Show(BuildDummy())
        end

        function Panel:Refocus()
            Layout()
        end

        Panel.Viewport = Viewport
        Preview:GetPropertyChangedSignal("AbsoluteSize"):Connect(Layout)

        --// What each piece shows \\--
        local function SampleFor(Name)
            local Sample = Info.Samples[Name]
            if Sample ~= nil then return Sample end

            if Info.Bars[Name] then return Name == "Health" and 0.72 or 0.5 end
            if Name == "Name" then return (LocalPlayer and LocalPlayer.DisplayName) or "Player" end
            if Name == "Distance" then return "24m" end
            if Name == "Weapon" then return "AK-47" end
            if Name == "Tool" then return "Medkit" end
            if Name == "Team" then return "Red team" end

            return Name
        end

        local function BarColour(Name, Value)
            if CustomColours[Name] then
                return CustomColours[Name]
            end

            if Name == "Health" then
                return Color3.fromHSV(math.clamp(Value, 0, 1) * 0.33, 0.85, 0.95)
            end

            return Library.AccentColor
        end

        --// Tray: the pieces that are switched off \\--
        local Tray = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 0, 1, -26),
            Size = UDim2.new(1, 0, 0, 24),
            ZIndex = 6,
            Parent = Holder,
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 4),
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Left,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = Tray,
        })

        local TrayHint = Library:Create("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundTransparency = 1,
            Font = Library.Font,
            Position = UDim2.new(1, 0, 1, -14),
            Size = UDim2.new(1, 0, 0, 24),
            Text = "drag to turn · scroll to zoom",
            TextColor3 = Library.FontColor,
            TextSize = 12,
            TextTransparency = 0.55,
            TextXAlignment = Enum.TextXAlignment.Right,
            ZIndex = 6,
            Parent = Holder,
        })

        Library:AddToRegistry(TrayHint, { TextColor3 = "FontColor"; Font = "Font"; })

        --// Drag layer and ghost \\--
        local DragLayer = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 40,
            Parent = Holder,
        })

        local Ghost = Library:Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = Library.MainColor,
            BorderSizePixel = 0,
            Size = UDim2.new(0, 0, 0, 20),
            Visible = false,
            ZIndex = 41,
            Parent = DragLayer,
        })

        Library:AddToRegistry(Ghost, { BackgroundColor3 = "MainColor"; })
        Library:RegisterStroke(Ghost, "AccentColor")
        Library:RegisterCorner(Ghost, 0.6)

        Library:Create("UIPadding", {
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            Parent = Ghost,
        })

        local GhostLabel = Library:Create("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundTransparency = 1,
            Font = Library.Font,
            Size = UDim2.new(0, 0, 1, 0),
            Text = "",
            TextColor3 = Library.FontColor,
            TextSize = 13,
            ZIndex = 42,
            Parent = Ghost,
        })

        Library:AddToRegistry(GhostLabel, { TextColor3 = "FontColor"; Font = "Font"; })

        --// Off state: dims the preview while the ESP itself is off \\--
        local Dim = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 30,
            Parent = Preview,
        })

        Library:AddToRegistry(Dim, { BackgroundColor3 = "BackgroundColor"; })

        local DimLabel = Library:Create("TextLabel", {
            BackgroundTransparency = 1,
            Font = Library.Font,
            Position = UDim2.fromOffset(8, 6),
            Size = UDim2.new(1, -16, 0, 14),
            Text = "ESP is off",
            TextColor3 = Library.FontColor,
            TextSize = 12,
            TextTransparency = 1,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 31,
            Parent = Preview,
        })

        Library:AddToRegistry(DimLabel, { TextColor3 = "FontColor"; Font = "Font"; })

        Panel.Enabled = true

        -- false greys the preview out; dragging still works
        function Panel:SetEnabled(Enabled)
            Panel.Enabled = Enabled ~= false

            Library:Animate(Dim, { BackgroundTransparency = Panel.Enabled and 1 or 0.45 })
            Library:Animate(DimLabel, { TextTransparency = Panel.Enabled and 1 or 0.35 })
        end

        --// Pieces \\--
        local Items = {}
        local Order = {}
        local TextSize = math.clamp(tonumber(Info.TextSize) or 12, 8, 24)

        for Index, Name in next, Panel.Features do
            Order[Name] = Index
        end

        local function Fire()
            Library:SafeCallback(Info.Callback, Panel.Value)

            for _, Callback in next, Panel.Callbacks do
                Library:SafeCallback(Callback, Panel.Value)
            end
        end

        local function RefreshHint()
            local AnyHidden = false

            for _, Item in next, Items do
                if Item.Pill.Visible then
                    AnyHidden = true
                    break
                end
            end

            TrayHint.Visible = not AnyHidden
        end

        -- bars turn to fit the side they are on
        local function Orient(Item, Side)
            if Item.Kind ~= "Bar" then return end

            local Value = Item.Value

            if Side == "Left" or Side == "Right" then
                Item.Root.Size = UDim2.new(0, 3, 1, 0)
                Item.Fill.AnchorPoint = Vector2.new(0, 1)
                Item.Fill.Position = UDim2.new(0, 0, 1, 0)
                Item.Fill.Size = UDim2.new(1, 0, Value, 0)
                Item.Region.AnchorPoint = Vector2.new(0.5, 0)
                Item.Region.Position = UDim2.new(0.5, 0, 0, 0)
                Item.Region.Size = UDim2.new(0, 14, 1, 0)
            else
                Item.Root.Size = UDim2.new(1, 0, 0, 3)
                Item.Fill.AnchorPoint = Vector2.new(0, 0)
                Item.Fill.Position = UDim2.new(0, 0, 0, 0)
                Item.Fill.Size = UDim2.new(Value, 0, 1, 0)
                Item.Region.AnchorPoint = Vector2.new(0, 0.5)
                Item.Region.Position = UDim2.new(0, 0, 0.5, 0)
                Item.Region.Size = UDim2.new(1, 0, 0, 14)
            end
        end

        local function Place(Name, Side, SkipCallback)
            local Item = Items[Name]
            if not Item then return end

            Side = Legacy[Side] or Side
            if Side and not Sides[Side] then Side = nil end

            if Side then
                -- the lower a piece is in Features, the closer it sits to the box
                local Index = Order[Name] or 99
                Item.Root.LayoutOrder = (Side == "Top" or Side == "Left") and -Index or Index

                Item.Root.Parent = Stacks[Side]
                Item.Root.Visible = true
                Orient(Item, Side)
                Item.Pill.Visible = false
            else
                Item.Root.Visible = false
                Item.Pill.Visible = true
            end

            RefreshHint()

            local Moved = Panel.Value[Name] ~= Side
            Panel.Value[Name] = Side

            if Moved and not SkipCallback then
                Fire()
            end
        end

        --// One drag controller for the whole panel \\--
        local Drag = { Name = nil, Pressed = false, Moving = false, FromTray = false, X = 0, Y = 0 }
        local Hovered = nil

        local function Highlight(Side)
            if Hovered == Side then return end

            if Hovered and Bands[Hovered] then
                Library:Animate(Bands[Hovered], { BackgroundTransparency = 1 })
            end

            Hovered = Side

            if Hovered and Bands[Hovered] then
                Library:Animate(Bands[Hovered], { BackgroundTransparency = 0.55 })
            end
        end

        -- Anywhere in the preview maps to a side: split by the box's diagonals.
        local function SideUnderMouse()
            if not Library:MouseIsOverFrame(Preview) then return nil end

            local Position, Size = RigBox.AbsolutePosition, RigBox.AbsoluteSize
            local DX = (Mouse.X - (Position.X + Size.X / 2)) / math.max(Size.X / 2, 1)
            local DY = (Mouse.Y - (Position.Y + Size.Y / 2)) / math.max(Size.Y / 2, 1)

            if math.abs(DX) > math.abs(DY) then
                return DX < 0 and "Left" or "Right"
            end

            return DY < 0 and "Top" or "Bottom"
        end

        local function Press(Name, FromTray)
            if Drag.Pressed then return end

            Drag.Name, Drag.Pressed, Drag.Moving, Drag.FromTray = Name, true, false, FromTray
            Drag.Target = nil
            Drag.X, Drag.Y = Mouse.X, Mouse.Y
        end

        local function Release()
            Drag.Name, Drag.Pressed, Drag.Moving = nil, false, false
            Ghost.Visible = false
            Highlight(nil)
        end

        local Turn = { Pressed = false, X = 0, LastClick = 0 }

        -- one move and one release handler for both dragging pieces and turning
        Library:GiveSignal(InputService.InputChanged:Connect(function(Input)
            if Turn.Pressed and Input.UserInputType == Enum.UserInputType.MouseMovement then
                local Delta = Mouse.X - Turn.X
                Turn.X = Mouse.X

                if Delta ~= 0 then
                    Yaw = (Yaw - math.rad(Delta * 0.9)) % (math.pi * 2)
                    Layout()
                end

                return
            end

            if not Drag.Pressed then return end
            if Input.UserInputType ~= Enum.UserInputType.MouseMovement
                and Input.UserInputType ~= Enum.UserInputType.Touch then return end

            local Item = Items[Drag.Name]
            if not Item then return Release() end

            if not Drag.Moving then
                -- a click is not a drag
                if math.abs(Mouse.X - Drag.X) < 4 and math.abs(Mouse.Y - Drag.Y) < 4 then
                    return
                end

                Drag.Moving = true
                GhostLabel.Text = Drag.Name
                Ghost.Visible = true

                -- lift it out so the stack shows the gap it leaves
                if Drag.FromTray then
                    Item.Pill.Visible = false
                else
                    Item.Root.Visible = false
                end
            end

            Ghost.Position = UDim2.new(
                0, Mouse.X - DragLayer.AbsolutePosition.X,
                0, Mouse.Y - DragLayer.AbsolutePosition.Y
            )

            -- only touch the ghost when the target side changes, not every frame
            local Target = SideUnderMouse() or false
            if Target ~= Drag.Target then
                Drag.Target = Target
                Highlight(Target or nil)
                GhostLabel.Text = Drag.Name .. "  ·  " .. (Target and string.lower(Target) or "hide")
                Library:Animate(Ghost, { BackgroundTransparency = Target and 0 or 0.35 })
            end
        end))

        Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 then
                Turn.Pressed = false
            end

            if not Drag.Pressed then return end
            if Input.UserInputType ~= Enum.UserInputType.MouseButton1
                and Input.UserInputType ~= Enum.UserInputType.Touch then return end

            local Name, Moving, FromTray = Drag.Name, Drag.Moving, Drag.FromTray

            if Moving then
                local Side = SideUnderMouse()
                Release()
                Place(Name, Side)
            else
                Release()

                -- clicking a hidden piece brings it back on its usual side
                if FromTray then
                    Place(Name, Info.DefaultSides[Name] or "Bottom")
                end
            end
        end))

        --// Turning the model: drag empty space, double-click to face front \\--
        Preview.InputBegan:Connect(function(Input)
            if Input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end

            -- a piece under the mouse wins; its own handler runs this frame too
            task.defer(function()
                if Drag.Pressed then return end

                local Now = os.clock()
                if Now - Turn.LastClick < 0.3 then
                    Turn.LastClick = 0
                    Panel:SetRotation(0)
                    Panel:SetZoom(1)
                    return
                end

                Turn.LastClick = Now
                Turn.Pressed = true
                Turn.X = Mouse.X
            end)
        end)

        -- Scroll over the preview to zoom. The page behind it would scroll too,
        -- so its scrolling frame is paused while the mouse is here.
        local Scroller = nil

        Preview.MouseEnter:Connect(function()
            Scroller = Holder:FindFirstAncestorWhichIsA("ScrollingFrame")
            if Scroller then Scroller.ScrollingEnabled = false end
        end)

        Preview.MouseLeave:Connect(function()
            if Scroller then Scroller.ScrollingEnabled = true end
            Scroller = nil
        end)

        Preview.InputChanged:Connect(function(Input)
            if Input.UserInputType ~= Enum.UserInputType.MouseWheel then return end
            Panel:SetZoom(Zoom + (Input.Position.Z > 0 and 0.1 or -0.1))
        end)

        -- 1 is the default framing; 0.45 to 1.3
        function Panel:SetZoom(Value)
            Zoom = math.clamp(tonumber(Value) or 1, MIN_ZOOM, MAX_ZOOM)
            Panel.Zoom = Zoom
            Layout()
        end

        -- Degrees; 0 faces the camera.
        function Panel:SetRotation(Degrees)
            Yaw = math.rad(tonumber(Degrees) or 0) % (math.pi * 2)
            Layout()
        end

        local function MakeItem(Name)
            local Sample = SampleFor(Name)
            local IsBar = Info.Bars[Name] and typeof(Sample) == "number"

            local Item = { Name = Name, Kind = IsBar and "Bar" or "Text" }

            if IsBar then
                Item.Value = math.clamp(Sample, 0, 1)

                Item.Root = Library:Create("Frame", {
                    BackgroundColor3 = Color3.fromRGB(38, 38, 38),
                    BackgroundTransparency = 0,
                    BorderSizePixel = 0,
                    Size = UDim2.new(0, 3, 1, 0),
                    Visible = false,
                    ZIndex = 12,
                    Parent = Stacks.Left,
                })

                Library:Create("UIStroke", {
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                    Color = Color3.new(0, 0, 0),
                    Thickness = 1,
                    Parent = Item.Root,
                })

                Item.Fill = Library:Create("Frame", {
                    BackgroundColor3 = BarColour(Name, Item.Value),
                    BorderSizePixel = 0,
                    ZIndex = 13,
                    Parent = Item.Root,
                })

                if Name ~= "Health" then
                    Library:AddToRegistry(Item.Fill, {
                        BackgroundColor3 = function() return CustomColours[Name] or Library.AccentColor end;
                    })
                end
            else
                Item.Root = Library:Create("TextLabel", {
                    AutomaticSize = Enum.AutomaticSize.XY,
                    BackgroundTransparency = 1,
                    Font = Library.Font,
                    Size = UDim2.new(0, 0, 0, 0),
                    Text = tostring(Sample),
                    TextColor3 = Color3.new(1, 1, 1),
                    TextSize = TextSize,
                    TextStrokeColor3 = Color3.new(0, 0, 0),
                    TextStrokeTransparency = 0,
                    Visible = false,
                    ZIndex = 12,
                    Parent = Stacks.Bottom,
                })

                Library:AddToRegistry(Item.Root, { Font = "Font"; })
            end

            Item.Region = Library:Create("TextButton", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = "",
                ZIndex = 14,
                Parent = Item.Root,
            })

            -- light the piece up under the mouse so it reads as grabbable
            local Edge = Item.Kind == "Bar" and Item.Root:FindFirstChildOfClass("UIStroke") or nil

            Item.Region.MouseEnter:Connect(function()
                if Drag.Pressed then return end
                if Edge then
                    Edge.Color = Library.AccentColor
                else
                    Item.Root.TextStrokeColor3 = Library.AccentColor
                    Item.Root.TextStrokeTransparency = 0.2
                end
            end)

            Item.Region.MouseLeave:Connect(function()
                if Edge then
                    Edge.Color = Color3.new(0, 0, 0)
                else
                    Item.Root.TextStrokeColor3 = Color3.new(0, 0, 0)
                    Item.Root.TextStrokeTransparency = 0
                end
            end)

            Item.Region.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton2 then
                    Place(Name, nil)
                    return
                end

                if Input.UserInputType == Enum.UserInputType.MouseButton1
                    or Input.UserInputType == Enum.UserInputType.Touch then
                    Press(Name, false)
                end
            end)

            --// Pill in the tray \\--
            Item.Pill = Library:Create("Frame", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundColor3 = Library.MainColor,
                BorderSizePixel = 0,
                LayoutOrder = Order[Name] or 99,
                Size = UDim2.new(0, 0, 0, 19),
                ZIndex = 9,
                Parent = Tray,
            })

            Library:AddToRegistry(Item.Pill, { BackgroundColor3 = "MainColor"; })
            local PillStroke = Library:RegisterStroke(Item.Pill, "OutlineColor")
            Library:RegisterCorner(Item.Pill, 0.6)

            Library:Create("UIPadding", {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 8),
                Parent = Item.Pill,
            })

            local PillLabel = Library:Create("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                Font = Library.Font,
                Size = UDim2.new(0, 0, 1, 0),
                Text = "+ " .. Name,
                TextColor3 = Library.FontColor,
                TextSize = 13,
                ZIndex = 10,
                Parent = Item.Pill,
            })

            Library:AddToRegistry(PillLabel, { TextColor3 = "FontColor"; Font = "Font"; })

            local PillRegion = Library:Create("TextButton", {
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = "",
                ZIndex = 11,
                Parent = Item.Pill,
            })

            PillRegion.MouseEnter:Connect(function()
                Library:Animate(PillStroke, { Color = Library.AccentColor })
                Library:Animate(PillLabel, { TextColor3 = Library.AccentColor })
            end)

            PillRegion.MouseLeave:Connect(function()
                Library:Animate(PillStroke, { Color = Library.OutlineColor })
                Library:Animate(PillLabel, { TextColor3 = Library.FontColor })
            end)

            PillRegion.InputBegan:Connect(function(Input)
                if Input.UserInputType == Enum.UserInputType.MouseButton1
                    or Input.UserInputType == Enum.UserInputType.Touch then
                    Press(Name, true)
                end
            end)

            Items[Name] = Item
            return Item
        end

        for _, Name in next, Panel.Features do
            MakeItem(Name)
        end

        --// API \\--
        function Panel:SetValue(NewValue, SkipCallback)
            NewValue = typeof(NewValue) == "table" and NewValue or {}

            for Name in next, Items do
                Place(Name, NewValue[Name], true)
            end

            if not SkipCallback then
                Fire()
            end
        end

        function Panel:GetLayout()
            local Copy = {}

            for Name, Side in next, Panel.Value do
                Copy[Name] = Side
            end

            return Copy
        end

        -- Change what a piece shows: text for labels, 0 to 1 for bars.
        function Panel:SetSample(Name, Sample)
            local Item = Items[Name]
            if not Item then return end

            if Item.Kind == "Bar" then
                Item.Value = math.clamp(tonumber(Sample) or 0, 0, 1)

                if Name == "Health" then
                    Item.Fill.BackgroundColor3 = BarColour(Name, Item.Value)
                end

                Orient(Item, Panel.Value[Name] or "Left")
            else
                Item.Root.Text = tostring(Sample)
            end
        end

        -- Key is "Box", "Tracer", "Skeleton", "Chams", or the name of a piece.
        function Panel:SetColor(Key, Colour)
            if typeof(Colour) ~= "Color3" then return end

            if Key == "Chams" then
                Panel:SetChams(Chams.Enabled, Colour)
                return
            end

            CustomColours[Key] = Colour

            if Key == "Box" then
                BoxStroke.Color = Colour
                RigBox.BackgroundColor3 = Colour

                for _, Piece in next, Corners do
                    Piece.BackgroundColor3 = Colour
                end

                if not CustomColours.Tracer then
                    Tracer.BackgroundColor3 = Colour
                end
            elseif Key == "Tracer" then
                Tracer.BackgroundColor3 = Colour
            elseif Key == "Skeleton" then
                HeadDotStroke.Color = Colour

                for _, Line in next, Lines do
                    Line.BackgroundColor3 = Colour
                end
            else
                local Item = Items[Key]
                if not Item then return end

                if Item.Kind == "Bar" then
                    Item.Fill.BackgroundColor3 = Colour
                else
                    Item.Root.TextColor3 = Colour
                end
            end
        end

        function Panel:SetTextSize(Size)
            TextSize = math.clamp(tonumber(Size) or TextSize, 8, 24)

            for _, Item in next, Items do
                if Item.Kind == "Text" then
                    Item.Root.TextSize = TextSize
                end
            end
        end

        function Panel:OnChanged(Func)
            table.insert(Panel.Callbacks, Func)
            Library:SafeCallback(Func, Panel.Value)
        end

        function Panel:Clear()
            Panel:SetValue({})
        end

        function Panel:SetHeight(Height)
            Panel.Height = math.max(tonumber(Height) or Panel.Height, 200)
            Holder.Size = UDim2.new(1, -4, 0, Panel.Height)
            Groupbox:Resize()
            task.defer(Layout)
        end

        function Panel:SetVisible(Visible)
            Panel.Visible = Visible

            Holder.Visible = Panel.Visible
            if Blank then Blank.Visible = Panel.Visible end

            Groupbox:Resize()
        end

        Panel:SetValue(Info.Default, true)
        Panel:SetBoxStyle(Info.BoxStyle)

        if typeof(Info.BoxColor) == "Color3" then
            Panel:SetColor("Box", Info.BoxColor)
        end

        Panel:SetTracer(Info.Tracer, Info.TracerOrigin)
        Panel:SetEnabled(Info.Enabled)
        Panel:SetBoxFill(Info.BoxFill)
        Panel:SetSkeleton(Info.Skeleton)
        Panel:SetHeadDot(Info.HeadDot)
        Yaw = math.rad(tonumber(Info.Rotation) or 0)
        Zoom = math.clamp(tonumber(Info.Zoom) or 1, MIN_ZOOM, MAX_ZOOM)
        Panel:SetChams(Info.Chams.Enabled, Info.Chams.Color, Info.Chams.Transparency)

        --// What stands in the box \\--
        if typeof(Info.Model) == "Instance" then
            Panel:SetModel(Info.Model)
        elseif Info.UseLocalCharacter then
            Panel:UseCharacter()

            if LocalPlayer then
                Library:GiveSignal(LocalPlayer.CharacterAdded:Connect(function()
                    task.wait(1)
                    Panel:UseCharacter()
                end))

                -- the script usually runs before the character exists
                task.spawn(function()
                    for _ = 1, 20 do
                        local Character = LocalPlayer.Character

                        if Character and Character:FindFirstChildWhichIsA("BasePart") then
                            Panel:UseCharacter()
                            return
                        end

                        task.wait(0.5)
                    end
                end)
            end
        else
            Panel:ClearModel()
        end

        task.defer(Layout)

        Blank = Groupbox:AddBlank(10, Panel.Visible)
        Groupbox:Resize()

        Panel.Holder = Holder
        Panel.Container = Container
        Panel.Index = Idx

        table.insert(Groupbox.Elements, Panel)
        Options[Idx] = Panel

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Panel
    end

    function BaseGroupboxFuncs:AddImage(Idx, Info)
        local Image = {
            Image = Info.Image,
            Color = Info.Color,
            RectOffset = Info.RectOffset,
            RectSize = Info.RectSize,
            Height = if typeof(Info.Height) == "number" and Info.Height > 0 then Info.Height else 200,
            ScaleType = Info.ScaleType,
            Transparency = Info.Transparency,
            BackgroundTransparency = tonumber(Info.BackgroundTransparency) or 0,

            Visible = Info.Visible,
            Type = "Image",
        }

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Image.Visible,
            Parent = Container,
        })

        local Box = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderSizePixel = 1,
            BackgroundTransparency = Image.BackgroundTransparency,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 6,
            Parent = Holder,
        })

        Library:AddToRegistry(Box, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local ImageProperties = {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Image = Image.Image,
            ImageTransparency = Image.Transparency,
            ImageColor3 = Image.Color,
            ImageRectOffset = Image.RectOffset,
            ImageRectSize = Image.RectSize,
            ScaleType = Image.ScaleType,
            ZIndex = 7,
            Parent = Box,
        }

        local Icon = Library:GetCustomIcon(ImageProperties.Image)
        assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

        ImageProperties.Image = Icon.Url
        ImageProperties.ImageRectOffset = Icon.ImageRectOffset
        ImageProperties.ImageRectSize = Icon.ImageRectSize

        local ImageLabel = Library:Create("ImageLabel", ImageProperties)

        function Image:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")
            Image.Height = Height

            Holder.Size = UDim2.new(1, -4, 0, Image.Height)
            Groupbox:Resize()
        end

        function Image:SetImage(NewImage: string)
            assert(typeof(NewImage) == "string", "Image must be a string.")

            local Icon = Library:GetCustomIcon(NewImage)
            assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

            NewImage = Icon.Url
            Image.RectOffset = Icon.ImageRectOffset
            Image.RectSize = Icon.ImageRectSize

            ImageLabel.Image = NewImage
            Image.Image = NewImage
        end

        function Image:SetColor(Color: Color3)
            assert(typeof(Color) == "Color3", "Color must be a Color3 value.")

            ImageLabel.ImageColor3 = Color
            Image.Color = Color
        end

        function Image:SetRectOffset(RectOffset: Vector2)
            assert(typeof(RectOffset) == "Vector2", "RectOffset must be a Vector2 value.")

            ImageLabel.ImageRectOffset = RectOffset
            Image.RectOffset = RectOffset
        end

        function Image:SetRectSize(RectSize: Vector2)
            assert(typeof(RectSize) == "Vector2", "RectSize must be a Vector2 value.")

            ImageLabel.ImageRectSize = RectSize
            Image.RectSize = RectSize
        end

        function Image:SetScaleType(ScaleType: Enum.ScaleType)
            assert(
                typeof(ScaleType) == "EnumItem" and ScaleType:IsA("ScaleType"),
                "ScaleType must be a valid Enum.ScaleType."
            )

            ImageLabel.ScaleType = ScaleType
            Image.ScaleType = ScaleType
        end

        function Image:SetTransparency(Transparency: number)
            assert(typeof(Transparency) == "number", "Transparency must be a number between 0 and 1.")
            assert(Transparency >= 0 and Transparency <= 1, "Transparency must be between 0 and 1.")

            ImageLabel.ImageTransparency = Transparency
            Image.Transparency = Transparency
        end

        function Image:SetVisible(Visible: boolean)
            Image.Visible = Visible

            Holder.Visible = Image.Visible
            if Blank then Blank.Visible = Image.Visible end

            Groupbox:Resize()
        end

        Image:SetHeight(Image.Height)

        Blank = Groupbox:AddBlank(10, Image.Visible)
        Groupbox:Resize()

        Image.Holder = Holder
        Image.Container = Container

        table.insert(Groupbox.Elements, Image)
        Options[Idx] = Image

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Image
    end

    function BaseGroupboxFuncs:AddVideo(Idx, Info)
        Info = Library:Validate(Info, Templates.Video)

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        local Video = {
            Video = Info.Video,
            Looped = Info.Looped,
            Playing = Info.Playing,
            Volume = Info.Volume,
            Height = Info.Height,
            Visible = Info.Visible,

            Type = "Video",
        }

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Video.Visible,
            Parent = Container,
        })

        local Box = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.OutlineColor,
            BorderSizePixel = 1,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 6,
            Parent = Holder,
        })

        Library:AddToRegistry(Box, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        })

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 3),
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 4),
            Parent = Box,
        })

        local VideoFrameInstance = Library:Create("VideoFrame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Video = Video.Video,
            Looped = Video.Looped,
            Volume = Video.Volume,
            ZIndex = 7,
            Parent = Box,
        })

        VideoFrameInstance.Playing = Video.Playing

        function Video:SetHeight(Height: number)
            assert(Height > 0, "Height must be greater than 0.")

            Video.Height = Height
            Holder.Size = UDim2.new(1, -4, 0, Height)
            Groupbox:Resize()
        end

        function Video:SetVideo(NewVideo: string)
            assert(typeof(NewVideo) == "string", "Video must be a string.")

            VideoFrameInstance.Video = NewVideo
            Video.Video = NewVideo
        end

        function Video:SetLooped(Looped: boolean)
            assert(typeof(Looped) == "boolean", "Looped must be a boolean.")

            VideoFrameInstance.Looped = Looped
            Video.Looped = Looped
        end

        function Video:SetVolume(Volume: number)
            assert(typeof(Volume) == "number", "Volume must be a number between 0 and 10.")

            VideoFrameInstance.Volume = Volume
            Video.Volume = Volume
        end

        function Video:SetPlaying(Playing: boolean)
            assert(typeof(Playing) == "boolean", "Playing must be a boolean.")

            VideoFrameInstance.Playing = Playing
            Video.Playing = Playing
        end

        function Video:Play()
            VideoFrameInstance.Playing = true
            Video.Playing = true
        end

        function Video:Pause()
            VideoFrameInstance.Playing = false
            Video.Playing = false
        end

        function Video:SetVisible(Visible: boolean)
            Video.Visible = Visible

            Holder.Visible = Video.Visible
            if Blank then Blank.Visible = Video.Visible end

            Groupbox:Resize()
        end

        Video:SetHeight(Video.Height)

        Blank = Groupbox:AddBlank(10, Video.Visible)
        Groupbox:Resize()

        Video.Holder = Holder
        Video.Container = Container
        Video.VideoFrame = VideoFrameInstance

        table.insert(Groupbox.Elements, Video)
        Options[Idx] = Video

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Video
    end

    function BaseGroupboxFuncs:AddUIPassthrough(Idx, Info)
        Info = Library:Validate(Info, Templates.UIPassthrough)

        local Blank = nil
        local Groupbox = self
        local Container = Groupbox.Container

        assert(Info.Instance, "Instance must be provided.")
        assert(
            typeof(Info.Instance) == "Instance" and Info.Instance:IsA("GuiBase2d"),
            "Instance must inherit from GuiBase2d."
        )
        assert(typeof(Info.Height) == "number" and Info.Height > 0, "Height must be a number greater than 0.")

        local Passthrough = {
            Instance = Info.Instance,
            Height = Info.Height,
            Visible = Info.Visible,

            Type = "UIPassthrough",
        }

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -4, 0, Info.Height),
            Visible = Passthrough.Visible,
            Parent = Container,
        })

        Passthrough.Instance.Parent = Holder
        pcall(function() Passthrough.Instance.ZIndex = 7 end)

        function Passthrough:SetHeight(Height: number)
            assert(typeof(Height) == "number" and Height > 0, "Height must be a number greater than 0.")

            Passthrough.Height = Height
            Holder.Size = UDim2.new(1, -4, 0, Height)
            Groupbox:Resize()
        end

        function Passthrough:SetInstance(Instance: Instance)
            assert(Instance, "Instance must be provided.")
            assert(
                typeof(Instance) == "Instance" and Instance:IsA("GuiBase2d"),
                "Instance must inherit from GuiBase2d."
            )

            if Passthrough.Instance then
                Passthrough.Instance.Parent = nil
            end

            Passthrough.Instance = Instance
            Passthrough.Instance.Parent = Holder
            pcall(function() Passthrough.Instance.ZIndex = 7 end)
        end

        function Passthrough:SetVisible(Visible: boolean)
            Passthrough.Visible = Visible

            Holder.Visible = Passthrough.Visible
            if Blank then Blank.Visible = Passthrough.Visible end

            Groupbox:Resize()
        end

        Passthrough:SetHeight(Passthrough.Height)

        Blank = Groupbox:AddBlank(10, Passthrough.Visible)
        Groupbox:Resize()

        Passthrough.Holder = Holder
        Passthrough.Container = Container

        table.insert(Groupbox.Elements, Passthrough)
        Options[Idx] = Passthrough

        Library:UpdateDependencyBoxes()
        Library:UpdateDependencyGroupboxes()

        return Passthrough
    end

    function BaseGroupboxFuncs:AddDependencyBox()
        local Depbox = {
            Elements = {};
            Dependencies = {};
            TableType = "DepBox";
        }

        local Groupbox = self
        local Container = Groupbox.Container

        local Holder = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 0, 0);
            Visible = false;
            Parent = Container;
        })

        local Frame = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0);
            Visible = true;
            Parent = Holder;
        })

        local Layout = Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Frame;
        })

        function Depbox:Resize()
            Holder.Size = UDim2.new(1, 0, 0, Layout.AbsoluteContentSize.Y)
            Groupbox:Resize()
        end

        Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
            Depbox:Resize()
        end)

        Holder:GetPropertyChangedSignal("Visible"):Connect(function()
            Depbox:Resize()
        end)

        function Depbox:Update()
            for _, Dependency in next, Depbox.Dependencies do
                local Elem = Dependency[1]
                local Value = Dependency[2]

                -- a function value is a test: { Options.Season, function(V) return V ~= "Off" end }
                local Shown
                if typeof(Value) == "function" then
                    Shown = Value(Elem.Value) and true or false
                elseif Elem.Multi then
                    Shown = table.find(Elem:GetActiveValues(), Value) ~= nil
                else
                    Shown = Elem.Value == Value
                end

                if not Shown then
                    Holder.Visible = false
                    Depbox:Resize()
                    return
                end
            end

            Holder.Visible = true
            Depbox:Resize()
        end

        function Depbox:SetupDependencies(Dependencies)
            for _, Dependency in next, Dependencies do
                assert(typeof(Dependency) == "table", "SetupDependencies: Dependency is not of type `table`.")
                assert(Dependency[1], "SetupDependencies: Dependency is missing element argument.")
                assert(Dependency[2] ~= nil, "SetupDependencies: Dependency is missing value argument.")
            end

            Depbox.Dependencies = Dependencies
            Depbox:Update()
        end

        Depbox.Container = Frame

        setmetatable(Depbox, BaseGroupbox)

        table.insert(Groupbox.Elements, Depbox)
        table.insert(Library.DependencyBoxes, Depbox)

        return Depbox
    end

    function BaseGroupboxFuncs:AddDependencyGroupbox()
        local ParentGroupbox = self
        local Tab = ParentGroupbox.Tab

        local DepGroupbox = {
            Elements = {};
            Dependencies = {};
            TableType = "DepGroupbox";
        }

        local BoxOuter = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 0, 507 + 2);
            ZIndex = 2;
            Parent = ParentGroupbox.Side == 1 and Tab.LeftSideFrame or Tab.RightSideFrame;
        })

        Library:AddToRegistry(BoxOuter, {
            BackgroundColor3 = "BackgroundColor";
            BorderColor3 = "OutlineColor";
        })

        Library:RegisterTransparency(BoxOuter)

        Library:RegisterCorner(BoxOuter)
        Library:RegisterStroke(BoxOuter, "OutlineColor")

        local BoxInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Color3.new(0, 0, 0);
            -- BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, -2, 1, -2);
            Position = UDim2.new(0, 1, 0, 1);
            ZIndex = 4;
            Parent = BoxOuter;
        })

        Library:AddToRegistry(BoxInner, {
            BackgroundColor3 = "BackgroundColor";
        })

        Library:RegisterTransparency(BoxInner)

        BoxInner.BorderSizePixel = 0
        Library:RegisterCorner(BoxInner)

        local Highlight = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(1, 0, 0, 2);
            ZIndex = 5;
            Parent = BoxInner;
        })

        Library:AddToRegistry(Highlight, {
            BackgroundColor3 = "AccentColor";
        })

        Library:RegisterCorner(Highlight, 0.4)


        local Container = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 4, 0, 10);
            Size = UDim2.new(1, -4, 1, -10);
            ZIndex = 1;
            Parent = BoxInner;
        })

        Library:Create("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            Parent = Container;
        })

        function DepGroupbox:Resize()
            local Size = 0

            for _, Element in next, DepGroupbox.Container:GetChildren() do
                if (not Element:IsA("UIListLayout")) and Element.Visible then
                    Size = Size + Element.Size.Y.Offset
                end
            end

            BoxOuter.Size = UDim2.new(1, 0, 0, (10 * DPIScale + Size) + 2 + 2)
        end

        function DepGroupbox:Update()
            for _, Dependency in next, DepGroupbox.Dependencies do
                local Elem = Dependency[1]
                local Value = Dependency[2]

                if if Elem.Multi then not table.find(Elem:GetActiveValues(), Value) else Elem.Value ~= Value then
                    BoxOuter.Visible = false
                    DepGroupbox:Resize()
                    return
                end
            end

            BoxOuter.Visible = true
            DepGroupbox:Resize()
        end

        function DepGroupbox:SetupDependencies(Dependencies)
            for _, Dependency in pairs(Dependencies) do
                assert(typeof(Dependency) == "table", "Dependency should be a table.")
                assert(Dependency[1] ~= nil, "Dependency is missing element.")
                assert(Dependency[2] ~= nil, "Dependency is missing expected value.")
            end

            DepGroupbox.Dependencies = Dependencies
            DepGroupbox:Update()
        end

        DepGroupbox.Container = Container
        setmetatable(DepGroupbox, BaseGroupbox)

        DepGroupbox:Resize()

        table.insert(Tab.DependencyGroupboxes, DepGroupbox)
        table.insert(Library.DependencyGroupboxes, DepGroupbox)

        return DepGroupbox
    end

    BaseGroupbox.__index = BaseGroupboxFuncs
    BaseGroupbox.__namecall = function(Table, Key, ...)
        return BaseGroupboxFuncs[Key](...)
    end
end

--// Keybinds UI \\--
do
    local KeybindOuter = Library:Create("Frame", {
        AnchorPoint = Vector2.new(0, 0.5);
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(0, 10, 0.5, 0);
        Size = UDim2.new(0, 210, 0, 20);
        Visible = false;
        ZIndex = 100;
        Parent = ScreenGui;
    })

    local KeybindInner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 101;
        Parent = KeybindOuter;
    })

    Library:AddToRegistry(KeybindInner, {
        BackgroundColor3 = "MainColor";
        BorderColor3 = "OutlineColor";
    }, true)

    Library:RegisterStroke(KeybindInner, "OutlineColor")
    Library:RegisterCorner(KeybindInner, 0.8)
    Library:RegisterCorner(KeybindOuter, 0.8)

    local ColorFrame = Library:Create("Frame", {
        BackgroundColor3 = Library.AccentColor;
        BorderSizePixel = 0;
        Size = UDim2.new(1, 0, 0, 2);
        ZIndex = 102;
        Parent = KeybindInner;
    })

    Library:AddToRegistry(ColorFrame, {
        BackgroundColor3 = "AccentColor";
    }, true)

    local _KeybindLabel = Library:CreateLabel({
        Size = UDim2.new(1, 0, 0, 20);
        Position = UDim2.fromOffset(5, 2),
        TextXAlignment = Enum.TextXAlignment.Left,

        Text = "Keybinds";
        ZIndex = 104;
        Parent = KeybindInner;
    })
    Library:MakeDraggable(KeybindOuter)

    local KeybindContainer = Library:Create("Frame", {
        BackgroundTransparency = 1;
        Size = UDim2.new(1, 0, 1, -20);
        Position = UDim2.new(0, 0, 0, 20);
        ZIndex = 1;
        Parent = KeybindInner;
    })

    Library:Create("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = KeybindContainer;
    })

    Library:Create("UIPadding", {
        PaddingLeft = UDim.new(0, 5),
        Parent = KeybindContainer,
    })

    Library.KeybindFrame = KeybindOuter
    Library.KeybindContainer = KeybindContainer
    Library:MakeDraggable(KeybindOuter)
end

--// Watermark \\--
do
    -- top right: the top left is under Roblox's own buttons
    local WatermarkOuter = Library:Create("Frame", {
        AnchorPoint = Vector2.new(1, 0);
        BorderColor3 = Color3.new(0, 0, 0);
        Position = UDim2.new(1, -12, 0, -25);
        Size = UDim2.new(0, 213, 0, 20);
        ZIndex = 200;
        Visible = false;
        Parent = ScreenGui;
    })

    local WatermarkInner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.AccentColor;
        BorderMode = Enum.BorderMode.Inset;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 201;
        Parent = WatermarkOuter;
    })

    Library:AddToRegistry(WatermarkInner, {
        BorderColor3 = "AccentColor";
    })

    Library:RegisterStroke(WatermarkInner, "AccentColor")
    Library:RegisterCorner(WatermarkInner, 0.8)
    Library:RegisterCorner(WatermarkOuter, 0.8)

    local InnerFrame = Library:Create("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1);
        BorderSizePixel = 0;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 202;
        Parent = WatermarkInner;
    })

    Library:RegisterCorner(InnerFrame, 0.8)

    local Gradient = Library:Create("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
            ColorSequenceKeypoint.new(1, Library.MainColor),
        });
        Rotation = -90;
        Parent = InnerFrame;
    })

    Library:AddToRegistry(Gradient, {
        Color = function()
            return ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            })
        end
    })

    local WatermarkLabel = Library:CreateLabel({
        Position = UDim2.new(0, 5, 0, 0);
        Size = UDim2.new(1, -4, 1, 0);
        TextSize = 14;
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 203;
        Parent = InnerFrame;
    })

    Library.Watermark = WatermarkOuter
    Library.WatermarkText = WatermarkLabel
    Library:MakeDraggable(Library.Watermark)

    function Library:SetWatermarkVisibility(Bool)
        Library.Watermark.Visible = Bool
    end

    -- updates the text without touching visibility
    local function UpdateWatermarkText(Text)
        local X, Y = Library:GetTextBounds(Text, Library.Font, 14)
        Library.Watermark.Size = UDim2.new(0, X + 15, 0, (Y * 1.5) + 3)
        Library.WatermarkText.Text = Text
    end

    function Library:SetWatermark(Text)
        UpdateWatermarkText(Text)
        Library:SetWatermarkVisibility(true)
    end

    --// Auto updating watermark \\--
    local WatermarkConnection
    local FrameCounter, FrameTimer, FPS = 0, tick(), 60

    local function GetPing()
        local Ok, Value = pcall(function()
            local Stats = cloneref(game:GetService("Stats"))
            return math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
        end)

        return Ok and Value or 0
    end

    -- Text accepts {title} {fps} {ping} {time} {date} {user} {displayname} {place}
    function Library:EnableWatermark(Info)
        Info = Library:Validate(Info or {}, {
            Text = "{title} | {fps} fps | {ping} ms | {time}",
            Title = "Watermark",
            Interval = 1,
        })

        Library:DisableWatermark()

        FrameTimer, FrameCounter = tick(), 0
        local LastUpdate = 0

        local function Build()
            local Text = Info.Text

            Text = Text:gsub("{title}", Info.Title)
            Text = Text:gsub("{fps}", tostring(FPS))
            Text = Text:gsub("{ping}", tostring(GetPing()))
            Text = Text:gsub("{time}", os.date("%H:%M:%S"))
            Text = Text:gsub("{date}", os.date("%d/%m/%Y"))
            Text = Text:gsub("{user}", LocalPlayer and LocalPlayer.Name or "")
            Text = Text:gsub("{displayname}", LocalPlayer and LocalPlayer.DisplayName or "")
            Text = Text:gsub("{place}", tostring(game.PlaceId))

            return Text
        end

        Library:SetWatermark(Build())

        WatermarkConnection = RunService.RenderStepped:Connect(function()
            if Library.Unloaded then return end

            FrameCounter = FrameCounter + 1
            local Now = tick()

            if Now - FrameTimer >= 1 then
                FPS = FrameCounter
                FrameTimer = Now
                FrameCounter = 0
            end

            if Now - LastUpdate < Info.Interval then return end
            LastUpdate = Now

            -- text only: whether the watermark is shown is the user's call
            UpdateWatermarkText(Build())
        end)

        Library:GiveSignal(WatermarkConnection)
    end

    function Library:DisableWatermark()
        if WatermarkConnection then
            WatermarkConnection:Disconnect()
            WatermarkConnection = nil
        end

        Library:SetWatermarkVisibility(false)
    end
end

--// Quick bar: Watermark / Menu / Keybinds \\--
do
    local ButtonPadding = 4
    local Entries = {}

    local QuickOuter = Library:Create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0);
        BackgroundColor3 = Color3.new(0, 0, 0);
        BorderSizePixel = 0;
        Position = UDim2.new(0.5, 0, 0, -25);
        Size = UDim2.new(0, 220, 0, 22);
        ZIndex = 200;
        Visible = false;
        Parent = ScreenGui;
    })

    local QuickInner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderSizePixel = 0;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 201;
        Parent = QuickOuter;
    })

    Library:AddToRegistry(QuickInner, { BackgroundColor3 = "MainColor"; })
    Library:RegisterStroke(QuickInner, "AccentColor")
    Library:RegisterCorner(QuickInner, 0.8)
    Library:RegisterCorner(QuickOuter, 0.8)

    local Holder = Library:Create("Frame", {
        BackgroundTransparency = 1;
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 202;
        Parent = QuickInner;
    })

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, ButtonPadding);
        FillDirection = Enum.FillDirection.Horizontal;
        HorizontalAlignment = Enum.HorizontalAlignment.Center;
        VerticalAlignment = Enum.VerticalAlignment.Center;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = Holder;
    })

    local function Measure()
        local Total = 0

        for _, Entry in next, Entries do
            Entry.Width = Library:GetTextBounds(Entry.Name, Library.Font, 14) + 18 + (Entry.Icon and 18 or 0)
            Entry.Button.Size = UDim2.new(0, Entry.Width, 1, -4)
            Total = Total + Entry.Width
        end

        Total = Total + ButtonPadding * math.max(#Entries - 1, 0) + 10
        QuickOuter.Size = UDim2.new(0, Total, 0, 22)
    end

    local function Refresh()
        for _, Entry in next, Entries do
            local On = false
            pcall(function() On = Entry.Get() and true or false end)

            local Key = (On or Entry.Hovering) and "AccentColor" or "FontColor"

            Library:Animate(Entry.Label, { TextColor3 = Library[Key] })

            if Library.RegistryMap[Entry.Label] then
                Library.RegistryMap[Entry.Label].Properties.TextColor3 = Key
            end

            if Entry.Icon then
                Library:Animate(Entry.Icon, { ImageColor3 = Library[Key] })
                Library.RegistryMap[Entry.Icon].Properties.ImageColor3 = Key
            end
        end
    end

    local function AddButton(Name, Get, Toggle, Icon)
        local Entry = { Name = Name, Get = Get, Hovering = false }

        Entry.Button = Library:Create("Frame", {
            BackgroundTransparency = 1;
            Size = UDim2.new(0, 60, 1, -4);
            LayoutOrder = #Entries + 1;
            ZIndex = 203;
            Parent = Holder;
        })

        local IconSpace = Icon and 18 or 0

        Entry.Label = Library:CreateLabel({
            BackgroundTransparency = 1;
            Position = UDim2.new(0, IconSpace, 0, 0);
            Size = UDim2.new(1, -IconSpace, 1, 0);
            TextSize = 14;
            Text = Name;
            TextXAlignment = Enum.TextXAlignment.Center;
            ZIndex = 204;
            Parent = Entry.Button;
        })

        if Icon then
            Entry.Icon = Library:CreateIcon(Icon, {
                AnchorPoint = Vector2.new(0, 0.5);
                Position = UDim2.new(0, 9, 0.5, 0);
                Size = UDim2.fromOffset(13, 13);
                ZIndex = 204;
                Parent = Entry.Button;
            })
        end

        local Region = Library:Create("TextButton", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0);
            Text = "";
            ZIndex = 205;
            Parent = Entry.Button;
        })

        Entry.Button.MouseEnter:Connect(function() Entry.Hovering = true  Refresh() end)
        Entry.Button.MouseLeave:Connect(function() Entry.Hovering = false Refresh() end)

        Region.MouseButton1Click:Connect(function()
            Library:SafeCallback(Toggle)
            Refresh()
        end)

        table.insert(Entries, Entry)
        table.insert(Library.DragBlockers, Entry.Button)

        return Entry
    end

    AddButton("Watermark",
        function() return Library.Watermark.Visible end,
        function() Library:SetWatermarkVisibility(not Library.Watermark.Visible) end, "tag")

    AddButton("Menu",
        function() return Library.Toggled end,
        function() if Library.Toggle then Library:Toggle() end end, "window")

    AddButton("Keybinds",
        function() return Library.KeybindFrame.Visible end,
        function() Library.KeybindFrame.Visible = not Library.KeybindFrame.Visible end, "keyboard")

    Measure()
    Refresh()

    table.insert(Library.FontCallbacks, Measure)
    Library:MakeDraggable(QuickOuter)

    -- keep the labels in step when something is toggled elsewhere
    Library:GiveSignal(Library.Watermark:GetPropertyChangedSignal("Visible"):Connect(Refresh))
    Library:GiveSignal(Library.KeybindFrame:GetPropertyChangedSignal("Visible"):Connect(Refresh))

    Library.QuickBar = QuickOuter
    Library.RefreshQuickBar = Refresh

    -- extra buttons, e.g. the skin changer panel
    function Library.AddQuickBarButton(Name, Get, Toggle, Icon)
        local Entry = AddButton(Name, Get, Toggle, Icon)
        Measure()
        Refresh()
        return Entry
    end

    function Library:SetQuickBarVisibility(Bool)
        QuickOuter.Visible = Bool and true or false
        Refresh()
    end
end

--// Skin changer \\--
-- One changer holds the data and what is equipped. It can be shown inside a
-- tab, as its own panel opened from the quick bar, or both; every view
-- shares the same equipped state.
do
    local DefaultRarities = {
        { Name = "Common",    Color = Color3.fromRGB(176, 195, 217) },
        { Name = "Uncommon",  Color = Color3.fromRGB(94, 152, 217) },
        { Name = "Rare",      Color = Color3.fromRGB(75, 105, 255) },
        { Name = "Epic",      Color = Color3.fromRGB(136, 71, 255) },
        { Name = "Legendary", Color = Color3.fromRGB(211, 44, 230) },
        { Name = "Mythic",    Color = Color3.fromRGB(235, 75, 75) },
        { Name = "Exotic",    Color = Color3.fromRGB(228, 174, 57) },
    }

    local function WearName(Wear)
        if Wear < 0.07 then return "Factory New" end
        if Wear < 0.15 then return "Minimal Wear" end
        if Wear < 0.38 then return "Field-Tested" end
        if Wear < 0.45 then return "Well-Worn" end
        return "Battle-Scarred"
    end

    local function AssetString(Value)
        if typeof(Value) == "number" then return "rbxassetid://" .. Value end
        if typeof(Value) == "string" and Value ~= "" then
            if Value:match("^%d+$") then return "rbxassetid://" .. Value end
            return Value
        end
        return nil
    end

    local function IsShown(Gui)
        while Gui and Gui ~= ScreenGui do
            if Gui:IsA("GuiObject") and not Gui.Visible then return false end
            Gui = Gui.Parent
        end
        return Gui == ScreenGui
    end

    -- plain text, themed, no outline (the library's labels carry a stroke)
    local function Text(Props)
        local Label = Library:Create("TextLabel", {
            BackgroundTransparency = 1;
            Font = Library.Font;
            TextColor3 = Library.FontColor;
            TextSize = 13;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextTruncate = Enum.TextTruncate.AtEnd;
        })

        Library:AddToRegistry(Label, { TextColor3 = "FontColor"; Font = "Font"; })
        return Library:Create(Label, Props)
    end

    local function Box(Props, Stroke, Corner)
        local Frame = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderSizePixel = 0;
        })

        Library:AddToRegistry(Frame, { BackgroundColor3 = "MainColor"; })
        Library:Create(Frame, Props)

        local StrokeInst = nil
        if Stroke ~= false then StrokeInst = Library:RegisterStroke(Frame, Stroke or "OutlineColor") end
        Library:RegisterCorner(Frame, Corner or 0.6)

        return Frame, StrokeInst
    end

    --// Clone something into a viewport safely \\--
    local function ClonePreview(Source)
        if typeof(Source) ~= "Instance" then return nil end

        local Ok, Copy = pcall(function()
            local Archivable = Source.Archivable
            Source.Archivable = true
            local Clone = Source:Clone()
            Source.Archivable = Archivable
            return Clone
        end)

        if not Ok or not Copy then return nil end

        -- parts, tools and accessories get wrapped so GetBoundingBox works
        if not Copy:IsA("Model") then
            local Wrap = Instance.new("Model")
            Copy.Parent = Wrap
            if Copy:IsA("BasePart") then Wrap.PrimaryPart = Copy end
            Copy = Wrap
        end

        for _, Child in next, Copy:GetDescendants() do
            if Child:IsA("BaseScript") or Child:IsA("Sound") or Child:IsA("ParticleEmitter")
                or Child:IsA("Beam") or Child:IsA("Trail") or Child:IsA("BillboardGui") or Child:IsA("Light") then
                pcall(function() Child:Destroy() end)
            elseif Child:IsA("BasePart") then
                Child.Anchored = true
                Child.CanCollide = false
                Child.CastShadow = false
            end
        end

        return Copy
    end

    -- An image or a 3D model filling a frame. The model's bounds are read once
    -- when it is set, so turning it every frame is just a camera move.
    local function MakeDisplay(Parent, Z, FOV)
        local Display = { Yaw = 0, Zoom = 1, Base = 90, Model = nil }

        local Image = Library:Create("ImageLabel", {
            BackgroundTransparency = 1;
            Image = "";
            ScaleType = Enum.ScaleType.Fit;
            Size = UDim2.fromScale(1, 1);
            Visible = false;
            ZIndex = Z;
            Parent = Parent;
        })

        local Viewport = Library:Create("ViewportFrame", {
            Ambient = Color3.fromRGB(170, 170, 170);
            BackgroundTransparency = 1;
            LightColor = Color3.new(1, 1, 1);
            LightDirection = Vector3.new(-0.4, -1, -0.6);
            Size = UDim2.fromScale(1, 1);
            Visible = false;
            ZIndex = Z;
            Parent = Parent;
        })

        local Camera = Library:Create("Camera", { FieldOfView = FOV or 30; Parent = Viewport; })
        Viewport.CurrentCamera = Camera

        local Empty = Text({
            AnchorPoint = Vector2.new(0.5, 0.5);
            Position = UDim2.fromScale(0.5, 0.5);
            Size = UDim2.new(1, -8, 0, 14);
            Text = "no preview";
            TextSize = 12;
            TextTransparency = 0.6;
            TextXAlignment = Enum.TextXAlignment.Center;
            Visible = false;
            ZIndex = Z;
            Parent = Parent;
        })

        local BoundsCFrame, Radius = nil, 1

        function Display:Fit()
            if not Display.Model or not BoundsCFrame then return end

            local Area = Viewport.AbsoluteSize
            local Aspect = (Area.X > 0 and Area.Y > 0) and Area.X / Area.Y or 1
            local HalfV = math.rad(Camera.FieldOfView) / 2
            local HalfH = math.atan(math.tan(HalfV) * Aspect)

            local Distance = Radius / math.sin(math.min(HalfV, HalfH)) * 0.68 / Display.Zoom
            local Turn = BoundsCFrame
                * CFrame.Angles(0, math.rad(Display.Base) + Display.Yaw, 0)
                * CFrame.Angles(math.rad(14), 0, 0)

            Camera.CFrame = CFrame.lookAt(BoundsCFrame.Position + Turn.LookVector * Distance, BoundsCFrame.Position)
        end

        -- Source: { Image = id or url, Model = Instance, ViewAngle = degrees }
        function Display:Set(Source)
            if Display.Model then
                Display.Model:Destroy()
                Display.Model = nil
            end

            Display.Yaw, Display.Zoom = 0, 1
            Display.Base = (Source and tonumber(Source.ViewAngle)) or 90
            BoundsCFrame = nil

            local Model = Source and ClonePreview(Source.Model)
            local ImageId = Source and AssetString(Source.Image)

            if Model then
                Model.Parent = Viewport
                Display.Model = Model

                local Ok, CF, Size = pcall(function() return Model:GetBoundingBox() end)
                if Ok and typeof(Size) == "Vector3" then
                    BoundsCFrame, Radius = CF, math.max(Size.Magnitude / 2, 0.1)
                end
            end

            Viewport.Visible = Display.Model ~= nil
            Image.Visible = not Viewport.Visible and ImageId ~= nil
            Image.Image = Image.Visible and ImageId or ""
            Empty.Visible = not Viewport.Visible and not Image.Visible

            Display:Fit()
        end

        function Display:Destroy()
            if Display.Model then Display.Model:Destroy() end
            Image:Destroy()
            Viewport:Destroy()
            Empty:Destroy()
        end

        Viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            Display:Fit()
        end)

        Display.Viewport = Viewport
        return Display
    end

    --// Buttons used by the preview \\--
    local function MakeButton(Parent, Label, Primary, Z, Props, Icon)
        local Frame, Stroke = Box(Props, Primary and "AccentColor" or "OutlineColor", 0.6)
        Frame.ZIndex = Z
        Frame.Parent = Parent

        if Primary then
            Frame.BackgroundColor3 = Library.AccentColor
            Library.RegistryMap[Frame].Properties.BackgroundColor3 = "AccentColor"
        end

        local Caption = Text({
            Size = UDim2.fromScale(1, 1);
            Text = Label;
            TextSize = 13;
            TextXAlignment = Enum.TextXAlignment.Center;
            ZIndex = Z + 1;
            Parent = Frame;
        })

        if Primary then
            local function OnAccent() return Library:GetAccentTextColor() end
            Caption.TextColor3 = OnAccent()
            Library.RegistryMap[Caption].Properties.TextColor3 = OnAccent
        end

        local IconImage = nil

        if Icon then
            -- icon and text centred together
            local Width = Library:GetTextBounds(Label, Library.Font, 13) + 17
            IconImage = Library:CreateIcon(Icon, {
                AnchorPoint = Vector2.new(0, 0.5);
                Position = UDim2.new(0.5, -Width / 2, 0.5, 0);
                Size = UDim2.fromOffset(12, 12);
                ZIndex = Z + 1;
                Parent = Frame;
            })

            Caption.Position = UDim2.fromOffset(17, 0)
            Caption.Size = UDim2.new(1, -17, 1, 0)
        end

        local Region = Library:Create("TextButton", {
            BackgroundTransparency = 1;
            Size = UDim2.fromScale(1, 1);
            Text = "";
            ZIndex = Z + 2;
            Parent = Frame;
        })

        local Button = { Frame = Frame, Label = Caption, Region = Region, Enabled = true }

        function Button:SetEnabled(Enabled, NewText)
            Button.Enabled = Enabled and true or false
            if NewText then Caption.Text = NewText end

            -- a disabled primary turns into an outline with normal text, so
            -- "Equipped" reads clearly instead of grey on grey
            Library:Animate(Frame, { BackgroundTransparency = Button.Enabled and 0 or (Primary and 1 or 0.3) })
            Library:Animate(Caption, { TextTransparency = Button.Enabled and 0 or (Primary and 0.15 or 0.5) })

            if Primary then
                local Colour = Button.Enabled and Library:GetAccentTextColor() or Library.FontColor
                Caption.TextColor3 = Colour
                Library.RegistryMap[Caption].Properties.TextColor3 = Button.Enabled
                    and function() return Library:GetAccentTextColor() end or "FontColor"
                if Stroke then Stroke.Transparency = Button.Enabled and 0 or 0.5 end
            end
            if IconImage then Library:Animate(IconImage, { ImageTransparency = Button.Enabled and 0 or 0.5 }) end
        end

        Region.MouseEnter:Connect(function()
            if Button.Enabled and Stroke then Library:Animate(Stroke, { Color = Library.AccentColor }) end
        end)

        Region.MouseLeave:Connect(function()
            if Stroke then Library:Animate(Stroke, { Color = Primary and Library.AccentColor or Library.OutlineColor }) end
        end)

        return Button
    end

    function Library:CreateSkinChanger(Idx, Info)
        Info = Library:Validate(Info or {}, {
            Title = "Skins",
            Categories = {},
            Default = {},
            Rarities = {},
            Wear = true,
            AutoSpin = true,
            CardSize = 112,
            Scale = 1,
            Callback = function() end,
        })

        -- a flat Items list is one unnamed category
        if #Info.Categories == 0 and typeof(Info.Items) == "table" then
            Info.Categories = { { Name = "All", Items = Info.Items } }
        end

        local Changer = {
            Type = "SkinChanger",
            Value = {},          -- [item name] = { Skin = name, Wear = 0..1 }
            Favorites = {},      -- ["Item/Skin"] = true
            Scale = 1,
            Callbacks = {},
            Views = {},
            Info = Info,
            Index = Idx,
        }

        --// Data \\--
        local Categories, ItemsByName = {}, {}
        local RarityColor, RarityRank, RarityList = {}, {}, {}

        local function Index()
            Categories, ItemsByName = Info.Categories, {}

            for _, Category in next, Categories do
                Category.Items = Category.Items or {}

                for _, Item in next, Category.Items do
                    Item.Skins = Item.Skins or {}
                    Item.Category = Category
                    Item.SkinsByName = {}

                    for _, Skin in next, Item.Skins do
                        Item.SkinsByName[Skin.Name] = Skin
                    end

                    ItemsByName[Item.Name] = Item
                end
            end
        end

        local function IndexRarities()
            RarityColor, RarityRank = {}, {}

            local List = #Info.Rarities > 0 and Info.Rarities or DefaultRarities
            RarityList = List
            for Rank, Rarity in next, List do
                RarityColor[Rarity.Name] = Rarity.Color
                RarityRank[Rarity.Name] = Rank
            end
        end

        Index()
        IndexRarities()

        local function ColourOf(Skin)
            return Skin and RarityColor[Skin.Rarity] or Color3.fromRGB(150, 150, 150)
        end

        function Changer:GetEquipped(ItemName)
            local Entry = Changer.Value[ItemName]
            local Item = ItemsByName[ItemName]
            if not Entry or not Item then return nil, nil end

            return Item.SkinsByName[Entry.Skin], Entry.Wear
        end

        --// Firing \\--
        local function Fire(ItemName)
            local Skin, Wear = Changer:GetEquipped(ItemName)
            Library:SafeCallback(Info.Callback, ItemName, Skin, Wear)
            Library:SafeCallback(Changer.Changed, Changer.Value)

            for _, Callback in next, Changer.Callbacks do
                Library:SafeCallback(Callback, Changer.Value)
            end
        end

        local function RefreshViews()
            for _, View in next, Changer.Views do
                View:RefreshEquipped()
            end
        end

        -- Wear is 0 to 1 and optional.
        function Changer:Equip(ItemName, SkinName, Wear)
            local Item = ItemsByName[ItemName]
            if not Item then return false end

            if SkinName == nil then
                return Changer:Unequip(ItemName)
            end

            if not Item.SkinsByName[SkinName] then return false end

            Wear = math.clamp(tonumber(Wear) or 0, 0, 1)
            local Old = Changer.Value[ItemName]

            if Old and Old.Skin == SkinName and Old.Wear == Wear then return true end

            Changer.Value[ItemName] = { Skin = SkinName, Wear = Wear }
            RefreshViews()
            Fire(ItemName)

            return true
        end

        function Changer:Unequip(ItemName)
            if not Changer.Value[ItemName] then return false end

            Changer.Value[ItemName] = nil
            RefreshViews()
            Fire(ItemName)

            return true
        end

        -- Replaces everything that is equipped; fires the callback for each
        -- item whose skin changed (that is how a loaded config gets applied).
        function Changer:SetValue(Value)
            Value = typeof(Value) == "table" and Value or {}

            local Touched = {}
            for Name in next, Changer.Value do Touched[Name] = true end
            for Name in next, Value do Touched[Name] = true end

            local Old = Changer.Value
            Changer.Value = {}

            for Name, Entry in next, Value do
                local Item = ItemsByName[Name]
                if Item and typeof(Entry) == "table" and Item.SkinsByName[Entry.Skin] then
                    Changer.Value[Name] = { Skin = Entry.Skin, Wear = math.clamp(tonumber(Entry.Wear) or 0, 0, 1) }
                end
            end

            RefreshViews()

            for Name in next, Touched do
                local A, B = Old[Name], Changer.Value[Name]
                if (A and A.Skin) ~= (B and B.Skin) or (A and A.Wear) ~= (B and B.Wear) then
                    Fire(Name)
                end
            end
        end

        --// Favourites \\--
        local function FavKey(ItemName, SkinName)
            return tostring(ItemName) .. "/" .. tostring(SkinName)
        end

        local function FavouritesChanged()
            for _, View in next, Changer.Views do
                View:RefreshFavorites()
            end

            -- lets the config section see there is something to save
            Library:SafeCallback(Changer.Changed, Changer.Value)
        end

        function Changer:IsFavorite(ItemName, SkinName)
            return Changer.Favorites[FavKey(ItemName, SkinName)] == true
        end

        function Changer:SetFavorite(ItemName, SkinName, Favorite)
            Changer.Favorites[FavKey(ItemName, SkinName)] = Favorite and true or nil
            FavouritesChanged()
        end

        function Changer:SetFavorites(List)
            Changer.Favorites = {}

            for Key, On in next, typeof(List) == "table" and List or {} do
                if On == true then Changer.Favorites[Key] = true end
            end

            FavouritesChanged()
        end

        --// Bulk \\--
        -- A random unlocked skin and wear on every item.
        function Changer:Randomize()
            local New = {}

            for Name, Item in next, ItemsByName do
                local Pool = {}

                for _, Skin in next, Item.Skins do
                    if not Skin.Locked then table.insert(Pool, Skin) end
                end

                if #Pool > 0 then
                    New[Name] = {
                        Skin = Pool[math.random(1, #Pool)].Name,
                        Wear = math.floor(math.random() * 1000) / 1000,
                    }
                end
            end

            Changer:SetValue(New)
        end

        -- Everything back to stock.
        function Changer:Reset()
            Changer:SetValue({})
        end

        -- Locked skins show a lock and can't be equipped from the menu.
        function Changer:SetLocked(ItemName, SkinName, Locked)
            local Item = ItemsByName[ItemName]
            local Skin = Item and Item.SkinsByName[SkinName]
            if not Skin then return end

            Skin.Locked = Locked and true or nil

            for _, View in next, Changer.Views do
                View:RefreshLocks()
            end
        end

        -- 0.7 to 1.4; every view (tab and panel) follows it
        function Changer:SetScale(Scale)
            Scale = math.clamp(math.floor((tonumber(Scale) or 1) * 10 + 0.5) / 10, 0.7, 1.4)
            if Scale == Changer.Scale then return end

            Changer.Scale = Scale

            for _, View in next, Changer.Views do
                View:SetScale(Scale)
            end

            Library:SafeCallback(Changer.Changed, Changer.Value)
        end

        function Changer:CountEquipped()
            local Equipped, Total = 0, 0

            for Name in next, ItemsByName do
                Total = Total + 1
                if Changer.Value[Name] then Equipped = Equipped + 1 end
            end

            return Equipped, Total
        end

        function Changer:OnChanged(Func)
            table.insert(Changer.Callbacks, Func)
            Library:SafeCallback(Func, Changer.Value)
        end

        -- Swap the data after creating it (e.g. once the game's skins load).
        function Changer:SetCategories(NewCategories)
            Info.Categories = NewCategories or {}
            Index()

            for Name in next, Changer.Value do
                if not ItemsByName[Name] then Changer.Value[Name] = nil end
            end

            for _, View in next, Changer.Views do
                View:Rebuild()
            end
        end

        --// One view: categories, items, preview and grid \\--
        local function CreateView(Parent, Z)
            local View = {
                Category = Categories[1],
                Item = nil,
                Selected = nil,   -- the previewed skin table; nil = stock
                Wear = 0,
                Search = "",
                Sort = "Rarity",
                Favorites = false,   -- show only favourites
                Rarity = nil,        -- show only this rarity
                Dragging = false,
            }

            local Root = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.fromScale(1, 1);
                ZIndex = Z;
                Parent = Parent;
            })

            View.Root = Root

            --// Top: category tabs and search \\--
            local Top = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 0, 26);
                ZIndex = Z;
                Parent = Root;
            })

            local Tabs = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, -260, 1, 0);
                ZIndex = Z;
                Parent = Top;
            })

            -- size control: - 100% +, scales the whole view
            local ScaleBox = Box({
                AnchorPoint = Vector2.new(1, 0.5);
                Position = UDim2.new(1, -168, 0.5, 0);
                Size = UDim2.new(0, 82, 0, 22);
                ZIndex = Z;
                Parent = Top;
            })

            local ScaleLabel = Text({
                Size = UDim2.fromScale(1, 1);
                Text = "100%";
                TextSize = 12;
                TextXAlignment = Enum.TextXAlignment.Center;
                ZIndex = Z + 1;
                Parent = ScaleBox;
            })

            local function ScaleStep(Icon, Fallback, X, Anchor, Step)
                local Region = Library:Create("TextButton", {
                    AnchorPoint = Anchor;
                    BackgroundTransparency = 1;
                    Position = UDim2.new(X, 0, 0, 0);
                    Size = UDim2.new(0, 22, 1, 0);
                    Text = "";
                    ZIndex = Z + 2;
                    Parent = ScaleBox;
                })

                local Glyph = Text({
                    Size = UDim2.fromScale(1, 1);
                    Text = Fallback;
                    TextSize = 14;
                    TextTransparency = 0.3;
                    TextXAlignment = Enum.TextXAlignment.Center;
                    ZIndex = Z + 1;
                    Parent = Region;
                })

                local Image = Library:CreateIcon(nil, {
                    AnchorPoint = Vector2.new(0.5, 0.5);
                    ImageTransparency = 0.3;
                    Position = UDim2.fromScale(0.5, 0.5);
                    Size = UDim2.fromOffset(11, 11);
                    ZIndex = Z + 1;
                    Parent = Region;
                })

                Library:SetIcon(Image, Icon, function() Glyph.Visible = false end)

                Region.MouseEnter:Connect(function()
                    Library:Animate(Image, { ImageTransparency = 0 })
                    Library:Animate(Glyph, { TextTransparency = 0 })
                end)

                Region.MouseLeave:Connect(function()
                    Library:Animate(Image, { ImageTransparency = 0.3 })
                    Library:Animate(Glyph, { TextTransparency = 0.3 })
                end)

                Region.MouseButton1Click:Connect(function()
                    Changer:SetScale((Changer.Scale or 1) + Step)
                end)
            end

            ScaleStep("minus", "-", 0, Vector2.new(0, 0), -0.1)
            ScaleStep("plus", "+", 1, Vector2.new(1, 0), 0.1)

            Library:Create("UIListLayout", {
                Padding = UDim.new(0, 14);
                FillDirection = Enum.FillDirection.Horizontal;
                VerticalAlignment = Enum.VerticalAlignment.Center;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = Tabs;
            })

            local SearchFrame = Box({
                AnchorPoint = Vector2.new(1, 0.5);
                Position = UDim2.new(1, 0, 0.5, 0);
                Size = UDim2.new(0, 160, 0, 22);
                ZIndex = Z;
                Parent = Top;
            })

            local SearchBox = Library:Create("TextBox", {
                BackgroundTransparency = 1;
                ClearTextOnFocus = false;
                Font = Library.Font;
                PlaceholderColor3 = Color3.fromRGB(120, 120, 120);
                PlaceholderText = "Search skins";
                Position = UDim2.fromOffset(24, 0);
                Size = UDim2.new(1, -30, 1, 0);
                Text = "";
                TextColor3 = Library.FontColor;
                TextSize = 13;
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = Z + 1;
                Parent = SearchFrame;
            })

            Library:AddToRegistry(SearchBox, { TextColor3 = "FontColor"; Font = "Font"; })

            Library:CreateIcon("search", {
                AnchorPoint = Vector2.new(0, 0.5);
                ImageTransparency = 0.35;
                Position = UDim2.new(0, 8, 0.5, 0);
                Size = UDim2.fromOffset(11, 11);
                ZIndex = Z + 1;
                Parent = SearchFrame;
            })

            local Line = Library:Create("Frame", {
                BackgroundColor3 = Library.OutlineColor;
                BorderSizePixel = 0;
                Position = UDim2.fromOffset(0, 32);
                Size = UDim2.new(1, 0, 0, 1);
                ZIndex = Z;
                Parent = Root;
            })

            Library:AddToRegistry(Line, { BackgroundColor3 = "OutlineColor"; })

            --// Body \\--
            local Body = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.fromOffset(0, 40);
                Size = UDim2.new(1, 0, 1, -40);
                ZIndex = Z;
                Parent = Root;
            })

            local ItemList = Library:Create("ScrollingFrame", {
                AutomaticCanvasSize = Enum.AutomaticSize.Y;
                BackgroundTransparency = 1;
                BorderSizePixel = 0;
                BottomImage = "";
                TopImage = "";
                CanvasSize = UDim2.new();
                ScrollBarThickness = 2;
                ScrollBarImageColor3 = Library.AccentColor;
                Size = UDim2.new(0, 136, 1, -82);
                ZIndex = Z;
                Parent = Body;
            })

            -- under the list: how many are equipped, randomise, reset all
            local Footer = Library:Create("Frame", {
                AnchorPoint = Vector2.new(0, 1);
                BackgroundTransparency = 1;
                Position = UDim2.fromScale(0, 1);
                Size = UDim2.new(0, 130, 0, 74);
                ZIndex = Z;
                Parent = Body;
            })

            local CounterLabel = Text({
                Size = UDim2.new(1, 0, 0, 16);
                TextSize = 12;
                TextTransparency = 0.4;
                ZIndex = Z;
                Parent = Footer;
            })

            local RandomButton = MakeButton(Footer, "Randomize", false, Z, {
                Position = UDim2.fromOffset(0, 20);
                Size = UDim2.new(1, 0, 0, 24);
            }, "dice")

            local ResetAllButton = MakeButton(Footer, "Reset all", false, Z, {
                Position = UDim2.fromOffset(0, 50);
                Size = UDim2.new(1, 0, 0, 24);
            }, "reset")

            Library:AddToRegistry(ItemList, { ScrollBarImageColor3 = "AccentColor"; })

            Library:Create("UIListLayout", {
                Padding = UDim.new(0, 4);
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = ItemList;
            })

            Library:Create("UIPadding", { PaddingRight = UDim.new(0, 6); Parent = ItemList; })

            local Right = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.fromOffset(144, 0);
                Size = UDim2.new(1, -144, 1, 0);
                ZIndex = Z;
                Parent = Body;
            })

            --// Preview card \\--
            local PreviewCard = Box({
                Size = UDim2.new(1, 0, 0.42, -4);
                ZIndex = Z;
                Parent = Right;
            })

            local Stage = Box({
                BackgroundColor3 = Library.BackgroundColor;
                ClipsDescendants = true;
                Position = UDim2.fromOffset(8, 8);
                Size = UDim2.new(0.56, -8, 1, -16);
                ZIndex = Z + 1;
                Parent = PreviewCard;
            }, false)

            Library.RegistryMap[Stage].Properties.BackgroundColor3 = "BackgroundColor"

            Library:Create("UIGradient", {
                Rotation = 90;
                Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(140, 140, 140));
                Parent = Stage;
            })

            -- a strip of the rarity colour along the bottom of the stage
            local StageGlow = Library:Create("Frame", {
                AnchorPoint = Vector2.new(0, 1);
                BackgroundColor3 = Color3.new(1, 1, 1);
                BackgroundTransparency = 0.55;
                BorderSizePixel = 0;
                Position = UDim2.fromScale(0, 1);
                Size = UDim2.new(1, 0, 0.35, 0);
                ZIndex = Z + 1;
                Parent = Stage;
            })

            Library:Create("UIGradient", {
                Rotation = 90;
                Transparency = NumberSequence.new(1, 0.35);
                Parent = StageGlow;
            })

            local Big = MakeDisplay(Stage, Z + 2, 30)

            local StageHint = Text({
                AnchorPoint = Vector2.new(1, 1);
                Position = UDim2.new(1, -6, 1, -4);
                Size = UDim2.new(1, -12, 0, 12);
                Text = "drag to turn · scroll to zoom";
                TextSize = 11;
                TextTransparency = 0.6;
                TextXAlignment = Enum.TextXAlignment.Right;
                Visible = false;
                ZIndex = Z + 3;
                Parent = Stage;
            })

            local InfoFrame = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0.56, 10, 0, 10);
                Size = UDim2.new(0.44, -20, 1, -20);
                ZIndex = Z + 1;
                Parent = PreviewCard;
            })

            local ItemLabel = Text({
                Size = UDim2.new(1, 0, 0, 14);
                TextSize = 12;
                TextTransparency = 0.45;
                ZIndex = Z + 2;
                Parent = InfoFrame;
            })

            local SkinLabel = Text({
                Position = UDim2.fromOffset(0, 15);
                Size = UDim2.new(1, 0, 0, 20);
                TextSize = 17;
                ZIndex = Z + 2;
                Parent = InfoFrame;
            })

            local RarityChip = Library:Create("Frame", {
                AutomaticSize = Enum.AutomaticSize.X;
                BackgroundColor3 = Color3.new(1, 1, 1);
                BackgroundTransparency = 0.8;
                BorderSizePixel = 0;
                Position = UDim2.fromOffset(0, 40);
                Size = UDim2.new(0, 0, 0, 16);
                ZIndex = Z + 2;
                Parent = InfoFrame;
            })

            Library:Create("UICorner", { CornerRadius = UDim.new(0, 4); Parent = RarityChip; })
            Library:Create("UIPadding", { PaddingLeft = UDim.new(0, 6); PaddingRight = UDim.new(0, 6); Parent = RarityChip; })

            local RarityLabel = Library:Create("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.X;
                BackgroundTransparency = 1;
                Font = Library.Font;
                Size = UDim2.new(0, 0, 1, 0);
                Text = "";
                TextSize = 11;
                ZIndex = Z + 3;
                Parent = RarityChip;
            })

            Library:AddToRegistry(RarityLabel, { Font = "Font"; })

            local DescLabel = Text({
                Position = UDim2.fromOffset(0, 62);
                Size = UDim2.new(1, 0, 1, -62 - 76);
                TextSize = 12;
                TextTransparency = 0.4;
                TextTruncate = Enum.TextTruncate.AtEnd;
                TextWrapped = true;
                TextYAlignment = Enum.TextYAlignment.Top;
                ZIndex = Z + 2;
                Parent = InfoFrame;
            })

            -- wear: a small slider, only for real skins
            local WearFrame = Library:Create("Frame", {
                AnchorPoint = Vector2.new(0, 1);
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 0, 1, -32);
                Size = UDim2.new(1, 0, 0, 34);
                Visible = Info.Wear;
                ZIndex = Z + 2;
                Parent = InfoFrame;
            })

            local WearLabel = Text({
                Size = UDim2.new(1, 0, 0, 14);
                TextSize = 12;
                ZIndex = Z + 2;
                Parent = WearFrame;
            })

            local WearTrack = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderSizePixel = 0;
                Position = UDim2.fromOffset(0, 20);
                Size = UDim2.new(1, 0, 0, 6);
                ZIndex = Z + 2;
                Parent = WearFrame;
            })

            Library:AddToRegistry(WearTrack, { BackgroundColor3 = "BackgroundColor"; })
            Library:Create("UICorner", { CornerRadius = UDim.new(1, 0); Parent = WearTrack; })

            -- the usual wear bands, from fresh to worn
            Library:Create("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 200, 120)),
                    ColorSequenceKeypoint.new(0.4, Color3.fromRGB(230, 200, 80)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 80, 70)),
                });
                Parent = Library:Create("Frame", {
                    BackgroundColor3 = Color3.new(1, 1, 1);
                    BackgroundTransparency = 0.55;
                    BorderSizePixel = 0;
                    Size = UDim2.fromScale(1, 1);
                    ZIndex = Z + 2;
                    Parent = WearTrack;
                    Name = "Bands";
                });
            })

            Library:Create("UICorner", { CornerRadius = UDim.new(1, 0); Parent = WearTrack.Bands; })

            local WearKnob = Library:Create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5);
                BackgroundColor3 = Color3.new(1, 1, 1);
                BorderSizePixel = 0;
                Position = UDim2.fromScale(0, 0.5);
                Size = UDim2.fromOffset(10, 10);
                ZIndex = Z + 3;
                Parent = WearTrack;
            })

            Library:Create("UICorner", { CornerRadius = UDim.new(1, 0); Parent = WearKnob; })
            Library:Create("UIStroke", { Color = Color3.new(0, 0, 0); Transparency = 0.3; Parent = WearKnob; })

            local WearRegion = Library:Create("TextButton", {
                BackgroundTransparency = 1;
                Position = UDim2.fromOffset(0, -6);
                Size = UDim2.new(1, 0, 1, 12);
                Text = "";
                ZIndex = Z + 4;
                Parent = WearTrack;
            })

            local Buttons = Library:Create("Frame", {
                AnchorPoint = Vector2.new(0, 1);
                BackgroundTransparency = 1;
                Position = UDim2.fromScale(0, 1);
                Size = UDim2.new(1, 0, 0, 24);
                ZIndex = Z + 2;
                Parent = InfoFrame;
            })

            local EquipButton = MakeButton(Buttons, "Equip", true, Z + 2, {
                Size = UDim2.new(0.6, -3, 1, 0);
            })

            local ResetButton = MakeButton(Buttons, "Stock", false, Z + 2, {
                Position = UDim2.new(0.6, 3, 0, 0);
                Size = UDim2.new(0.4, -3, 1, 0);
            })

            --// Grid \\--
            local GridHeader = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 0, 0.42, 4);
                Size = UDim2.new(1, 0, 0, 20);
                ZIndex = Z;
                Parent = Right;
            })

            local CountLabel = Text({
                Size = UDim2.new(1, -90 - (#RarityList * 14) - 90, 1, 0);
                TextSize = 12;
                TextTransparency = 0.45;
                ZIndex = Z;
                Parent = GridHeader;
            })

            local SortButton = Text({
                AnchorPoint = Vector2.new(1, 0);
                Position = UDim2.fromScale(1, 0);
                Size = UDim2.new(0, 80, 1, 0);
                TextSize = 12;
                TextXAlignment = Enum.TextXAlignment.Right;
                ZIndex = Z;
                Parent = GridHeader;
            })

            local SortRegion = Library:Create("TextButton", {
                BackgroundTransparency = 1;
                Size = UDim2.fromScale(1, 1);
                Text = "";
                ZIndex = Z + 1;
                Parent = SortButton;
            })

            -- one dot per rarity; click to show only that one, again to clear
            local DotsWidth = #RarityList * 14
            local RarityDots = {}

            local Dots = Library:Create("Frame", {
                AnchorPoint = Vector2.new(1, 0);
                BackgroundTransparency = 1;
                Position = UDim2.new(1, -88, 0, 0);
                Size = UDim2.new(0, DotsWidth, 1, 0);
                ZIndex = Z;
                Parent = GridHeader;
            })

            Library:Create("UIListLayout", {
                Padding = UDim.new(0, 4);
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Right;
                VerticalAlignment = Enum.VerticalAlignment.Center;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = Dots;
            })

            local FavToggle = Text({
                AnchorPoint = Vector2.new(1, 0);
                Position = UDim2.new(1, -88 - DotsWidth - 10, 0, 0);
                Size = UDim2.new(0, 70, 1, 0);
                Text = "Favourites";
                TextSize = 12;
                TextTransparency = 0.4;
                TextXAlignment = Enum.TextXAlignment.Right;
                ZIndex = Z;
                Parent = GridHeader;
            })

            local FavRegion = Library:Create("TextButton", {
                BackgroundTransparency = 1;
                Size = UDim2.fromScale(1, 1);
                Text = "";
                ZIndex = Z + 1;
                Parent = FavToggle;
            })

            local Grid = Library:Create("ScrollingFrame", {
                AutomaticCanvasSize = Enum.AutomaticSize.Y;
                BackgroundTransparency = 1;
                BorderSizePixel = 0;
                BottomImage = "";
                TopImage = "";
                CanvasSize = UDim2.new();
                Position = UDim2.new(0, 0, 0.42, 28);
                ScrollBarThickness = 2;
                ScrollBarImageColor3 = Library.AccentColor;
                Size = UDim2.new(1, 0, 0.58, -28);
                ZIndex = Z;
                Parent = Right;
            })

            Library:AddToRegistry(Grid, { ScrollBarImageColor3 = "AccentColor"; })

            local GridLayout = Library:Create("UIGridLayout", {
                CellPadding = UDim2.fromOffset(6, 6);
                CellSize = UDim2.fromOffset(Info.CardSize, Info.CardSize);
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = Grid;
            })

            Library:Create("UIPadding", {
                PaddingTop = UDim.new(0, 1);
                PaddingLeft = UDim.new(0, 1);
                PaddingRight = UDim.new(0, 6);
                Parent = Grid;
            })

            local EmptyGrid = Text({
                Position = UDim2.new(0, 0, 0.42, 40);
                Size = UDim2.new(1, 0, 0, 16);
                Text = "Nothing matches";
                TextSize = 12;
                TextTransparency = 0.5;
                TextXAlignment = Enum.TextXAlignment.Center;
                Visible = false;
                ZIndex = Z;
                Parent = Right;
            })

            local Cell = Info.CardSize

            local function FitGrid()
                local Width = Grid.AbsoluteSize.X / (Changer.Scale or 1) - 8
                if Width <= 0 then return end

                local Columns = math.max(math.floor((Width + 6) / (Info.CardSize + 6)), 2)
                Cell = math.floor((Width - 6 * (Columns - 1)) / Columns)
                GridLayout.CellSize = UDim2.fromOffset(Cell, math.floor(Cell * 0.6) + 38)
            end

            Grid:GetPropertyChangedSignal("AbsoluteSize"):Connect(FitGrid)

            --// State helpers \\--
            local CategoryButtons, ItemRows, Cards = {}, {}, {}
            local PreviewKey = nil

            local function EquippedEntry(Item)
                return Item and Changer.Value[Item.Name]
            end

            local function IsEquipped(Item, Skin)
                local Entry = EquippedEntry(Item)
                if Skin == nil then return Entry == nil end
                return Entry ~= nil and Entry.Skin == Skin.Name
            end

            local function SetWear(Wear)
                View.Wear = math.clamp(Wear, 0, 1)
                WearKnob.Position = UDim2.fromScale(View.Wear, 0.5)
                WearLabel.Text = string.format("Wear  %.3f  ·  %s", View.Wear, WearName(View.Wear))
            end

            local function RefreshPreviewInfo()
                local Item, Skin = View.Item, View.Selected

                if not Item then
                    ItemLabel.Text, SkinLabel.Text, DescLabel.Text = "", "Nothing here yet", ""
                    RarityChip.Visible, WearFrame.Visible = false, false
                    EquipButton:SetEnabled(false, "Equip")
                    ResetButton:SetEnabled(false)
                    return
                end

                local Colour = ColourOf(Skin)

                ItemLabel.Text = Item.Name
                SkinLabel.Text = Skin and Skin.Name or "Stock"
                DescLabel.Text = (Skin and Skin.Description) or (not Skin and Item.Description) or ""

                RarityChip.Visible = Skin ~= nil and Skin.Rarity ~= nil
                RarityChip.BackgroundColor3 = Colour
                RarityLabel.Text = Skin and Skin.Rarity or ""
                RarityLabel.TextColor3 = Colour
                StageGlow.BackgroundColor3 = Colour

                WearFrame.Visible = Info.Wear and Skin ~= nil

                local Entry = EquippedEntry(Item)

                if Skin and Skin.Locked then
                    EquipButton:SetEnabled(false, "Locked")
                elseif Skin == nil then
                    EquipButton:SetEnabled(Entry ~= nil, Entry and "Use stock" or "Stock in use")
                elseif Entry and Entry.Skin == Skin.Name then
                    local Same = not Info.Wear or math.abs((Entry.Wear or 0) - View.Wear) < 0.0005
                    EquipButton:SetEnabled(not Same, Same and "Equipped" or "Apply wear")
                else
                    EquipButton:SetEnabled(true, "Equip")
                end

                ResetButton:SetEnabled(Entry ~= nil)
            end

            local function RefreshPreview()
                local Item, Skin = View.Item, View.Selected
                local Key = Item and (Item.Name .. "\0" .. (Skin and Skin.Name or "")) or nil

                -- only reload the model when the selection really changed
                if Key ~= PreviewKey then
                    PreviewKey = Key

                    local Source = nil
                    if Item then
                        Source = {
                            Image = Skin and Skin.Image or Item.Image,
                            Model = Skin and Skin.Model or Item.Model,
                            ViewAngle = (Skin and Skin.ViewAngle) or Item.ViewAngle,
                        }
                    end

                    Big:Set(Source)
                    StageHint.Visible = Big.Model ~= nil
                end

                RefreshPreviewInfo()
            end

            local function Select(Item, Skin)
                View.Item, View.Selected = Item, Skin

                local Entry = EquippedEntry(Item)
                if Skin and Entry and Entry.Skin == Skin.Name then
                    SetWear(Entry.Wear or 0)
                elseif Skin then
                    SetWear(tonumber(Skin.Wear) or 0.05)
                end

                for _, Card in next, Cards do
                    Card:SetSelected(Card.Item == Item and Card.Skin == Skin)
                end

                RefreshPreview()
            end

            --// Categories \\--
            local function RefreshCategories()
                for _, Entry in next, CategoryButtons do
                    local Active = Entry.Category == View.Category and View.Search == "" and not View.Favorites
                    local Key = (Active or Entry.Hovering) and "AccentColor" or "FontColor"

                    Library:Animate(Entry.Label, { TextColor3 = Library[Key], TextTransparency = Active and 0 or (Entry.Hovering and 0 or 0.3) })
                    Library.RegistryMap[Entry.Label].Properties.TextColor3 = Key
                    Library:Animate(Entry.Underline, { BackgroundTransparency = Active and 0 or 1 })
                end
            end

            --// Items \\--
            local RefreshGrid

            local function RefreshItems()
                for _, Row in next, ItemRows do
                    local Item = Row.Item
                    local Entry = EquippedEntry(Item)
                    local Skin = Entry and Item.SkinsByName[Entry.Skin]
                    local Active = Item == View.Item

                    Row.Sub.Text = Skin and Skin.Name or "Stock"
                    Row.Sub.TextColor3 = Skin and ColourOf(Skin) or Library.FontColor
                    Row.Sub.TextTransparency = Skin and 0 or 0.55
                    Row.Dot.Visible = Skin ~= nil
                    Row.Dot.BackgroundColor3 = ColourOf(Skin)

                    Library:Animate(Row.Stroke, { Color = (Active or Row.Hovering) and Library.AccentColor or Library.OutlineColor })
                    Library.RegistryMap[Row.Stroke].Properties.Color = Active and "AccentColor" or "OutlineColor"
                    Library:Animate(Row.Accent, { BackgroundTransparency = Active and 0 or 1 })
                end
            end

            local function BuildItems()
                for _, Row in next, ItemRows do Row.Frame:Destroy() end
                table.clear(ItemRows)

                if not View.Category then return end

                for Order, Item in next, View.Category.Items do
                    local Row = { Item = Item, Hovering = false }

                    Row.Frame, Row.Stroke = Box({
                        LayoutOrder = Order;
                        Size = UDim2.new(1, 0, 0, 38);
                        ZIndex = Z;
                        Parent = ItemList;
                    })

                    Row.Accent = Library:Create("Frame", {
                        BackgroundColor3 = Library.AccentColor;
                        BackgroundTransparency = 1;
                        BorderSizePixel = 0;
                        Position = UDim2.fromOffset(0, 8);
                        Size = UDim2.new(0, 2, 1, -16);
                        ZIndex = Z + 1;
                        Parent = Row.Frame;
                    })

                    Library:AddToRegistry(Row.Accent, { BackgroundColor3 = "AccentColor"; })

                    local Icon = AssetString(Item.Icon or Item.Image)
                    local TextLeft = 10

                    if Icon then
                        Library:Create("ImageLabel", {
                            BackgroundTransparency = 1;
                            Image = Icon;
                            Position = UDim2.fromOffset(8, 6);
                            ScaleType = Enum.ScaleType.Fit;
                            Size = UDim2.fromOffset(26, 26);
                            ZIndex = Z + 1;
                            Parent = Row.Frame;
                        })
                        TextLeft = 40
                    end

                    Text({
                        AnchorPoint = Vector2.new(1, 0);
                        Position = UDim2.new(1, -7, 0, 5);
                        Size = UDim2.fromOffset(24, 15);
                        Text = tostring(#Item.Skins);
                        TextSize = 11;
                        TextTransparency = 0.6;
                        TextXAlignment = Enum.TextXAlignment.Right;
                        ZIndex = Z + 1;
                        Parent = Row.Frame;
                    })

                    Text({
                        Position = UDim2.fromOffset(TextLeft, 5);
                        Size = UDim2.new(1, -TextLeft - 32, 0, 15);
                        Text = Item.Name;
                        TextSize = 13;
                        ZIndex = Z + 1;
                        Parent = Row.Frame;
                    })

                    Row.Dot = Library:Create("Frame", {
                        BackgroundColor3 = Color3.new(1, 1, 1);
                        BorderSizePixel = 0;
                        Position = UDim2.fromOffset(TextLeft, 24);
                        Size = UDim2.fromOffset(5, 5);
                        ZIndex = Z + 1;
                        Parent = Row.Frame;
                    })

                    Library:Create("UICorner", { CornerRadius = UDim.new(1, 0); Parent = Row.Dot; })

                    Row.Sub = Text({
                        Position = UDim2.fromOffset(TextLeft + 9, 20);
                        Size = UDim2.new(1, -TextLeft - 15, 0, 13);
                        TextSize = 11;
                        ZIndex = Z + 1;
                        Parent = Row.Frame;
                    })

                    -- the sub label colour is set by rarity, not the theme
                    Library.RegistryMap[Row.Sub].Properties.TextColor3 = nil

                    local Region = Library:Create("TextButton", {
                        BackgroundTransparency = 1;
                        Size = UDim2.fromScale(1, 1);
                        Text = "";
                        ZIndex = Z + 2;
                        Parent = Row.Frame;
                    })

                    Region.MouseEnter:Connect(function() Row.Hovering = true RefreshItems() end)
                    Region.MouseLeave:Connect(function() Row.Hovering = false RefreshItems() end)

                    Region.MouseButton1Click:Connect(function()
                        if View.Item == Item and View.Search == "" and not View.Favorites then return end

                        if View.Search ~= "" then
                            View.Search = ""
                            SearchBox.Text = ""
                        end

                        if View.Favorites then
                            View.Favorites = false
                            View.UpdateFilters()
                        end

                        local Entry = EquippedEntry(Item)
                        View.Item = Item
                        RefreshGrid()
                        Select(Item, Entry and Item.SkinsByName[Entry.Skin] or nil)
                        RefreshItems()
                        RefreshCategories()
                    end)

                    table.insert(ItemRows, Row)
                end

                RefreshItems()
            end

            --// Cards \\--
            local function RefreshCards()
                for _, Card in next, Cards do
                    Card.Badge.Visible = IsEquipped(Card.Item, Card.Skin) and (Card.Skin ~= nil or View.Search == "")
                end
            end

            local function IsFav(Item, Skin)
                return Skin ~= nil and Changer:IsFavorite(Item.Name, Skin.Name)
            end

            local LastClick = { Card = nil, Time = 0 }

            local function MakeCard(Item, Skin, Order, ShowItem)
                local Card = { Item = Item, Skin = Skin, Hovering = false, Selected = false }
                local Colour = ColourOf(Skin)

                Card.Frame, Card.Stroke = Box({
                    LayoutOrder = Order;
                    ZIndex = Z;
                    Parent = Grid;
                })

                local Shot = Box({
                    BackgroundColor3 = Library.BackgroundColor;
                    ClipsDescendants = true;
                    Position = UDim2.fromOffset(4, 4);
                    Size = UDim2.new(1, -8, 1, -40);
                    ZIndex = Z + 1;
                    Parent = Card.Frame;
                }, false, 0.5)

                Library.RegistryMap[Shot].Properties.BackgroundColor3 = "BackgroundColor"

                Library:Create("UIGradient", {
                    Rotation = 90;
                    Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150));
                    Parent = Shot;
                })

                -- a soft glow of the rarity colour from the bottom of the shot
                local Glow = Library:Create("Frame", {
                    AnchorPoint = Vector2.new(0, 1);
                    BackgroundColor3 = Colour;
                    BackgroundTransparency = Skin and 0.5 or 1;
                    BorderSizePixel = 0;
                    Position = UDim2.fromScale(0, 1);
                    Size = UDim2.fromScale(1, 0.45);
                    ZIndex = Z + 1;
                    Parent = Shot;
                })

                Library:Create("UIGradient", {
                    Rotation = 90;
                    Transparency = NumberSequence.new(1, 0.3);
                    Parent = Glow;
                })

                Card.Display = MakeDisplay(Shot, Z + 2, 30)
                Card.Display:Set({
                    Image = Skin and Skin.Image or Item.Image,
                    Model = Skin and Skin.Model or Item.Model,
                    ViewAngle = (Skin and Skin.ViewAngle) or Item.ViewAngle,
                })

                Text({
                    Position = UDim2.new(0, 7, 1, -34);
                    Size = UDim2.new(1, -14, 0, 15);
                    Text = Skin and Skin.Name or "Stock";
                    TextSize = 13;
                    ZIndex = Z + 1;
                    Parent = Card.Frame;
                })

                local Sub = Text({
                    Position = UDim2.new(0, 7, 1, -19);
                    Size = UDim2.new(1, -14, 0, 13);
                    Text = ShowItem and Item.Name or (Skin and Skin.Rarity) or "Default";
                    TextColor3 = Colour;
                    TextSize = 11;
                    TextTransparency = Skin and 0 or 0.5;
                    ZIndex = Z + 1;
                    Parent = Card.Frame;
                })

                Library.RegistryMap[Sub].Properties.TextColor3 = nil

                local Strip = Library:Create("Frame", {
                    AnchorPoint = Vector2.new(0.5, 1);
                    BackgroundColor3 = Colour;
                    BackgroundTransparency = Skin and 0 or 0.7;
                    BorderSizePixel = 0;
                    Position = UDim2.new(0.5, 0, 1, -1);
                    Size = UDim2.new(1, -16, 0, 2);
                    ZIndex = Z + 1;
                    Parent = Card.Frame;
                })

                Library:Create("UICorner", { CornerRadius = UDim.new(1, 0); Parent = Strip; })

                Card.Badge = Library:Create("Frame", {
                    BackgroundColor3 = Library.AccentColor;
                    BorderSizePixel = 0;
                    Position = UDim2.fromOffset(8, 8);
                    Size = UDim2.fromOffset(56, 15);
                    Visible = false;
                    ZIndex = Z + 3;
                    Parent = Card.Frame;
                })

                Library:AddToRegistry(Card.Badge, { BackgroundColor3 = "AccentColor"; })
                Library:Create("UICorner", { CornerRadius = UDim.new(0, 4); Parent = Card.Badge; })

                local BadgeText = Text({
                    Size = UDim2.fromScale(1, 1);
                    Text = "Equipped";
                    TextColor3 = Library:GetAccentTextColor();
                    TextSize = 10;
                    TextXAlignment = Enum.TextXAlignment.Center;
                    ZIndex = Z + 4;
                    Parent = Card.Badge;
                })

                Library.RegistryMap[BadgeText].Properties.TextColor3 = function() return Library:GetAccentTextColor() end

                -- locked: dimmed with a label, can still be previewed
                Card.Lock = Library:Create("Frame", {
                    BackgroundColor3 = Color3.new(0, 0, 0);
                    BackgroundTransparency = 0.45;
                    BorderSizePixel = 0;
                    Size = UDim2.fromScale(1, 1);
                    Visible = false;
                    ZIndex = Z + 3;
                    Parent = Shot;
                })

                Library:CreateIcon("lock", {
                    AnchorPoint = Vector2.new(0.5, 1);
                    Position = UDim2.new(0.5, 0, 0.5, 0);
                    Size = UDim2.fromOffset(16, 16);
                    ZIndex = Z + 4;
                    Parent = Card.Lock;
                })

                Text({
                    AnchorPoint = Vector2.new(0.5, 0);
                    Position = UDim2.new(0.5, 0, 0.5, 3);
                    Size = UDim2.new(1, 0, 0, 14);
                    Text = "Locked";
                    TextSize = 12;
                    TextXAlignment = Enum.TextXAlignment.Center;
                    ZIndex = Z + 4;
                    Parent = Card.Lock;
                })

                function Card:RefreshLock()
                    Card.Lock.Visible = Skin ~= nil and Skin.Locked == true
                end

                Card:RefreshLock()

                -- favourite: a small diamond in the corner; shows on hover
                local Fav = Library:Create("Frame", {
                    AnchorPoint = Vector2.new(1, 0);
                    BackgroundTransparency = 1;
                    Position = UDim2.new(1, -6, 0, 6);
                    Size = UDim2.fromOffset(18, 18);
                    Visible = Skin ~= nil;
                    ZIndex = Z + 6;
                    Parent = Card.Frame;
                })

                local Diamond = Library:Create("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5);
                    BackgroundColor3 = Library.AccentColor;
                    BackgroundTransparency = 1;
                    BorderSizePixel = 0;
                    Position = UDim2.fromScale(0.5, 0.5);
                    Rotation = 45;
                    Size = UDim2.fromOffset(8, 8);
                    ZIndex = Z + 6;
                    Parent = Fav;
                })

                Library:AddToRegistry(Diamond, { BackgroundColor3 = "AccentColor"; })

                local DiamondStroke = Library:Create("UIStroke", {
                    Color = Library.AccentColor;
                    Thickness = 1;
                    Transparency = 1;
                    Parent = Diamond;
                })

                Library:AddToRegistry(DiamondStroke, { Color = "AccentColor"; })

                local FavButton = Library:Create("TextButton", {
                    BackgroundTransparency = 1;
                    Size = UDim2.fromScale(1, 1);
                    Text = "";
                    ZIndex = Z + 7;
                    Parent = Fav;
                })

                -- a star once the icon has loaded; the diamond is the fallback
                local Star = Library:CreateIcon(nil, {
                    AnchorPoint = Vector2.new(0.5, 0.5);
                    ImageTransparency = 1;
                    Position = UDim2.fromScale(0.5, 0.5);
                    Size = UDim2.fromOffset(14, 14);
                    ZIndex = Z + 6;
                    Parent = Fav;
                }, "AccentColor")

                local StarReady = Library.Icons["star"] and Library.Icons["star-filled"]
                local StarShown = nil

                function Card:RefreshFav()
                    local On = IsFav(Item, Skin)

                    if StarReady then
                        Diamond.Visible = false

                        if StarShown ~= On then
                            StarShown = On
                            Library:SetIcon(Star, On and "star-filled" or "star")
                        end

                        Library:Animate(Star, { ImageTransparency = On and 0 or (Card.Hovering and 0.25 or 1) })
                    else
                        Library:Animate(Diamond, { BackgroundTransparency = On and 0 or 1 })
                        Library:Animate(DiamondStroke, { Transparency = (On or Card.Hovering) and 0 or 1 })
                    end
                end

                if not StarReady then
                    -- fetch both, then switch over
                    task.spawn(function()
                        if Library:GetIcon("star") and Library:GetIcon("star-filled") and Star.Parent then
                            StarReady = true
                            Card:RefreshFav()
                        end
                    end)
                end

                FavButton.MouseButton1Click:Connect(function()
                    if not Skin then return end
                    Changer:SetFavorite(Item.Name, Skin.Name, not IsFav(Item, Skin))
                end)

                -- pops in, grows a touch under the mouse
                local Scale = Library:Create("UIScale", { Scale = 0.9; Parent = Card.Frame; })

                local function Paint()
                    Card:RefreshFav()

                    local On = Card.Selected or Card.Hovering
                    Library:Animate(Card.Stroke, {
                        Color = On and Library.AccentColor or Library.OutlineColor,
                        Transparency = (Card.Hovering and not Card.Selected) and 0.45 or 0,
                    })
                    Library.RegistryMap[Card.Stroke].Properties.Color = Card.Selected and "AccentColor" or "OutlineColor"
                end

                function Card:SetSelected(Selected)
                    Card.Selected = Selected
                    Paint()
                end

                local Region = Library:Create("TextButton", {
                    BackgroundTransparency = 1;
                    Size = UDim2.fromScale(1, 1);
                    Text = "";
                    ZIndex = Z + 5;
                    Parent = Card.Frame;
                })

                local function Hover(On)
                    if Card.Hovering == On then return end
                    Card.Hovering = On
                    Library:Animate(Scale, { Scale = On and 1.03 or 1 })
                    Paint()
                end

                Region.MouseEnter:Connect(function() Hover(true) end)
                Region.MouseLeave:Connect(function() Hover(false) end)
                FavButton.MouseEnter:Connect(function() Hover(true) end)

                -- click previews, double-click equips, right-click equips or removes
                Region.MouseButton1Click:Connect(function()
                    local Now = os.clock()
                    local Double = LastClick.Card == Card and Now - LastClick.Time < 0.35
                    LastClick.Card, LastClick.Time = Card, Now

                    if View.Item ~= Item then
                        View.Item = Item
                        RefreshItems()
                    end

                    Select(Item, Skin)

                    if Double and not (Skin and Skin.Locked) then
                        if Skin then
                            Changer:Equip(Item.Name, Skin.Name, View.Wear)
                        else
                            Changer:Unequip(Item.Name)
                        end
                    end
                end)

                Region.MouseButton2Click:Connect(function()
                    if Skin and Skin.Locked then return end

                    if Skin and not IsEquipped(Item, Skin) then
                        Changer:Equip(Item.Name, Skin.Name, tonumber(Skin.Wear) or 0.05)
                    else
                        Changer:Unequip(Item.Name)
                    end
                end)

                Card:SetSelected(View.Item == Item and View.Selected == Skin)

                -- stagger the pop-in a little per card
                task.delay(math.min(Order, 12) * 0.018, function()
                    if Scale.Parent then
                        Library:Animate(Scale, { Scale = Card.Hovering and 1.03 or 1 }, 1.4)
                    end
                end)

                table.insert(Cards, Card)
                return Card
            end

            local function SortSkins(List)
                table.sort(List, function(A, B)
                    if View.Sort == "Rarity" then
                        local RA = RarityRank[A.Skin.Rarity] or 0
                        local RB = RarityRank[B.Skin.Rarity] or 0
                        if RA ~= RB then return RA > RB end
                    end
                    return A.Skin.Name < B.Skin.Name
                end)
            end

            function RefreshGrid()
                for _, Card in next, Cards do
                    Card.Display:Destroy()
                    Card.Frame:Destroy()
                end
                table.clear(Cards)

                SortButton.Text = "Sort: " .. string.lower(View.Sort)

                local Query = string.lower(View.Search)
                local Global = Query ~= "" or View.Favorites
                local List = {}

                local function Keep(Item, Skin)
                    if View.Rarity and Skin.Rarity ~= View.Rarity then return false end
                    if View.Favorites and not IsFav(Item, Skin) then return false end

                    if Query ~= "" then
                        return string.find(string.lower(Item.Name), Query, 1, true) ~= nil
                            or string.find(string.lower(Skin.Name), Query, 1, true) ~= nil
                    end

                    return true
                end

                if Global then
                    -- search and favourites run over every item in every category
                    for _, Category in next, Categories do
                        for _, Item in next, Category.Items do
                            for _, Skin in next, Item.Skins do
                                if Keep(Item, Skin) then
                                    table.insert(List, { Item = Item, Skin = Skin })
                                end
                            end
                        end
                    end
                elseif View.Item then
                    for _, Skin in next, View.Item.Skins do
                        if Keep(View.Item, Skin) then
                            table.insert(List, { Item = View.Item, Skin = Skin })
                        end
                    end

                    -- the stock card, unless a filter is on
                    if not View.Rarity then
                        MakeCard(View.Item, nil, 0, false)
                    end
                end

                SortSkins(List)

                local Plural = #List == 1 and "" or "s"
                if Query ~= "" then
                    CountLabel.Text = #List .. " result" .. Plural
                elseif View.Favorites then
                    CountLabel.Text = #List .. " favourite" .. Plural
                elseif View.Item then
                    CountLabel.Text = View.Item.Name .. "  ·  " .. #List .. " skin" .. Plural
                else
                    CountLabel.Text = ""
                end

                for Order, Entry in next, List do
                    MakeCard(Entry.Item, Entry.Skin, Order, Global)
                end

                EmptyGrid.Text = View.Favorites and Query == "" and "No favourites yet" or "Nothing matches"
                EmptyGrid.Visible = #Cards == 0 and (Global or View.Rarity ~= nil)
                Grid.CanvasPosition = Vector2.zero
                RefreshCards()
            end

            local function BuildCategories()
                for _, Entry in next, CategoryButtons do Entry.Frame:Destroy() end
                table.clear(CategoryButtons)

                for Order, Category in next, Categories do
                    local Entry = { Category = Category, Hovering = false }

                    local Width = Library:GetTextBounds(Category.Name, Library.Font, 14) + 4

                    Entry.Frame = Library:Create("Frame", {
                        BackgroundTransparency = 1;
                        LayoutOrder = Order;
                        Size = UDim2.new(0, Width, 1, 0);
                        ZIndex = Z;
                        Parent = Tabs;
                    })

                    Entry.Label = Text({
                        Size = UDim2.new(1, 0, 1, -3);
                        Text = Category.Name;
                        TextSize = 14;
                        TextTruncate = Enum.TextTruncate.None;
                        TextXAlignment = Enum.TextXAlignment.Center;
                        ZIndex = Z;
                        Parent = Entry.Frame;
                    })

                    Entry.Underline = Library:Create("Frame", {
                        AnchorPoint = Vector2.new(0, 1);
                        BackgroundColor3 = Library.AccentColor;
                        BackgroundTransparency = 1;
                        BorderSizePixel = 0;
                        Position = UDim2.fromScale(0, 1);
                        Size = UDim2.new(1, 0, 0, 2);
                        ZIndex = Z;
                        Parent = Entry.Frame;
                    })

                    Library:AddToRegistry(Entry.Underline, { BackgroundColor3 = "AccentColor"; })

                    local Region = Library:Create("TextButton", {
                        BackgroundTransparency = 1;
                        Size = UDim2.fromScale(1, 1);
                        Text = "";
                        ZIndex = Z + 1;
                        Parent = Entry.Frame;
                    })

                    Region.MouseEnter:Connect(function() Entry.Hovering = true RefreshCategories() end)
                    Region.MouseLeave:Connect(function() Entry.Hovering = false RefreshCategories() end)

                    Region.MouseButton1Click:Connect(function()
                        View:SetCategory(Category)
                    end)

                    table.insert(CategoryButtons, Entry)
                end

                RefreshCategories()
            end

            function View:SetCategory(Category)
                View.Category = Category
                View.Search = ""
                View.Favorites = false
                SearchBox.Text = ""
                if View.UpdateFilters then View.UpdateFilters() end

                local First = Category and Category.Items[1]
                local Entry = EquippedEntry(First)

                View.Item = First
                BuildItems()
                RefreshGrid()
                Select(First, Entry and First.SkinsByName[Entry.Skin] or nil)
                RefreshCategories()
                ItemList.CanvasPosition = Vector2.zero
            end

            local function RefreshCounter()
                local Equipped, Total = Changer:CountEquipped()
                CounterLabel.Text = Equipped .. " / " .. Total .. " equipped"
            end

            local function RefreshFilters()
                Library:Animate(FavToggle, {
                    TextColor3 = View.Favorites and Library.AccentColor or Library.FontColor,
                    TextTransparency = View.Favorites and 0 or 0.4,
                })
                Library.RegistryMap[FavToggle].Properties.TextColor3 = View.Favorites and "AccentColor" or "FontColor"

                for _, Dot in next, RarityDots do
                    local On = View.Rarity == Dot.Name
                    Library:Animate(Dot.Frame, {
                        BackgroundTransparency = (View.Rarity == nil or On) and 0 or 0.7,
                        Size = On and UDim2.fromOffset(12, 12) or UDim2.fromOffset(9, 9),
                    })
                    Dot.Stroke.Transparency = On and 0 or 1
                end
            end

            View.UpdateFilters = RefreshFilters

            -- the view is drawn at 1/Scale of its frame and scaled back up, so it
            -- always fills the frame exactly, just bigger or smaller inside
            local RootScale = Library:Create("UIScale", { Scale = 1; Parent = Root; })

            function View:SetScale(Scale)
                RootScale.Scale = Scale
                Root.Size = UDim2.fromScale(1 / Scale, 1 / Scale)
                ScaleLabel.Text = math.floor(Scale * 100 + 0.5) .. "%"
                task.defer(FitGrid)
            end

            function View:RefreshEquipped()
                RefreshItems()
                RefreshCards()
                RefreshPreviewInfo()
                RefreshCounter()
            end

            function View:RefreshFavorites()
                if View.Favorites then
                    RefreshGrid()
                else
                    for _, Card in next, Cards do Card:RefreshFav() end
                end
            end

            function View:RefreshLocks()
                for _, Card in next, Cards do Card:RefreshLock() end
                RefreshPreviewInfo()
            end

            function View:Rebuild()
                PreviewKey = nil
                BuildCategories()
                View:SetCategory(Categories[1])
            end

            --// Input: search, sort, wear, equip \\--
            SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
                if SearchBox.Text == View.Search then return end
                View.Search = SearchBox.Text
                RefreshGrid()
                RefreshCategories()
            end)

            SearchBox.Focused:Connect(function()
                Library:Animate(SearchFrame:FindFirstChildOfClass("UIStroke"), { Color = Library.AccentColor })
            end)

            SearchBox.FocusLost:Connect(function()
                Library:Animate(SearchFrame:FindFirstChildOfClass("UIStroke"), { Color = Library.OutlineColor })
            end)

            FavRegion.MouseButton1Click:Connect(function()
                View.Favorites = not View.Favorites
                RefreshFilters()
                RefreshGrid()
                RefreshCategories()
            end)

            for Order, Rarity in next, RarityList do
                local Dot = { Name = Rarity.Name }

                local Slot = Library:Create("Frame", {
                    BackgroundTransparency = 1;
                    LayoutOrder = Order;
                    Size = UDim2.fromOffset(10, 14);
                    ZIndex = Z;
                    Parent = Dots;
                })

                Dot.Frame = Library:Create("Frame", {
                    AnchorPoint = Vector2.new(0.5, 0.5);
                    BackgroundColor3 = Rarity.Color;
                    BorderSizePixel = 0;
                    Position = UDim2.fromScale(0.5, 0.5);
                    Size = UDim2.fromOffset(9, 9);
                    ZIndex = Z;
                    Parent = Slot;
                })

                Library:Create("UICorner", { CornerRadius = UDim.new(1, 0); Parent = Dot.Frame; })
                Dot.Stroke = Library:Create("UIStroke", { Color = Color3.new(1, 1, 1); Transparency = 1; Parent = Dot.Frame; })

                local Region = Library:Create("TextButton", {
                    BackgroundTransparency = 1;
                    Size = UDim2.fromScale(1, 1);
                    Text = "";
                    ZIndex = Z + 1;
                    Parent = Slot;
                })

                Library:AddToolTip(Rarity.Name, nil, Region)

                Region.MouseButton1Click:Connect(function()
                    View.Rarity = View.Rarity ~= Rarity.Name and Rarity.Name or nil
                    RefreshFilters()
                    RefreshGrid()
                end)

                table.insert(RarityDots, Dot)
            end

            RandomButton.Region.MouseButton1Click:Connect(function()
                Changer:Randomize()

                if View.Item then
                    local Entry = EquippedEntry(View.Item)
                    Select(View.Item, Entry and View.Item.SkinsByName[Entry.Skin] or nil)
                end
            end)

            -- reset all asks once: the first click arms it for two seconds
            local ResetArmed = 0

            ResetAllButton.Region.MouseButton1Click:Connect(function()
                if os.clock() - ResetArmed > 2 then
                    ResetArmed = os.clock()
                    ResetAllButton.Label.Text = "Sure?"

                    task.delay(2, function()
                        if os.clock() - ResetArmed >= 2 then
                            ResetAllButton.Label.Text = "Reset all"
                        end
                    end)

                    return
                end

                ResetArmed = 0
                ResetAllButton.Label.Text = "Reset all"
                Changer:Reset()

                if View.Item then Select(View.Item, nil) end
            end)

            SortRegion.MouseButton1Click:Connect(function()
                View.Sort = View.Sort == "Rarity" and "Name" or "Rarity"
                RefreshGrid()
            end)

            local WearDragging = false

            local function WearFromMouse()
                local X = (Mouse.X - WearTrack.AbsolutePosition.X) / math.max(WearTrack.AbsoluteSize.X, 1)
                SetWear(math.floor(math.clamp(X, 0, 1) * 1000 + 0.5) / 1000)
                RefreshPreviewInfo()
            end

            WearRegion.InputBegan:Connect(function(Input)
                if Input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
                WearDragging = true
                WearFromMouse()
            end)

            EquipButton.Region.MouseButton1Click:Connect(function()
                if not EquipButton.Enabled or not View.Item then return end

                if View.Selected then
                    Changer:Equip(View.Item.Name, View.Selected.Name, View.Wear)
                else
                    Changer:Unequip(View.Item.Name)
                end
            end)

            ResetButton.Region.MouseButton1Click:Connect(function()
                if not ResetButton.Enabled or not View.Item then return end
                Changer:Unequip(View.Item.Name)
                Select(View.Item, nil)
            end)

            --// Stage: drag to turn, scroll to zoom, double-click to reset \\--
            local StageRegion = Library:Create("TextButton", {
                BackgroundTransparency = 1;
                Size = UDim2.fromScale(1, 1);
                Text = "";
                ZIndex = Z + 4;
                Parent = Stage;
            })

            local TurnX, LastStageClick = 0, 0

            StageRegion.InputBegan:Connect(function(Input)
                if Input.UserInputType ~= Enum.UserInputType.MouseButton1 or not Big.Model then return end

                local Now = os.clock()
                if Now - LastStageClick < 0.3 then
                    Big.Yaw, Big.Zoom = 0, 1
                    Big:Fit()
                    LastStageClick = 0
                    return
                end

                LastStageClick = Now
                View.Dragging = true
                TurnX = Mouse.X
            end)

            StageRegion.InputChanged:Connect(function(Input)
                if Input.UserInputType ~= Enum.UserInputType.MouseWheel or not Big.Model then return end

                Big.Zoom = math.clamp(Big.Zoom + (Input.Position.Z > 0 and 0.12 or -0.12), 0.6, 2.5)
                Big:Fit()
            end)

            Library:GiveSignal(InputService.InputChanged:Connect(function(Input)
                if Input.UserInputType ~= Enum.UserInputType.MouseMovement then return end

                if View.Dragging then
                    local Delta = Mouse.X - TurnX
                    TurnX = Mouse.X

                    if Delta ~= 0 then
                        Big.Yaw = Big.Yaw - math.rad(Delta * 0.8)
                        Big:Fit()
                    end
                elseif WearDragging then
                    WearFromMouse()
                end
            end))

            Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
                if Input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end

                View.Dragging = false

                if WearDragging then
                    WearDragging = false

                    -- changing the wear of the equipped skin applies on release
                    local Entry = EquippedEntry(View.Item)
                    if View.Selected and Entry and Entry.Skin == View.Selected.Name then
                        Changer:Equip(View.Item.Name, View.Selected.Name, View.Wear)
                    end
                end
            end))

            -- slow turn while nobody is dragging; skipped when the view is hidden
            function View:Spin(Delta)
                if not Info.AutoSpin or View.Dragging or not Big.Model then return end
                if not IsShown(Root) then return end

                Big.Yaw = Big.Yaw + Delta * 0.5
                Big:Fit()
            end

            View:Rebuild()
            View:SetScale(Changer.Scale or 1)
            FitGrid()
            RefreshFilters()
            RefreshCounter()

            table.insert(Changer.Views, View)
            return View
        end

        -- one render connection per changer, for every view it has
        local LastSpin = 0
        Library:GiveSignal(RunService.RenderStepped:Connect(function(Delta)
            if #Changer.Views == 0 or Library.Unloaded then return end

            -- 30 updates a second is plenty for a slow turn
            LastSpin = LastSpin + Delta
            if LastSpin < 1 / 30 then return end

            for _, View in next, Changer.Views do
                pcall(View.Spin, View, LastSpin)
            end

            LastSpin = 0
        end))

        -- Puts a view inside any frame you made yourself.
        function Changer:Mount(Parent, ZIndex)
            return CreateView(Parent, ZIndex or 3)
        end

        --// As its own panel, opened from the quick bar \\--
        function Changer:AttachToQuickBar(PanelInfo)
            if Changer.Panel then return Changer.Panel end

            PanelInfo = Library:Validate(PanelInfo or {}, {
                Title = Info.Title,
                Button = Info.Title,
                Size = Vector2.new(640, 440),
                Icon = "brush",
                Open = false,
            })

            local Panel = { Open = false }

            local Outer = Library:Create("Frame", {
                BackgroundColor3 = Library.MainColor;
                BorderSizePixel = 0;
                Position = UDim2.new(0.5, -PanelInfo.Size.X / 2, 0.5, -PanelInfo.Size.Y / 2);
                Size = UDim2.fromOffset(PanelInfo.Size.X, PanelInfo.Size.Y);
                Visible = false;
                ZIndex = 150;
                Parent = ScreenGui;
            })

            Library:AddToRegistry(Outer, { BackgroundColor3 = "MainColor"; })
            Library:RegisterStroke(Outer, "AccentColor")
            Library:RegisterCorner(Outer, 1)

            local Title = Text({
                Position = UDim2.fromOffset(12, 0);
                Size = UDim2.new(1, -50, 0, 30);
                Text = PanelInfo.Title;
                TextSize = 15;
                ZIndex = 151;
                Parent = Outer;
            })

            local Close = Text({
                AnchorPoint = Vector2.new(1, 0);
                Position = UDim2.new(1, -6, 0, 0);
                Size = UDim2.fromOffset(26, 30);
                Text = "×";
                TextSize = 18;
                TextTransparency = 0.4;
                TextXAlignment = Enum.TextXAlignment.Center;
                ZIndex = 152;
                Parent = Outer;
            })

            local CloseRegion = Library:Create("TextButton", {
                BackgroundTransparency = 1;
                Size = UDim2.fromScale(1, 1);
                Text = "";
                ZIndex = 153;
                Parent = Close;
            })

            local CloseIcon = Library:CreateIcon(nil, {
                AnchorPoint = Vector2.new(0.5, 0.5);
                ImageTransparency = 0.4;
                Position = UDim2.fromScale(0.5, 0.5);
                Size = UDim2.fromOffset(13, 13);
                ZIndex = 152;
                Parent = Close;
            })

            Library:SetIcon(CloseIcon, "close", function() Close.TextTransparency = 1 end)

            CloseRegion.MouseEnter:Connect(function()
                Library:Animate(CloseIcon, { ImageTransparency = 0 })
                if CloseIcon.Image == "" then Library:Animate(Close, { TextTransparency = 0 }) end
            end)

            CloseRegion.MouseLeave:Connect(function()
                Library:Animate(CloseIcon, { ImageTransparency = 0.4 })
                if CloseIcon.Image == "" then Library:Animate(Close, { TextTransparency = 0.4 }) end
            end)

            local TitleLine = Library:Create("Frame", {
                BackgroundColor3 = Library.OutlineColor;
                BorderSizePixel = 0;
                Position = UDim2.fromOffset(0, 30);
                Size = UDim2.new(1, 0, 0, 1);
                ZIndex = 151;
                Parent = Outer;
            })

            Library:AddToRegistry(TitleLine, { BackgroundColor3 = "OutlineColor"; })

            local Body = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.fromOffset(10, 40);
                Size = UDim2.new(1, -20, 1, -50);
                ZIndex = 151;
                Parent = Outer;
            })

            Library:MakeDraggable(Outer, 30)
            Library:MakeResizable(Outer, Vector2.new(520, 360))

            Panel.Frame = Outer
            Panel.View = CreateView(Body, 152)

            -- only usable while the menu is open (that is when the mouse is free)
            local function Update()
                Outer.Visible = Panel.Open and Library.Toggled
                if Library.RefreshQuickBar then Library.RefreshQuickBar() end
            end

            function Panel:SetOpen(Open)
                Panel.Open = Open and true or false
                Update()
            end

            function Changer:SetPanelOpen(Open) Panel:SetOpen(Open) end
            function Changer:TogglePanel() Panel:SetOpen(not Panel.Open) end

            CloseRegion.MouseButton1Click:Connect(function() Panel:SetOpen(false) end)

            table.insert(Library.MenuToggleCallbacks, Update)

            if Library.AddQuickBarButton then
                Library.AddQuickBarButton(PanelInfo.Button, function() return Panel.Open end, function()
                    Panel:SetOpen(not Panel.Open)
                end, PanelInfo.Icon)
            end

            Panel:SetOpen(PanelInfo.Open)
            Changer.Panel = Panel
            return Panel
        end

        Changer.Scale = math.clamp(tonumber(Info.Scale) or 1, 0.7, 1.4)
        Changer:SetValue(Info.Default)
        Options[Idx] = Changer

        return Changer
    end
end

--// Repo assets by path (cursors, seasonal art, sounds) \\--
do
    local AssetCache, AssetPending = {}, {}

    -- RelPath is relative to assets/, e.g. "cursors/arrow.png". Yields while it
    -- downloads; returns a content id or nil. Quiet skips the warning.
    function Library:GetAsset(RelPath, Quiet)
        if AssetCache[RelPath] ~= nil then return AssetCache[RelPath] or nil end

        if AssetPending[RelPath] then
            while AssetPending[RelPath] do task.wait() end
            return AssetCache[RelPath] or nil
        end

        if not (writefile and isfile and makefolder and isfolder and getcustomasset) then
            AssetCache[RelPath] = false
            return nil
        end

        AssetPending[RelPath] = true

        local Ok, Result = pcall(function()
            local Path = (Library.Folder or "EasyLibrary") .. "/assets"
            local Versioned = Path .. "/v" .. tostring(Library.AssetVersion)
            local Parts = string.split(RelPath, "/")

            if not isfolder(Library.Folder or "EasyLibrary") then makefolder(Library.Folder or "EasyLibrary") end
            if not isfolder(Path) then makefolder(Path) end
            Path = Versioned
            if not isfolder(Path) then makefolder(Path) end

            for Index = 1, #Parts - 1 do
                Path = Path .. "/" .. Parts[Index]
                if not isfolder(Path) then makefolder(Path) end
            end

            Path = Path .. "/" .. Parts[#Parts]

            if not isfile(Path) then
                local Data = game:HttpGet(Library.AssetBase .. RelPath)
                assert(typeof(Data) == "string" and #Data > 100 and not string.find(Data, "^404"), "not found")
                writefile(Path, Data)
            end

            return getcustomasset(Path)
        end)

        AssetPending[RelPath] = nil
        AssetCache[RelPath] = Ok and Result or false

        if not Ok and not Quiet then
            warn("[EasyLibrary] asset " .. RelPath .. ": " .. tostring(Result))
        end

        return Ok and Result or nil
    end
end

--// Cursor: drawn as an image while the menu is open \\--
do
    Library.CursorStyle = "Arrow"
    Library.CursorColor = nil        -- nil follows the accent colour
    Library.CursorSize = 1

    -- File in assets/cursors, size in pixels, and the hot spot (0..1 of the image)
    local Styles = {
        Arrow     = { File = "arrow",     Size = 22, Hot = Vector2.new(6 / 64, 5 / 64) },
        Triangle  = { File = "triangle",  Size = 20, Hot = Vector2.new(6 / 64, 6 / 64) },
        Dot       = { File = "dot",       Size = 14, Hot = Vector2.new(0.5, 0.5) },
        Ring      = { File = "ring",      Size = 26, Hot = Vector2.new(0.5, 0.5) },
        Crosshair = { File = "crosshair", Size = 28, Hot = Vector2.new(0.5, 0.5) },
        Plus      = { File = "plus",      Size = 22, Hot = Vector2.new(0.5, 0.5) },
    }

    Library.CursorStyles = { "Arrow", "Triangle", "Dot", "Ring", "Crosshair", "Plus" }

    local CursorImage = Library:Create("ImageLabel", {
        BackgroundTransparency = 1;
        Image = "";
        Visible = false;
        ZIndex = 100000;
        Parent = ScreenGui;
    })

    local Binding = "EasyLibraryCursor" .. string.sub(tostring({}), 10)
    local Bound = false
    local OldIcon = nil
    local Loaded = nil

    local function LoadStyle()
        local Style = Styles[Library.CursorStyle] or Styles.Arrow
        local Want = Style.File
        Loaded = nil

        task.spawn(function()
            local Id = Library:GetAsset("cursors/" .. Want .. ".png")
            if Id and (Styles[Library.CursorStyle] or Styles.Arrow).File == Want then
                CursorImage.Image = Id
                Loaded = Want
            end
        end)
    end

    function Library:SetCursorStyle(Style)
        Library.CursorStyle = Styles[Style] and Style or "Arrow"
        LoadStyle()
    end

    function Library:SetCursorColor(Colour)
        Library.CursorColor = typeof(Colour) == "Color3" and Colour or nil
    end

    function Library:SetCursorSize(Size)
        Library.CursorSize = math.clamp(tonumber(Size) or 1, 0.5, 2)
    end

    -- ShowCustomCursor = false uses the normal mouse instead
    function Library:SetCustomCursor(Enabled)
        Library.ShowCustomCursor = Enabled ~= false
    end

    local function Stop()
        if not Bound then return end
        Bound = false

        CursorImage.Visible = false
        pcall(function() RunService:UnbindFromRenderStep(Binding) end)

        if OldIcon ~= nil then
            InputService.MouseIconEnabled = OldIcon
            OldIcon = nil
        end
    end

    function Library:StartCursor()
        if Bound then return end
        Bound = true

        if not Loaded then LoadStyle() end
        OldIcon = InputService.MouseIconEnabled

        local Step

        RunService:BindToRenderStep(Binding, Enum.RenderPriority.Camera.Value - 1, function()
            -- an error here would repeat every frame; give the mouse back instead
            local Ok, Error = pcall(Step)
            if not Ok then
                warn("[EasyLibrary] cursor stopped: " .. tostring(Error))
                Library.ShowCustomCursor = false
                Stop()
            end
        end)

        Step = function()
            if not Library.Toggled or Library.Unloaded or not ScreenGui.Parent then
                Stop()
                return
            end

            -- no image yet (or no custom cursor): leave the normal mouse on
            local Show = Library.ShowCustomCursor and Loaded ~= nil
            InputService.MouseIconEnabled = not Show
            CursorImage.Visible = Show

            if Show then
                local Style = Styles[Library.CursorStyle] or Styles.Arrow
                local Size = math.floor(Style.Size * Library.CursorSize + 0.5)

                CursorImage.AnchorPoint = Style.Hot
                CursorImage.Size = UDim2.fromOffset(Size, Size)
                CursorImage.Position = UDim2.fromOffset(Mouse.X, Mouse.Y)
                CursorImage.ImageColor3 = Library.CursorColor or Library.AccentColor
            end
        end
    end

    LoadStyle()
end

--// Seasons: winter and halloween looks for the menu \\--
do
    Library.Season = nil              -- "Winter", "Halloween" or nil
    Library.SeasonEffects = true      -- snow, leaves, bats, decorations
    Library.SeasonColors = true       -- the season's own colours

    local Palettes = {
        Winter = {
            FontColor = Color3.fromRGB(222, 233, 243),
            MainColor = Color3.fromRGB(24, 31, 41),
            AccentColor = Color3.fromRGB(160, 214, 255),
            BackgroundColor = Color3.fromRGB(17, 23, 31),
            OutlineColor = Color3.fromRGB(43, 56, 72),
        },
        Halloween = {
            FontColor = Color3.fromRGB(232, 222, 205),
            MainColor = Color3.fromRGB(29, 22, 31),
            AccentColor = Color3.fromRGB(255, 122, 26),
            BackgroundColor = Color3.fromRGB(20, 15, 22),
            OutlineColor = Color3.fromRGB(58, 42, 61),
        },
    }

    Library.SeasonPalettes = Palettes
    local ColorKeys = { "FontColor", "MainColor", "AccentColor", "BackgroundColor", "OutlineColor" }
    local Saved = nil

    local function ApplyColors()
        local Palette = Library.SeasonColors and Palettes[Library.Season]

        if Palette then
            if not Saved then
                Saved = {}
                for _, Key in next, ColorKeys do Saved[Key] = Library[Key] end
            end

            for _, Key in next, ColorKeys do Library[Key] = Palette[Key] end
        elseif Saved then
            for _, Key in next, ColorKeys do Library[Key] = Saved[Key] end
            Saved = nil
        else
            return
        end

        Library.AccentColorDark = Library:GetDarkerColor(Library.AccentColor)
        Library:UpdateColorsUsingRegistry()

        -- the theme's colour pickers show the colours actually in use
        for _, Key in next, ColorKeys do
            local Picker = Options[Key]
            if Picker and Picker.SetValueRGB and Picker.Value ~= Library[Key] then
                pcall(Picker.SetValueRGB, Picker, Library[Key])
            end
        end
    end

    --// Decorations \\--
    local Decor = nil          -- everything for the current season
    local Connection = nil

    local function Clear()
        if Connection then
            Connection:Disconnect()
            Connection = nil
        end

        if Decor then
            for _, Instance in next, Decor.Instances do
                pcall(function() Instance:Destroy() end)
            end
            Decor = nil
        end
    end

    local function Image(Props, Asset)
        local Label = Library:Create("ImageLabel", {
            BackgroundTransparency = 1;
            Image = "";
            ScaleType = Enum.ScaleType.Fit;
        })

        Library:Create(Label, Props)

        task.spawn(function()
            local Id = Library:GetAsset("seasons/" .. Asset .. ".png")
            if Id and Label.Parent then Label.Image = Id end
        end)

        return Label
    end

    local function Build(Window)
        Clear()

        local Season = Library.Season
        if not Season or not Library.SeasonEffects or not Window then return end

        Decor = { Instances = {}, Updates = {} }

        local function Keep(Instance)
            table.insert(Decor.Instances, Instance)
            return Instance
        end

        local function OnFrame(Func)
            table.insert(Decor.Updates, Func)
        end

        local Rng = Random.new()

        -- everything inside the window goes on one clipped layer
        local Layer = Keep(Library:Create("Frame", {
            BackgroundTransparency = 1;
            ClipsDescendants = true;
            Name = "SeasonLayer";
            Size = UDim2.fromScale(1, 1);
            ZIndex = 60;
            Parent = Window;
        }))

        -- a soft tint around the edges of the window
        Image({
            ImageColor3 = Season == "Winter" and Color3.fromRGB(170, 215, 255) or Color3.fromRGB(130, 60, 190);
            ImageTransparency = 0.8;
            ScaleType = Enum.ScaleType.Slice;
            SliceCenter = Rect.new(44, 44, 84, 84);
            Size = UDim2.fromScale(1, 1);
            ZIndex = 60;
            Parent = Layer;
        }, "vignette")

        --// Falling things \\--
        local Particles = {}

        local function Fall(Count, Asset, MinSize, MaxSize, MinSpeed, MaxSpeed, MinFade, MaxFade, Spin, Colours)
            for _ = 1, Count do
                local Size = Rng:NextNumber(MinSize, MaxSize)

                table.insert(Particles, {
                    X = Rng:NextNumber(0, 1),
                    Y = Rng:NextNumber(-0.1, 1),
                    Speed = Rng:NextNumber(MinSpeed, MaxSpeed),
                    Sway = Rng:NextNumber(4, 16),
                    Phase = Rng:NextNumber(0, math.pi * 2),
                    Spin = Spin and Rng:NextNumber(-120, 120) or 0,
                    Image = Image({
                        AnchorPoint = Vector2.new(0.5, 0.5);
                        ImageColor3 = Colours and Colours[Rng:NextInteger(1, #Colours)] or Color3.new(1, 1, 1);
                        ImageTransparency = Rng:NextNumber(MinFade, MaxFade);
                        Rotation = Rng:NextNumber(0, 360);
                        Size = UDim2.fromOffset(Size, Size);
                        ZIndex = 61;
                        Parent = Layer;
                    }, Asset),
                })
            end
        end

        OnFrame(function(Delta, Clock, Area)
            for _, P in next, Particles do
                P.Y = P.Y + (P.Speed * Delta) / Area.Y

                if P.Y > 1.05 then
                    P.Y = -0.05
                    P.X = Rng:NextNumber(0, 1)
                end

                P.Image.Position = UDim2.fromOffset(P.X * Area.X + math.sin(Clock * 1.1 + P.Phase) * P.Sway, P.Y * Area.Y)

                if P.Spin ~= 0 then
                    P.Image.Rotation = (P.Image.Rotation + P.Spin * Delta) % 360
                end
            end
        end)

        if Season == "Winter" then
            -- far snow (soft dots) and near snow (flakes)
            Fall(24, "softdot", 3, 6, 10, 22, 0.35, 0.65, false)
            Fall(12, "winter/flake", 8, 14, 24, 44, 0.15, 0.45, true)

            -- snow on the roof, frost in two corners, a hat on the corner
            Keep(Image({
                Position = UDim2.new(0, 0, 0, -8);
                ScaleType = Enum.ScaleType.Tile;
                Size = UDim2.new(1, 0, 0, 16);
                TileSize = UDim2.fromOffset(128, 16);
                ZIndex = 62;
                Parent = Window;
            }, "winter/cap"))

            Image({
                ImageTransparency = 0.75;
                Size = UDim2.fromOffset(70, 70);
                ZIndex = 61;
                Parent = Layer;
            }, "winter/frost")

            Image({
                AnchorPoint = Vector2.new(1, 1);
                ImageTransparency = 0.72;
                Position = UDim2.fromScale(1, 1);
                Rotation = 180;
                Size = UDim2.fromOffset(70, 70);
                ZIndex = 61;
                Parent = Layer;
            }, "winter/frost")

            Keep(Image({
                AnchorPoint = Vector2.new(0.5, 0.5);
                Position = UDim2.fromOffset(10, -9);
                Rotation = -18;
                Size = UDim2.fromOffset(40, 40);
                ZIndex = 64;
                Parent = Window;
            }, "winter/hat"))

            -- a drift of snow along the bottom
            Image({
                AnchorPoint = Vector2.new(0, 1);
                ImageTransparency = 0.15;
                Position = UDim2.fromScale(0, 1);
                ScaleType = Enum.ScaleType.Tile;
                Size = UDim2.new(1, 0, 0, 12);
                TileSize = UDim2.fromOffset(150, 12);
                ZIndex = 61;
                Parent = Layer;
            }, "winter/drift")

            -- fairy lights on a wire along the bottom edge
            local Strand = Keep(Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 0, 1, -2);
                Size = UDim2.new(1, 0, 0, 14);
                ZIndex = 62;
                Parent = Window;
            }))

            local Wire = Library:Create("Frame", {
                BackgroundColor3 = Color3.fromRGB(28, 60, 36);
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 1);
                ZIndex = 62;
                Parent = Strand;
            })

            local LightColours = {
                Color3.fromRGB(255, 80, 80), Color3.fromRGB(90, 225, 120),
                Color3.fromRGB(255, 205, 80), Color3.fromRGB(110, 170, 255),
            }

            local Lights = {}

            local function Lay()
                for _, Light in next, Lights do
                    Light.Glow:Destroy()
                    Light.Bulb:Destroy()
                end
                table.clear(Lights)

                local Width = Strand.AbsoluteSize.X
                local Step = 24

                for Index = 0, math.floor((Width - 12) / Step) do
                    local X = Index * Step + 12
                    local Colour = LightColours[Index % #LightColours + 1]

                    local Glow = Image({
                        AnchorPoint = Vector2.new(0.5, 0.5);
                        ImageColor3 = Colour;
                        Position = UDim2.fromOffset(X, 6);
                        Size = UDim2.fromOffset(20, 20);
                        ZIndex = 62;
                        Parent = Strand;
                    }, "glow")

                    local Bulb = Library:Create("Frame", {
                        AnchorPoint = Vector2.new(0.5, 0);
                        BackgroundColor3 = Colour;
                        BorderSizePixel = 0;
                        Position = UDim2.fromOffset(X, 2);
                        Size = UDim2.fromOffset(5, 8);
                        ZIndex = 63;
                        Parent = Strand;
                    })

                    Library:Create("UICorner", { CornerRadius = UDim.new(1, 0); Parent = Bulb; })

                    table.insert(Lights, { Glow = Glow, Bulb = Bulb, Phase = Index * 1.3 })
                end
            end

            Lay()
            Strand:GetPropertyChangedSignal("AbsoluteSize"):Connect(Lay)

            OnFrame(function(_, Clock)
                for _, Light in next, Lights do
                    local On = 0.5 + 0.5 * math.sin(Clock * 2 + Light.Phase)
                    Light.Glow.ImageTransparency = 0.35 + 0.5 * (1 - On)
                    Light.Bulb.BackgroundTransparency = 0.05 + 0.45 * (1 - On)
                end
            end)

            -- icicles under the quick bar, if it's there
            if Library.QuickBar then
                Keep(Image({
                    ImageTransparency = 0.1;
                    Position = UDim2.new(0, 6, 1, 0);
                    ScaleType = Enum.ScaleType.Tile;
                    Size = UDim2.new(1, -12, 0, 12);
                    TileSize = UDim2.fromOffset(80, 12);
                    ZIndex = 199;
                    Parent = Library.QuickBar;
                }, "winter/icicles"))
            end
        else
            Fall(12, "halloween/leaf", 10, 16, 22, 44, 0.15, 0.4, true, {
                Color3.fromRGB(235, 125, 35), Color3.fromRGB(195, 70, 30),
                Color3.fromRGB(240, 175, 55), Color3.fromRGB(150, 60, 40),
            })

            -- cobwebs in two corners
            Image({
                ImageTransparency = 0.62;
                Size = UDim2.fromOffset(78, 78);
                ZIndex = 61;
                Parent = Layer;
            }, "halloween/web")

            Image({
                AnchorPoint = Vector2.new(1, 1);
                ImageTransparency = 0.55;
                Position = UDim2.fromScale(1, 1);
                Rotation = 180;
                Size = UDim2.fromOffset(64, 64);
                ZIndex = 61;
                Parent = Layer;
            }, "halloween/web")

            -- fog rolling along the bottom, two layers going opposite ways
            local Fogs = {}

            for Index, Speed in next, { 14, -9 } do
                Fogs[Index] = {
                    Speed = Speed,
                    Offset = 0,
                    Image = Image({
                        AnchorPoint = Vector2.new(0, 1);
                        ImageColor3 = Index == 1 and Color3.fromRGB(175, 140, 215) or Color3.fromRGB(120, 90, 160);
                        ImageTransparency = Index == 1 and 0.55 or 0.4;
                        Position = UDim2.new(0, 0, 1, Index == 1 and 6 or 12);
                        ScaleType = Enum.ScaleType.Tile;
                        Size = UDim2.new(1, 256, 0, Index == 1 and 46 or 36);
                        TileSize = UDim2.fromOffset(256, Index == 1 and 46 or 36);
                        ZIndex = 61;
                        Parent = Layer;
                    }, "halloween/fog"),
                }
            end

            OnFrame(function(Delta)
                for Index, Fog in next, Fogs do
                    Fog.Offset = (Fog.Offset + Fog.Speed * Delta) % 256
                    Fog.Image.Position = UDim2.new(0, Fog.Offset - 256, 1, Index == 1 and 6 or 12)
                end
            end)

            -- moon on the corner, pumpkin with a flickering glow on the edge
            Keep(Image({
                AnchorPoint = Vector2.new(0.5, 0.5);
                ImageTransparency = 0.05;
                Position = UDim2.new(1, -8, 0, -6);
                Size = UDim2.fromOffset(30, 30);
                ZIndex = 62;
                Parent = Window;
            }, "halloween/moon"))

            local PumpkinGlow = Keep(Image({
                AnchorPoint = Vector2.new(0.5, 0.5);
                ImageColor3 = Color3.fromRGB(255, 140, 30);
                Position = UDim2.new(0, 24, 1, -6);
                Size = UDim2.fromOffset(64, 64);
                ZIndex = 61;
                Parent = Window;
            }, "glow"))

            Keep(Image({
                AnchorPoint = Vector2.new(0.5, 1);
                Position = UDim2.new(0, 24, 1, 8);
                Size = UDim2.fromOffset(34, 34);
                ZIndex = 62;
                Parent = Window;
            }, "halloween/pumpkin"))

            OnFrame(function(_, Clock)
                local Flicker = math.noise(Clock * 3, 0.5) * 0.5 + 0.5
                PumpkinGlow.ImageTransparency = 0.45 + 0.35 * Flicker
            end)

            -- a spider going up and down on its thread
            local Thread = Library:Create("Frame", {
                BackgroundColor3 = Color3.fromRGB(220, 220, 220);
                BackgroundTransparency = 0.55;
                BorderSizePixel = 0;
                Position = UDim2.new(1, -34, 0, 0);
                Size = UDim2.fromOffset(1, 40);
                ZIndex = 61;
                Parent = Layer;
            })

            -- greyish purple: a black spider vanishes on a dark menu
            local Spider = Image({
                AnchorPoint = Vector2.new(0.5, 0.15);
                ImageColor3 = Color3.fromRGB(125, 100, 150);
                Size = UDim2.fromOffset(22, 22);
                ZIndex = 61;
                Parent = Layer;
            }, "halloween/spider")

            OnFrame(function(_, Clock, Area)
                -- hangs at the right edge, never far into the menu
                local Length = 18 + (math.sin(Clock * 0.6) * 0.5 + 0.5) * 46
                Thread.Size = UDim2.fromOffset(1, Length)
                Spider.Position = UDim2.fromOffset(Area.X - 34, Length)
                Spider.Rotation = math.sin(Clock * 1.7) * 8
            end)

            -- bats flapping across now and then
            local Flyers = {}

            for Index = 1, 3 do
                table.insert(Flyers, {
                    T = -Index * 3.5,
                    Duration = Rng:NextNumber(4.5, 7),
                    Height = Rng:NextNumber(0.15, 0.6),
                    Rise = Rng:NextNumber(-0.25, 0.1),
                    Up = Image({
                        AnchorPoint = Vector2.new(0.5, 0.5);
                        ImageColor3 = Color3.fromRGB(150, 100, 210);
                        ImageTransparency = 0.15;
                        Size = UDim2.fromOffset(30, 19);
                        Visible = false;
                        ZIndex = 61;
                        Parent = Layer;
                    }, "halloween/bat-up"),
                    Down = Image({
                        AnchorPoint = Vector2.new(0.5, 0.5);
                        ImageColor3 = Color3.fromRGB(150, 100, 210);
                        ImageTransparency = 0.15;
                        Size = UDim2.fromOffset(30, 19);
                        Visible = false;
                        ZIndex = 61;
                        Parent = Layer;
                    }, "halloween/bat-down"),
                })
            end

            -- one ghost drifting up through the menu
            local Ghost = {
                T = -3,
                Duration = 12,
                X = Rng:NextNumber(0.2, 0.8),
                Image = Image({
                    AnchorPoint = Vector2.new(0.5, 0.5);
                    ImageTransparency = 1;
                    Size = UDim2.fromOffset(30, 30);
                    ZIndex = 61;
                    Parent = Layer;
                }, "halloween/ghost"),
            }

            OnFrame(function(Delta, _, Area)
                for _, Bat in next, Flyers do
                    Bat.T = Bat.T + Delta
                    local P = Bat.T / Bat.Duration

                    if P >= 1 then
                        Bat.T = -Rng:NextNumber(3, 8)
                        Bat.Height = Rng:NextNumber(0.15, 0.6)
                        Bat.Rise = Rng:NextNumber(-0.25, 0.1)
                        Bat.Up.Visible, Bat.Down.Visible = false, false
                    elseif P >= 0 then
                        local Flap = math.floor(Bat.T * 9) % 2 == 0
                        local Position = UDim2.fromOffset(
                            -30 + (Area.X + 60) * P,
                            (Bat.Height + Bat.Rise * P) * Area.Y + math.sin(Bat.T * 5) * 6
                        )

                        Bat.Up.Position, Bat.Down.Position = Position, Position
                        Bat.Up.Visible, Bat.Down.Visible = Flap, not Flap
                    end
                end

                Ghost.T = Ghost.T + Delta
                local P = Ghost.T / Ghost.Duration

                if P >= 1 then
                    Ghost.T = -Rng:NextNumber(4, 10)
                    Ghost.X = Rng:NextNumber(0.2, 0.8)
                    Ghost.Image.ImageTransparency = 1
                elseif P >= 0 then
                    Ghost.Image.Position = UDim2.fromOffset(
                        Ghost.X * Area.X + math.sin(Ghost.T * 1.3) * 20,
                        Area.Y + 30 - (Area.Y + 60) * P
                    )
                    -- fades in, then out
                    Ghost.Image.ImageTransparency = 0.5 + 0.5 * math.abs(P * 2 - 1)
                end
            end)
        end

        local Clock = 0

        Connection = RunService.RenderStepped:Connect(function(Delta)
            -- nothing to do while the menu is closed
            if not Window.Visible or Library.Unloaded then return end

            Clock = Clock + Delta
            local Area = Layer.AbsoluteSize
            if Area.X <= 0 or Area.Y <= 0 then return end

            for _, Update in next, Decor.Updates do
                local Ok, Error = pcall(Update, Delta, Clock, Area)

                -- one broken effect must not spam errors every frame
                if not Ok then
                    warn("[EasyLibrary] season effect stopped: " .. tostring(Error))
                    Clear()
                    return
                end
            end
        end)
    end

    local function CurrentWindow()
        return Library.WindowFrame
    end

    -- "Winter", "Halloween", "Auto" (by the date), or nil / "Off"
    function Library:SetSeason(Season)
        if Season == "Auto" then
            local Date = os.date("*t")
            if Date.month == 12 or Date.month <= 2 then
                Season = "Winter"
            elseif Date.month == 10 or (Date.month == 11 and Date.day <= 2) then
                Season = "Halloween"
            else
                Season = nil
            end
        end

        Library.Season = Palettes[Season] and Season or nil

        ApplyColors()
        Build(CurrentWindow())
    end

    function Library:SetSeasonEffects(Enabled)
        Library.SeasonEffects = Enabled ~= false
        Build(CurrentWindow())
    end

    function Library:SetSeasonColors(Enabled)
        Library.SeasonColors = Enabled ~= false
        ApplyColors()
    end

    -- the window may be made after SetSeason was called
    function Library:RefreshSeason()
        Build(CurrentWindow())
    end

    table.insert(Library.UnloadSignals, Clear)
end

--// Notifications \\--
do
    Library.LeftNotificationArea = Library:Create("Frame", {
        BackgroundTransparency = 1;
        Position = UDim2.new(0, 0, 0, 40);
        Size = UDim2.new(0, 300, 0, 200);
        ZIndex = 11000;
        Parent = ScreenGui;
    })

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, 4);
        FillDirection = Enum.FillDirection.Vertical;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = Library.LeftNotificationArea;
    })


    Library.RightNotificationArea = Library:Create("Frame", {
        AnchorPoint = Vector2.new(1, 0);
        BackgroundTransparency = 1;
        Position = UDim2.new(1, 0, 0, 40);
        Size = UDim2.new(0, 300, 0, 200);
        ZIndex = 11000;
        Parent = ScreenGui;
    })

    Library:Create("UIListLayout", {
        Padding = UDim.new(0, 4);
        FillDirection = Enum.FillDirection.Vertical;
        HorizontalAlignment = Enum.HorizontalAlignment.Right;
        SortOrder = Enum.SortOrder.LayoutOrder;
        Parent = Library.RightNotificationArea;
    })
        
    function Library:SetNotifySide(Side: string)
        Library.NotifySide = Side
    end

    function Library:Notify(...)
        local Data = {}
        local Info = select(1, ...)

        if typeof(Info) == "table" then
            Data.Title = Info.Title and tostring(Info.Title) or ""
            Data.Description = tostring(Info.Description)
            Data.Time = Info.Time or 5
            Data.SoundId = Info.SoundId
            Data.Steps = Info.Steps
            Data.Persist = Info.Persist
            Data.Icon = Info.Icon
            Data.IconColor = Info.IconColor
        else
            Data.Title = ""
            Data.Description = tostring(Info)
            Data.Time = select(2, ...) or 5
            Data.SoundId = select(3, ...)
        end
        Data.Destroyed = false

        local DeletedInstance = false
        local DeleteConnection = nil
        if typeof(Data.Time) == "Instance" then
            DeleteConnection = Data.Time.Destroying:Connect(function()
                DeletedInstance = true
                DeleteConnection:Disconnect()
                DeleteConnection = nil
            end)
        end

        local Side = string.lower(Library.NotifySide)
        local XSize, YSize = Library:GetTextBounds(Data.Description, Library.Font, 14)
        YSize = YSize + 7

        local NotifyOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Size = UDim2.new(0, 0, 0, YSize);
            ClipsDescendants = true;
            ZIndex = 11000;
            Visible = false;
            Name = "Notif";
            Parent = Side == "left" and Library.LeftNotificationArea or Library.RightNotificationArea;
        })

        local NotifyInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 11001;
            Parent = NotifyOuter;
        })

        Library:AddToRegistry(NotifyInner, {
            BackgroundColor3 = "MainColor";
            BorderColor3 = "OutlineColor";
        }, true)

        Library:RegisterStroke(NotifyInner, "OutlineColor")
        Library:RegisterCorner(NotifyInner, 0.8)
        Library:RegisterCorner(NotifyOuter, 0.8)

        local InnerFrame = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Position = UDim2.new(0, 1, 0, 1);
            Size = UDim2.new(1, -2, 1, -2);
            ZIndex = 11002;
            Parent = NotifyInner;
        })

        Library:RegisterCorner(InnerFrame, 0.8)

        local Gradient = Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
            Rotation = -90;
            Parent = InnerFrame;
        })

        Library:AddToRegistry(Gradient, {
            Color = function()
                return ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                    ColorSequenceKeypoint.new(1, Library.MainColor),
                })
            end
        })

        local ExtraWidth = 0
        local TextPosition = Side == "left" and UDim2.new(0, 4, 0, 0) or UDim2.new(1, -4, 0, 0)
        local TextSizeOffsetX = -4
        local TextSizeOffsetY = 0

        local IconLabel
        if Data.Icon then
            local ParsedIcon = Library:GetCustomIcon(Data.Icon)
            if ParsedIcon then
                ExtraWidth = ExtraWidth + 20
                TextSizeOffsetX = TextSizeOffsetX - 20
                TextSizeOffsetY = TextSizeOffsetY - 2

                if Side == "left" then
                    TextPosition = UDim2.new(0, 24, 0, 0)
                end

                IconLabel = Library:Create("ImageLabel", {
                    BackgroundTransparency = 1,
                    AnchorPoint = Vector2.new(0, 0.5),
                    Position = if Side == "left" then UDim2.new(0, 6, 0.5, 0) else UDim2.new(0, 4, 0.5, 0),
                    Size = UDim2.fromOffset(14, 14),
                    Image = ParsedIcon.Url,
                    ImageColor3 = Data.IconColor or Library.FontColor,
                    ImageRectOffset = ParsedIcon.ImageRectOffset,
                    ImageRectSize = ParsedIcon.ImageRectSize,
                    ZIndex = 11004,
                    Parent = InnerFrame,
                })
                
                if not Data.IconColor then
                    Library:AddToRegistry(IconLabel, {
                        ImageColor3 = "FontColor";
                    }, true)
                end
                
                if Side == "right" then
                    TextPosition = UDim2.new(1, -8, 0, 0)
                end
            end
        end

        local NotifyLabel = Library:CreateLabel({
            AnchorPoint = Side == "left" and Vector2.new(0, 0) or Vector2.new(1, 0);
            Position = TextPosition;
            Size = UDim2.new(1, TextSizeOffsetX, 1, TextSizeOffsetY);
            Text = (Data.Title == "" and "" or "[" .. Data.Title .. "] ") .. tostring(Data.Description);
            TextXAlignment = Side == "left" and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right;
            TextSize = 14;
            ZIndex = 11003;
            RichText = true;
            Parent = InnerFrame;
        })

        local SideColor = Library:Create("Frame", {
            AnchorPoint = Side == "left" and Vector2.new(0, 0) or Vector2.new(1, 0);
            Position = Side == "left" and UDim2.new(0, -1, 0, -1) or UDim2.new(1, -1, 0, -1);
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            Size = UDim2.new(0, 3, 1, 2);
            ZIndex = 11004;
            Parent = NotifyOuter;
        })

        Library:AddToRegistry(SideColor, {
            BackgroundColor3 = "AccentColor";
        }, true)

        function Data:Resize()
            XSize, YSize = Library:GetTextBounds(NotifyLabel.Text, Library.Font, 14)
            YSize = YSize + 7
            
            pcall(NotifyOuter.TweenSize, NotifyOuter, UDim2.new(0, XSize * DPIScale + 8 + 4 + ExtraWidth, 0, YSize), "Out", "Quad", 0.4, true)
        end

        function Data:ChangeTitle(NewText)
            NewText = NewText == nil and "" or tostring(NewText)
            Data.Title = NewText
            NotifyLabel.Text = (Data.Title == "" and "" or "[" .. Data.Title .. "] ") .. tostring(Data.Description)
            Data:Resize()
        end

        function Data:ChangeDescription(NewText)
            if NewText == nil then return end
            NewText = tostring(NewText)
            Data.Description = NewText
            NotifyLabel.Text = (Data.Title == "" and "" or "[" .. Data.Title .. "] ") .. tostring(Data.Description)
            Data:Resize()
        end

        function Data:ChangeStep(...)
        end

        function Data:Destroy()
            Data.Destroyed = true

            if typeof(Data.Time) == "Instance" then
                pcall(Data.Time.Destroy, Data.Time)
            end
            
            if DeleteConnection then
                DeleteConnection:Disconnect()
            end

            pcall(NotifyOuter.TweenSize, NotifyOuter, UDim2.new(0, 0, 0, YSize), "Out", "Quad", 0.4, true)
            task.wait(0.4)
            NotifyOuter:Destroy()
        end

        Data:Resize()

        if Data.SoundId then
            Library:Create("Sound", {
                SoundId = "rbxassetid://" .. tostring(Data.SoundId):gsub("rbxassetid://", "");
                Volume = 3;
                PlayOnRemove = true;
                Parent = game:GetService("SoundService");
            }):Destroy()
        end

        NotifyOuter.Visible = true
        pcall(NotifyOuter.TweenSize, NotifyOuter, UDim2.new(0, XSize * DPIScale + 8 + 4 + ExtraWidth, 0, YSize), "Out", "Quad", 0.4, true)

        task.delay(0.4, function()
            if Data.Persist then
                return
            elseif typeof(Data.Time) == "Instance" then
                repeat
                    task.wait()
                until DeletedInstance or Data.Destroyed
            else
                task.wait(Data.Time or 5)
            end

            if not Data.Destroyed then
                Data:Destroy()
            end
        end)

        return Data
    end
end

--// Window \\--
function Library:CreateWindow(...)
    local Arguments = { ... }
    local WindowInfo = Templates.Window

    if typeof(Arguments[1]) == "table" then
        WindowInfo = Library:Validate(Arguments[1], Templates.Window)
    else
        WindowInfo = Library:Validate({
            Title = Arguments[1],
            AutoShow = Arguments[2] or false
        }, Templates.Window)
    end

    local ViewportSize: Vector2 = workspace.CurrentCamera.ViewportSize
    if RunService:IsStudio() and ViewportSize.X <= 5 and ViewportSize.Y <= 5 then
        repeat
            ViewportSize = workspace.CurrentCamera.ViewportSize
            task.wait()
        until ViewportSize.X > 5 and ViewportSize.Y > 5
    end

    if WindowInfo.Size == UDim2.fromOffset(0, 0) then
        WindowInfo.Size = if Library.IsMobile then UDim2.fromOffset(550, math.clamp(ViewportSize.Y - 35, 200, 600)) else UDim2.fromOffset(550, 600)
    end

    Library.NotifySide = WindowInfo.NotifySide
    Library.ShowCustomCursor = WindowInfo.ShowCustomCursor

    if WindowInfo.TabPadding <= 0 then WindowInfo.TabPadding = 1 end
    if WindowInfo.Center then WindowInfo.Position = UDim2.new(0.5, -WindowInfo.Size.X.Offset / 2, 0.5, -WindowInfo.Size.Y.Offset / 2) end

    local Window = {
        Tabs = {};

        OriginalTitle = WindowInfo.Title; 
        Title = WindowInfo.Title;
    }

    local Outer = Library:Create("Frame", {
        AnchorPoint = WindowInfo.AnchorPoint;
        BackgroundColor3 = Color3.new(0, 0, 0);
        BorderSizePixel = 0;
        Position = WindowInfo.Position;
        Size = WindowInfo.Size;
        Visible = false;
        ZIndex = 1;
        Parent = ScreenGui;
        Name = "Window";
    })
    LibraryMainOuterFrame = Outer
    Library.WindowFrame = Outer

    -- a season set before the window was made gets its decorations now
    task.defer(function()
        if Library.Season then Library:RefreshSeason() end
    end)
    Library:MakeDraggable(Outer, 25, true)
    if WindowInfo.Resizable then Library:MakeResizable(Outer, Library.MinSize) end

    local Inner = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.AccentColor;
        BorderMode = Enum.BorderMode.Inset;
        Position = UDim2.new(0, 1, 0, 1);
        Size = UDim2.new(1, -2, 1, -2);
        ZIndex = 1;
        Parent = Outer;
    })

    Library:AddToRegistry(Inner, {
        BackgroundColor3 = "MainColor";
        BorderColor3 = "AccentColor";
    })

    Library:RegisterTransparency(Inner)

    Library:RegisterCorner(Outer)
    Library:RegisterCorner(Inner)
    Library:RegisterStroke(Inner, "AccentColor")

    local WindowLabel = Library:CreateLabel({
        Position = UDim2.new(0, 7, 0, 0);
        Size = UDim2.new(0, 0, 0, 25);
        Text = WindowInfo.Title or "";
        TextXAlignment = Enum.TextXAlignment.Left;
        ZIndex = 1;
        Parent = Inner;
    })

    Library:ApplyTitleFont(WindowLabel)

    --// Search \\--
    local SearchBox

    local function StripRichText(Text)
        return (string.gsub(Text, "<[^<>]->", ""))
    end

    local function GetElementText(Element)
        if typeof(Element.OriginalText) == "string" then return StripRichText(Element.OriginalText) end
        if typeof(Element.Text) == "string" then return StripRichText(Element.Text) end
        if typeof(Element.TextLabel) == "Instance" then return StripRichText(Element.TextLabel.Text) end
        return nil
    end

    local function GetElementVisible(Element)
        if typeof(Element.Visible) == "boolean" then return Element.Visible end
        if typeof(Element.TextLabel) == "Instance" then return Element.TextLabel.Visible end
        return true
    end

    local function SetElementVisible(Element, Visible)
        if typeof(Element.SetVisible) == "function" then
            Element:SetVisible(Visible)
        elseif typeof(Element.TextLabel) == "Instance" then
            Element.TextLabel.Visible = Visible
        end
    end

    -- returns true if at least one element in the box is showing
    local function FilterBox(Box, Query, Searching)
        local AnyVisible = false
        local Filtering = Searching or Library.FavoritesOnly

        for _, Element in next, Box.Elements do
            if typeof(Element) ~= "table" then continue end

            if not Filtering then
                if Element.SearchWasVisible ~= nil then
                    SetElementVisible(Element, Element.SearchWasVisible)
                    Element.SearchWasVisible = nil
                end
                continue
            end

            if Element.SearchWasVisible == nil then
                Element.SearchWasVisible = GetElementVisible(Element)
            end

            local Match = Element.SearchWasVisible and true or false

            if Match and Library.FavoritesOnly and not Element.Favorite then
                Match = false
            end

            if Match and Searching then
                local Text = GetElementText(Element)
                Match = typeof(Text) == "string"
                    and string.find(string.lower(Text), Query, 1, true) ~= nil
            end

            SetElementVisible(Element, Match)
            if Match then AnyVisible = true end
        end

        if typeof(Box.Resize) == "function" then
            Library:SafeCallback(function() Box:Resize() end)
        end

        return AnyVisible
    end

    -- a collapsed box opens while a search matches something inside it,
    -- and goes back to how the user left it once the search is cleared
    local function SyncCollapse(Box, Searching, AnyVisible)
        if typeof(Box.SetCollapsed) ~= "function" then return end

        if Searching then
            if AnyVisible and Box.Collapsed then
                if Box.SearchWasCollapsed == nil then
                    Box.SearchWasCollapsed = true
                end

                Box:SetCollapsed(false)
            end
        elseif Box.SearchWasCollapsed ~= nil then
            Box:SetCollapsed(Box.SearchWasCollapsed)
            Box.SearchWasCollapsed = nil
        end
    end

    function Window:ApplySearch(Query)
        Query = string.lower(tostring(Query or ""))

        local Searching = Query ~= ""
        local Filtering = Searching or Library.FavoritesOnly

        for _, Tab in next, Window.Tabs do
            for _, Groupbox in next, Tab.Groupboxes do
                local AnyVisible = FilterBox(Groupbox, Query, Searching)

                SyncCollapse(Groupbox, Filtering, AnyVisible)

                if Groupbox.BoxOuter then
                    Groupbox.BoxOuter.Visible = (not Filtering) or AnyVisible
                end
            end

            for _, Tabbox in next, Tab.Tabboxes do
                local AnyVisible = false

                for _, SubTab in next, Tabbox.Tabs do
                    if FilterBox(SubTab, Query, Searching) then
                        AnyVisible = true
                    end
                end

                SyncCollapse(Tabbox, Filtering, AnyVisible)

                if Tabbox.BoxOuter then
                    Tabbox.BoxOuter.Visible = (not Filtering) or AnyVisible
                end
            end
        end

        if not Filtering then
            Library:UpdateDependencyBoxes()
            Library:UpdateDependencyGroupboxes()
        end
    end

    Library.ReapplySearch = function()
        Window:ApplySearch(SearchBox and SearchBox.Text or "")
    end

    function Window:ClearSearch()
        if SearchBox then SearchBox.Text = "" end
        Window:ApplySearch("")
    end

    if WindowInfo.Searchable then
        local SearchOuter = Library:Create("Frame", {
            AnchorPoint = Vector2.new(1, 0.5);
            BackgroundColor3 = Color3.new(0, 0, 0);
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(1, -30, 0, 13);
            Size = UDim2.new(0, 150, 0, 16);
            ZIndex = 2;
            Parent = Inner;
        })

        local SearchInner = Library:Create("Frame", {
            BackgroundColor3 = Library.BackgroundColor;
            BorderColor3 = Library.OutlineColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 3;
            Parent = SearchOuter;
        })

        Library:AddToRegistry(SearchInner, {
            BackgroundColor3 = "BackgroundColor";
            BorderColor3 = "OutlineColor";
        })

        Library:RegisterStroke(SearchInner, "OutlineColor")

        Library:RegisterCorner(SearchOuter, 0.6)
        Library:RegisterCorner(SearchInner, 0.6)

        Library:CreateIcon("search", {
            AnchorPoint = Vector2.new(0, 0.5);
            ImageTransparency = 0.35;
            Position = UDim2.new(0, 5, 0.5, 0);
            Size = UDim2.fromOffset(11, 11);
            ZIndex = 4;
            Parent = SearchInner;
        })

        SearchBox = Library:Create("TextBox", {
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 20, 0, 0);
            Size = UDim2.new(1, -25, 1, 0);
            Font = Library.Font;
            PlaceholderColor3 = Color3.fromRGB(190, 190, 190);
            PlaceholderText = "Search...";
            Text = "";
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextStrokeTransparency = 0;
            TextXAlignment = Enum.TextXAlignment.Left;
            ClearTextOnFocus = false;
            ZIndex = 4;
            Parent = SearchInner;
        })

        Library:ApplyTextStroke(SearchBox)
        Library:AddToRegistry(SearchBox, {
            TextColor3 = "FontColor";
            Font = "Font";
        })

        Library:OnHighlight(SearchOuter, SearchOuter,
            { BorderColor3 = "AccentColor" },
            { BorderColor3 = "Black" }
        )

        SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
            Window:ApplySearch(SearchBox.Text)
        end)

        Library.SearchBox = SearchBox
        table.insert(Library.DragBlockers, SearchOuter)

        --// Favourites filter \\--
        local FavButton = Library:Create("Frame", {
            AnchorPoint = Vector2.new(1, 0.5);
            BackgroundTransparency = 1;
            Position = UDim2.new(1, -8, 0, 13);
            Size = UDim2.new(0, 18, 0, 18);
            ZIndex = 2;
            Parent = Inner;
        })

        local FavLabel = Library:CreateLabel({
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0);
            TextSize = 16;
            Text = "*";
            TextXAlignment = Enum.TextXAlignment.Center;
            ZIndex = 3;
            Parent = FavButton;
        })

        local FavRegion = Library:Create("TextButton", {
            BackgroundTransparency = 1;
            Size = UDim2.new(1, 0, 1, 0);
            Text = "";
            ZIndex = 4;
            Parent = FavButton;
        })

        local FavHovering = false

        -- the star icon replaces the "*" once it has loaded
        local FavIcon = Library:CreateIcon("star", {
            AnchorPoint = Vector2.new(0.5, 0.5);
            Position = UDim2.fromScale(0.5, 0.5);
            Size = UDim2.fromOffset(14, 14);
            ZIndex = 3;
            Parent = FavButton;
        })

        Library:SetIcon(FavIcon, "star", function() FavLabel.Visible = false end)

        local function RefreshFavButton()
            local Key = (Library.FavoritesOnly or FavHovering) and "AccentColor" or "FontColor"

            Library:Animate(FavLabel, { TextColor3 = Library[Key] })
            Library:Animate(FavIcon, { ImageColor3 = Library[Key] })
            Library:SetIcon(FavIcon, Library.FavoritesOnly and "star-filled" or "star")

            if Library.RegistryMap[FavLabel] then
                Library.RegistryMap[FavLabel].Properties.TextColor3 = Key
            end

            Library.RegistryMap[FavIcon].Properties.ImageColor3 = Key
        end

        FavButton.MouseEnter:Connect(function() FavHovering = true  RefreshFavButton() end)
        FavButton.MouseLeave:Connect(function() FavHovering = false RefreshFavButton() end)

        FavRegion.MouseButton1Click:Connect(function()
            Library:SetFavoritesOnly(not Library.FavoritesOnly)
            RefreshFavButton()

            if Library.FavoritesOnly and next(Library.Favorites) == nil then
                Library:Notify("Nothing is marked yet. Right-click an option to favourite it.", 6)
            end
        end)

        RefreshFavButton()
        table.insert(Library.DragBlockers, FavButton)
    end

    local MainSectionOuter = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(0, 8, 0, 25);
        Size = UDim2.new(1, -16, 1, -33);
        ZIndex = 1;
        Parent = Inner;
    })

    Library:AddToRegistry(MainSectionOuter, {
        BackgroundColor3 = "BackgroundColor";
        BorderColor3 = "OutlineColor";
    })

    Library:RegisterTransparency(MainSectionOuter)

    Library:RegisterCorner(MainSectionOuter)
    Library:RegisterStroke(MainSectionOuter, "OutlineColor")

    local MainSectionInner = Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Color3.new(0, 0, 0);
        BorderMode = Enum.BorderMode.Inset;
        Position = UDim2.new(0, 0, 0, 0);
        Size = UDim2.new(1, 0, 1, 0);
        ZIndex = 1;
        Parent = MainSectionOuter;
    })

    Library:AddToRegistry(MainSectionInner, {
        BackgroundColor3 = "BackgroundColor";
    })

    Library:RegisterTransparency(MainSectionInner)

    MainSectionInner.BorderSizePixel = 0
    Library:RegisterCorner(MainSectionInner)

    local TabArea = Library:Create("ScrollingFrame", {
        ScrollingDirection = Enum.ScrollingDirection.X;
        CanvasSize = UDim2.new(0, 0, 2, 0);
        HorizontalScrollBarInset = Enum.ScrollBarInset.Always;
        AutomaticCanvasSize = Enum.AutomaticSize.XY;
        ScrollBarThickness = 0;
        BackgroundTransparency = 1;
        Position = UDim2.new(0, 8 - WindowInfo.TabPadding, 0, 4);
        Size = UDim2.new(1, -10, 0, 26);
        ZIndex = 1;
        Parent = MainSectionInner;
    })

    local TabListLayout = Library:Create("UIListLayout", {
        Padding = UDim.new(0, WindowInfo.TabPadding);
        FillDirection = Enum.FillDirection.Horizontal;
        SortOrder = Enum.SortOrder.LayoutOrder;
        VerticalAlignment = Enum.VerticalAlignment.Center;
        Parent = TabArea;
    })

    Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        Size = UDim2.new(0, 0, 0, 0);
        LayoutOrder = -1;
        BackgroundTransparency = 1;
        ZIndex = 1;
        Parent = TabArea;
    })
    Library:Create("Frame", {
        BackgroundColor3 = Library.BackgroundColor;
        BorderColor3 = Library.OutlineColor;
        Size = UDim2.new(0, 0, 0, 0);
        LayoutOrder = 9999999;
        BackgroundTransparency = 1;
        ZIndex = 1;
        Parent = TabArea;
    })

    local TabContainer = Library:Create("Frame", {
        BackgroundColor3 = Library.MainColor;
        BorderColor3 = Library.OutlineColor;
        Position = UDim2.new(0, 8, 0, 30);
        Size = UDim2.new(1, -16, 1, -38);
        ZIndex = 2;
        Parent = MainSectionInner;
    })
    
    Library:RegisterTransparency(TabContainer)

    Library:RegisterCorner(TabContainer)
    Library:RegisterStroke(TabContainer, "OutlineColor")

    local BackgroundImage = Library:Create("ImageLabel", {
        Image = "";
        Position = UDim2.fromScale(0, 0);
        Size = UDim2.fromScale(1, 1);
        ScaleType = Enum.ScaleType.Stretch;
        ZIndex = 2;
        BackgroundTransparency = 1;
        ImageTransparency = 0.75;
        Parent = TabContainer;
        Visible = false;
    })

    Library:AddToRegistry(TabContainer, {
        BackgroundColor3 = "MainColor";
        BorderColor3 = "OutlineColor";
    })

    function Window:SetWindowTitle(Title)
        if typeof(Title) == "string" then
            Window.Title = Title
            WindowLabel.Text = Window.Title
        end
    end

    function Window:SetBackgroundImage(NewImage)
        if tonumber(NewImage) then
            NewImage = "rbxassetid://" .. NewImage
        end

        assert(typeof(NewImage) == "string", "Image must be a string.")

        local Icon = Library:GetCustomIcon(NewImage)
        if not Icon then
            BackgroundImage.Visible = false
            return
        end
        
        assert(Icon, "Image must be a valid Roblox asset or a valid URL or a valid lucide icon.")

        BackgroundImage.Image = Icon.Url
        BackgroundImage.ImageRectOffset = Icon.ImageRectOffset
        BackgroundImage.ImageRectSize = Icon.ImageRectSize

        BackgroundImage.Visible = true
    end

    function Window:AddDialog(Idx, Info)
        assert(Info.Title, "AddDialog: Missing `Title` string.")
        assert(Info.Description, "AddDialog: Missing `Description` string.")

        local DialogFrame
        local DialogOverlay
        local DialogContainer
        local ButtonsHolder
        local FooterButtonsList = {}

        DialogOverlay = Library:Create("TextButton", {
            AutoButtonColor = false,
            BackgroundColor3 = Color3.new(0, 0, 0),
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            Active = false,
            ZIndex = 9000,
            Visible = true,
            Parent = LibraryMainOuterFrame,
        })
        TweenService:Create(DialogOverlay, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundTransparency = 0.5,
        }):Play()

        DialogFrame = Library:Create("TextButton", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Library.BackgroundColor,
            BorderColor3 = Color3.new(0, 0, 0),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(300, 0),
            ZIndex = 9001,
            Visible = true,
            Parent = DialogOverlay,
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = "",
            AutoButtonColor = false,
        })

        local DialogInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor,
            BorderColor3 = Library.AccentColor,
            BorderMode = Enum.BorderMode.Inset,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 9002,
            Parent = DialogFrame,
        })

        Library:AddToRegistry(DialogFrame, {
            BackgroundColor3 = "BackgroundColor",
        })

        Library:AddToRegistry(DialogInner, {
            BackgroundColor3 = "MainColor",
            BorderColor3 = "AccentColor",
        })

        Library:RegisterStroke(DialogInner, "AccentColor")
        Library:RegisterCorner(DialogInner, 1.0)

        local InnerContainer = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            ZIndex = 9003,
            Parent = DialogInner,
        })
        local DialogScale = Library:Create("UIScale", {
            Scale = 0.95,
            Parent = DialogFrame,
        })
        TweenService:Create(DialogScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Scale = 1
        }):Play()

        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 10),
            PaddingLeft = UDim.new(0, 15),
            PaddingRight = UDim.new(0, 15),
            PaddingTop = UDim.new(0, 15),
            Parent = InnerContainer,
        })
        local _InnerListLayout = Library:Create("UIListLayout", {
            Padding = UDim.new(0, 10),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = InnerContainer,
        })

        local HeaderContainer = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            ZIndex = 9003,
            Parent = InnerContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 6),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = HeaderContainer,
        })
        Library:Create("UIPadding", {
            PaddingBottom = UDim.new(0, 5),
            Parent = HeaderContainer,
        })

        local TitleRow = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 20),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            ZIndex = 9003,
            Parent = HeaderContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 6),
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = TitleRow,
        })

        local TitleLabel = Library:CreateLabel({
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = Info.Title or "Dialog",
            TextSize = 18,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 9003,
            Parent = TitleRow,
            RichText = true,
        })
        if Info.TitleColor then
            TitleLabel.TextColor3 = Info.TitleColor
        else
            Library:AddToRegistry(TitleLabel, { TextColor3 = "FontColor" })
        end

        local DescriptionLabel = Library:CreateLabel({
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 14),
            AutomaticSize = Enum.AutomaticSize.Y,
            Text = Info.Description or "Description",
            TextSize = 14,
            TextTransparency = Info.DescriptionColor and 0 or 0.2,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            ZIndex = 9003,
            LayoutOrder = 2,
            Parent = HeaderContainer,
            RichText = true,
        })
        if Info.DescriptionColor then
            DescriptionLabel.TextColor3 = Info.DescriptionColor
        else
            Library:AddToRegistry(DescriptionLabel, { TextColor3 = "FontColor" })
        end

        DialogContainer = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 4,
            Visible = false,
            ZIndex = 9003,
            Parent = InnerContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 1),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = DialogContainer,
        })
        
        local _Sep2 = Library:Create("Frame", {
            BackgroundColor3 = Library.OutlineColor,
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 0, 1),
            LayoutOrder = 5,
            ZIndex = 9003,
            Parent = InnerContainer,
        })
        Library:AddToRegistry(_Sep2, {
            BackgroundColor3 = "OutlineColor",
        })

        ButtonsHolder = Library:Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 6,
            ZIndex = 9002,
            Parent = InnerContainer,
        })
        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 8),
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            Wraps = true,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = ButtonsHolder,
        })
        Library:Create("UIPadding", {
            PaddingTop = UDim.new(0, 0),
            Parent = ButtonsHolder,
        })

        local Dialog = {
            Elements = {},
            Container = DialogContainer,
        }

        function Dialog:Resize()
            local MaxWidth = LibraryMainOuterFrame.AbsoluteSize.X * 0.75
            local MinWidth = 400 * DPIScale

            local TotalButtonWidth = 0
            local ButtonCount = 0
            local HasButtons = false

            for _, BtnWrap in pairs(FooterButtonsList) do
                HasButtons = true
                ButtonCount = ButtonCount + 1
                TotalButtonWidth = TotalButtonWidth + BtnWrap.Container.Size.X.Offset
            end

            local TargetWidth = MinWidth
            if HasButtons then
                local RequiredWidth = TotalButtonWidth + ((ButtonCount - 1) * 8 * DPIScale) + (30 * DPIScale)
                TargetWidth = math.max(MinWidth, math.min(RequiredWidth, MaxWidth))
            end

            local DescY = select(2, Library:GetTextBounds(DescriptionLabel.Text, Library.Font, 14 * DPIScale, TargetWidth - (30 * DPIScale)))
            DescriptionLabel.Size = UDim2.new(1, 0, 0, DescY)

            local HasElements = false
            for _, v in pairs(DialogContainer:GetChildren()) do
                if not v:IsA("UIListLayout") and not v:IsA("UIPadding") then
                    HasElements = true
                    break
                end
            end

            if HasElements then
                for _, v in pairs(DialogContainer:GetDescendants()) do
                    if not v:IsA("GuiObject") then continue end
                    if v:GetAttribute("ZIndexApplied") then continue end
                    
                    v:SetAttribute("ZIndexApplied", true)
                    v.ZIndex = v.ZIndex + 9003
                end
            end

            DialogContainer.Visible = HasElements

            ButtonsHolder.Visible = HasButtons
            _Sep2.Visible = HasButtons

            DialogFrame.Size = UDim2.fromOffset(TargetWidth, 0)
        end

        function Dialog:SetTitle(Title)
            TitleLabel.Text = Title
            Dialog:Resize()
        end

        function Dialog:SetDescription(Description)
            DescriptionLabel.Text = Description
            Dialog:Resize()
        end

        function Dialog:Dismiss()
            TweenService:Create(DialogScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.95 }):Play()
            TweenService:Create(DialogOverlay, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
            
            task.delay(0.1, function()
                DialogOverlay:Destroy()
            end)

            if Library.Dialogues then Library.Dialogues[Idx] = nil end
            Library.ActiveDialog = nil
        end

        DialogOverlay.MouseButton1Click:Connect(function()
            if Info.OutsideClickDismiss then
                Dialog:Dismiss()
            end
        end)

        function Dialog:RemoveFooterButton(ButtonIdx)
            if FooterButtonsList[ButtonIdx] then
                FooterButtonsList[ButtonIdx].Container:Destroy()
                FooterButtonsList[ButtonIdx] = nil
            end
        end

        function Dialog:SetButtonDisabled(ButtonIdx, Disabled)
            if FooterButtonsList[ButtonIdx] and type(FooterButtonsList[ButtonIdx].SetDisabled) == "function" then
                FooterButtonsList[ButtonIdx]:SetDisabled(Disabled)
            end
        end

        function Dialog:SetButtonOrder(ButtonIdx, Order)
            if FooterButtonsList[ButtonIdx] and FooterButtonsList[ButtonIdx].Container then
                FooterButtonsList[ButtonIdx].Container.LayoutOrder = Order
            end
        end

        function Dialog:AddFooterButton(ButtonIdx, ButtonInfo)
            Dialog:RemoveFooterButton(ButtonIdx)

            local WaitTime = ButtonInfo.WaitTime or 0
            local Variant = ButtonInfo.Variant or "Primary"

            local BtnInnerColor = Library.MainColor
            local BtnBorderColor = Library.OutlineColor
            local DestructiveColor = Color3.fromRGB(220, 38, 38)

            if Variant == "Primary" then
                BtnBorderColor = Library.AccentColor
            elseif Variant == "Secondary" then
                BtnInnerColor = Library.BackgroundColor
                BtnBorderColor = Library.OutlineColor
            elseif Variant == "Destructive" then
                BtnBorderColor = DestructiveColor
            elseif Variant == "Ghost" then
                BtnBorderColor = Library.MainColor
            end

            local LabelX = select(1, Library:GetTextBounds(ButtonInfo.Title or ButtonIdx, Library.Font, 14 * DPIScale))
            local BtnW = LabelX + (24 * DPIScale)
            local BtnH = 20 * DPIScale

            local ButtonContainer = Library:Create("Frame", {
                BackgroundColor3 = Color3.new(0, 0, 0),
                BorderColor3 = Color3.new(0, 0, 0),
                Size = UDim2.fromOffset(BtnW, BtnH),
                LayoutOrder = ButtonInfo.Order or 0,
                ZIndex = 9003,
                Parent = ButtonsHolder,
            })
            Library:AddToRegistry(ButtonContainer, { BorderColor3 = "Black" })

            ButtonContainer.BorderSizePixel = 0
            Library:RegisterCorner(ButtonContainer, 0.6)

            local TextBtn = Library:Create("TextButton", {
                BackgroundColor3 = BtnInnerColor,
                BorderColor3 = BtnBorderColor,
                BorderMode = Enum.BorderMode.Inset,
                BackgroundTransparency = WaitTime > 0 and 0.5 or 0,
                Size = UDim2.new(1, 0, 1, 0),
                Text = "",
                AutoButtonColor = false,
                ZIndex = 9004,
                Parent = ButtonContainer,
            })

            if Variant == "Primary" then
                Library:AddToRegistry(TextBtn, { BackgroundColor3 = "MainColor", BorderColor3 = "AccentColor" })

                Library:RegisterStroke(TextBtn, "AccentColor")
                Library:RegisterCorner(TextBtn, 0.6)
            elseif Variant == "Secondary" then
                Library:AddToRegistry(TextBtn, { BackgroundColor3 = "BackgroundColor", BorderColor3 = "OutlineColor" })

                Library:RegisterStroke(TextBtn, "OutlineColor")
                Library:RegisterCorner(TextBtn, 0.6)
            elseif Variant == "Ghost" then
                Library:AddToRegistry(TextBtn, { BackgroundColor3 = "MainColor", BorderColor3 = "MainColor" })

                Library:RegisterStroke(TextBtn, "MainColor")
                Library:RegisterCorner(TextBtn, 0.6)
            end

            Library:Create("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
                    ColorSequenceKeypoint.new(1, Color3.fromRGB(212, 212, 212)),
                }),
                Rotation = 90,
                Parent = TextBtn,
            })

            local HighlightBorderColor = Variant == "Destructive" and DestructiveColor or Library.AccentColor
            ButtonContainer.MouseEnter:Connect(function()
                ButtonContainer.BorderColor3 = HighlightBorderColor
            end)
            ButtonContainer.MouseLeave:Connect(function()
                ButtonContainer.BorderColor3 = Color3.new(0, 0, 0)
            end)

            local TextColor = Library.FontColor
            if Variant == "Destructive" then
                TextColor = Color3.new(1, 1, 1)
            end

            local BtnLabel = Library:CreateLabel({
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Text = ButtonInfo.Title or ButtonIdx,
                TextColor3 = TextColor,
                TextTransparency = WaitTime > 0 and 0.5 or 0,
                TextSize = 14 * DPIScale,
                ZIndex = 9005,
                Parent = TextBtn,
            })

            if Variant ~= "Destructive" then
                Library:AddToRegistry(BtnLabel, { TextColor3 = "FontColor" })
            end

            local ProgressBar
            if WaitTime > 0 then
                ProgressBar = Library:Create("Frame", {
                    BackgroundColor3 = Library.AccentColor,
                    BorderSizePixel = 0,
                    Position = UDim2.new(0, 0, 1, -2),
                    Size = UDim2.new(0, 0, 0, 2),
                    ZIndex = 2,
                    Parent = TextBtn,
                })
                Library:AddToRegistry(ProgressBar, { BackgroundColor3 = "AccentColor" })
            end

            local IsActive = WaitTime <= 0

            local ButtonWrap = {
                Container = ButtonContainer,
                SetDisabled = function(self, Disabled)
                    IsActive = not Disabled
                    if Disabled then
                        TweenService:Create(TextBtn, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0.5 }):Play()
                        TweenService:Create(BtnLabel, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0.5 }):Play()
                    else
                        TweenService:Create(TextBtn, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 0 }):Play()
                        TweenService:Create(BtnLabel, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { TextTransparency = 0 }):Play()
                    end
                end
            }

            TextBtn.MouseButton1Click:Connect(function()
                if not IsActive then return end

                if ButtonInfo.Callback then
                    ButtonInfo.Callback(Dialog)
                end

                if Info.AutoDismiss ~= false then
                    Dialog:Dismiss()
                end
            end)

            if WaitTime > 0 then
                TweenService:Create(ProgressBar, TweenInfo.new(WaitTime, Enum.EasingStyle.Linear), {
                    Size = UDim2.new(1, 0, 0, 2)
                }):Play()
                
                task.delay(WaitTime, function()
                    ButtonWrap:SetDisabled(false)

                    if ProgressBar then
                        TweenService:Create(ProgressBar, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                            BackgroundTransparency = 1
                        }):Play()
                    end
                end)
            end

            FooterButtonsList[ButtonIdx] = ButtonWrap
        end

        if Info.FooterButtons then
            for BIdx, BInfo in pairs(Info.FooterButtons) do
                if type(BIdx) == "number" and BInfo.Id then BIdx = BInfo.Id end
                Dialog:AddFooterButton(BIdx, BInfo)
            end
        end

        setmetatable(Dialog, BaseGroupbox)

        Library.Dialogues[Idx] = Dialog
        Library.ActiveDialog = Dialog

        Dialog:Resize()

        return Dialog
    end

    function Window:AddTab(Name, Icon)
        local Tab = {
            Groupboxes = {};
            Tabboxes = {};
            DependencyGroupboxes = {};
            WarningBox = {
                Bottom = false,
                IsNormal = false,
                LockSize = false,
                Visible = false,
                Title = "WARNING",
                Text = ""
            };
            OriginalName = Name; 
            Name = Name;
            TableType = "Tab";
        }

        local TabButtonPadding = 20
        local IconSpace = Icon and 19 or 0   -- 14px icon + 5px gap
        local TabButtonWidth = Library:GetTextBounds(Tab.Name, Library.Font, 16) + IconSpace

        local TabButton = Library:Create("Frame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Size = UDim2.new(0, TabButtonWidth + TabButtonPadding, 1, 0);
            ZIndex = 1;
            Parent = TabArea;
        })

        -- the accent bar that marks the open tab
        local TabUnderline = Library:Create("Frame", {
            BackgroundColor3 = Library.AccentColor;
            BorderSizePixel = 0;
            AnchorPoint = Vector2.new(0.5, 1);
            Position = UDim2.new(0.5, 0, 1, 0);
            Size = UDim2.new(0, 0, 0, 2);
            ZIndex = 2;
            Parent = TabButton;
        })

        Library:AddToRegistry(TabUnderline, { BackgroundColor3 = "AccentColor"; })
        Library:RegisterCorner(TabUnderline, 0.4)

        table.insert(Library.FontCallbacks, function()
            TabButton.Size = UDim2.new(0, Library:GetTextBounds(Tab.Name, Library.Font, 16) + IconSpace + TabButtonPadding, 1, 0)
        end)

        local TabButtonLabel = Library:CreateLabel({
            Position = UDim2.new(0, IconSpace, 0, 0);
            Size = UDim2.new(1, -IconSpace, 1, -1);
            Text = Tab.Name;
            ZIndex = 1;
            Parent = TabButton;
        })

        local TabIcon = nil

        if Icon then
            TabIcon = Library:CreateIcon(Icon, {
                AnchorPoint = Vector2.new(0, 0.5);
                Position = UDim2.new(0, TabButtonPadding / 2, 0.5, 0);
                Size = UDim2.fromOffset(14, 14);
                ZIndex = 1;
                Parent = TabButton;
            })
        end

        -- kept so nothing downstream breaks, but a flat tab row has no seam to hide
        local Blocker = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 0, 1, 0);
            Size = UDim2.new(1, 0, 0, 1);
            BackgroundTransparency = 1;
            Visible = false;
            ZIndex = 3;
            Parent = TabButton;
        })

        Library:AddToRegistry(Blocker, {
            BackgroundColor3 = "MainColor";
        })

        local TabHovering = false

        local function RefreshTabLabel()
            local Key = (Library.ActiveTab == Name or TabHovering) and "AccentColor" or "FontColor"

            TabButtonLabel.TextColor3 = Library[Key]

            if Library.RegistryMap[TabButtonLabel] then
                Library.RegistryMap[TabButtonLabel].Properties.TextColor3 = Key
            end

            if TabIcon then
                Library:Animate(TabIcon, { ImageColor3 = Library[Key] })
                Library.RegistryMap[TabIcon].Properties.ImageColor3 = Key
            end
        end

        TabButton.MouseEnter:Connect(function() TabHovering = true  RefreshTabLabel() end)
        TabButton.MouseLeave:Connect(function() TabHovering = false RefreshTabLabel() end)

        local TabFrame = Library:Create("Frame", {
            Name = "TabFrame",
            BackgroundTransparency = 1;
            Position = UDim2.new(0, 0, 0, 0);
            Size = UDim2.new(1, 0, 1, 0);
            Visible = false;
            ZIndex = 2;
            Parent = TabContainer;
        })

        local TopBarLabelStroke
        local TopBarHighlight
        local TopBar, TopBarInner, TopBarLabel, TopBarTextLabel, TopBarScrollingFrame
do
            TopBar = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.fromRGB(248, 51, 51);
                BorderMode = Enum.BorderMode.Inset;
                Position = UDim2.new(0, 7, 0, 7);
                Size = UDim2.new(1, -13, 0, 0);
                ZIndex = 2;
                Parent = TabFrame;
                Visible = false;
            })

            TopBarInner = Library:Create("Frame", {
                BackgroundColor3 = Color3.fromRGB(117, 22, 17);
                BorderColor3 = Color3.new();
                -- BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = TopBar;
            })

            TopBarHighlight = Library:Create("Frame", {
                BackgroundColor3 = Color3.fromRGB(255, 75, 75);
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 2);
                ZIndex = 5;
                Parent = TopBarInner;
            })

            TopBarScrollingFrame = Library:Create("ScrollingFrame", {
                BackgroundTransparency = 1;
                BorderSizePixel = 0;
                Size = UDim2.new(1, -8, 1, 0);
                CanvasSize = UDim2.new(0, 0, 0, 0);
                AutomaticCanvasSize = Enum.AutomaticSize.Y;
                ScrollBarThickness = 3;
                ZIndex = 5;
                Parent = TopBarInner;
            })

            TopBarLabel = Library:Create("TextLabel", {
                BackgroundTransparency = 1;
                Font = Library.Font;
                TextStrokeTransparency = 0;
                RichText = true;

                Size = UDim2.new(1, 0, 0, 18);
                Position = UDim2.new(0, 4, 0, 2);
                TextSize = 14;
                Text = "Text";
                TextXAlignment = Enum.TextXAlignment.Left;
                TextColor3 = Color3.fromRGB(255, 55, 55);
                ZIndex = 5;
                Parent = TopBarScrollingFrame;
            })

            TopBarLabelStroke = Library:ApplyTextStroke(TopBarLabel)
            Library:RegisterFont(TopBarLabel)
            TopBarLabelStroke.Color = Color3.fromRGB(174, 3, 3)

            TopBarTextLabel = Library:CreateLabel({
                RichText = true;
                Position = UDim2.new(0, 4, 0, 20);
                Size = UDim2.new(1, 0, 0, 14);
                TextSize = 14;
                Text = "Text";
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left;
                TextYAlignment = Enum.TextYAlignment.Top;
                ZIndex = 5;
                Parent = TopBarScrollingFrame;
            })
            
            Library:Create("Frame", {
                BackgroundTransparency = 1;
                Size = UDim2.new(1, 0, 0, 5);
                Visible = true;
                ZIndex = 1;
                Parent = TopBarInner;
            })
        end
        
        local LeftSide = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0, 7, 0, 7);
            Size = UDim2.new(0.5, -10, 1, -14);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = "";
            TopImage = "";
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        })

        local RightSide = Library:Create("ScrollingFrame", {
            BackgroundTransparency = 1;
            BorderSizePixel = 0;
            Position = UDim2.new(0.5, 5, 0, 7);
            Size = UDim2.new(0.5, -10, 1, -14);
            CanvasSize = UDim2.new(0, 0, 0, 0);
            BottomImage = "";
            TopImage = "";
            ScrollBarThickness = 0;
            ZIndex = 2;
            Parent = TabFrame;
        })

        Tab.LeftSideFrame = LeftSide
        Tab.RightSideFrame = RightSide

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = LeftSide;
        })

        Library:Create("UIListLayout", {
            Padding = UDim.new(0, 8);
            FillDirection = Enum.FillDirection.Vertical;
            SortOrder = Enum.SortOrder.LayoutOrder;
            HorizontalAlignment = Enum.HorizontalAlignment.Center;
            Parent = RightSide;
        })

        if Library.IsMobile then
            local SidesValues = {
                ["Left"] = tick(),
                ["Right"] = tick(),
            }

            LeftSide:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                Library.CanDrag = false

                local ChangeTick = tick()
                SidesValues.Left = ChangeTick
                task.wait(0.15)

                if SidesValues.Left == ChangeTick then
                    Library.CanDrag = true
                end
            end)

            RightSide:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                Library.CanDrag = false

                local ChangeTick = tick()
                SidesValues.Right = ChangeTick
                task.wait(0.15)
                
                if SidesValues.Right == ChangeTick then
                    Library.CanDrag = true
                end
            end)
        end

        for _, Side in next, { LeftSide, RightSide } do
            Side:WaitForChild("UIListLayout"):GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                Side.CanvasSize = UDim2.fromOffset(0, Side.UIListLayout.AbsoluteContentSize.Y)
            end)
        end

        local LayoutSubTabs

        function Tab:Resize()
            if TopBar.Visible == true then
                local MaximumSize = math.floor(TabFrame.AbsoluteSize.Y / 3.25)
                local Size = 27 + select(2, Library:GetTextBounds(TopBarTextLabel.Text, Library.Font, 14, Vector2.new(TopBarTextLabel.AbsoluteSize.X, math.huge)))

                if Tab.WarningBox.LockSize == true and Size >= MaximumSize then 
                    Size = MaximumSize
                end

                if Tab.WarningBox.Bottom == true then
                    TopBar.Position = UDim2.new(0, 7, 1, -(Size + 7))
                else
                    TopBar.Position = UDim2.new(0, 7, 0, 7)
                end

                TopBar.Size = UDim2.new(1, -13, 0, Size)
                Size = Size + 10
                
                if TopBar.Position.Y.Offset > 0 then
                    LeftSide.Position = UDim2.new(0, 7, 0, 7 + Size)
                    LeftSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
            
                    RightSide.Position = UDim2.new(0.5, 5, 0, 7 + Size)
                    RightSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
                else
                    LeftSide.Position = UDim2.new(0, 7, 0, 7)
                    LeftSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
            
                    RightSide.Position = UDim2.new(0.5, 5, 0, 7)
                    RightSide.Size = UDim2.new(0.5, -10, 1, -14 - Size)
                end
            else
                LeftSide.Position = UDim2.new(0, 7, 0, 7)
                LeftSide.Size = UDim2.new(0.5, -10, 1, -14)
        
                RightSide.Position = UDim2.new(0.5, 5, 0, 7)
                RightSide.Size = UDim2.new(0.5, -10, 1, -14)
            end

            if LayoutSubTabs then
                LayoutSubTabs()
            end
        end

        function Tab:UpdateWarningBox(Info)
            if typeof(Info.Bottom) == "boolean"     then Tab.WarningBox.Bottom      = Info.Bottom end
            if typeof(Info.IsNormal) == "boolean"   then Tab.WarningBox.IsNormal      = Info.IsNormal end
            if typeof(Info.LockSize) == "boolean"   then Tab.WarningBox.LockSize    = Info.LockSize end
            if typeof(Info.Visible) == "boolean"    then Tab.WarningBox.Visible     = Info.Visible end
            if typeof(Info.Title) == "string"       then Tab.WarningBox.Title       = Info.Title end
            if typeof(Info.Text) == "string"        then Tab.WarningBox.Text        = Info.Text end

            TopBar.Visible = Tab.WarningBox.Visible
            TopBarLabel.Text = Tab.WarningBox.Title
            TopBarTextLabel.Text = Tab.WarningBox.Text
            if TopBar.Visible then Tab:Resize()
end

            TopBar.BorderColor3 = Tab.WarningBox.IsNormal == true and Color3.fromRGB(27, 42, 53) or Color3.fromRGB(248, 51, 51)
            TopBarInner.BorderColor3 = Tab.WarningBox.IsNormal == true and Library.OutlineColor or Color3.fromRGB(0, 0, 0)
            TopBarInner.BackgroundColor3 = Tab.WarningBox.IsNormal == true and Library.BackgroundColor or Color3.fromRGB(117, 22, 17)
            TopBarHighlight.BackgroundColor3 = Tab.WarningBox.IsNormal == true and Library.AccentColor or Color3.fromRGB(255, 75, 75)
             
            TopBarLabel.TextColor3 = Tab.WarningBox.IsNormal == true and Library.FontColor or Color3.fromRGB(255, 55, 55)
            TopBarLabelStroke.Color = Tab.WarningBox.IsNormal == true and Library.Black or Color3.fromRGB(174, 3, 3)

            if not Library.RegistryMap[TopBarInner] then Library:AddToRegistry(TopBarInner, {}) end
            if not Library.RegistryMap[TopBarHighlight] then Library:AddToRegistry(TopBarHighlight, {}) end
            if not Library.RegistryMap[TopBarLabel] then Library:AddToRegistry(TopBarLabel, {}) end
            if not Library.RegistryMap[TopBarLabelStroke] then Library:AddToRegistry(TopBarLabelStroke, {}) end

            Library.RegistryMap[TopBarInner].Properties.BorderColor3 = Tab.WarningBox.IsNormal == true and "OutlineColor" or nil
            Library.RegistryMap[TopBarInner].Properties.BackgroundColor3 = Tab.WarningBox.IsNormal == true and "BackgroundColor" or nil
            Library.RegistryMap[TopBarHighlight].Properties.BackgroundColor3 = Tab.WarningBox.IsNormal == true and "AccentColor" or nil

            Library.RegistryMap[TopBarLabel].Properties.TextColor3 = Tab.WarningBox.IsNormal == true and "FontColor" or nil
            Library.RegistryMap[TopBarLabelStroke].Properties.Color = Tab.WarningBox.IsNormal == true and "Black" or nil
        end

        function Tab:ShowTab()
            Library.ActiveTab = Name
            for _, Tab in next, Window.Tabs do
                Tab:HideTab()
            end

            TabFrame.Visible = true
            RefreshTabLabel()

            TweenService:Create(
                TabUnderline,
                TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                { Size = UDim2.new(1, -10, 0, 2) }
            ):Play()

            Tab:Resize()
        end
        Tab.Show = Tab.ShowTab

        function Tab:HideTab()
            TabFrame.Visible = false
            RefreshTabLabel()

            TweenService:Create(
                TabUnderline,
                TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                { Size = UDim2.new(0, 0, 0, 2) }
            ):Play()
        end
        Tab.Hide = Tab.HideTab

        function Tab:SetLayoutOrder(Position)
            TabButton.LayoutOrder = Position
            TabListLayout:ApplyLayout()
        end


        --// Sub tabs: a row of sections across the top of the tab, each with its
        --// own left and right column. Use these instead of groupboxes directly
        --// on the tab; a tab uses one or the other, not both.
        -- Fills the whole tab with a skin changer instead of groupboxes.
        -- Pass a changer from Library:CreateSkinChanger, or an index and info.
        function Tab:AddSkinChanger(Changer, Info)
            if typeof(Changer) == "string" then
                Changer = Library:CreateSkinChanger(Changer, Info)
            end

            LeftSide.Visible = false
            RightSide.Visible = false

            local Holder = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 8, 0, 8);
                Size = UDim2.new(1, -16, 1, -16);
                ZIndex = 3;
                Parent = TabFrame;
            })

            Tab.SkinChanger = Changer
            Changer:Mount(Holder, 3)

            return Changer
        end

        function Tab:AddSubTabs(Info)
            Info = Library:Validate(Info or {}, { Height = 28, Padding = 2 })

            local BarHeight = Info.Height
            local Padding = Info.Padding

            local SubTabs = {
                Tabs = {};
                Order = {};
                ActiveTab = nil;
                TableType = "SubTabs";
            }

            LeftSide.Visible = false
            RightSide.Visible = false

            local Bar = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 7, 0, 7);
                Size = UDim2.new(1, -14, 0, BarHeight);
                ZIndex = 3;
                Parent = TabFrame;
            })

            local Buttons = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 0, 0, 0);
                Size = UDim2.new(1, 0, 1, -1);
                ZIndex = 3;
                Parent = Bar;
            })

            Library:Create("UIListLayout", {
                Padding = UDim.new(0, Padding);
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Left;
                VerticalAlignment = Enum.VerticalAlignment.Center;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = Buttons;
            })

            local Separator = Library:Create("Frame", {
                BackgroundColor3 = Library.OutlineColor;
                BorderSizePixel = 0;
                AnchorPoint = Vector2.new(0, 1);
                Position = UDim2.new(0, 0, 1, 0);
                Size = UDim2.new(1, 0, 0, 1);
                ZIndex = 3;
                Parent = Bar;
            })

            Library:AddToRegistry(Separator, { BackgroundColor3 = "OutlineColor"; })

            local Indicator = Library:Create("Frame", {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                AnchorPoint = Vector2.new(0, 1);
                Position = UDim2.new(0, 0, 1, 0);
                Size = UDim2.new(0, 0, 0, 2);
                ZIndex = 4;
                Parent = Bar;
            })

            Library:AddToRegistry(Indicator, { BackgroundColor3 = "AccentColor"; })

            local Pages = {}

            function LayoutSubTabs()
                local Top = LeftSide.Position.Y.Offset
                local HeightOffset = LeftSide.Size.Y.Offset

                Bar.Position = UDim2.new(0, 7, 0, Top)
                Bar.Size = UDim2.new(1, -14, 0, BarHeight)

                for _, Page in next, Pages do
                    Page.Position = UDim2.new(0, 0, 0, Top + BarHeight + 6)
                    Page.Size = UDim2.new(1, 0, 1, HeightOffset - BarHeight - 6)
                end
            end

            local function MoveIndicator(Instant)
                local Offset = 0

                for _, Name in next, SubTabs.Order do
                    local Entry = SubTabs.Tabs[Name]

                    if Name == SubTabs.ActiveTab then
                        local Position = UDim2.new(0, Offset, 1, 0)
                        local Size = UDim2.new(0, Entry.Width, 0, 2)

                        if Instant then
                            Indicator.Position = Position
                            Indicator.Size = Size
                        else
                            TweenService:Create(
                                Indicator,
                                TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                                { Position = Position, Size = Size }
                            ):Play()
                        end

                        return
                    end

                    Offset = Offset + Entry.Width + Padding
                end
            end

            local function MeasureAll()
                for _, Name in next, SubTabs.Order do
                    local Entry = SubTabs.Tabs[Name]
                    Entry.Width = Library:GetTextBounds(Name, Library.Font, 14) + 24
                    Entry.Button.Size = UDim2.new(0, Entry.Width, 1, 0)
                end

                MoveIndicator(true)
            end

            table.insert(Library.FontCallbacks, MeasureAll)

            function SubTabs:AddSubTab(Name)
                local SubTab = {
                    Name = Name;
                    TableType = "SubTab";
                }

                local Width = Library:GetTextBounds(Name, Library.Font, 14) + 24

                local Button = Library:Create("Frame", {
                    BackgroundTransparency = 1;
                    Size = UDim2.new(0, Width, 1, 0);
                    LayoutOrder = #SubTabs.Order + 1;
                    ZIndex = 4;
                    Parent = Buttons;
                })

                local ButtonLabel = Library:CreateLabel({
                    BackgroundTransparency = 1;
                    Size = UDim2.new(1, 0, 1, 0);
                    TextSize = 14;
                    Text = Name;
                    TextXAlignment = Enum.TextXAlignment.Center;
                    ZIndex = 5;
                    Parent = Button;
                })

                local Region = Library:Create("TextButton", {
                    BackgroundTransparency = 1;
                    Size = UDim2.new(1, 0, 1, 0);
                    Text = "";
                    ZIndex = 6;
                    Parent = Button;
                })

                --// Page: its own left and right column \\--
                local Page = Library:Create("Frame", {
                    BackgroundTransparency = 1;
                    Visible = false;
                    ZIndex = 2;
                    Parent = TabFrame;
                })

                local function MakeSide(Position, Size)
                    local Side = Library:Create("ScrollingFrame", {
                        BackgroundTransparency = 1;
                        BorderSizePixel = 0;
                        Position = Position;
                        Size = Size;
                        CanvasSize = UDim2.new(0, 0, 0, 0);
                        BottomImage = "";
                        TopImage = "";
                        ScrollBarThickness = 0;
                        ZIndex = 2;
                        Parent = Page;
                    })

                    local Layout = Library:Create("UIListLayout", {
                        Padding = UDim.new(0, 8);
                        FillDirection = Enum.FillDirection.Vertical;
                        SortOrder = Enum.SortOrder.LayoutOrder;
                        HorizontalAlignment = Enum.HorizontalAlignment.Center;
                        Parent = Side;
                    })

                    Layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
                        Side.CanvasSize = UDim2.fromOffset(0, Layout.AbsoluteContentSize.Y)
                    end)

                    return Side
                end

                local PageLeft  = MakeSide(UDim2.new(0, 7, 0, 0),   UDim2.new(0.5, -10, 1, 0))
                local PageRight = MakeSide(UDim2.new(0.5, 5, 0, 0), UDim2.new(0.5, -10, 1, 0))

                Pages[Name] = Page

                --// Colours \\--
                local Hovering = false

                local function RefreshLabel()
                    local Key = (SubTabs.ActiveTab == Name or Hovering) and "AccentColor" or "FontColor"

                    ButtonLabel.TextColor3 = Library[Key]

                    if Library.RegistryMap[ButtonLabel] then
                        Library.RegistryMap[ButtonLabel].Properties.TextColor3 = Key
                    end
                end

                Button.MouseEnter:Connect(function() Hovering = true  RefreshLabel() end)
                Button.MouseLeave:Connect(function() Hovering = false RefreshLabel() end)

                function SubTab:Show()
                    SubTabs.ActiveTab = Name

                    for OtherName, Other in next, SubTabs.Tabs do
                        if OtherName ~= Name then
                            Other.Tab:Hide()
                        end
                    end

                    Page.Visible = true
                    RefreshLabel()
                    MoveIndicator(false)
                    LayoutSubTabs()
                end

                function SubTab:Hide()
                    Page.Visible = false
                    RefreshLabel()
                end

                function SubTab:GetSides()
                    return { ["Left"] = PageLeft, ["Right"] = PageRight }
                end

                -- the whole section becomes a skin changer
                function SubTab:AddSkinChanger(Changer, Info)
                    if typeof(Changer) == "string" then
                        Changer = Library:CreateSkinChanger(Changer, Info)
                    end

                    PageLeft.Visible = false
                    PageRight.Visible = false

                    local Holder = Library:Create("Frame", {
                        BackgroundTransparency = 1;
                        Position = UDim2.new(0, 8, 0, 0);
                        Size = UDim2.new(1, -16, 1, -4);
                        ZIndex = 3;
                        Parent = Page;
                    })

                    Changer:Mount(Holder, 3)
                    return Changer
                end

                function SubTab:AddLeftGroupbox(BoxName, Options)
                    Options = Library:Validate(Options or {}, { Collapsible = true, Collapsed = false })
                    Options.ParentFrame = PageLeft
                    return Tab:AddLeftGroupbox(BoxName, Options)
                end

                function SubTab:AddRightGroupbox(BoxName, Options)
                    Options = Library:Validate(Options or {}, { Collapsible = true, Collapsed = false })
                    Options.ParentFrame = PageRight
                    return Tab:AddRightGroupbox(BoxName, Options)
                end

                function SubTab:AddLeftTabbox(BoxName, Options)
                    Options = Library:Validate(Options or {}, { Collapsible = true, Collapsed = false })
                    Options.ParentFrame = PageLeft
                    return Tab:AddLeftTabbox(BoxName, Options)
                end

                function SubTab:AddRightTabbox(BoxName, Options)
                    Options = Library:Validate(Options or {}, { Collapsible = true, Collapsed = false })
                    Options.ParentFrame = PageRight
                    return Tab:AddRightTabbox(BoxName, Options)
                end

                Region.MouseButton1Click:Connect(function()
                    SubTab:Show()
                end)

                SubTabs.Tabs[Name] = { Tab = SubTab, Button = Button, Label = ButtonLabel, Width = Width, Page = Page }
                table.insert(SubTabs.Order, Name)

                RefreshLabel()

                if #SubTabs.Order == 1 then
                    SubTab:Show()
                    MoveIndicator(true)
                end

                return SubTab
            end

            function SubTabs:SetTab(Name)
                local Entry = SubTabs.Tabs[Name]
                if Entry then Entry.Tab:Show() end
            end

            function SubTabs:GetActiveTab()
                local Entry = SubTabs.Tabs[SubTabs.ActiveTab]
                return Entry and Entry.Tab or nil
            end

            Tab.SubTabs = SubTabs
            LayoutSubTabs()

            return SubTabs
        end

        function Tab:GetSides()
            if Tab.SubTabs then
                local Active = Tab.SubTabs:GetActiveTab()
                if Active then return Active:GetSides() end
            end

            return { ["Left"] = LeftSide, ["Right"] = RightSide }
        end

        function Tab:SetName(Name)
            if typeof(Name) == "string" then
                Tab.Name = Name

                local TabButtonWidth = Library:GetTextBounds(Tab.Name, Library.Font, 16)

                TabButton.Size = UDim2.new(0, TabButtonWidth + 8 + 4, 0.85, 0)
                TabButtonLabel.Text = Tab.Name
            end
        end

        function Tab:AddGroupbox(Info)
            local Groupbox = {
                Elements = {};
                Side = Info.Side;
                Tab = Tab;
                TableType = "Groupbox";
                Collapsible = if typeof(Info.Collapsible) == "boolean" then Info.Collapsible else true;
                Collapsed = false;
            }

            local BoxOuter = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 0, 507 + 2);
                ZIndex = 2;
                Parent = Info.ParentFrame or (Info.Side == 1 and LeftSide or RightSide);
            })

            Library:AddToRegistry(BoxOuter, {
                BackgroundColor3 = "BackgroundColor";
                BorderColor3 = "OutlineColor";
            })

            Library:RegisterTransparency(BoxOuter)

            Library:RegisterCorner(BoxOuter)
            Library:RegisterStroke(BoxOuter, "OutlineColor")

            local BoxInner = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.new(0, 0, 0);
                -- BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = BoxOuter;
            })

            Library:AddToRegistry(BoxInner, {
                BackgroundColor3 = "BackgroundColor";
            })

            Library:RegisterTransparency(BoxInner)

            BoxInner.BorderSizePixel = 0
            Library:RegisterCorner(BoxInner)

            local Highlight = Library:Create("Frame", {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 2);
                ZIndex = 5;
                Parent = BoxInner;
            })

            Library:AddToRegistry(Highlight, {
                BackgroundColor3 = "AccentColor";
            })

            Library:RegisterCorner(Highlight, 0.4)

            local GroupboxLabel = Library:CreateLabel({
                Size = UDim2.new(1, -24, 0, 18);
                Position = UDim2.new(0, 4, 0, 2);
                TextSize = 14;
                Text = Info.Name;
                TextXAlignment = Enum.TextXAlignment.Left;
                ZIndex = 5;
                Parent = BoxInner;
            })

            local CollapseArrow

            if Groupbox.Collapsible then
                CollapseArrow = Library:CreateLabel({
                    Size = UDim2.new(0, 16, 0, 18);
                    Position = UDim2.new(1, -20, 0, 2);
                    TextSize = 14;
                    Text = "-";
                    TextXAlignment = Enum.TextXAlignment.Center;
                    ZIndex = 6;
                    Parent = BoxInner;
                })

                Library:AddCollapseChevron(CollapseArrow, function() return Groupbox.Collapsed end)
            end

            -- click collapses, dragging moves the box between the columns
            local HeaderButton = Library:Create("TextButton", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 0, 0, 2);
                Size = UDim2.new(1, 0, 0, 18);
                Text = "";
                ZIndex = 7;
                Parent = BoxInner;
            })

            local Container = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 4, 0, 20);
                Size = UDim2.new(1, -4, 1, -20);
                ZIndex = 1;
                Parent = BoxInner;
            })

            Library:Create("UIListLayout", {
                FillDirection = Enum.FillDirection.Vertical;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = Container;
            })

            function Groupbox:Resize()
                local Size = 0

                if not Groupbox.Collapsed then
                    for _, Element in next, Groupbox.Container:GetChildren() do
                        if (not Element:IsA("UIListLayout")) and Element.Visible then
                            Size = Size + Element.Size.Y.Offset
                        end
                    end
                end

                BoxOuter.Size = UDim2.new(1, 0, 0, (20 * DPIScale + Size) + 2 + 2)
            end

            function Groupbox:SetCollapsed(State)
                if not Groupbox.Collapsible then return end

                Groupbox.Collapsed = State and true or false
                Container.Visible = not Groupbox.Collapsed

                if CollapseArrow then
                    CollapseArrow.Text = CollapseArrow:GetAttribute("IconLoaded") and "" or (Groupbox.Collapsed and "+" or "-")
                    local Chevron = CollapseArrow:FindFirstChild("Chevron")
                    if Chevron then Library:Animate(Chevron, { Rotation = Groupbox.Collapsed and -90 or 0 }) end
                end

                Groupbox:Resize()
            end

            function Groupbox:ToggleCollapsed()
                Groupbox:SetCollapsed(not Groupbox.Collapsed)
            end

            Library:OnHighlight(HeaderButton, GroupboxLabel,
                { TextColor3 = "AccentColor" },
                { TextColor3 = "FontColor" }
            )

            --// Click to collapse, drag to move \\--
            local LayoutKey = tostring(Tab.Name) .. "::" .. tostring(Info.Name)

            do
                local StartSide = BoxOuter.Parent
                BoxOuter.LayoutOrder = #BoxesIn(StartSide)

                local Saved = Library.Layouts[LayoutKey]

                if Saved then
                    local Left, Right = GetSidePair(StartSide)
                    local Target = (Saved.Side == "Right") and Right or Left

                    if Target then
                        BoxOuter.Parent = Target
                        BoxOuter.LayoutOrder = tonumber(Saved.Order) or BoxOuter.LayoutOrder
                    end
                end

                local Dragging, Moved = false, false
                local StartX, StartY = 0, 0
                local Indicator

                local function ClearIndicator()
                    if Indicator then
                        Indicator:Destroy()
                        Indicator = nil
                    end
                end

                local function TargetSide()
                    local Left, Right = GetSidePair(BoxOuter.Parent)

                    if Right and Library:MouseIsOverFrame(Right) then return Right end
                    if Left and Library:MouseIsOverFrame(Left) then return Left end

                    return nil
                end

                local function ShowIndicator(Side, Index)
                    ClearIndicator()

                    local Host = Side.Parent
                    if not Host then return end

                    local Boxes = {}

                    for _, Box in ipairs(BoxesIn(Side)) do
                        if Box ~= BoxOuter then table.insert(Boxes, Box) end
                    end

                    local Y

                    if Boxes[Index] then
                        Y = Boxes[Index].AbsolutePosition.Y - 4
                    elseif #Boxes > 0 then
                        local Last = Boxes[#Boxes]
                        Y = Last.AbsolutePosition.Y + Last.AbsoluteSize.Y + 2
                    else
                        Y = Side.AbsolutePosition.Y + 2
                    end

                    Indicator = Library:Create("Frame", {
                        BackgroundColor3 = Library.AccentColor;
                        BorderSizePixel = 0;
                        Position = UDim2.new(
                            0, Side.AbsolutePosition.X - Host.AbsolutePosition.X,
                            0, Y - Host.AbsolutePosition.Y
                        );
                        Size = UDim2.new(0, Side.AbsoluteSize.X, 0, 2);
                        ZIndex = 50;
                        Parent = Host;
                    })
                end

                local function IsClickInput(Input)
                    return Input.UserInputType == Enum.UserInputType.MouseButton1
                        or Input.UserInputType == Enum.UserInputType.Touch
                end

                HeaderButton.InputBegan:Connect(function(Input)
                    if not IsClickInput(Input) then return end
                    if Library:MouseIsOverOpenedFrame() then return end

                    Dragging = true
                    Moved = false
                    StartX, StartY = Mouse.X, Mouse.Y
                end)

                Library:GiveSignal(InputService.InputChanged:Connect(function(Input)
                    if not Dragging then return end
                    if Input.UserInputType ~= Enum.UserInputType.MouseMovement
                        and Input.UserInputType ~= Enum.UserInputType.Touch then return end

                    if not Moved then
                        if math.abs(Mouse.X - StartX) < 6 and math.abs(Mouse.Y - StartY) < 6 then
                            return
                        end

                        if not Library.MovableGroupboxes or Library.CantDragForced then
                            Dragging = false
                            return
                        end

                        Moved = true
                    end

                    local Side = TargetSide()

                    if Side then
                        ShowIndicator(Side, DropIndex(Side, BoxOuter, Mouse.Y))
                    else
                        ClearIndicator()
                    end
                end))

                Library:GiveSignal(InputService.InputEnded:Connect(function(Input)
                    if not Dragging then return end
                    if not IsClickInput(Input) then return end

                    Dragging = false
                    ClearIndicator()

                    if not Moved then
                        if Library:MouseIsOverFrame(HeaderButton) then
                            Groupbox:ToggleCollapsed()
                        end

                        return
                    end

                    local Side = TargetSide()
                    if not Side then return end

                    local OldSide = BoxOuter.Parent
                    local Index = DropIndex(Side, BoxOuter, Mouse.Y)

                    BoxOuter.Parent = Side

                    local Ordered = {}

                    for _, Box in ipairs(BoxesIn(Side)) do
                        if Box ~= BoxOuter then table.insert(Ordered, Box) end
                    end

                    table.insert(Ordered, math.clamp(Index, 1, #Ordered + 1), BoxOuter)

                    for Order, Box in ipairs(Ordered) do
                        Box.LayoutOrder = Order
                    end

                    if OldSide ~= Side then
                        Renumber(OldSide)
                    end

                    local Left = GetSidePair(Side)
                    Library:SaveGroupboxLayout(LayoutKey, Side == Left and "Left" or "Right", BoxOuter.LayoutOrder)
                end))
            end

            Groupbox.Container = Container
            Groupbox.BoxOuter = BoxOuter
            setmetatable(Groupbox, BaseGroupbox)

            Groupbox:AddBlank(3)
            Groupbox:Resize()

            if Info.Collapsed then
                Groupbox:SetCollapsed(true)
            end

            Tab.Groupboxes[Info.Name] = Groupbox

            return Groupbox
        end

        function Tab:AddLeftGroupbox(Name, Options)
            Options = Library:Validate(Options or {}, { Collapsible = true, Collapsed = false })
            return Tab:AddGroupbox({ Side = 1; Name = Name; Collapsible = Options.Collapsible; Collapsed = Options.Collapsed; ParentFrame = Options.ParentFrame; })
        end

        function Tab:AddRightGroupbox(Name, Options)
            Options = Library:Validate(Options or {}, { Collapsible = true, Collapsed = false })
            return Tab:AddGroupbox({ Side = 2; Name = Name; Collapsible = Options.Collapsible; Collapsed = Options.Collapsed; ParentFrame = Options.ParentFrame; })
        end

        function Tab:AddTabbox(Info)
            local Title = typeof(Info.Name) == "string" and Info.Name ~= "" and Info.Name or nil
            local HeaderHeight = Title and 18 or 0

            local Tabbox = {
                Tabs = {};
                ActiveTab = nil;
                TableType = "Tabbox";
                Collapsible = Title ~= nil and (if typeof(Info.Collapsible) == "boolean" then Info.Collapsible else true);
                Collapsed = false;
            }

            local TabOrder = 0

            local BoxOuter = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Library.OutlineColor;
                BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, 0, 0, 0);
                ZIndex = 2;
                Parent = Info.ParentFrame or (Info.Side == 1 and LeftSide or RightSide);
            })

            Library:AddToRegistry(BoxOuter, {
                BackgroundColor3 = "BackgroundColor";
                BorderColor3 = "OutlineColor";
            })

            Library:RegisterTransparency(BoxOuter)

            Library:RegisterCorner(BoxOuter)
            Library:RegisterStroke(BoxOuter, "OutlineColor")

            local BoxInner = Library:Create("Frame", {
                BackgroundColor3 = Library.BackgroundColor;
                BorderColor3 = Color3.new(0, 0, 0);
                -- BorderMode = Enum.BorderMode.Inset;
                Size = UDim2.new(1, -2, 1, -2);
                Position = UDim2.new(0, 1, 0, 1);
                ZIndex = 4;
                Parent = BoxOuter;
            })

            Library:AddToRegistry(BoxInner, {
                BackgroundColor3 = "BackgroundColor";
            })

            Library:RegisterTransparency(BoxInner)

            BoxInner.BorderSizePixel = 0
            Library:RegisterCorner(BoxInner)

            local Highlight = Library:Create("Frame", {
                BackgroundColor3 = Library.AccentColor;
                BorderSizePixel = 0;
                Size = UDim2.new(1, 0, 0, 2);
                ZIndex = 10;
                Parent = BoxInner;
            })

            Library:AddToRegistry(Highlight, {
                BackgroundColor3 = "AccentColor";
            })

            Library:RegisterCorner(Highlight, 0.4)

            local TabboxLabel, CollapseArrow, CollapseButton

            if Title then
                TabboxLabel = Library:CreateLabel({
                    Size = UDim2.new(1, -24, 0, 18);
                    Position = UDim2.new(0, 4, 0, 2);
                    TextSize = 14;
                    Text = Title;
                    TextXAlignment = Enum.TextXAlignment.Left;
                    ZIndex = 5;
                    Parent = BoxInner;
                })

                if Tabbox.Collapsible then
                    CollapseArrow = Library:CreateLabel({
                        Size = UDim2.new(0, 16, 0, 18);
                        Position = UDim2.new(1, -20, 0, 2);
                        TextSize = 14;
                        Text = "-";
                        TextXAlignment = Enum.TextXAlignment.Center;
                        ZIndex = 6;
                        Parent = BoxInner;
                    })

                    Library:AddCollapseChevron(CollapseArrow, function() return Tabbox.Collapsed end)

                    CollapseButton = Library:Create("TextButton", {
                        BackgroundTransparency = 1;
                        Position = UDim2.new(0, 0, 0, 2);
                        Size = UDim2.new(1, 0, 0, 18);
                        Text = "";
                        ZIndex = 7;
                        Parent = BoxInner;
                    })
                end
            end

            local TabboxButtons = Library:Create("Frame", {
                BackgroundTransparency = 1;
                Position = UDim2.new(0, 0, 0, 1 + HeaderHeight);
                Size = UDim2.new(1, 0, 0, 18);
                ZIndex = 5;
                Parent = BoxInner;
            })

            Library:Create("UIListLayout", {
                FillDirection = Enum.FillDirection.Horizontal;
                HorizontalAlignment = Enum.HorizontalAlignment.Left;
                SortOrder = Enum.SortOrder.LayoutOrder;
                Parent = TabboxButtons;
            })

            function Tabbox:AddTab(Name)
                local Tab = {
                    Elements = {};
                    Container = nil;
                    TableType = "TabboxTab";
                }

                TabOrder = TabOrder + 1

                local Button = Library:Create("Frame", {
                    BackgroundColor3 = Library.MainColor;
                    BorderColor3 = Color3.new(0, 0, 0);
                    Size = UDim2.new(0.5, 0, 1, 0);
                    LayoutOrder = TabOrder;
                    ZIndex = 6;
                    Parent = TabboxButtons;
                })

                Library:AddToRegistry(Button, {
                    BackgroundColor3 = "MainColor";
                })

                local ButtonLabel = Library:CreateLabel({
                    Size = UDim2.new(1, 0, 1, 0);
                    TextSize = 14;
                    Text = Name;
                    TextXAlignment = Enum.TextXAlignment.Center;
                    ZIndex = 7;
                    Parent = Button;
                    RichText = true;
                })

                -- the label goes accent while the tab is active or hovered
                local Hovering = false

                local function RefreshLabel()
                    local Key = (Tabbox.ActiveTab == Name or Hovering) and "AccentColor" or "FontColor"

                    ButtonLabel.TextColor3 = Library[Key]

                    if Library.RegistryMap[ButtonLabel] then
                        Library.RegistryMap[ButtonLabel].Properties.TextColor3 = Key
                    end
                end

                Button.MouseEnter:Connect(function() Hovering = true  RefreshLabel() end)
                Button.MouseLeave:Connect(function() Hovering = false RefreshLabel() end)

                local Block = Library:Create("Frame", {
                    BackgroundColor3 = Library.BackgroundColor;
                    BorderSizePixel = 0;
                    Position = UDim2.new(0, 0, 1, 0);
                    Size = UDim2.new(1, 0, 0, 1);
                    Visible = false;
                    ZIndex = 9;
                    Parent = Button;
                })

                Library:AddToRegistry(Block, {
                    BackgroundColor3 = "BackgroundColor";
                })

                local Container = Library:Create("Frame", {
                    BackgroundTransparency = 1;
                    Position = UDim2.new(0, 4, 0, 20 + HeaderHeight);
                    Size = UDim2.new(1, -4, 1, -20 - HeaderHeight);
                    ZIndex = 1;
                    Visible = false;
                    Parent = BoxInner;
                })

                Library:Create("UIListLayout", {
                    FillDirection = Enum.FillDirection.Vertical;
                    SortOrder = Enum.SortOrder.LayoutOrder;
                    Parent = Container;
                })

                function Tab:Show()
                    Tabbox.ActiveTab = Name

                    for _, Other in next, Tabbox.Tabs do
                        Other:Hide()
                    end

                    Container.Visible = not Tabbox.Collapsed
                    Block.Visible = not Tabbox.Collapsed

                    Button.BackgroundColor3 = Library.BackgroundColor
                    Library.RegistryMap[Button].Properties.BackgroundColor3 = "BackgroundColor"

                    RefreshLabel()
                    Tab:Resize()
                end

                function Tab:Hide()
                    Container.Visible = false
                    Block.Visible = false

                    Button.BackgroundColor3 = Library.MainColor
                    Library.RegistryMap[Button].Properties.BackgroundColor3 = "MainColor"

                    RefreshLabel()
                end

                function Tab:Resize()
                    local TabCount = 0

                    for _, Tab in next, Tabbox.Tabs do
                        TabCount = TabCount + 1
                    end

                    for _, Button in next, TabboxButtons:GetChildren() do
                        if not Button:IsA("UIListLayout") then
                            Button.Size = UDim2.new(1 / TabCount, 0, 1, 0)
                        end
                    end

                    if Tabbox.Collapsed then
                        BoxOuter.Size = UDim2.new(1, 0, 0, (20 * DPIScale) + 2 + 2)
                        return
                    end

                    if (not Container.Visible) then
                        return
                    end

                    local Size = 0

                    for _, Element in next, Tab.Container:GetChildren() do
                        if (not Element:IsA("UIListLayout")) and Element.Visible then
                            Size = Size + Element.Size.Y.Offset
                        end
                    end

                    BoxOuter.Size = UDim2.new(1, 0, 0, ((20 + HeaderHeight) * DPIScale + Size) + 2 + 2)
                end

                Button.InputBegan:Connect(function(Input)
                    if (Input.UserInputType == Enum.UserInputType.MouseButton1 and not Library:MouseIsOverOpenedFrame()) or Input.UserInputType == Enum.UserInputType.Touch then
                        Tab:Show()
                        Tab:Resize()
                    end
                end)

                Tab.Container = Container
                Tab.Tabbox = Tabbox
                Tabbox.Tabs[Name] = Tab

                setmetatable(Tab, BaseGroupbox)

                Tab:AddBlank(3)
                Tab:Resize()

                -- Show first tab (number is 2 cus of the UIListLayout that also sits in that instance)
                if #TabboxButtons:GetChildren() == 2 then
                    Tab:Show()
                end

                return Tab
            end

            function Tabbox:SetTab(Name)
                local Target = Tabbox.Tabs[Name]
                if not Target then return end

                Target:Show()
                Target:Resize()
            end

            function Tabbox:GetActiveTab()
                return Tabbox.Tabs[Tabbox.ActiveTab]
            end

            function Tabbox:SetCollapsed(State)
                if not Tabbox.Collapsible then return end

                Tabbox.Collapsed = State and true or false
                TabboxButtons.Visible = not Tabbox.Collapsed

                if CollapseArrow then
                    CollapseArrow.Text = CollapseArrow:GetAttribute("IconLoaded") and "" or (Tabbox.Collapsed and "+" or "-")
                    local Chevron = CollapseArrow:FindFirstChild("Chevron")
                    if Chevron then Library:Animate(Chevron, { Rotation = Tabbox.Collapsed and -90 or 0 }) end
                end

                local Active = Tabbox:GetActiveTab()

                for _, SubTab in next, Tabbox.Tabs do
                    if SubTab ~= Active then
                        SubTab:Hide()
                    end
                end

                if Active then
                    if Tabbox.Collapsed then
                        Active:Hide()
                        Active:Resize()
                    else
                        Active:Show()
                    end
                end
            end

            function Tabbox:ToggleCollapsed()
                Tabbox:SetCollapsed(not Tabbox.Collapsed)
            end

            if CollapseButton then
                CollapseButton.MouseButton1Click:Connect(function()
                    Tabbox:ToggleCollapsed()
                end)

                Library:OnHighlight(CollapseButton, TabboxLabel,
                    { TextColor3 = "AccentColor" },
                    { TextColor3 = "FontColor" }
                )
            end

            Tabbox.BoxOuter = BoxOuter

            if Info.Collapsed then
                task.defer(function() Tabbox:SetCollapsed(true) end)
            end

            Tab.Tabboxes[Info.Name or ""] = Tabbox

            return Tabbox
        end

        function Tab:AddLeftTabbox(Name, Options)
            Options = Library:Validate(Options or {}, { Collapsible = true, Collapsed = false })
            return Tab:AddTabbox({ Name = Name, Side = 1; Collapsible = Options.Collapsible; Collapsed = Options.Collapsed; ParentFrame = Options.ParentFrame; })
        end

        function Tab:AddRightTabbox(Name, Options)
            Options = Library:Validate(Options or {}, { Collapsible = true, Collapsed = false })
            return Tab:AddTabbox({ Name = Name, Side = 2; Collapsible = Options.Collapsible; Collapsed = Options.Collapsed; ParentFrame = Options.ParentFrame; })
        end

        TabButton.InputBegan:Connect(function(Input)
            if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
                Tab:ShowTab()
            end
        end)

        TopBar:GetPropertyChangedSignal("Visible"):Connect(function()
            Tab:Resize()
        end)

        -- This was the first tab added, so we show it by default.
        Library.TotalTabs = Library.TotalTabs + 1
        if Library.TotalTabs == 1 then
            Tab:ShowTab()
        end

        Window.Tabs[Name] = Tab
        return Tab
    end

    local TransparencyCache = {}
    local Toggled = false
    local Fading = false
    
    function Window:Toggle(Toggling)
        if typeof(Toggling) == "boolean" and Toggling == Toggled then return end
        if Fading then return end

        local FadeTime = WindowInfo.MenuFadeTime
        Fading = true
        Toggled = (not Toggled)

        Library.Toggled = Toggled

        Library:SetBlur(Toggled)

        for _, Callback in next, Library.MenuToggleCallbacks do
            Library:SafeCallback(Callback, Toggled)
        end

        if WindowInfo.QuickBar then
            Library:SetQuickBarVisibility(Toggled)
        elseif Library.RefreshQuickBar then
            Library.RefreshQuickBar()
        end

        if WindowInfo.UnlockMouseWhileOpen then
            ModalElement.Modal = Library.Toggled
        end

        if Toggled then
            -- A bit scuffed, but if we're going from not toggled -> toggled we want to show the frame immediately so that the fade is visible.
            Outer.Visible = true

            -- image cursor (assets/cursors), follows Library.CursorStyle
            Library:StartCursor()
        end

        for _, Option in Options do
            task.spawn(function()
                if Option.Type == "Dropdown" then
                    Option:CloseDropdown()

                elseif Option.Type == "KeyPicker" then
                    Option:SetModePickerVisibility(false)

                elseif Option.Type == "ColorPicker" then
                    Option.ContextMenu:Hide()
                    Option:Hide()
                end
            end)
        end

        for _, Desc in next, Outer:GetDescendants() do
            local Properties = {}

            if Desc:IsA("ImageLabel") then
                table.insert(Properties, "ImageTransparency")
                table.insert(Properties, "BackgroundTransparency")

            elseif Desc:IsA("TextLabel") or Desc:IsA("TextBox") then
                table.insert(Properties, "TextTransparency")

            elseif Desc:IsA("Frame") or Desc:IsA("ScrollingFrame") then
                table.insert(Properties, "BackgroundTransparency")
                
            elseif Desc:IsA("UIStroke") then
                table.insert(Properties, "Transparency")
            end

            local Cache = TransparencyCache[Desc]

            if (not Cache) then
                Cache = {}
                TransparencyCache[Desc] = Cache
            end

            for _, Prop in next, Properties do
                if not Cache[Prop] then
                    Cache[Prop] = Desc[Prop]
                end

                if Cache[Prop] == 1 then
                    continue
                end

                TweenService:Create(Desc, TweenInfo.new(FadeTime, Enum.EasingStyle.Linear), { [Prop] = Toggled and Cache[Prop] or 1 }):Play()
            end
        end

        task.wait(FadeTime)
        Outer.Visible = Toggled
        Fading = false
    end

    function Library:Toggle(Toggling)
        return Window:Toggle(Toggling)
    end

    Library:GiveSignal(InputService.InputBegan:Connect(function(Input, Processed) -- :sob:
        if Library.Unloaded then
            return
        end
        
        if typeof(Library.ToggleKeybind) == "table" and Library.ToggleKeybind.Type == "KeyPicker" then
            if Input.UserInputType == Enum.UserInputType.Keyboard and Input.KeyCode.Name == Library.ToggleKeybind.Value then
                task.spawn(Library.Toggle)
            end

        elseif Input.KeyCode == Enum.KeyCode.RightControl or (Input.KeyCode == Enum.KeyCode.RightShift and (not Processed)) then
            task.spawn(Library.Toggle)
        end
    end))

    if Library.IsMobile then
        local ToggleUIOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0.008, 0, 0.018, 0);
            Size = UDim2.new(0, 77, 0, 30);
            ZIndex = 200;
            Visible = true;
            Parent = ScreenGui;
        })
    
        local ToggleUIInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.AccentColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 201;
            Parent = ToggleUIOuter;
        })
    
        Library:AddToRegistry(ToggleUIInner, {
            BorderColor3 = "AccentColor";
        })

        Library:RegisterStroke(ToggleUIInner, "AccentColor")
        Library:RegisterCorner(ToggleUIInner, 0.6)
        Library:RegisterCorner(ToggleUIOuter, 0.6)
    
        local ToggleUIInnerFrame = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Position = UDim2.new(0, 1, 0, 1);
            Size = UDim2.new(1, -2, 1, -2);
            ZIndex = 202;
            Parent = ToggleUIInner;
        })

        Library:RegisterCorner(ToggleUIInnerFrame, 0.6)
    
        local ToggleUIGradient = Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
            Rotation = -90;
            Parent = ToggleUIInnerFrame;
        })
    
        Library:AddToRegistry(ToggleUIGradient, {
            Color = function()
                return ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                    ColorSequenceKeypoint.new(1, Library.MainColor),
                })
            end
        })
    
        local ToggleUIButton = Library:Create("TextButton", {
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -4, 1, 0);
            BackgroundTransparency = 1;
            Font = Library.Font;
            Text = "Toggle UI";
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextStrokeTransparency = 0;
            ZIndex = 203;
            Parent = ToggleUIInnerFrame;
        })
    
        Library:RegisterFont(ToggleUIButton)
        Library:MakeDraggableUsingParent(ToggleUIButton, ToggleUIOuter)

        ToggleUIButton.MouseButton1Down:Connect(function()
            Library:Toggle()
        end)

        -- Lock
        local LockUIOuter = Library:Create("Frame", {
            BorderColor3 = Color3.new(0, 0, 0);
            Position = UDim2.new(0.008, 0, 0.075, 0);
            Size = UDim2.new(0, 77, 0, 30);
            ZIndex = 200;
            Visible = true;
            Parent = ScreenGui;
        })
    
        local LockUIInner = Library:Create("Frame", {
            BackgroundColor3 = Library.MainColor;
            BorderColor3 = Library.AccentColor;
            BorderMode = Enum.BorderMode.Inset;
            Size = UDim2.new(1, 0, 1, 0);
            ZIndex = 201;
            Parent = LockUIOuter;
        })
    
        Library:AddToRegistry(LockUIInner, {
            BorderColor3 = "AccentColor";
        })

        Library:RegisterStroke(LockUIInner, "AccentColor")
        Library:RegisterCorner(LockUIInner, 0.6)
        Library:RegisterCorner(LockUIOuter, 0.6)
    
        local LockUIInnerFrame = Library:Create("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1);
            BorderSizePixel = 0;
            Position = UDim2.new(0, 1, 0, 1);
            Size = UDim2.new(1, -2, 1, -2);
            ZIndex = 202;
            Parent = LockUIInner;
        })

        Library:RegisterCorner(LockUIInnerFrame, 0.6)
    
        local LockUIGradient = Library:Create("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                ColorSequenceKeypoint.new(1, Library.MainColor),
            });
            Rotation = -90;
            Parent = LockUIInnerFrame;
        })
    
        Library:AddToRegistry(LockUIGradient, {
            Color = function()
                return ColorSequence.new({
                    ColorSequenceKeypoint.new(0, Library:GetDarkerColor(Library.MainColor)),
                    ColorSequenceKeypoint.new(1, Library.MainColor),
                })
            end
        })
    
        local LockUIButton = Library:Create("TextButton", {
            Position = UDim2.new(0, 5, 0, 0);
            Size = UDim2.new(1, -4, 1, 0);
            BackgroundTransparency = 1;
            Font = Library.Font;
            Text = "Lock UI";
            TextColor3 = Library.FontColor;
            TextSize = 14;
            TextXAlignment = Enum.TextXAlignment.Left;
            TextStrokeTransparency = 0;
            ZIndex = 203;
            Parent = LockUIInnerFrame;
        })
    
        Library:RegisterFont(LockUIButton)
        Library:MakeDraggableUsingParent(LockUIButton, LockUIOuter)
        
        LockUIButton.MouseButton1Down:Connect(function()
            Library.CantDragForced = not Library.CantDragForced
            LockUIButton.Text = Library.CantDragForced and "Unlock UI" or "Lock UI"
        end)
    end

    Library.BlurEnabled = WindowInfo.Blur and true or false

    --// Remember where the user left the window \\--
    Library.RememberLayout = WindowInfo.RememberLayout and true or false

    if Library.RememberLayout then
        Library:SetFolder(Library.Folder)
        Library:LoadWindowLayout()

        local SaveQueued = false

        local function QueueSave()
            if SaveQueued or not Library.RememberLayout or Library.Unloaded then return end
            SaveQueued = true

            task.delay(1, function()
                SaveQueued = false

                if not Library.Unloaded then
                    Library:SaveWindowLayout()
                end
            end)
        end

        Library:GiveSignal(Outer:GetPropertyChangedSignal("Position"):Connect(QueueSave))
        Library:GiveSignal(Outer:GetPropertyChangedSignal("Size"):Connect(QueueSave))
    end

    Window:SetBackgroundImage(WindowInfo.BackgroundImage or "")

    if WindowInfo.AutoShow then task.spawn(Library.Toggle) end

    Window.Holder = Outer
    Library.Window = Window

    return Window
end

local function OnPlayerChange()
    if Library.Unloaded then
        return
    end

    local PlayerList, ExcludedPlayerList = GetPlayers(false, true), GetPlayers(true, true)
    local StringPlayerList, StringExcludedPlayerList = GetPlayers(false, false), GetPlayers(true, false)

    for _, Value in next, Options do
        if Value.SetValues and Value.Type == "Dropdown" and Value.SpecialType == "Player" then
            Value:SetValues(
                if Value.ReturnInstanceInstead then
                    (if Value.ExcludeLocalPlayer then ExcludedPlayerList else PlayerList)
                else
                    (if Value.ExcludeLocalPlayer then StringExcludedPlayerList else StringPlayerList)
            )
        end
    end
end

local function OnTeamChange()
    if Library.Unloaded then
        return
    end
    
    local TeamList = GetTeams(false)
    local StringTeamList = GetTeams(true)

    for _, Value in next, Options do
        if Value.SetValues and Value.Type == "Dropdown" and Value.SpecialType == "Team" then
            Value:SetValues(if Value.ReturnInstanceInstead then TeamList else StringTeamList)
        end
    end
end

Library:GiveSignal(Players.PlayerAdded:Connect(OnPlayerChange))
Library:GiveSignal(Players.PlayerRemoving:Connect(OnPlayerChange))

Library:GiveSignal(Teams.ChildAdded:Connect(OnTeamChange))
Library:GiveSignal(Teams.ChildRemoved:Connect(OnTeamChange))

--// Rainbow Handler \\--
local RainbowStep = 0
local Hue = 0

Library:GiveSignal(RunService.RenderStepped:Connect(function(Delta)
    if Library.Unloaded then
        return
    end

    RainbowStep = RainbowStep + Delta
    if RainbowStep >= (1 / 60) then
        RainbowStep = 0

        Hue = Hue + (1 / 400)

        if Hue > 1 then
            Hue = 0
        end

        Library.CurrentRainbowHue = Hue
        Library.CurrentRainbowColor = Color3.fromHSV(Hue, 0.8, 1)
    end
end))

----
getgenv().Linoria = Library
if getgenv().skip_getgenv_linoria ~= true then getgenv().Library = Library end
return Library
