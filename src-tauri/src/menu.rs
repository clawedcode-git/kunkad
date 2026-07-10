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

    let view = SubmenuBuilder::new(app, "View")
        .item(&MenuItemBuilder::with_id("toggle_sidebar", "Toggle Sidebar")
            .accelerator("CmdOrCtrl+\\")
            .build(app)?)
        .item(&MenuItemBuilder::with_id("toggle_focus", "Focus Mode")
            .accelerator("CmdOrCtrl+D")
            .build(app)?)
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
