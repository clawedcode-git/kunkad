//! Native chrome choreography: the traffic lights join the disappearing
//! chrome (design doc, issue 1) — alpha-animated on the same beat as the
//! status strip. 200ms fade, or instant when the frontend reports
//! prefers-reduced-motion.

#[cfg(target_os = "macos")]
#[tauri::command]
pub fn set_traffic_lights_visible(window: tauri::WebviewWindow, visible: bool, animate: bool) {
    let w = window.clone();
    let _ = window.run_on_main_thread(move || {
        let Ok(ptr) = w.ns_window() else { return };
        unsafe {
            use objc2::runtime::AnyObject;
            use objc2::{class, msg_send};

            let ns: *mut AnyObject = ptr.cast();
            let alpha: f64 = if visible { 1.0 } else { 0.0 };
            let duration: f64 = if animate { 0.2 } else { 0.0 };

            let ctx = class!(NSAnimationContext);
            let _: () = msg_send![ctx, beginGrouping];
            let current: *mut AnyObject = msg_send![ctx, currentContext];
            let _: () = msg_send![current, setDuration: duration];
            // NSWindowButton: 0 close, 1 miniaturize, 2 zoom.
            for i in 0u64..3 {
                let btn: *mut AnyObject = msg_send![ns, standardWindowButton: i];
                if !btn.is_null() {
                    let animator: *mut AnyObject = msg_send![btn, animator];
                    let _: () = msg_send![animator, setAlphaValue: alpha];
                }
            }
            let _: () = msg_send![ctx, endGrouping];
        }
    });
}

#[cfg(not(target_os = "macos"))]
#[tauri::command]
pub fn set_traffic_lights_visible(_window: tauri::WebviewWindow, _visible: bool, _animate: bool) {}
