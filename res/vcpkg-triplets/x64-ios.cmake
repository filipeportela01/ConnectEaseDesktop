# Alvo: simulador iOS em x86_64. Sem OSX_ARCHITECTURES/SYSROOT o -arch cai no do host.
set(VCPKG_TARGET_ARCHITECTURE x64)
set(VCPKG_CRT_LINKAGE dynamic)
set(VCPKG_LIBRARY_LINKAGE static)
set(VCPKG_CMAKE_SYSTEM_NAME iOS)
set(VCPKG_OSX_ARCHITECTURES x86_64)
set(VCPKG_OSX_SYSROOT iphonesimulator)

# nasm emite objeto fora do Mach-O aqui; sem SIMD nenhum port monta .asm
set(VCPKG_CMAKE_CONFIGURE_OPTIONS "-DWITH_SIMD=OFF")
