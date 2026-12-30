// Custom Sky - 360-degree custom skyboxes for Ballest.
// Uses the host Sky:: API (host 0.42.5-live fork): a runtime UV sky dome with this plugin's cooked material
// (assets/custom_sky_bNNNN-Windows.utoc, mounted by the plugin manager) and a PNG/JPG panorama loaded at runtime.
//
// Sky images: put PNG/JPG files (equirectangular 2:1) in the plugin's skies/ folder and list them in
// skies/list.txt, one file name per line. No rebuild is needed for new images.

const string FONT = "CocogoosePro";

array<string> skies;
int current = 0;
bool enabled = true;
string folder = "";
string savedName = "";
string shownToggle = "";

UI::Window@ window = null;
UI::Text@ titleText = null;
UI::Text@ skyText = null;
UI::Text@ statusText = null;
UI::Text@ helpText = null;
UI::Button@ closeButton = null;
UI::Button@ prevButton = null;
UI::Button@ nextButton = null;
UI::Button@ toggleButton = null;
UI::FooterButton@ menuButton = null;
UI::FooterButton@ footerButton = null;

// Dome radius in cm (150 m: 300 m wide). Turn the panorama to your liking.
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

string Trim(const string &in s)
{
    int a = 0;
    int b = int(s.length());
    while (a < b && (s[a] == 32 || s[a] == 9 || s[a] == 13 || s[a] == 10))
        a++;
    while (b > a && (s[b - 1] == 32 || s[b - 1] == 9 || s[b - 1] == 13 || s[b - 1] == 10))
        b--;
    return s.substr(a, b - a);
}

void LoadList()
{
    skies.resize(0);
    string txt = Plugins::ReadFile("skies/list.txt");
    if (txt != "")
    {
        array<string>@ lines = txt.split("\n");
        for (uint i = 0; i < lines.length(); i++)
        {
            string s = Trim(lines[i]);
            if (s == "" || s.substr(0, 1) == "#")
                continue;
            skies.insertLast(s);
        }
    }
    if (skies.length() == 0)
        skies.insertLast("test.png");
}

string CurrentName()
{
    if (skies.length() == 0)
        return "test.png";
    if (current < 0)
        current = 0;
    if (current >= int(skies.length()))
        current = 0;
    return skies[current];
}

void ApplySky()
{
    if (!enabled)
    {
        Sky::Clear();
        Log::Info("Custom Sky: off");
        return;
    }
    string image = folder + "skies/" + CurrentName();
    string mesh = folder + "models/sky_dome.glb";
    if (!Sky::SetPanorama(image, mesh))
    {
        Log::Warn("Custom Sky: could not load skies/" + CurrentName());
        return;
    }
    Sky::SetRadius(SKY_RADIUS);
    Sky::SetExposure(SKY_EXPOSURE);
    Log::Info("Custom Sky: applied " + CurrentName());
}

void RefreshUi()
{
    string name = CurrentName();
    string line = "Sky " + (current + 1) + "/" + int(skies.length()) + ":  " + name;
    if (skyText.text != line)
        skyText.text = line;

    string state = "State:  " + (enabled ? "On" : "Off");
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
}

void Main()
{
    folder = Plugins::Folder();
    LoadList();
    savedName = Storage::Get("sky", "");
    current = 0;
    for (uint i = 0; i < skies.length(); i++)
    {
        if (skies[i] == savedName)
            current = int(i);
    }
    enabled = Storage::Get("enabled", "true") != "false";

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

    @statusText = window.AddText("State:  On", 13);
    window.NewRow();

    @helpText = window.AddText("Put 360-degree PNG/JPG skies (2:1) in the plugin's skies/ folder and list them in skies/list.txt. F8 opens or closes this window.", 12);
    helpText.SetWidth(430);
    helpText.SetWrap(true);
    helpText.SetColor(0.65f, 0.70f, 0.76f, 1.0f);
    window.NewRow();

    @menuButton = UI::AddMenuButton("custom sky");
    @footerButton = UI::AddFooterButton("custom sky");

    RefreshUi();
    if (enabled)
        ApplySky();
    Log::Info("Custom Sky loaded (host " + Host::Version() + "), " + skies.length() + " sky(s)");
}

void Update(float dt)
{
    if (menuButton.Clicked() || footerButton.Clicked() || Input::Pressed(Input::F8))
        window.visible = !window.visible;
    if (closeButton.Clicked() && window.visible)
        window.visible = false;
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
    if (skies.length() > 1 && prevButton.Clicked())
    {
        current = (current + int(skies.length()) - 1) % int(skies.length());
        changed = true;
    }
    if (skies.length() > 1 && nextButton.Clicked())
    {
        current = (current + 1) % int(skies.length());
        changed = true;
    }
    if (changed)
    {
        Storage::Set("sky", CurrentName());
        Storage::Set("enabled", enabled ? "true" : "false");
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
