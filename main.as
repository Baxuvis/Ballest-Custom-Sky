// Custom Sky - 360-degree custom skyboxes for Ballest.
// Uses the host Sky:: API: a runtime UV sky dome with this plugin's cooked materials (assets/custom_sky_bNNNN-Windows.utoc,
// mounted by the plugin manager) and a PNG/JPG image loaded at runtime.
//
// Images are found automatically (no list file):
//   skies/    - equirectangular 2:1 panorama images (dome)
//   cubemaps/ - 3x2 cubemap atlas images (+X -X +Y / -Y +Z -Z), made with tools/make_cubemap_atlas.py
// No rebuild is needed when adding or changing images.

const string FONT = "CocogoosePro";
const string MAT_PANORAMA = "/Game/Mods/custom_sky/M_Sky_Panorama.M_Sky_Panorama";
const string MAT_CUBEMAP = "/Game/Mods/custom_sky/M_Sky_Cubemap.M_Sky_Cubemap";

array<string> skyNames;
array<string> skyFolders;
array<string> skyMaterials;
int current = 0;
bool enabled = true;
string folder = "";
string savedName = "";
string shownToggle = "";
string shownSize = "";
double sizePercent = 900;
bool autoShown = false;

UI::Window@ window = null;
UI::Text@ titleText = null;
UI::Text@ skyText = null;
UI::Text@ statusText = null;
UI::Text@ helpText = null;
UI::Button@ closeButton = null;
UI::Button@ prevButton = null;
UI::Button@ nextButton = null;
UI::Button@ toggleButton = null;
UI::Button@ sizeButton = null;
UI::TextInput@ sizeInput = null;
UI::Button@ sizeApplyButton = null;
UI::FooterButton@ menuButton = null;
UI::FooterButton@ footerButton = null;

// Dome radius in cm at 100% size (150 m: 300 m wide).
const double SKY_RADIUS = 15000;
const double SKY_EXPOSURE = 1.0;

void StylePanel(UI::Window@ panel, float x, float y)
{
    panel.SetFont(FONT, "Regular");
    panel.SetAnchor(x, y);
    panel.SetPivot(x, y == 0.5f ? 0.5f : 0);
    panel.SetBackground(0.019f, 0.023f, 0.029f, 0.94f);
    panel.SetCornerRadius(8);
    panel.SetPadding(12, 9);
}

void Highlight(UI::Button@ button)
{
    button.SetBackground(0.75f, 1.0f, 0.0f, 1.0f);
    button.SetTextColor(0.02f, 0.025f, 0.02f, 1.0f);
    button.SetCornerRadius(5);
}

void Secondary(UI::Button@ button)
{
    button.SetBackground(0.095f, 0.115f, 0.14f, 1.0f);
    button.SetTextColor(0.90f, 0.92f, 0.95f, 1.0f);
    button.SetCornerRadius(5);
}

bool EndsWithCI(const string &in s, const string &in tail)
{
    if (s.length() < tail.length())
        return false;
    uint off = s.length() - tail.length();
    for (uint i = 0; i < tail.length(); i++)
    {
        uint a = s[off + i];
        uint b = tail[i];
        if (a >= 65 && a <= 90)
            a += 32;
        if (b >= 65 && b <= 90)
            b += 32;
        if (a != b)
            return false;
    }
    return true;
}

bool IsImage(const string &in name)
{
    return EndsWithCI(name, ".png") || EndsWithCI(name, ".jpg") || EndsWithCI(name, ".jpeg");
}

void AddImages(const string &in dir, const string &in material)
{
    array<string>@ files = Plugins::ListFiles(dir);
    for (uint i = 0; i < files.length(); i++)
    {
        if (IsImage(files[i]))
        {
            skyNames.insertLast(files[i]);
            skyFolders.insertLast(dir);
            skyMaterials.insertLast(material);
        }
    }
}

void LoadList()
{
    skyNames.resize(0);
    skyFolders.resize(0);
    skyMaterials.resize(0);
    AddImages("skies", MAT_PANORAMA);
    AddImages("cubemaps", MAT_CUBEMAP);
    if (skyNames.length() == 0)
    {
        skyNames.insertLast("test.png");
        skyFolders.insertLast("skies");
        skyMaterials.insertLast(MAT_PANORAMA);
    }
}

string CurrentKey()
{
    if (skyNames.length() == 0) return "skies/test.png";
    if (current < 0) current = 0;
    if (current >= int(skyNames.length())) current = 0;
    return skyFolders[current] + "/" + skyNames[current];
}

string CurrentName()
{
    if (skyNames.length() == 0) return "test.png";
    if (current < 0) current = 0;
    if (current >= int(skyNames.length())) current = 0;
    return skyNames[current];
}

string CurrentKind()
{
    if (skyFolders.length() == 0) return "dome";
    if (current < 0) current = 0;
    if (current >= int(skyFolders.length())) current = 0;
    return skyFolders[current] == "cubemaps" ? "cubemap" : "dome";
}

string SizeLabel()
{
    return "Size: " + int(sizePercent + 0.5) + "%";
}

bool ApplySizeInput()
{
    if (sizeInput is null) return false;
    double v = parseFloat(sizeInput.typed);
    if (v < 100) v = 100;
    if (v > 900) v = 900;
    if (v == sizePercent) return false;
    sizePercent = v;
    sizeInput.value = "" + int(sizePercent + 0.5);
    return true;
}

void ApplySky()
{
    if (!enabled)
    {
        Sky::Clear();
        Log::Info("Custom Sky: off");
        return;
    }
    string image = folder + CurrentKey();
    string mesh = folder + "models/sky_dome.glb";
    string material = skyMaterials[current < int(skyMaterials.length()) ? current : 0];
    if (!Sky::SetPanorama(image, mesh, material))
    {
        Log::Warn("Custom Sky: could not load " + CurrentKey());
        return;
    }
    Sky::SetRadius(SKY_RADIUS * sizePercent / 100.0);
    Sky::SetExposure(SKY_EXPOSURE);
    Log::Info("Custom Sky: applied " + CurrentKey() + " (" + CurrentKind() + ") at " + int(sizePercent + 0.5) + "%");
}

void RefreshUi()
{
    string name = CurrentName();
    string kind = CurrentKind();
    string line = "Sky " + (current + 1) + "/" + int(skyNames.length()) + ":  " + name + "  [" + kind + "]";
    if (skyText.text != line)
        skyText.text = line;

    string state = "State:  " + (enabled ? "On" : "Off") + "     Dome size: " + int(sizePercent + 0.5) + "%";
    if (statusText.text != state)
        statusText.text = state;

    string toggleLabel = enabled ? "Sky: On" : "Sky: Off";
    if (shownToggle != toggleLabel)
    {
        shownToggle = toggleLabel;
        toggleButton.label = toggleLabel;
        if (enabled) Highlight(toggleButton);
        else Secondary(toggleButton);
    }

    string sizeText = SizeLabel();
    if (shownSize != sizeText)
    {
        shownSize = sizeText;
        sizeButton.label = sizeText;
        if (sizeInput !is null && sizeInput.typed == "") sizeInput.value = "" + int(sizePercent + 0.5);
    }
}

void ToggleWindow()
{
    window.visible = !window.visible;
    Log::Info("Custom Sky: window " + (window.visible ? "opened" : "closed"));
}

void Main()
{
    folder = Plugins::Folder();
    LoadList();
    savedName = Storage::Get("sky", "");
    current = 0;
    for (uint i = 0; i < skyNames.length(); i++)
    {
        string key = skyFolders[i] + "/" + skyNames[i];
        if (key == savedName || (savedName.findFirst("/") < 0 && skyNames[i] == savedName && skyFolders[i] == "skies"))
            current = int(i);
    }
    enabled = Storage::Get("enabled", "true") != "false";
    double savedSize = parseFloat(Storage::Get("size", "900"));
    sizePercent = (savedSize >= 100 && savedSize <= 900) ? savedSize : 900;

    @window = UI::CreateWindow();
    StylePanel(window, 0.5f, 0.30f);
    window.movable = true;
    window.SetBlocksClicks(true);
    window.zOrder = 140;
    window.visible = false;

    @titleText = window.AddText("Custom Sky", 19);
    titleText.SetColor(0.76f, 1.0f, 0.12f, 1.0f);
    window.AddSpace(0);
    @closeButton = window.AddButton("X");
    closeButton.SetSize(26, 24);
    closeButton.SetCornerRadius(5);
    closeButton.SetTooltip("Close Custom Sky");
    window.NewRow();

    @skyText = window.AddText("", 16);
    skyText.SetWidth(430);
    skyText.SetWrap(true);
    window.NewRow();

    @prevButton = window.AddButton("Prev Sky");
    Secondary(prevButton);
    prevButton.SetSize(100, 26);
    @nextButton = window.AddButton("Next Sky");
    Highlight(nextButton);
    nextButton.SetSize(100, 26);
    @toggleButton = window.AddButton("Sky: On");
    Highlight(toggleButton);
    toggleButton.SetSize(100, 26);
    window.NewRow();

    @sizeButton = window.AddButton("Size: 900%");
    Secondary(sizeButton);
    sizeButton.SetSize(120, 26);
    sizeButton.SetTooltip("Cycle the sky dome size (100% to 900%)");
    @sizeInput = window.AddTextInput(70, "900");
    sizeInput.value = "" + int(sizePercent + 0.5);
    @sizeApplyButton = window.AddButton("Set %");
    Secondary(sizeApplyButton);
    sizeApplyButton.SetSize(70, 26);
    sizeApplyButton.SetTooltip("Set sky dome size percent (100-900)");
    window.NewRow();

    @statusText = window.AddText("", 13);
    window.NewRow();

    @helpText = window.AddText("Drop equirectangular (2:1) PNG/JPG in skies/ (dome) or 3x2 cubemap atlases in cubemaps/. Both are found automatically. F8 or F9 opens or closes this window.", 12);
    helpText.SetWidth(430);
    helpText.SetWrap(true);
    helpText.SetColor(0.65f, 0.70f, 0.76f, 1.0f);
    window.NewRow();

    @menuButton = UI::AddMenuButton("custom sky");
    @footerButton = UI::AddFooterButton("custom sky");

    RefreshUi();
    if (enabled)
        ApplySky();
    Log::Info("Custom Sky loaded (host " + Host::Version() + "), " + skyNames.length() + " sky(s)");
}

void Update(float dt)
{
    if (Race::OnTrack() && !autoShown)
    {
        autoShown = true;
        window.visible = true;
        Log::Info("Custom Sky: window opened on track");
    }
    if (menuButton.Clicked() || footerButton.Clicked() || Input::Pressed(Input::F8) || Input::Pressed(Input::F9))
        ToggleWindow();
    if (closeButton.Clicked() && window.visible)
    {
        window.visible = false;
        Log::Info("Custom Sky: window closed");
    }
    if (!window.visible)
    {
        UI::SetCursorVisible(false);
        return;
    }

    bool changed = false;
    if (toggleButton.Clicked())
    {
        enabled = !enabled;
        changed = true;
    }
    if (skyNames.length() > 1 && prevButton.Clicked())
    {
        current = (current + int(skyNames.length()) - 1) % int(skyNames.length());
        changed = true;
    }
    if (skyNames.length() > 1 && nextButton.Clicked())
    {
        current = (current + 1) % int(skyNames.length());
        changed = true;
    }
    if (sizeButton.Clicked())
    {
        if (sizePercent >= 900)
            sizePercent = 100;
        else if (sizePercent < 125)
            sizePercent = 125;
        else if (sizePercent < 150)
            sizePercent = 150;
        else if (sizePercent < 200)
            sizePercent = 200;
        else if (sizePercent < 300)
            sizePercent = 300;
        else if (sizePercent < 500)
            sizePercent = 500;
        else if (sizePercent < 600)
            sizePercent = 600;
        else if (sizePercent < 700)
            sizePercent = 700;
        else if (sizePercent < 800)
            sizePercent = 800;
        else
            sizePercent = 900;
        if (sizeInput !is null) sizeInput.value = "" + int(sizePercent + 0.5);
        changed = true;
    }
    if (sizeApplyButton.Clicked() || sizeInput.Submitted())
    {
        if (ApplySizeInput()) changed = true;
    }
    if (changed)
    {
        Storage::Set("sky", CurrentKey());
        Storage::Set("enabled", enabled ? "true" : "false");
        Storage::Set("size", "" + int(sizePercent + 0.5));
        ApplySky();
    }
    RefreshUi();
    UI::SetCursorVisible(true);
}

void OnDisabled()
{
    Sky::Clear();
    if (window !is null)
        window.visible = false;
    UI::SetCursorVisible(false);
}
