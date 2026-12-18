#[cfg(quartz)]
extern crate block;
#[macro_use]
extern crate cfg_if;
pub use hbb_common::libc;
#[cfg(dxgi)]
extern crate winapi;

pub use common::*;
#[cfg(target_os = "ios")]
pub mod android {
    pub fn call_main_service_pointer_input(_kind: &str, _mask: i32, _x: i32, _y: i32) -> Result<(), String> {
        Ok(())
    }

    pub fn call_main_service_key_event(_data: &[u8]) -> Result<(), String> {
        Ok(())
    }
}

#[cfg(quartz)]
pub mod quartz;

#[cfg(x11)]
pub mod x11;

#[cfg(all(x11, feature = "wayland"))]
pub mod wayland;

#[cfg(dxgi)]
pub mod dxgi;

#[cfg(target_os = "android")]
pub mod android;

mod common;
