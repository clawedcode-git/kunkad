mod chrome;
mod menu;
mod persistence;

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .plugin(tauri_plugin_dialog::init())
        .setup(|app| {
            menu::build(app.handle())?;
            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            persistence::load_config,
            persistence::save_config,
            persistence::cmd_list_folder,
            persistence::cmd_load_doc,
            persistence::cmd_save_doc,
            persistence::cmd_create_doc,
            persistence::cmd_stat_mtime,
            persistence::cmd_rename_doc,
            chrome::set_traffic_lights_visible,
            menu::sync_sound_menu,
            menu::sync_theme_menu,
        ])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
