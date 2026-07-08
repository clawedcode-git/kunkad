//! Native macOS menu bar. A writing app must be discoverable through the
//! menu even when its window chrome is hidden — File > Save, Open, New, plus
//! View toggles. A custom menu replaces Tauri's default, so Edit is rebuilt
//! from predefined items or Copy/Paste/Undo would vanish.
//!
//! Menu items emit a "menu" event to the frontend, which owns the actual
//! open/save/toggle logic (same handlers the keyboard shortcuts call).

use tauri::menu::{MenuBuilder, MenuItemBuilder, PredefinedMenuItem, SubmenuBuilder};
use tauri::{AppHandle, Emitter, Runtime};

pub fn build<R: Runtime>(app: &AppHandle<R>) -> tauri::Result<()> {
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
        .items(&[&app_menu, &file, &edit, &view, &window])
        .build()?;
    app.set_menu(menu)?;

    app.on_menu_event(move |app, event| {
        // Predefined items handle themselves; only our custom ids need routing.
        let id = event.id().0.as_str();
        if matches!(
            id,
            "new" | "open" | "save" | "save_as" | "close" | "toggle_sidebar" | "toggle_focus"
        ) {
            let _ = app.emit("menu", id);
        }
    });

    Ok(())
}
