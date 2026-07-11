//! Native macOS menu bar. A writing app must be discoverable through the
//! menu even when its window chrome is hidden — File > Save, Open, New, plus
//! View toggles. A custom menu replaces Tauri's default, so Edit is rebuilt
//! from predefined items or Copy/Paste/Undo would vanish.
//!
//! Menu items emit a "menu" event to the frontend, which owns the actual
//! open/save/toggle logic (same handlers the keyboard shortcuts call).

use tauri::menu::{
    CheckMenuItem, CheckMenuItemBuilder, MenuBuilder, MenuItemBuilder, PredefinedMenuItem,
    SubmenuBuilder,
};
use tauri::{AppHandle, Emitter, Manager, Wry};

/// The "Typing Sounds" check item, kept in managed state so the frontend
/// (the source of truth for the mute preference) can sync its checkmark on
/// boot and whenever the setting changes elsewhere.
pub struct SoundCheck(pub CheckMenuItem<Wry>);

/// The three "Appearance" radio items (System / Light / Dark), kept in managed
/// state so the frontend — which owns the preference and its persistence — can
/// tick exactly one on boot and whenever the choice changes.
pub struct ThemeChecks {
    pub system: CheckMenuItem<Wry>,
    pub light: CheckMenuItem<Wry>,
    pub dark: CheckMenuItem<Wry>,
}

pub fn build(app: &AppHandle) -> tauri::Result<()> {
    let file = SubmenuBuilder::new(app, "File")
        .item(&MenuItemBuilder::with_id("new", "New")
            .accelerator("CmdOrCtrl+N")
            .build(app)?)
        .item(&MenuItemBuilder::with_id("open", "Open…")
            .accelerator("CmdOrCtrl+O")
            .build(app)?)
        .separator()
        .item(&MenuItemBuilder::with_id("close", "Close")
            .accelerator("CmdOrCtrl+W")
            .build(app)?)
        .separator()
        .item(&MenuItemBuilder::with_id("save", "Save")
            .accelerator("CmdOrCtrl+S")
            .build(app)?)
        .item(&MenuItemBuilder::with_id("save_as", "Save As…")
            .accelerator("CmdOrCtrl+Shift+S")
            .build(app)?)
        .build()?;

    // Edit: predefined so system text editing keeps working.
    let edit = SubmenuBuilder::new(app, "Edit")
        .item(&PredefinedMenuItem::undo(app, None)?)
        .item(&PredefinedMenuItem::redo(app, None)?)
        .separator()
        .item(&PredefinedMenuItem::cut(app, None)?)
        .item(&PredefinedMenuItem::copy(app, None)?)
        .item(&PredefinedMenuItem::paste(app, None)?)
        .item(&PredefinedMenuItem::select_all(app, None)?)
        .build()?;

    // Appearance: System / Light / Dark, checked like radio buttons. The
    // frontend owns the actual palette + persistence and drives these marks
    // via sync_theme_menu; System is the default until it says otherwise.
    let theme_system = CheckMenuItemBuilder::with_id("theme_system", "System")
        .checked(true)
        .build(app)?;
    let theme_light = CheckMenuItemBuilder::with_id("theme_light", "Light").build(app)?;
    let theme_dark = CheckMenuItemBuilder::with_id("theme_dark", "Dark").build(app)?;
    let appearance = SubmenuBuilder::new(app, "Appearance")
        .item(&theme_system)
        .item(&theme_light)
        .item(&theme_dark)
        .build()?;
    app.manage(ThemeChecks {
        system: theme_system,
        light: theme_light,
        dark: theme_dark,
    });

    let view = SubmenuBuilder::new(app, "View")
        .item(&MenuItemBuilder::with_id("toggle_sidebar", "Toggle Sidebar")
            .accelerator("CmdOrCtrl+\\")
            .build(app)?)
        .item(&MenuItemBuilder::with_id("toggle_focus", "Focus Mode")
            .accelerator("CmdOrCtrl+D")
            .build(app)?)
        .separator()
        .item(&appearance)
        .build()?;

    // Sound: one discoverable toggle for typing sounds. Checked = audible;
    // the frontend owns the actual mute state and persistence, and drives
    // this checkmark via the sync_sound_menu command.
    let sound_check = CheckMenuItemBuilder::with_id("toggle_sound", "Typing Sounds")
        .accelerator("CmdOrCtrl+Shift+M")
        .checked(true)
        .build(app)?;
    let sound = SubmenuBuilder::new(app, "Sound")
        .item(&sound_check)
        .build()?;
    app.manage(SoundCheck(sound_check));

    // App menu (about / hide / quit) keeps the standard first-menu behavior.
    let app_menu = SubmenuBuilder::new(app, "KunKad")
        .item(&PredefinedMenuItem::about(app, None, None)?)
        .separator()
        .item(&PredefinedMenuItem::hide(app, None)?)
        .item(&PredefinedMenuItem::hide_others(app, None)?)
        .separator()
        .item(&PredefinedMenuItem::quit(app, None)?)
        .build()?;

    let window = SubmenuBuilder::new(app, "Window")
        .item(&PredefinedMenuItem::minimize(app, None)?)
        .item(&PredefinedMenuItem::fullscreen(app, None)?)
        .build()?;

    let menu = MenuBuilder::new(app)
        .items(&[&app_menu, &file, &edit, &view, &sound, &window])
        .build()?;
    app.set_menu(menu)?;

    app.on_menu_event(move |app, event| {
        // Predefined items handle themselves; only our custom ids need routing.
        let id = event.id().0.as_str();
        if matches!(
            id,
            "new"
                | "open"
                | "save"
                | "save_as"
                | "close"
                | "toggle_sidebar"
                | "toggle_focus"
                | "toggle_sound"
                | "theme_system"
                | "theme_light"
                | "theme_dark"
        ) {
            let _ = app.emit("menu", id);
        }
    });

    Ok(())
}

/// Force the "Typing Sounds" checkmark to match the frontend's mute state.
/// Called on boot to reflect the persisted preference and after any toggle
/// so the menu never drifts from the actual setting.
#[tauri::command]
pub fn sync_sound_menu(state: tauri::State<'_, SoundCheck>, enabled: bool) {
    let _ = state.0.set_checked(enabled);
}

/// Tick exactly one Appearance item to match the frontend's choice ("system",
/// "light", or "dark"). Called on boot and after every change so the menu
/// never drifts from the active palette.
#[tauri::command]
pub fn sync_theme_menu(state: tauri::State<'_, ThemeChecks>, theme: &str) {
    let _ = state.system.set_checked(theme == "system");
    let _ = state.light.set_checked(theme == "light");
    let _ = state.dark.set_checked(theme == "dark");
}
