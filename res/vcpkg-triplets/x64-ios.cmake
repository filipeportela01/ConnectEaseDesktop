# VCPKG_OSX_ARCHITECTURES e obrigatorio: sem ele o -arch cai no do host e o ffmpeg
# compila a assembly x86 para arm64
set(VCPKG_TARGET_ARCHITECTURE x64)
set(VCPKG_CRT_LINKAGE dynamic)
set(VCPKG_LIBRARY_LINKAGE static)
set(VCPKG_CMAKE_SYSTEM_NAME iOS)
set(VCPKG_OSX_ARCHITECTURES x86_64)
set(VCPKG_OSX_SYSROOT iphonesimulator)
